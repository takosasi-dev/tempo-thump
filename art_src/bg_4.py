# 区域 4「屋上の嵐」の背景: far = 嵐の空と雲・下に見える夜の街の屋根と灯り・屋上の床と低い壁。mid = 給水塔・アンテナ・金網(拍で揺れる)。台本は _bg.py。
import random

import _bg
from palette import PALETTE as P

W = _bg.W


def far(add):
    rng = random.Random(404)
    add("box", "sky", (W + 4, 0.2, 13), (W / 2, 12, 3.5), P["bg4_sky"])
    for i in range(9):
        r = rng.uniform(1.4, 2.6)
        add("ball", f"cloud{i}", (r, 0.6, r * 0.45), (rng.uniform(-0.5, W + 0.5), 11, rng.uniform(5.6, 7.6)), P["bg4_cloud"])
    x, i = -0.5, 0
    while x < W + 0.5:  # 下の街(屋上より低い所に屋根が並ぶ)
        w, h = rng.uniform(0.8, 1.8), rng.uniform(0.6, 2.2)
        add("box", f"city{i}", (w - 0.08, 1.0, h), (x + w / 2, 9, h / 2), P["bg4_city"])
        for k in range(int(h / 0.5)):
            if rng.random() < 0.45:
                add("box", f"cl{i}_{k}", (0.12, 0.1, 0.16), (x + rng.uniform(0.2, w - 0.2), 8.45, 0.25 + k * 0.5), P["bg4_light"], steps=(1, 1, 1))
        x += w
        i += 1
    add("box", "parapet", (W + 2, 0.5, 0.55), (W / 2, 5, 0.27), P["bg4_metal"])
    _bg.ground(add, P["bg4_ground"], P["bg4_city"], 2.0)


def mid(add):
    # 給水塔(右)
    add("cyl", "tank", (0.95, 1.7), (13.4, 3.5, 3.4), P["bg4_tank"], line=P["line"])
    add("cone", "tank_roof", (1.0, 0.1, 0.5), (13.4, 3.5, 4.5), P["bg4_tank"], line=P["line"])
    for i, x in enumerate((12.7, 14.1)):
        add("box", f"tank_leg{i}", (0.12, 0.12, 2.6), (x, 3.5, 1.3), P["bg4_metal"], line=P["line"])
    # アンテナ(左)
    add("cyl", "mast", (0.05, 5.6), (2.2, 3.5, 2.8), P["bg4_metal"], line=P["line"])
    for i, (z, w) in enumerate(((5.0, 1.2), (4.3, 0.9), (3.6, 0.6))):
        add("box", f"bar{i}", (w, 0.05, 0.05), (2.2, 3.5, z), P["bg4_metal"], line=P["line"])
    # 金網(低く、奥に)
    add("box", "rail", (W + 1, 0.05, 0.06), (W / 2, 3.8, 1.35), P["bg4_metal"])
    x, i = 0.0, 0
    while x <= W:
        add("box", f"post{i}", (0.05, 0.05, 1.35), (x, 3.8, 0.67), P["bg4_metal"])
        x += 0.5
        i += 1


def build(kit):
    return _bg.build(kit, far, mid)
