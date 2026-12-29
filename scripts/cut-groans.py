"""Cuts the committed groans out of four CC0 packs from OpenGameArt. Only needed again if a cut has to change.

    .voices/venv/Scripts/python -I scripts/cut-groans.py <folder the packs were unpacked in> godot_project/assets/audio

The folder has a/ (qubodup, slightscreams.7z), b/x.wav (thebardofblasphemy) and e/ (EmoPreben, painsounds.zip). Credits are in assets/CREDITS_OTHERS.md.
"""
import glob
import os
import sys

import numpy as np
import soundfile

RATE = 32000
# name: (file, from, seconds, pitch). Under 1 is deeper. Tiers are pitched again in the game: see StreetGoon.
CUTS = {
    "groan_hurt_1": ("e/*Track 1*", 0.05, 0.45, 0.95), "groan_hurt_2": ("e/*Track 3*", 0.05, 0.62, 0.9), "groan_hurt_3": ("e/*Track 5*", 0.0, 0.57, 0.95),
    "groan_hurt_4": ("a/*-05.flac", 0.05, 0.5, 0.72), "groan_hurt_5": ("a/*-15.flac", 0.08, 0.6, 0.66), "groan_hurt_6": ("e/*Track 4*", 0.1, 0.53, 0.8),
    "groan_down_1": ("b/x.wav", 14.42, 1.6, 0.9), "groan_down_2": ("b/x.wav", 35.93, 1.25, 0.84), "groan_down_3": ("b/x.wav", 3.94, 2.1, 0.8),
    "groan_sigh_1": ("b/x.wav", 10.28, 1.65, 0.85), "groan_sigh_2": ("b/x.wav", 17.41, 0.85, 0.8), "groan_sigh_3": ("b/x.wav", 33.65, 1.05, 0.82),
}

packs, out = sys.argv[1], sys.argv[2]
for name, (where, start, long, pitch) in CUTS.items():
    sound, rate = soundfile.read(glob.glob(os.path.join(packs, where))[0])
    sound = sound.mean(axis=1) if sound.ndim > 1 else sound
    sound = sound[int(start * rate): int((start + long) * rate)]
    # To the game's rate and the pitch in one go, with whatever is too high for it taken off first.
    step = rate / RATE * pitch
    width = max(1, int(round(step)))
    sound = np.convolve(sound, np.ones(width) / width, "same")
    sound = np.interp(np.arange(0, len(sound) - 1, step), np.arange(len(sound)), sound)
    sound = sound / np.abs(sound).max() * (0.5 if "sigh" in name else 0.8)
    fade = RATE // 100
    sound[:fade] *= np.linspace(0, 1, fade)
    sound[-fade * 5:] *= np.linspace(1, 0, fade * 5)
    soundfile.write(os.path.join(out, name + ".ogg"), sound.astype(np.float32), RATE, format="OGG", subtype="VORBIS", compression_level=0.5)
    print(name, round(len(sound) / RATE, 2), "s", os.path.getsize(os.path.join(out, name + ".ogg")), "bytes")
