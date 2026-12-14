#!/usr/bin/env python3
"""生成游戏音效：
1. 原创界面提示音（加法合成的钟琴 / 卡林巴音色，项目原创，随项目授权）；
2. 处理第三方公有领域素材（PDsounds.org，经 Wikimedia Commons）：裁剪、淡入淡出、环境音无缝循环。

第三方原始文件不随仓库提供，需先按 CREDITS.md 中的地址下载到 <src_dir>（文件名保持 Commons 原名）。
解码依赖 macOS 自带的 afconvert。

用法：python3 tools/audio_build_sfx.py <src_dir>
输出：assets/audio/thirdparty/sfx/*.wav（处理后的 PD 素材）与 assets/audio/sfx_original/*.wav（原创）
"""
import math, os, subprocess, sys, tempfile, wave
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_PD = os.path.join(ROOT, "assets", "audio", "thirdparty", "sfx")
OUT_ORIG = os.path.join(ROOT, "assets", "audio", "sfx_original")
SR = 44100


def write_wav(path, x, sr=SR):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    x = np.clip(x, -1, 1)
    pcm = (x * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(pcm.tobytes())


def read_any(path, sr=SR):
    tmp = tempfile.mktemp(suffix=".wav")
    subprocess.run(["afconvert", "-f", "WAVE", "-d", f"LEI16@{sr}", "-c", "1", path, tmp], check=True, capture_output=True)
    with wave.open(tmp) as w:
        x = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(np.float32) / 32768
    os.remove(tmp)
    return x


def fade(x, fin=0.01, fout=0.05, sr=SR):
    x = x.copy()
    a, b = min(len(x) // 2, int(fin * sr)), min(len(x) // 2, int(fout * sr))
    if a:
        x[:a] *= np.linspace(0, 1, a)
    if b:
        x[-b:] *= np.linspace(1, 0, b) ** 1.5
    return x


def normalize_peak(x, peak_db=-3.0):
    p = np.max(np.abs(x)) + 1e-9
    return x * (10 ** (peak_db / 20) / p)


def env_rms(x, win=0.05, sr=SR):
    n = int(win * sr)
    m = len(x) // n
    return np.sqrt((x[: m * n].reshape(m, n) ** 2).mean(axis=1) + 1e-12)


def active_span(x, thresh_db=-40, pad=0.05, sr=SR):
    """有声部分的起止（相对峰值 thresh_db）。"""
    e = env_rms(x, 0.01, sr)
    th = e.max() * 10 ** (thresh_db / 20)
    idx = np.nonzero(e > th)[0]
    s = max(0, int((idx[0] * 0.01 - pad) * sr))
    t = min(len(x), int((idx[-1] * 0.01 + 0.01 + pad) * sr))
    return x[s:t]


def steady_segment(x, dur, sr=SR):
    """挑一段响度最平稳的片段（环境音，避免突兀的人声或撞击）。"""
    e = 20 * np.log10(env_rms(x, 0.25, sr))
    w = int(dur / 0.25)
    best, best_s = 0, 1e9
    for i in range(0, max(1, len(e) - w), 2):
        seg = e[i:i + w]
        score = seg.std() + max(0, seg.max() - np.median(seg) - 8) * 2
        if score < best_s:
            best_s, best = score, i
    s = int(best * 0.25 * sr)
    return x[s:s + int(dur * sr)]


def seamless_loop(x, xfade=2.0, sr=SR):
    """尾部与开头交叉淡化，得到可无缝循环的片段（长度 = 原长 - xfade）。"""
    n = int(xfade * sr)
    head, body, tail = x[:n], x[n:-n] if len(x) > 2 * n else x[n:], x[-n:]
    t = np.linspace(0, 1, n)
    mix = tail * np.cos(t * math.pi / 2) + head * np.sin(t * math.pi / 2)
    return np.concatenate([body, mix]) if len(x) > 2 * n else x


# ---------------------------------------------------------------- 原创合成音色

def bell(freq, dur, sr=SR, partials=((1, 1.0, 1.0), (2.0, 0.35, 1.8), (3.01, 0.18, 2.6), (4.2, 0.08, 3.4)), decay=3.0):
    t = np.arange(int(dur * sr)) / sr
    y = np.zeros_like(t)
    for ratio, amp, dk in partials:
        y += amp * np.sin(2 * math.pi * freq * ratio * t) * np.exp(-t * decay * dk)
    attack = np.minimum(1, t / 0.004)
    return y * attack


def kalimba(freq, dur, sr=SR):
    return bell(freq, dur, sr, partials=((1, 1.0, 1.0), (5.4, 0.25, 4.0), (8.9, 0.08, 6.0)), decay=4.5)


def place(total, events, sr=SR):
    out = np.zeros(int(total * sr))
    for start, sig in events:
        s = int(start * sr)
        e = min(len(out), s + len(sig))
        out[s:e] += sig[: e - s]
    return out


def reverb(x, sr=SR, mix=0.18):
    """几条反馈延迟线组成的简易混响，让合成音不那么干。"""
    out = x.copy()
    for d, g in ((0.031, 0.5), (0.047, 0.42), (0.067, 0.35), (0.089, 0.3)):
        n = int(d * sr)
        y = np.zeros(len(x) + n * 8)
        y[: len(x)] = x
        for k in range(1, 8):
            y[n * k: n * k + len(x)] += x * (g ** k)
        out += mix * y[: len(x)]
    return out


def note(n):  # MIDI → Hz
    return 440.0 * 2 ** ((n - 69) / 12)


def build_original():
    s = {}
    # 点击：短促柔和的木质轻响
    t = np.arange(int(0.07 * SR)) / SR
    click = np.sin(2 * math.pi * 1500 * t) * np.exp(-t * 90) * 0.6 + np.random.default_rng(1).normal(0, 1, len(t)) * np.exp(-t * 300) * 0.08
    s["click"] = fade(click, 0.001, 0.02)
    # 菜单：上行两音的轻柔钟琴
    s["menu"] = place(0.6, [(0, bell(note(81), 0.5, decay=6) * 0.5), (0.07, bell(note(88), 0.5, decay=6) * 0.45)])
    # 通知：两音提示（下行四度，温和）
    s["notify"] = place(1.0, [(0, bell(note(88), 0.9, decay=3.5) * 0.5), (0.13, bell(note(83), 0.9, decay=3.5) * 0.5)])
    # 手机消息：卡林巴两音
    s["phone"] = place(1.0, [(0, kalimba(note(84), 0.9) * 0.6), (0.11, kalimba(note(91), 0.9) * 0.55)])
    # 好感度提升：上行琶音 + 高音闪光
    ev = [(i * 0.07, bell(note(n), 1.0, decay=3.2) * 0.42) for i, n in enumerate((84, 88, 91, 96))]
    ev.append((0.3, bell(note(103), 0.8, decay=5) * 0.15))
    s["rel_up"] = place(1.4, ev)
    # 剧情事件提示：柔和的钟琴和弦 + 高音余韵
    s["event"] = place(2.2, [(0, bell(note(79), 2.0, decay=1.6) * 0.35), (0.04, bell(note(83), 2.0, decay=1.6) * 0.3),
                             (0.08, bell(note(86), 2.0, decay=1.6) * 0.3), (0.12, bell(note(91), 1.6, decay=2.2) * 0.25)])
    # 脚步：轻软的鞋底落地声（低频闷响 + 少量摩擦噪声），六步
    rng = np.random.default_rng(7)
    steps = []
    for i in range(6):
        t = np.arange(int(0.18 * SR)) / SR
        f0 = 95 + rng.uniform(-10, 10)
        thump = np.sin(2 * math.pi * f0 * t) * np.exp(-t * 38)
        scuff = rng.normal(0, 1, len(t))
        scuff = np.convolve(scuff, np.ones(12) / 12, mode="same") * np.exp(-t * 70) * 0.5
        amp = 0.55 + 0.1 * (i % 2) + rng.uniform(-0.05, 0.05)
        steps.append((i * 0.46 + rng.uniform(-0.02, 0.02), (thump * 0.8 + scuff) * amp))
    s["footsteps"] = place(2.9, steps)
    # 好感度下降：下行小三度，低沉柔和
    s["rel_down"] = place(1.1, [(0, bell(note(76), 1.0, decay=3.0) * 0.5), (0.16, bell(note(72), 1.0, decay=3.0) * 0.5)])
    for k, v in s.items():
        write_wav(os.path.join(OUT_ORIG, k + ".wav"), normalize_peak(fade(reverb(v), 0.001, 0.15), -3))
    return list(s)


# ---------------------------------------------------------------- 公有领域素材处理

PD = {
    # 目标 id: (Commons 原文件名, 处理方式, 参数)
    "door_open": ("Door_handle_creaking.ogg", "trim", 2.2),
    "door_close": ("Closing_an_old_door.ogg", "peak", 1.6),
    "heartbeat": ("Heartbeat_mitral_valve_150_bpm.ogg", "segment", 3.2),
    "buy": ("Shaking_coins_in_palm.ogg", "peak", 1.4),
    "rain": ("Rain_against_the_window.ogg", "loop", 40.0),
    "amb_park": ("Gentle_breeze_and_birds_singing.ogg", "loop", 30.0),
    "amb_night": ("Suzumushi_06z3286.ogg", "loop", 14.0),
    "amb_cafe": ("Restaurant_ambience.ogg", "loop", 45.0),
    "amb_street": ("Sunday_in_the_city_street_noise2.ogg", "loop", 45.0),
}


def build_pd(src_dir):
    done = []
    for key, (fn, mode, dur) in PD.items():
        p = os.path.join(src_dir, fn)
        if not os.path.exists(p):
            print("缺少源文件，跳过：", fn)
            continue
        x = read_any(p)
        if mode == "trim":
            y = active_span(x)[: int(dur * SR)]
            y = normalize_peak(fade(y, 0.005, min(0.4, dur / 4)), -3)
        elif mode == "peak":
            # 以最响处为基准：前留 0.25 秒
            pk = int(np.argmax(np.abs(x)))
            st = max(0, pk - int(0.25 * SR))
            y = normalize_peak(fade(x[st:st + int(dur * SR)], 0.02, min(0.4, dur / 3)), -3)
        elif mode == "segment":
            y = steady_segment(x, dur)
            y = normalize_peak(fade(y, 0.05, 0.3), -3)
        else:
            seg = steady_segment(x, min(dur + 2.0, len(x) / SR - 0.5))
            y = normalize_peak(seamless_loop(seg, 2.0), -6)
        write_wav(os.path.join(OUT_PD, key + ".wav"), y)
        done.append(key)
        print(f"{key:<11} <- {fn}  {len(y) / SR:.1f}s")
    return done


if __name__ == "__main__":
    print("原创：", build_original())
    if len(sys.argv) > 1:
        build_pd(sys.argv[1])
