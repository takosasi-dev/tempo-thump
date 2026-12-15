# 突進(rusher、赤・角の兜): 待機・予兆(身を低くして足で床をかき、角が赤く光る)・突進(頭を下げて駆ける)・吹き飛ぶ・倒れる。台本は _thug.py。
import _thug
from palette import PALETTE as P

NEAR = _thug.NEAR
CROUCH = {**_thug.STANCE, "spine": 40, "head": -24, "arm_n": -25, "fore_n": 70, "arm_f": -12, "fore_f": 80,
          "thigh_n": 44, "shin_n": -56, "thigh_f": -30, "shin_f": -24}
CHARGE = {"spine": 52, "head": -28, "arm_n": -45, "fore_n": 60, "arm_f": -55, "fore_f": 55,
          "thigh_n": 50, "shin_n": -25, "thigh_f": -38, "shin_f": -45}


def _horns(kit, rig, s, add):
    for side, y, col in (("f", 0.08, _thug.dark(P["horn"])), ("n", -0.08, P["horn"])):
        add("cone", f"horn_{side}", (0.09, 0.0, 0.36), (0.2, y, 1.78), col, "head", rot=(0, 52, 0))
    # 予兆の間だけ角が赤く光る(角を少し大きく包む)
    add("cone", "hot_horn", (0.125, 0.0, 0.44), (0.22, NEAR / 2 - 0.1, 1.79), P["hot"], "head", ranges=["tell"], rot=(0, 52, 0), steps=(1, 1, 1))


def _more(pose, stance):
    # 突進(1 拍の繰り返し): 頭を下げ、脚を入れ替えて駆ける
    other = {**CHARGE, "thigh_n": -38, "shin_n": -45, "thigh_f": 50, "shin_f": -25}
    for f, a, z in ((381, CHARGE, -0.12), (387, {**CHARGE, "thigh_n": 5, "thigh_f": 5}, -0.06), (393, other, -0.12),
                    (399, {**other, "thigh_n": 5, "thigh_f": 5}, -0.06), (405, CHARGE, -0.12)):
        pose(f, a, (0.1, z))


def build(kit):
    return _thug.build(kit, {"body": P["rusher"], "fist": P["rusher"], "gear": "helmet", "hot_fist": False, "extras": _horns,
                             "poses": {"wind": CROUCH}, "pose_more": _more,
                             "anims": ["idle", "tell", "rush", "knock", "down", "hurt"]})
