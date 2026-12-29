"""Speaks the game's lines, offline. Run it with `npm run godot:voices`, which finds Python and hands it the list.

Kokoro-82M (Apache-2.0) through kokoro-onnx (MIT) is the engine. If it can't be started, Piper (MIT, the 2023 build) with the LibriTTS-R voice (CC BY 4.0) takes over by itself.
Each line comes out as a small mono .ogg: trimmed, leveled, and given the pitch and the gravel that scripts/voice-cast.json asks for.
"""
import argparse
import json
import multiprocessing
import os
import re
import subprocess
import sys
import time
import urllib.request
import wave
import zipfile

import numpy as np
import soundfile

KOKORO = "https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0/"
PIPER = "https://github.com/rhasspy/piper/releases/download/2023.11.14-2/"
PIPER_VOICE = "https://huggingface.co/rhasspy/piper-voices/resolve/v1.0.0/en/en_US/libritts_r/medium/"
LOUD = 0.085  # RMS that every line is brought to, so nobody has to reach for the volume.
# What a voice should say for what a subtitle shows.
SAID = [(r"\bbrb\b", "be right back"), (r"\.357", "three fifty-seven"), (r"'91\b", "ninety-one"), (r"'61\b", "sixty-one"), (r"\bSt\. ", "Saint "), (r"\bMr\. ", "Mister "), (r"\bMrs\. ", "Missus "),
        (r"\bDr\. ", "Doctor "), (r"\bNo\. (?=\d)", "number "), (r"\bV-?(\d)", r"V \1"), (r"^\.\.\.", ""), (r"\bW-?MCP\b", "W M C P")]


def fetch(url, path):
    if os.path.exists(path):
        return
    print("fetching", os.path.basename(path), flush=True)
    urllib.request.urlretrieve(url, path + ".part")
    os.replace(path + ".part", path)


def say_as(text):
    for pattern, words in SAID:
        text = re.sub(pattern, words, text)
    return text.strip()


class Kokoro:
    name = "kokoro"

    def __init__(self, models, threads):
        import onnxruntime
        from kokoro_onnx import Kokoro as Engine
        options = onnxruntime.SessionOptions()
        options.intra_op_num_threads = threads
        session = onnxruntime.InferenceSession(os.path.join(models, "kokoro-v1.0.onnx"), options, providers=["CPUExecutionProvider"])
        self.engine = Engine.from_session(session, os.path.join(models, "voices-v1.0.bin"))
        self.styles = {}

    @staticmethod
    def prepare(models):
        for file in ("kokoro-v1.0.onnx", "voices-v1.0.bin"):
            fetch(KOKORO + file, os.path.join(models, file))

    def style(self, recipe):
        if recipe not in self.styles:
            total = None
            for part in recipe.split("+"):
                voice, _, share = part.partition(":")
                style = self.engine.get_voice_style(voice) * float(share or 1)
                total = style if total is None else total + style
            self.styles[recipe] = total
        return self.styles[recipe]

    def speak(self, text, cast, speed):
        return self.engine.create(text, voice=self.style(cast["voice"]), speed=float(np.clip(speed, 0.5, 2.0)), lang="en-us")


class Piper:
    name = "piper"

    def __init__(self, models, _threads):
        self.exe = os.path.join(models, "piper", "piper", "piper.exe" if os.name == "nt" else "piper")
        self.model = os.path.join(models, "piper", "libritts_r.onnx")
        self.wav = os.path.join(models, "piper", "line_%d.wav" % os.getpid())

    @staticmethod
    def prepare(models):
        folder = os.path.join(models, "piper")
        os.makedirs(folder, exist_ok=True)
        archive = "piper_windows_amd64.zip" if os.name == "nt" else ("piper_macos_x64.tar.gz" if sys.platform == "darwin" else "piper_linux_x86_64.tar.gz")
        fetch(PIPER + archive, os.path.join(folder, archive))
        if not os.path.isdir(os.path.join(folder, "piper")):
            if archive.endswith(".zip"):
                zipfile.ZipFile(os.path.join(folder, archive)).extractall(folder)
            else:
                import tarfile
                tarfile.open(os.path.join(folder, archive)).extractall(folder)
        fetch(PIPER_VOICE + "en_US-libritts_r-medium.onnx", os.path.join(folder, "libritts_r.onnx"))
        fetch(PIPER_VOICE + "en_US-libritts_r-medium.onnx.json", os.path.join(folder, "libritts_r.onnx.json"))

    def speak(self, text, cast, speed):
        subprocess.run([self.exe, "--model", self.model, "--speaker", str(cast["piper"]), "--length_scale", "%.3f" % (1.0 / speed), "--output_file", self.wav],
                       input=text.encode("utf-8"), check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        with wave.open(self.wav) as file:
            rate = file.getframerate()
            sound = np.frombuffer(file.readframes(file.getnframes()), np.int16).astype(np.float32) / 32768.0
        os.remove(self.wav)
        return sound, rate


def finish(sound, rate, cast):
    """Pitch, gravel, a clean start and end, and one loudness for everybody."""
    pitch = cast.get("pitch", 1.0)
    if pitch != 1.0:
        # Played slower it's deeper and longer. It was spoken faster by as much, so the length comes out right.
        at = np.arange(0, len(sound) - 1, pitch)
        sound = np.interp(at, np.arange(len(sound)), sound).astype(np.float32)
    gravel = cast.get("gravel", 0.0)
    if gravel > 0:
        rng = np.random.default_rng(len(sound))
        knots = np.arange(0, len(sound) + rate // 45, rate // 45)
        rough = np.interp(np.arange(len(sound)), knots, rng.uniform(-1, 1, len(knots)))
        sound = sound * (1.0 + 0.55 * gravel * rough)
        push = 1.0 + 2.5 * gravel
        sound = np.tanh(sound * push * 2.0) / push / 2.0 * 1.15
    level = np.convolve(np.abs(sound), np.ones(rate // 50) / (rate // 50), "same")
    loud = np.flatnonzero(level > 0.01 * max(level.max(), 0.05))
    if len(loud) == 0:
        raise ValueError("nothing but silence")
    sound = sound[max(0, loud[0] - rate // 40): min(len(sound), loud[-1] + rate // 12)]
    level = np.convolve(np.abs(sound), np.ones(rate // 50) / (rate // 50), "same")
    rms = float(np.sqrt(np.mean(np.square(sound[level > 0.1 * level.max()]))))
    sound = sound * (LOUD / max(rms, 1e-4))
    # Peaks are rounded off and not chopped.
    sound = np.where(np.abs(sound) > 0.6, np.sign(sound) * (0.6 + 0.35 * np.tanh((np.abs(sound) - 0.6) / 0.35)), sound)
    fade = rate // 100
    sound[:fade] *= np.linspace(0, 1, fade)
    sound[-fade:] *= np.linspace(1, 0, fade)
    return sound.astype(np.float32)


def work(job):
    engine_name, models, threads, cast, out, lines = job
    engine = {"kokoro": Kokoro, "piper": Piper}[engine_name](models, threads)
    seconds, bad = 0.0, []
    for line in lines:
        who = cast[line["who"]]
        try:
            sound, rate = engine.speak(say_as(line["text"]), who, who.get("speed", 1.0) / who.get("pitch", 1.0) if who.get("pitch", 1.0) else 1.0)
            sound = finish(np.asarray(sound, dtype=np.float32), rate, who)
            path = os.path.join(out, line["id"] + ".ogg")
            soundfile.write(path + ".part", sound, rate, format="OGG", subtype="VORBIS", compression_level=0.7)
            os.replace(path + ".part", path)
            seconds += len(sound) / rate
        except Exception as error:  # One bad line shouldn't cost the other thousand. It is counted, and the run fails at the end.
            bad.append("%s: %s (%s)" % (line["who"], line["text"], error))
    return seconds, bad


def choose(wanted, models):
    """The first engine that can say one word."""
    for name in (["kokoro", "piper"] if wanted == "auto" else [wanted]):
        try:
            kind = {"kokoro": Kokoro, "piper": Piper}[name]
            kind.prepare(models)
            sound, _rate = kind(models, 4).speak("Mind the ice.", {"voice": "am_onyx", "piper": 14}, 1.0)
            if len(sound) > 1000:
                return name
        except Exception as error:
            print("%s won't start: %s" % (name, error), flush=True)
    sys.exit("No voice engine could be started.")


def main():
    ask = argparse.ArgumentParser(description=__doc__)
    ask.add_argument("--lines", required=True)
    ask.add_argument("--cast", required=True)
    ask.add_argument("--models", required=True)
    ask.add_argument("--out", required=True)
    ask.add_argument("--engine", choices=["auto", "kokoro", "piper"], default="auto")
    ask.add_argument("--only", help="one speaker's name, or several with commas between")
    ask.add_argument("--force", action="store_true")
    ask.add_argument("--jobs", type=int, default=max(1, (os.cpu_count() or 4) // 4))
    args = ask.parse_args()
    with open(args.lines, encoding="utf-8") as file:
        lines = json.load(file)
    with open(args.cast, encoding="utf-8") as file:
        cast = json.load(file)
    strangers = sorted({line["who"] for line in lines} - set(cast))
    if strangers:
        sys.exit("Nobody has been cast as %s: add them to scripts/voice-cast.json" % ", ".join(strangers))
    todo = [line for line in lines if (not args.only or line["who"] in args.only.split(",")) and (args.force or not os.path.exists(os.path.join(args.out, line["id"] + ".ogg")))]
    print("%d lines, %d to speak" % (len(lines), len(todo)), flush=True)
    if not todo:
        return
    started = time.time()
    engine = choose(args.engine, args.models)
    # Long lines are spread evenly, so every worker finishes at about the same time.
    todo.sort(key=lambda line: -len(line["text"]))
    jobs = min(args.jobs, len(todo))
    # Handed out in small portions, so it can be stopped and started again without losing much.
    portions = [todo[i::max(jobs, len(todo) // 24)] for i in range(max(jobs, len(todo) // 24))]
    seconds, bad, done = 0.0, [], 0
    with multiprocessing.Pool(jobs) as pool:
        for spoken, failed in pool.imap_unordered(work, [(engine, args.models, 4, cast, args.out, part) for part in portions if part]):
            seconds += spoken
            bad += failed
            done += 1
            print("  %3d%%  %.0f s of talk in %.0f s" % (100 * done / len(portions), seconds, time.time() - started), flush=True)
    print("%s: %d lines, %.1f minutes of talk" % (engine, len(todo) - len(bad), seconds / 60))
    if bad:
        sys.exit("Couldn't say:\n" + "\n".join(bad))


if __name__ == "__main__":
    main()
