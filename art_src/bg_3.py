# 区域 3「夜祭り」の背景(神社の参道): far = 夜空・木々・鳥居・お社・石畳。mid = 提灯の列 2 本(拍で揺れ、白い光の設定が入なら拍で灯る)。台本は _bg.py。
import random

import _bg
from palette import PALETTE as P

W = _bg.W


def far(add):
    rng = random.Random(303)
    add("box", "sky", (W + 4, 0.2, 13), (W / 2, 12, 3.5), P["bg3_sky"])
    for i in range(14):
        x, r = rng.uniform(-0.5, W + 0.5), rng.uniform(1.0, 1.8)
        add("ball", f"tree{i}", (r, 0.6, r * 0.9), (x, 10, rng.uniform(2.6, 4.2)), P["bg3_tree"])
    # 鳥居(左)
    for i, x in enumerate((3.0, 5.6)):
        add("cyl", f"torii_post{i}", (0.15, 3.8), (x, 8, 1.9), P["bg3_shrine"])
    add("box", "kasagi", (3.8, 0.3, 0.24), (4.3, 8, 3.85), P["bg3_roof"])
    add("box", "nuki", (3.1, 0.25, 0.16), (4.3, 8, 3.25), P["bg3_shrine"])
    # お社(右)
    add("box", "hall", (4.0, 1.0, 1.9), (12.3, 8.5, 0.95), P["bg3_shrine"])
    add("box", "roof", (5.4, 1.4, 0.36), (12.3, 8.4, 2.05), P["bg3_roof"])
    add("box", "roof_top", (3.6, 1.2, 0.5), (12.3, 8.6, 2.45), P["bg3_roof"])
    _bg.ground(add, P["bg3_ground"], P["bg3_roof"], 1.2, random.Random(304))


def mid(add):
    for row, (z, x0, n) in enumerate(((5.6, 0.4, 13), (4.7, 1.0, 12))):
        add("box", f"string{row}", (W + 1, 0.03, 0.03), (W / 2, 3.2, z), P["bg3_string"])
        for i in range(n):
            x = x0 + i * 1.25
            add("box", f"cord{row}_{i}", (0.02, 0.02, 0.22), (x, 3, z - 0.12), P["bg3_string"])
            add("ball", f"lantern{row}_{i}", (0.2, 0.2, 0.28), (x, 3, z - 0.48), P["bg3_lantern"] if (i + row) % 3 else P["bg3_glow"],
                line=P["line"], steps=(1, 1, 1))
            add("box", f"cap{row}_{i}", (0.18, 0.2, 0.05), (x, 3, z - 0.2), P["bg3_roof"])


def build(kit):
    return _bg.build(kit, far, mid)
