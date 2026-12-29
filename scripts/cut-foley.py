"""Cuts assets/audio/foley/ out of the CC0 packs that scripts/fetch-audio-cc0.mjs has fetched. Run it with `npm run godot:foley`.

Every name, where it starts, how long it is, and how much deeper. Everything here is a recording of something real: nothing is made up in between.
Credits are in assets/CREDITS_OTHERS.md.
"""
import glob
import os
import sys

import numpy as np
import soundfile

RATE = 32000
PAIN, STRAIN, HURT = "pain/*Track %d*", "strain/*-%02d.flac", "grunts/*.wav"
HIT, GULP, CROWS = "hits/hits/hit%02d.*", "drink/*/swallow-%02d.flac", "crows/Crows.ogg"
CAW, BIRDS, YARD = "caw/crow_caw.wav", "birds/*.ogg", "yard/*.wav"
BREATH, DRINK = "owlish/Human/breath-male.wav", "owlish/Human/drink-sip-and-swallow.wav"
# name: (file, from, seconds, pitch, loudest, seconds of fading in, and out). Pitch under 1 is deeper. The game varies it again.
CUTS = {
    # A blow. Tiers are pitched again: see StreetGoon.CHEST.
    "groan_hurt_1": (PAIN % 1, 0.05, 0.45, 0.95, 0.8), "groan_hurt_2": (PAIN % 3, 0.05, 0.62, 0.9, 0.8), "groan_hurt_3": (PAIN % 5, 0.0, 0.57, 0.95, 0.8),
    "groan_hurt_4": (STRAIN % 5, 0.05, 0.5, 0.72, 0.8), "groan_hurt_5": (STRAIN % 15, 0.08, 0.6, 0.66, 0.8), "groan_hurt_6": (PAIN % 4, 0.1, 0.53, 0.8, 0.8),
    "groan_hurt_7": (HURT, 31.52, 0.95, 0.9, 0.8), "groan_hurt_8": (HURT, 0.48, 0.85, 0.86, 0.8),
    # The wind going out of him: a boot, a fist or a brick in the coat.
    "groan_winded_1": (STRAIN % 14, 0.1, 0.45, 0.76, 0.75), "groan_winded_2": (STRAIN % 6, 0.05, 0.4, 0.8, 0.75), "groan_winded_3": (HURT, 6.93, 0.42, 0.74, 0.75), "groan_winded_4": (HURT, 38.8, 0.55, 0.95, 0.7),
    # The last one.
    "groan_down_1": (HURT, 14.42, 1.6, 0.9, 0.8), "groan_down_2": (HURT, 35.93, 1.25, 0.84, 0.8), "groan_down_3": (HURT, 3.94, 2.1, 0.8, 0.8),
    # And what's left in him, on the way to the floor.
    "groan_out_1": (HURT, 23.85, 1.8, 0.88, 0.5, 0.03, 0.5), "groan_out_2": (HURT, 47.36, 1.4, 0.86, 0.5, 0.03, 0.45),
    "groan_sigh_1": (HURT, 10.28, 1.65, 0.85, 0.5), "groan_sigh_2": (HURT, 27.56, 0.9, 0.84, 0.5), "groan_sigh_3": (HURT, 33.65, 1.05, 0.82, 0.5),
    # Leather, and what's under it. From just before it lands, so there's no wind-up.
    "punch_1": (HIT % 20, 0.225, 0.36, 0.84, 0.9, 0.004, 0.12), "punch_2": (HIT % 26, 0.16, 0.36, 0.86, 0.9, 0.004, 0.12), "punch_3": (HIT % 8, 0.25, 0.4, 0.88, 0.9, 0.004, 0.14),
    "punch_4": (HIT % 7, 0.21, 0.36, 0.9, 0.9, 0.004, 0.12), "punch_5": (HIT % 32, 0.219, 0.3, 0.82, 0.9, 0.004, 0.1),
    # Something hard, on a coat with somebody in it.
    "thunk_1": (HIT % 28, 0.143, 0.34, 0.8, 0.9, 0.004, 0.12), "thunk_2": (HIT % 28, 0.153, 0.36, 0.7, 0.9, 0.004, 0.12),
    # Crows, a little slower. Never under 0.88, counting what the game takes off: past that a crow is somebody screaming, and nobody screams in this town.
    "raven_1": (CAW, 0.0, 0.55, 0.92, 0.7, 0.01, 0.06), "raven_2": (CROWS, 5.53, 1.12, 0.9, 0.7, 0.03, 0.12), "raven_3": (CROWS, 6.79, 1.0, 0.92, 0.7, 0.03, 0.12), "raven_4": (CROWS, 8.18, 1.1, 0.94, 0.7, 0.03, 0.12),
    # Somebody's back yard, in the morning.
    "songbird_1": (BIRDS, 1.42, 3.35, 1.0, 0.6, 0.08, 0.25), "songbird_2": (BIRDS, 5.74, 1.8, 1.0, 0.6, 0.08, 0.25), "songbird_3": (BIRDS, 11.42, 2.5, 1.0, 0.6, 0.08, 0.25),
    "songbird_4": (BIRDS, 14.88, 2.36, 1.0, 0.6, 0.08, 0.25), "songbird_5": (BIRDS, 19.05, 1.2, 1.0, 0.6, 0.08, 0.2), "songbird_6": (YARD, 1.5, 1.1, 1.0, 0.6, 0.08, 0.25),
    # Supper.
    "bite_1": ("cucumber/crunch_1_0.ogg", 0.0, 0.85, 0.92, 0.6), "bite_2": ("cucumber/crunch_6_0.ogg", 0.0, 0.9, 0.9, 0.6), "bite_3": ("tito/crunch.6.ogg", 0.1, 0.65, 0.92, 0.6),
    "chew_1": ("cucumber/crunch_3_0.ogg", 0.0, 0.93, 0.8, 0.5), "chew_2": ("cucumber/crunch_5_0.ogg", 0.0, 0.62, 0.78, 0.5), "chew_3": ("cucumber/crunch_4_0.ogg", 0.0, 0.7, 0.78, 0.5),
    # Gus. Small teeth.
    "nibble_1": ("cucumber/crunch_5_0.ogg", 0.13, 0.2, 1.35, 0.5), "nibble_2": ("cucumber/crunch_5_0.ogg", 0.26, 0.2, 1.35, 0.5), "nibble_3": ("cucumber/crunch_1_0.ogg", 0.05, 0.2, 1.4, 0.5), "nibble_4": ("cucumber/crunch_1_0.ogg", 0.4, 0.2, 1.4, 0.5),
    "sip_1": (GULP % 5, 0.1, 0.8, 0.95, 0.45), "sip_2": (GULP % 1, 0.0, 0.33, 1.15, 0.45), "sip_3": (GULP % 3, 0.0, 0.45, 1.0, 0.45),
    "cutlery_1": ("cutlery/fork_on_dish_01.ogg", 0.0, 0.25, 1.0, 0.5), "cutlery_2": ("cutlery/fork_on_dish_03.ogg", 0.0, 0.37, 1.0, 0.5), "cutlery_3": ("cutlery/pick_cutlery_01.ogg", 0.0, 1.3, 1.0, 0.45),
    # Howard's own breath. The first few are what's left after a run, and the rest are the same man getting it back.
    "pant_1": (BREATH, 0.17, 0.6, 0.95, 0.6, 0.02, 0.12), "pant_2": (BREATH, 0.88, 0.6, 0.95, 0.6, 0.02, 0.12), "pant_3": (BREATH, 3.46, 0.55, 0.95, 0.6, 0.02, 0.12),
    "breath_1": (BREATH, 6.0, 0.42, 0.95, 0.5, 0.03, 0.12), "breath_2": (BREATH, 6.88, 0.6, 0.95, 0.5, 0.03, 0.15), "breath_3": (BREATH, 7.85, 0.65, 0.95, 0.5, 0.03, 0.15), "breath_4": (BREATH, 19.0, 0.8, 0.95, 0.5, 0.03, 0.2),
    "gasp_1": (BREATH, 1.95, 0.72, 1.02, 0.8, 0.008, 0.18),
    # Black, and too hot. And then the noise a person makes.
    "slurp_1": (DRINK, 0.0, 0.62, 0.95, 0.5, 0.01, 0.08), "warm_sigh_1": (DRINK, 1.5, 1.0, 0.95, 0.5, 0.03, 0.25),
    "cup_down_1": ("cutlery/cup_on_table_01.ogg", 0.0, 0.37, 1.0, 0.5),
}


def cut(packs, where, start, long, pitch, loudest, fade_in=0.01, fade_out=0.05):
    found = sorted(glob.glob(os.path.join(packs, where)))
    if len(found) != 1:
        sys.exit("%s: wanted one file and found %d" % (where, len(found)))
    sound, rate = soundfile.read(found[0])
    sound = sound.mean(axis=1) if sound.ndim > 1 else sound
    sound = sound[int(start * rate): int((start + long) * rate)]
    # To the game's rate and the pitch in one go, with whatever is too high for it taken off first.
    step = rate / RATE * pitch
    width = max(1, int(round(step)))
    sound = np.convolve(sound, np.ones(width) / width, "same")
    sound = np.interp(np.arange(0, len(sound) - 1, step), np.arange(len(sound)), sound)
    sound = sound - sound.mean()
    sound = sound / np.abs(sound).max() * loudest
    first, last = max(1, int(fade_in * RATE)), max(1, int(fade_out * RATE))
    sound[:first] *= np.linspace(0, 1, first)
    sound[-last:] *= np.linspace(1, 0, last)
    return sound.astype(np.float32)


def main():
    packs, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    total = 0
    for name, how in CUTS.items():
        path = os.path.join(out, name + ".ogg")
        sound = cut(packs, *how)
        soundfile.write(path, sound, RATE, format="OGG", subtype="VORBIS", compression_level=0.5)
        total += os.path.getsize(path)
    print("%d sounds, %d KB" % (len(CUTS), total // 1024))


if __name__ == "__main__":
    main()
