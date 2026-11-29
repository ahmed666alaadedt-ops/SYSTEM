#!/usr/bin/env python3
"""Generate an original, royalty-free synthetic orchestral-style SYSTEM intro score."""
import math
import os
import wave
import numpy as np

SR = 48000
DURATION = 74.0
N = int(SR * DURATION)
mix = np.zeros(N, dtype=np.float32)

def midi(n):
    return 440.0 * (2.0 ** ((n - 69) / 12.0))

def add_tone(start, length, frequency, amplitude, harmonics=5, attack=0.12, release=0.3, vibrato=0.0):
    first = int(start * SR)
    count = min(int(length * SR), N - first)
    if count <= 0:
        return
    local = np.arange(count, dtype=np.float32) / SR
    phase = 2.0 * np.pi * frequency * local
    if vibrato:
        phase += 0.018 * np.sin(2.0 * np.pi * 5.2 * local) * vibrato
    signal = np.zeros(count, dtype=np.float32)
    norm = 0.0
    for h in range(1, harmonics + 1):
        weight = 1.0 / (h ** 1.35)
        signal += np.sin(phase * h) * weight
        norm += weight
    signal /= max(1.0, norm)
    env = np.minimum(1.0, local / max(0.01, attack))
    env *= np.minimum(1.0, np.maximum(0.0, (length - local) / max(0.01, release)))
    mix[first:first + count] += signal * env * amplitude

# Original four-chord progression: Em, C, G, D.
chords = [[40, 47, 52, 55], [36, 43, 48, 52], [43, 50, 55, 59], [38, 45, 50, 54]]
for bar in range(37):
    start = bar * 2.0
    for index, note in enumerate(chords[bar % len(chords)]):
        add_tone(start, 2.05, midi(note), 0.10 if index else 0.18, 7, 0.22, 0.45, 0.4)
        add_tone(start, 2.05, midi(note + 12), 0.045, 4, 0.28, 0.45, 0.3)

# Driving percussion.
for beat in range(148):
    start = beat * 0.5
    if start >= DURATION:
        break
    if beat % 2 == 0:
        first = int(start * SR)
        count = min(int(0.34 * SR), N - first)
        local = np.arange(count, dtype=np.float32) / SR
        freq = 92.0 - 54.0 * (local / 0.34)
        phase = 2.0 * np.pi * np.cumsum(freq) / SR
        mix[first:first + count] += np.sin(phase) * np.exp(-local * 13.0) * 0.42
        add_tone(start, 0.42, midi(28), 0.12, 3, 0.01, 0.3)
    if beat % 4 in (1, 3):
        first = int(start * SR)
        count = min(int(0.22 * SR), N - first)
        local = np.arange(count, dtype=np.float32) / SR
        noise = np.random.default_rng(beat + 91).standard_normal(count).astype(np.float32)
        mix[first:first + count] += (noise * 0.16 + np.sin(2.0 * np.pi * 185.0 * local) * 0.13) * np.exp(-local * 17.0)

# Heroic rising melody across the four world reveals.
melody = [76, 79, 83, 88, 86, 83, 79, 81, 84, 88, 91, 88, 86, 83, 79, 76]
for index, note in enumerate(melody * 3):
    start = 4.0 + index * 0.82
    if start >= 69.0:
        break
    add_tone(start, 0.72, midi(note), 0.13, 6, 0.035, 0.18, 0.6)
    add_tone(start, 0.72, midi(note - 12), 0.045, 4, 0.04, 0.2, 0.4)

# Transition brass stabs and the closing XSX impact.
for start, note in [(4, 64), (14, 67), (24, 69), (34, 71), (44, 74), (51, 76), (53, 79), (58, 81), (68, 83), (70, 88)]:
    add_tone(float(start), 1.35, midi(note), 0.22, 9, 0.015, 0.65, 0.2)
    add_tone(float(start), 1.35, midi(note - 12), 0.14, 7, 0.02, 0.65, 0.1)

# Cinematic cymbal swells.
for start in [3.2, 13.2, 23.2, 33.2, 43.2, 50.2, 57.2, 67.2, 69.2]:
    first = int(start * SR)
    count = min(int(1.8 * SR), N - first)
    local = np.arange(count, dtype=np.float32) / SR
    noise = np.random.default_rng(int(start * 100)).standard_normal(count).astype(np.float32)
    swell = np.clip(local / 1.6, 0.0, 1.0) ** 1.8
    mix[first:first + count] += noise * swell * np.exp(-local * 0.25) * 0.055

first = int(70.0 * SR)
count = min(int(2.8 * SR), N - first)
local = np.arange(count, dtype=np.float32) / SR
mix[first:first + count] += np.sin(2.0 * np.pi * (48.0 - 18.0 * local) * local) * np.exp(-local * 2.4) * 0.46
fade = np.ones(N, dtype=np.float32)
fade[-int(1.6 * SR):] = np.linspace(1.0, 0.0, int(1.6 * SR), dtype=np.float32)
mix *= fade
peak = float(np.max(np.abs(mix)))
if peak > 0:
    mix *= 0.88 / peak

right = np.roll(mix, int(0.008 * SR)) * 0.96
stereo = np.stack([mix, right], axis=1)
pcm = np.clip(stereo * 32767.0, -32768, 32767).astype("<i2")
out = os.environ.get("SYSTEM_CINEMATIC_AUDIO", "/tmp/system-cinematic-render/music.wav")
os.makedirs(os.path.dirname(out), exist_ok=True)
with wave.open(out, "wb") as stream:
    stream.setnchannels(2)
    stream.setsampwidth(2)
    stream.setframerate(SR)
    stream.writeframes(pcm.tobytes())
print(f"Generated original SYSTEM cinematic score: {out} ({DURATION:.1f}s, {SR}Hz stereo)")
