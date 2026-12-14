# 区域 1「街」の背景(夜の路地): far = 夜空・ビルの並びと灯った窓・ネオンの看板・アスファルト。mid = 街灯 2 本・吊り看板・電線(拍で揺れる)。台本は _bg.py。
import random

import _bg
from palette import PALETTE as P

W = _bg.W


def far(add):
    rng = random.Random(101)
    add("box", "sky", (W + 4, 0.2, 13), (W / 2, 12, 3.5), P["bg1_sky"])
    _bg.ground(add, P["bg1_ground"], P["bg1_bldg"], 1.9)
    add("box", "curb", (W + 2, 0.6, 0.12), (W / 2, 1.6, -0.06), P["bg1_pole"])
    x, i = -0.6, 0
    while x < W + 0.6:
        w, h = rng.uniform(1.6, 3.0), rng.uniform(3.2, 7.4)
        add("box", f"bldg{i}", (w - 0.12, 1.0, h), (x + w / 2, 8, h / 2), P["bg1_bldg"] if i % 2 else P["bg1_bldg2"])
        for r in range(int((h - 0.8) / 0.9)):
            for c in range(int((w - 0.4) / 0.6)):
                if rng.random() < 0.3:
                    add("box", f"win{i}_{r}_{c}", (0.26, 0.1, 0.36), (x + 0.45 + c * 0.6, 7.45, 0.9 + r * 0.9), P["bg1_win"], steps=(1, 1, 1))
        if i == 3:
            add("box", "neon", (0.36, 0.1, 1.7), (x + w - 0.35, 7.4, h - 1.4), P["bg1_neon"], steps=(1, 1, 1))
        x += w
        i += 1


def mid(add):
    for i, x in enumerate((2.4, 13.6)):
        add("cyl", f"pole{i}", (0.07, 4.6), (x, 3, 2.3), P["bg1_pole"], line=P["line"])
        add("box", f"arm{i}", (0.9, 0.1, 0.08), (x + 0.4, 3, 4.55), P["bg1_pole"], line=P["line"])
        add("ball", f"lamp{i}", (0.22, 0.22, 0.14), (x + 0.8, 3, 4.42), P["bg1_lamp"], line=P["line"], steps=(1, 1, 1))
    add("box", "bracket", (0.06, 0.06, 0.5), (8.0, 3, 5.15), P["bg1_pole"], line=P["line"])
    add("box", "sign", (1.1, 0.1, 0.55), (8.0, 3, 4.62), P["bg1_neon"], line=P["line"])
    add("box", "sign_text", (0.7, 0.12, 0.08), (8.0, 2.9, 4.62), P["bg1_win"], steps=(1, 1, 1))
    for i, (x0, x1, z) in enumerate(((-0.5, 8.0, 5.9), (8.0, 16.5, 5.9))):
        add("box", f"cable{i}", (x1 - x0, 0.03, 0.035), ((x0 + x1) / 2, 3.2, z - 0.2), P["line"], rot=(0, 3 if i == 0 else -3, 0))


def build(kit):
    return _bg.build(kit, far, mid)
