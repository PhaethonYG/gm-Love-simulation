#!/usr/bin/env python3
"""统一音频响度：测量 data/assets/audio_manifest.json 中每个文件的 RMS 响度，写回 gain_db。

不修改音频文件本身（部分授权不允许改动或再分发），只在游戏里用 gain_db 补偿播放音量。
解码使用 macOS 自带的 afconvert；其他系统可改用 ffmpeg（见 decode()）。

用法：python3 tools/audio_loudness.py
"""
import json, math, os, shutil, subprocess, sys, tempfile, wave, array

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MANIFEST = os.path.join(ROOT, "data", "assets", "audio_manifest.json")
# 目标 RMS（dBFS）：BGM 与环境音放低一些，给台词与音效留空间
TARGET = {"bgm": -21.0, "ambience": -27.0, "sfx": -18.0}
GAIN_RANGE = (-15.0, 6.0)


def decode(src, dst):
    if shutil.which("afconvert"):
        subprocess.run(["afconvert", "-f", "WAVE", "-d", "LEI16@44100", "-c", "1", src, dst],
                       check=True, capture_output=True)
    elif shutil.which("ffmpeg"):
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-ac", "1", "-ar", "44100",
                        "-sample_fmt", "s16", dst], check=True)
    else:
        raise RuntimeError("需要 afconvert（macOS）或 ffmpeg")


def rms_db(path):
    """整体 RMS；对 BGM 只统计非静音段（避免开头结尾的静音拉低结果）。"""
    with wave.open(path) as w:
        data = array.array("h", w.readframes(w.getnframes()))
    if not data:
        return None, None
    block = 4410
    blocks = []
    peak = 0
    for i in range(0, len(data), block):
        seg = data[i:i + block]
        s = sum(x * x for x in seg) / len(seg)
        blocks.append(s)
        peak = max(peak, max(abs(x) for x in seg))
    loud = [b for b in blocks if b > (32768 * 10 ** (-50 / 20)) ** 2] or blocks
    mean = sum(loud) / len(loud)
    return 20 * math.log10(math.sqrt(mean) / 32768 + 1e-12), 20 * math.log10(peak / 32768 + 1e-12)


def main():
    man = json.load(open(MANIFEST, encoding="utf-8"))
    tmp = tempfile.mkdtemp()
    for e in man.get("tracks", []):
        rel = e["file"].replace("res://", "")
        src = os.path.join(ROOT, rel)
        if not os.path.exists(src):
            print("缺少文件（跳过）：", rel)
            continue
        dst = os.path.join(tmp, "x.wav")
        decode(src, dst)
        r, pk = rms_db(dst)
        group = "bgm" if e["kind"] == "bgm" else ("ambience" if e.get("loop") else "sfx")
        gain = TARGET[group] - r
        gain = max(GAIN_RANGE[0], min(GAIN_RANGE[1], gain))
        # 不让补偿后的峰值超过 -1 dBFS
        gain = min(gain, -1.0 - pk)
        e["gain_db"] = round(gain, 1)
        e["measured_rms_db"] = round(r, 1)
        print(f"{e['kind']}/{e['id']:<20} rms {r:6.1f}  peak {pk:6.1f}  gain {e['gain_db']:+.1f}")
    shutil.rmtree(tmp)
    json.dump(man, open(MANIFEST, "w", encoding="utf-8"), ensure_ascii=False, indent="\t")
    open(MANIFEST, "a").write("\n")


if __name__ == "__main__":
    sys.exit(main())
