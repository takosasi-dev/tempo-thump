# ボスの持ち物(画面がボスの絵に重ねる。Phase 5): 構えの型の大きな盾(1 コマ)と、太鼓の型の大太鼓(台の上の和太鼓、1 コマ)。足元(0, 0)は床。
# 盾は真横から見ても板の面が見えるよう縦の軸で斜めに向ける。大太鼓は胴を横に寝かせ、ボスの側(-X)の面を叩く形。
from palette import PALETTE as P


def _dark(hexcol, k=0.7):
    h = hexcol.lstrip("#")
    return "#" + "".join(f"{round(int(h[i:i + 2], 16) * k):02X}" for i in (0, 2, 4))


def build(kit):
    s = kit.shape
    shield = [
        s("box", "shield", (0.24, 1.05, 2.0), (0, 0, 1.12), P["shield"], rot=(0, 0, 52), line_w=0.045),
        s("box", "shield_band_hi", (0.25, 1.07, 0.14), (0, 0, 1.75), _dark(P["shield"], 0.6), rot=(0, 0, 52), line=None),
        s("box", "shield_band_lo", (0.25, 1.07, 0.14), (0, 0, 0.5), _dark(P["shield"], 0.6), rot=(0, 0, 52), line=None),
        s("ball", "shield_boss", (0.16, 0.16, 0.2), (0.06, -0.5, 1.12), P["rust"]),
    ]
    drum = [
        s("ball", "barrel", (0.46, 0.62, 0.66), (0, 0, 1.0), P["drum"], line_w=0.04),
        s("cyl", "head_l", (0.62, 0.1), (-0.46, 0, 1.0), P["drum_skin"], rot=(0, 90, 0), line_w=0.04),
        s("cyl", "head_r", (0.62, 0.1), (0.46, 0, 1.0), _dark(P["drum_skin"], 0.85), rot=(0, 90, 0), line_w=0.04),
        s("box", "rope", (0.5, 0.7, 0.06), (0, -0.05, 1.0), P["band"], line=None),
        s("box", "leg_l", (0.1, 0.12, 0.5), (-0.26, -0.2, 0.25), _dark(P["wood"]), rot=(0, 18, 0)),
        s("box", "leg_r", (0.1, 0.12, 0.5), (0.26, -0.2, 0.25), _dark(P["wood"]), rot=(0, -18, 0)),
        s("box", "stand", (0.8, 0.5, 0.08), (0, 0, 0.44), P["wood_dark"]),
    ]
    for o in shield:
        kit.visible_in(o, [(1, 1)])
    for o in drum:
        kit.visible_in(o, [(2, 2)])
    return {
        "size_px": (480, 420),
        "center_m": (0.0, 1.2),
        "pivot_m": (0.0, 0.0),
        "pack": "crop",
        "animations": {
            "shield": {"start": 1, "end": 1, "loop": False, "step": 1},
            "drum": {"start": 2, "end": 2, "loop": False, "step": 1},
        },
    }
