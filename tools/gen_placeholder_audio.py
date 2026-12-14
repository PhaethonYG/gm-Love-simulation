#!/usr/bin/env python3
"""生成占位音效与 BGM（纯程序合成，无版权问题）。

用法：python3 tools/gen_placeholder_audio.py
输出到 assets/audio/sfx 与 assets/audio/bgm。替换为正式素材时直接覆盖同名文件即可
（支持 .ogg / .wav / .mp3，同名不同扩展名时优先 .ogg）。
"""
import math
import os
import random
import struct
import wave

SR = 22050
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")


def write_wav(path, samples):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = bytearray()
        for s in samples:
            v = max(-1.0, min(1.0, s))
            frames += struct.pack("<h", int(v * 32000))
        w.writeframes(bytes(frames))


def note_freq(n):
    """MIDI 音高 -> 频率"""
    return 440.0 * 2 ** ((n - 69) / 12.0)


def tone(freq, dur, vol=0.5, attack=0.01, release=0.1, kind="sine"):
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        if kind == "sine":
            v = math.sin(2 * math.pi * freq * t)
        elif kind == "tri":
            p = (freq * t) % 1.0
            v = 4 * abs(p - 0.5) - 1
        else:
            v = math.sin(2 * math.pi * freq * t) + 0.3 * math.sin(4 * math.pi * freq * t)
        env = 1.0
        if t < attack:
            env = t / attack
        elif t > dur - release:
            env = max(0.0, (dur - t) / release)
        out.append(v * vol * env)
    return out


def mix(dst, src, offset):
    for i, s in enumerate(src):
        j = offset + i
        if j < len(dst):
            dst[j] += s


def make_sfx():
    write_wav(os.path.join(ROOT, "sfx", "click.wav"), tone(1200, 0.05, 0.25, 0.002, 0.04))
    n = [0.0] * int(SR * 0.5)
    mix(n, tone(note_freq(84), 0.18, 0.3, 0.005, 0.15), 0)
    mix(n, tone(note_freq(91), 0.3, 0.3, 0.005, 0.25), int(SR * 0.12))
    write_wav(os.path.join(ROOT, "sfx", "notify.wav"), n)
    p = [0.0] * int(SR * 0.35)
    mix(p, tone(note_freq(79), 0.12, 0.25, 0.005, 0.1), 0)
    mix(p, tone(note_freq(86), 0.2, 0.25, 0.005, 0.15), int(SR * 0.1))
    write_wav(os.path.join(ROOT, "sfx", "phone.wav"), p)
    b = [0.0] * int(SR * 0.45)
    for k, m in enumerate([76, 81, 88]):
        mix(b, tone(note_freq(m), 0.2, 0.22, 0.004, 0.15, "bell"), int(SR * 0.08 * k))
    write_wav(os.path.join(ROOT, "sfx", "buy.wav"), b)


def make_bgm(name, chords, bpm, melody_seed, vol=0.16, arp=True, bars_per_chord=1):
    beat = 60.0 / bpm
    bar = beat * 4
    total = bar * len(chords) * bars_per_chord
    buf = [0.0] * int(SR * total)
    rnd = random.Random(melody_seed)
    t = 0.0
    for chord in chords:
        for _ in range(bars_per_chord):
            start = int(t * SR)
            for m in chord:
                mix(buf, tone(note_freq(m), bar, vol * 0.5, 0.3, 0.6, "tri"), start)
            mix(buf, tone(note_freq(chord[0] - 12), bar, vol * 0.7, 0.05, 0.5), start)
            if arp:
                for k in range(8):
                    m = chord[k % len(chord)] + 12
                    if rnd.random() < 0.25:
                        m += rnd.choice([2, -1, 12])
                    mix(buf, tone(note_freq(m), beat * 0.5, vol * 0.35, 0.005, 0.2, "bell"), start + int(k * beat * 0.5 * SR))
            t += bar
    fade = int(SR * 0.05)
    for i in range(fade):
        buf[i] *= i / fade
        buf[-1 - i] *= i / fade
    peak = max(abs(x) for x in buf) or 1.0
    buf = [x / peak * 0.6 for x in buf]
    write_wav(os.path.join(ROOT, "bgm", name + ".wav"), buf)


def main():
    make_sfx()
    # C 大调 I-vi-IV-V 变体
    make_bgm("daily", [[60, 64, 67], [57, 60, 64], [53, 57, 60], [55, 59, 62]] * 2, 92, 1)
    make_bgm("title", [[53, 57, 60, 64], [55, 59, 62], [52, 55, 59], [57, 60, 64]] * 2, 72, 2, bars_per_chord=1)
    make_bgm("cafe", [[62, 65, 69, 72], [55, 59, 62, 65], [60, 64, 67, 71], [57, 60, 64, 67]] * 2, 80, 3)
    make_bgm("romance", [[53, 57, 60], [55, 59, 62], [52, 55, 59], [57, 60, 64], [50, 53, 57], [55, 59, 62]], 66, 4, arp=True, bars_per_chord=1)
    print("占位音频已生成到", os.path.abspath(ROOT))


if __name__ == "__main__":
    main()
