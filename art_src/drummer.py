# 太鼓(drummer、緑・腰の前に太鼓): 待機・叩く(拍の頭で手前の撥を振り下ろし、裏拍に奥の撥で小さく打つ)・吹き飛ぶ・倒れる。殴らない。台本は _thug.py。
import _thug
from palette import PALETTE as P

NEAR, FAR = _thug.NEAR, _thug.FAR
READY = {**_thug.STANCE, "spine": 4, "head": -10, "arm_n": 25, "fore_n": 95, "arm_f": 25, "fore_f": 100}
STRIKE_N = {**READY, "arm_n": 12, "fore_n": 72, "arm_f": 40, "fore_f": 140}  # 手前の撥が太鼓の面に当たる
LIFT_N = {**READY, "arm_n": 45, "fore_n": 150, "arm_f": 15, "fore_f": 75}  # 手前を振り上げ、奥で小さく打つ


def _drum(kit, rig, s, add):
    add("cyl", "drum", (0.28, 0.36), (0.4, -0.02, 0.98), P["drum"], "hips")
    add("cyl", "drum_top", (0.285, 0.05), (0.4, -0.02, 1.16), P["drum_skin"], "hips")
    add("cyl", "drum_rim", (0.29, 0.05), (0.4, -0.02, 0.8), _thug.dark(P["drum"], 0.55), "hips")
    for side, y in (("f", FAR), ("n", NEAR)):
        add("cyl", f"stick_{side}", (0.022, 0.42), (0.05, y - 0.02, 0.68), P["wood"] if side == "n" else _thug.dark(P["wood"]), f"fore_{side}")


def _more(pose, stance):
    # 叩く(1 拍の繰り返し): 拍の頭(281)で手前の撥が当たる(印 hit)→ 振り上げる → 裏拍で奥の撥 → 戻す
    for f, a, z in ((281, STRIKE_N, -0.06), (287, LIFT_N, -0.02), (293, {**LIFT_N, "arm_f": 30, "fore_f": 60}, -0.04),
                    (299, {**LIFT_N, "arm_n": 40, "fore_n": 120}, -0.02), (305, STRIKE_N, -0.06)):
        pose(f, a, (0, z))


def build(kit):
    return _thug.build(kit, {"body": P["drummer"], "fist": P["drummer"], "gear": "beanie", "hot_fist": False, "extras": _drum,
                             "poses": {"stance": READY}, "pose_more": _more,
                             "anims": ["idle", "drum", "knock", "down", "hurt"]})
