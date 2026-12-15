"""効果音 19 を合成して assets/sfx/<名前>.wav に書く。標準ライブラリだけ・乱数は種を固定(何度回しても同じバイト列)。
16bit PCM・モノラル・44100 Hz。Phase 5 で events のうち音の無かった物(盾・崩し・見切り・跳ぶ・数え・切れた・フィーバー・ボスの型・面の終わり)を足した。
Phase 5 の残りで、前からの 8 音(殴り 3 つ・強い殴り・避ける・敵の殴り・被弾・倒れた)を同じ作り方(打音・胴・部分音・ノイズ・響きの重ね)に作り直した。
写し元: knock-chain の tools/gen_sfx.py(コミット acc40f8。その元は parry-duel の df8197f)。合成の部品を写し、音はこのゲームの物にした。
    python tools/gen_sfx.py
"""

import math
import random
import struct
import wave
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "assets" / "sfx"
RATE = 44100
TAU = 2 * math.pi
RELEASE = int(0.003 * RATE)
HEAD_FADE = int(0.0005 * RATE)
TAIL_FADE = int(0.006 * RATE)


def silence(dur):
    return [0.0] * int(dur * RATE)


def tone(buf, at, dur, f0, f1=None, gain=1.0, decay=0.0, attack=0.0, bend=1.0):
    """正弦波 1 本を buf に足す。f0→f1 へ指数で滑り、exp(-decay*t) で消える。"""
    f1 = f1 or f0
    start = int(at * RATE)
    n = min(int(dur * RATE), len(buf) - start)
    phase = 0.0
    for i in range(n):
        t = i / RATE
        e = gain * math.exp(-decay * t) * min(1.0, (n - i) / RELEASE)
        if t < attack:
            e *= t / attack
        buf[start + i] += e * math.sin(phase)
        phase += TAU * f0 * (f1 / f0) ** ((i / n) ** bend) / RATE


def hiss(rng, buf, at, dur, f0, f1, q, gain=1.0, decay=0.0, mode=1):
    """帯域を f0→f1 へ動かしたノイズを buf に足す(状態変数フィルター)。mode: 0 低域・1 帯域・2 高域。"""
    start = int(at * RATE)
    n = min(int(dur * RATE), len(buf) - start)
    low = band = 0.0
    for i in range(n):
        x = i / n
        t = i / RATE
        f = 2 * math.sin(math.pi * min(f0 * (f1 / f0) ** x, 7000.0) / RATE)
        damp = min(1.0 / q, 2.0 / f - 0.5 * f - 0.05)
        high = rng.random() * 2 - 1 - low - damp * band
        band += f * high
        low += f * band
        e = math.exp(-decay * t) * min(1.0, (n - i) / RELEASE)
        buf[start + i] += gain * e * (low, band, high)[mode]


def norm(buf):
    peak = max(abs(s) for s in buf) or 1.0
    for i in range(len(buf)):
        buf[i] /= peak
    return buf


def drive(buf, amount):
    for i in range(len(buf)):
        buf[i] = math.tanh(buf[i] * amount)
    return buf


def mix(dst, src, at=0.0, gain=1.0):
    start = int(at * RATE)
    for i in range(min(len(src), len(dst) - start)):
        dst[start + i] += src[i] * gain


def burst(seed, dur, f0, f1, q, decay, mode=1):
    buf = silence(dur)
    hiss(random.Random(seed), buf, 0, dur, f0, f1, q, decay=decay, mode=mode)
    return norm(buf)


def lowpass(buf, fc, passes=2):
    a = 1 - math.exp(-TAU * fc / RATE)
    for _ in range(passes):
        y = 0.0
        for i in range(len(buf)):
            y += a * (buf[i] - y)
            buf[i] = y
    return buf


def reverb(buf, tail, size=0.7, damp=0.4, wet=0.2):
    """小さな部屋の響き(櫛形 4 本 + 全域通過 2 本)。尻に tail 秒を足し、そこで静かに消す。"""
    n = len(buf) + int(tail * RATE)
    dry = buf + [0.0] * (n - len(buf))
    out = [0.0] * n
    for d in (1116, 1188, 1277, 1356):
        line = [0.0] * d
        idx = 0
        store = 0.0
        for i in range(n):
            y = line[idx]
            store = y * (1 - damp) + store * damp
            line[idx] = dry[i] + store * size
            idx = (idx + 1) % d
            out[i] += y
    for d in (556, 441):
        line = [0.0] * d
        idx = 0
        for i in range(n):
            b = line[idx]
            x = out[i]
            line[idx] = x + b * 0.5
            out[i] = b - x
            idx = (idx + 1) % d
    k = wet * max(abs(s) for s in dry) / max(abs(s) for s in out)
    m = len(buf)
    for i in range(n):
        fade = 1.0 if i < m else 0.5 + 0.5 * math.cos(math.pi * (i - m) / (n - m))
        out[i] = (dry[i] + out[i] * k) * fade
    return out


def thump(dur, f0, f1, decay, amount=2.2):
    """低い胴(f0→f1 へ落ちる正弦 + 2 倍音)をつぶして倍音を足す。"""
    body = silence(dur)
    tone(body, 0, dur, f0, f1, decay=decay, bend=0.45)
    tone(body, 0, dur * 0.6, f0 * 2, f1 * 2, gain=0.5, decay=decay * 1.5, bend=0.45)
    return drive(norm(body), amount)


def click(seed, gain=1.0):
    """打つ瞬間の「チッ」(2 ms の高いノイズ)。音の頭を立てる(拍に合わせて鳴らす音が遅れて聞こえない)。"""
    return [s * gain for s in burst(seed, 0.002, 6000, 4000, 0.8, 900, mode=2)]


# ---------- 前からの 8 音(Phase 5 の残りで、後から足した 11 音と同じ作り方 = 打音・胴・部分音・ノイズ・響きの重ねに作り直した) ----------

def hit_good():
    # 拍に乗った弱い殴りの「パシッ」: 頭のチッ + 皮を打つ割れ + 軽い胴 + 短い中域の鳴り + 小さな響き
    out = silence(0.16)
    mix(out, click(101), gain=0.6)
    mix(out, burst(11, 0.022, 2800, 1500, 1.0, 190), gain=0.75)
    mix(out, thump(0.11, 250, 140, 30, 1.9), gain=0.7)
    tone(out, 0, 0.06, 820, 660, gain=0.18, decay=70)
    lowpass(out, 6500)
    return reverb(out, 0.05, size=0.5, damp=0.5, wet=0.08)


def hit_perfect():
    # ぴったりの「バシーン」: 良より太い胴 + 割れ + 上のきらめき(3 つの部分音が少しずつ遅れて重なる)+ 高いシャン + 響き
    out = silence(0.26)
    mix(out, click(103), gain=0.7)
    mix(out, burst(13, 0.026, 3300, 1800, 1.0, 170), gain=0.8)
    mix(out, thump(0.2, 230, 100, 18, 2.4), gain=0.9)
    for at, f, g in ((0.0, 1760, 0.22), (0.012, 2637, 0.15), (0.024, 3520, 0.09)):
        tone(out, at, 0.18, f, f * 0.99, gain=g, decay=22)
    mix(out, burst(113, 0.2, 6000, 9000, 1.3, 22, mode=2), at=0.01, gain=0.12)
    lowpass(out, 8000)
    return reverb(out, 0.14, size=0.62, damp=0.45, wet=0.15)


def hit_miss():
    # 拍を外した殴りの「ペフ」: こもった小さな割れ + 弱い胴(D-3: 外れは弱く、気持ちよくしない)
    out = silence(0.09)
    mix(out, click(105), gain=0.3)
    mix(out, burst(17, 0.016, 1500, 900, 0.9, 260), gain=0.6)
    mix(out, thump(0.07, 300, 210, 46, 1.2), gain=0.45)
    return lowpass(out, 2800)


def heavy():
    # 強い殴りが当たる「ドゴォッ」: 頭のチッ + 低い胴を長めに + 中域の割れ + 砕けるざらつき(遅れて散る)+ 低いうなり + 響き
    out = silence(0.36)
    mix(out, click(107), gain=0.7)
    mix(out, thump(0.32, 120, 42, 11, 2.7), gain=0.95)
    mix(out, burst(21, 0.05, 1900, 650, 0.9, 80), gain=0.8)
    mix(out, burst(117, 0.16, 3500, 1200, 1.1, 26), at=0.02, gain=0.22)
    tone(out, 0, 0.3, 62, 48, gain=0.35, decay=9)
    lowpass(out, 6500)
    return reverb(out, 0.2, size=0.68, damp=0.45, wet=0.18)


def dodge():
    # 避けるの「シュバッ」: 上から下へ動く高い風 + 少し遅れて低い風(2 層で体が抜ける感じ)+ 尻の小さな擦れ
    out = silence(0.2)
    mix(out, burst(31, 0.15, 5600, 1500, 1.5, 15), gain=0.75)
    mix(out, burst(131, 0.14, 1900, 650, 1.3, 16), at=0.025, gain=0.45)
    mix(out, burst(133, 0.04, 3000, 2400, 1.0, 70, mode=2), at=0.12, gain=0.12)
    return lowpass(out, 7500)


def swing():
    # 敵が殴る「ブォン」: 拍の頭に低い打ち出し + 上がって下がる風切り(2 本の掃き)+ 低い胴
    out = silence(0.2)
    mix(out, click(141), gain=0.35)
    tone(out, 0, 0.13, 150, 85, gain=0.45, decay=18)
    mix(out, burst(41, 0.08, 800, 2300, 1.6, 6), gain=0.6)
    mix(out, burst(143, 0.12, 2300, 900, 1.6, 18), at=0.06, gain=0.5)
    return lowpass(out, 4500)


def hurt():
    # 当たった「ゴスッ」: 鈍い胴 + 短いざらつき + 下がる 2 本の音(少し揺れる、うめき)
    out = silence(0.3)
    mix(out, click(151), gain=0.4)
    mix(out, thump(0.17, 170, 62, 17, 2.1), gain=0.8)
    mix(out, burst(153, 0.03, 1400, 700, 0.9, 110), gain=0.45)
    tone(out, 0.02, 0.25, 430, 205, gain=0.36, decay=10, bend=0.6)
    tone(out, 0.025, 0.22, 645, 300, gain=0.14, decay=13, bend=0.6)
    return lowpass(out, 4800)


def down():
    # 倒れた「ドサッ・ポワン」: 床に落ちる低い胴とざらつき + 上がって下がる 2 本の音 + 小さな響き
    out = silence(0.36)
    mix(out, thump(0.16, 120, 50, 20, 1.8), gain=0.7)
    mix(out, burst(161, 0.09, 900, 300, 1.0, 34, mode=0), gain=0.4)
    tone(out, 0.02, 0.3, 540, 250, gain=0.6, decay=9, bend=0.7)
    tone(out, 0.02, 0.3, 1080, 500, gain=0.18, decay=12, bend=0.7)
    lowpass(out, 5000)
    return reverb(out, 0.12, size=0.55, damp=0.5, wet=0.12)


# ---------- Phase 5 で足した音(events のうち音の無かった物) ----------

def block():
    # 盾に止められた「カン」: 短い金属(高い部分音を 3 つ、すぐ消える)+ 軽いノイズ
    out = silence(0.16)
    for f, g, dk in ((1320, 0.6, 26), (2140, 0.4, 34), (3390, 0.25, 44)):
        tone(out, 0, 0.16, f, f * 0.99, gain=g, decay=dk)
    mix(out, burst(51, 0.01, 4200, 3000, 1.0, 400), gain=0.5)
    return lowpass(out, 8000)


def clang():
    # 構えを崩した・ボスの殴りを消した「ガキン」: 低い胴 + 長めの金属 + 響き
    out = silence(0.4)
    mix(out, thump(0.2, 180, 80, 16, 2.4), gain=0.8)
    for f, g, dk in ((620, 0.5, 9), (1012, 0.4, 11), (1574, 0.3, 14), (2470, 0.18, 18)):
        tone(out, 0, 0.4, f, f * 0.985, gain=g, decay=dk)
    mix(out, burst(53, 0.03, 3000, 1500, 0.9, 120), gain=0.6)
    lowpass(out, 7000)
    return reverb(out, 0.2, size=0.62, damp=0.4, wet=0.16)


def counter():
    # 見切り避けの「キラン」: 上がる 2 音の鈴
    out = silence(0.36)
    for at, f in ((0.0, 1568), (0.07, 2349)):
        tone(out, at, 0.28, f, f, gain=0.6, decay=12)
        tone(out, at, 0.2, f * 2.01, f * 2.01, gain=0.2, decay=18)
    return reverb(out, 0.15, size=0.55, damp=0.5, wet=0.15)


def jump():
    # 跳ぶ「ヒュッ」: 下から上へ動くノイズと、上がる短い音
    out = silence(0.14)
    mix(out, burst(61, 0.14, 900, 3200, 1.6, 16), gain=0.6)
    tone(out, 0, 0.1, 300, 520, gain=0.35, decay=18, bend=0.6)
    return lowpass(out, 6000)


def count():
    # 敵の数え 3・2・1 の「コッ」: 小さな木の音(高さは画面が数えごとに変える)
    out = silence(0.07)
    tone(out, 0, 0.07, 1050, 1000, gain=0.8, decay=60)
    tone(out, 0, 0.05, 1580, 1560, gain=0.35, decay=80)
    return lowpass(out, 6000)


def streak_break():
    # 乗り続けた数が切れた「ボフ」: こもった低い音(外れを知らせるが邪魔しない)
    out = silence(0.16)
    mix(out, thump(0.14, 140, 90, 22, 1.4), gain=0.7)
    mix(out, burst(71, 0.08, 500, 300, 1.2, 40, mode=0), gain=0.5)
    return lowpass(out, 1500)


def fever_start():
    # フィーバーが始まる「キュイーン」: 上がる分散和音(主音・3 度・5 度・オクターブ)ときらめき
    out = silence(0.6)
    for k, f in enumerate((523, 659, 784, 1047, 1319)):
        tone(out, k * 0.06, 0.4, f, f, gain=0.5, decay=7)
        tone(out, k * 0.06, 0.3, f * 2, f * 2, gain=0.15, decay=12)
    mix(out, burst(81, 0.5, 4000, 9000, 1.4, 6, mode=2), gain=0.15)
    return reverb(out, 0.25, size=0.7, damp=0.45, wet=0.2)


def fever_end():
    # フィーバーが終わる: 下がる 3 音(静かに)
    out = silence(0.42)
    for k, f in enumerate((1047, 784, 523)):
        tone(out, k * 0.08, 0.26, f, f * 0.98, gain=0.5, decay=11)
    return lowpass(out, 6000)


def boss_phase():
    # ボスの型が替わる「ゴーン」: 低い銅鑼(ずれた部分音でうなる)+ 響き
    out = silence(0.9)
    for f, g, dk in ((98, 0.9, 3.2), (147.5, 0.5, 4.0), (233, 0.35, 5.5), (311, 0.22, 7.0), (466, 0.12, 9.0)):
        tone(out, 0, 0.9, f, f * 0.985, gain=g, decay=dk)
    mix(out, burst(91, 0.05, 900, 400, 1.0, 50), gain=0.4)
    lowpass(out, 3000)
    return reverb(out, 0.4, size=0.75, damp=0.4, wet=0.22)


def clear():
    # 面を終えた「ジャーン」: 長三和音を順に重ねる
    out = silence(1.0)
    for k, f in enumerate((523, 659, 784, 1047)):
        tone(out, k * 0.09, 1.0 - k * 0.09, f, f, gain=0.45, decay=3.5, attack=0.004)
        tone(out, k * 0.09, 0.6, f * 2, f * 2, gain=0.1, decay=6)
    return reverb(out, 0.4, size=0.7, damp=0.45, wet=0.2)


def fail():
    # 倒れた(体力 0): 下がる短三和音
    out = silence(0.9)
    for k, f in enumerate((440, 349, 294, 220)):
        tone(out, k * 0.14, 0.5, f, f * 0.97, gain=0.5, decay=5)
    return lowpass(out, 3500)


# (名前, 作り方, 最大振幅 dBFS)。名前は audio/sfx.gd の NAMES と同じ
SOUNDS = [
    ("hit_good", hit_good, -4), ("hit_perfect", hit_perfect, -2), ("hit_miss", hit_miss, -12), ("heavy", heavy, -2),
    ("dodge", dodge, -10), ("swing", swing, -8), ("hurt", hurt, -5), ("down", down, -10),
    ("block", block, -8), ("clang", clang, -4), ("counter", counter, -8), ("jump", jump, -14), ("count", count, -16),
    ("streak_break", streak_break, -12), ("fever_start", fever_start, -6), ("fever_end", fever_end, -12),
    ("boss_phase", boss_phase, -5), ("clear", clear, -6), ("fail", fail, -8),
]


def finish(buf, peak_db):
    """頭と尻を短くフェードしてから、最大振幅を peak_db に合わせて 16bit にする。"""
    n = len(buf)
    faded = [s * min(1.0, i / HEAD_FADE, (n - 1 - i) / TAIL_FADE) for i, s in enumerate(buf)]
    scale = 10 ** (peak_db / 20) * 32767 / max(abs(s) for s in faded)
    return struct.pack("<%dh" % n, *(round(s * scale) for s in faded))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, make, peak_db in SOUNDS:
        data = finish(make(), peak_db)
        with wave.open(str(OUT / (name + ".wav")), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(data)
        print("%-10s %4d ms  %5.1f dBFS" % (name, len(data) * 500 // RATE, peak_db))


if __name__ == "__main__":
    main()
