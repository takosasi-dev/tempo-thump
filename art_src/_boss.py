# ボスの共通の台本(Phase 5): 大きな体に長い腕と大きな拳。骨・体・動き。ボスごとの台本(boss_1.py など)が色・頭と肩の飾り・使う動きを渡す。右(+X)を向く。
# 予兆(数え 3・2・1 の間)は型ごとに形を変え、使う拳が赤く光る: 拳 = 手前の拳を振り上げる・地鳴らし = 両拳を頭の上へ・突進 = 身を低くして両拳を前に。
# 盾(構えの型)と大太鼓(太鼓の型)は画面が別の絵(props.py)を重ねる。動きは 1 拍 = 24 コマ(仕様書 §9.9)。render.py は _ で始まる台本を描かない。
from palette import PALETTE as P

S = 1.25  # 殴る人(背丈 1.75 m)に対する骨の大きさ
NEAR, FAR = -0.32, 0.32

RANGES = {
    "idle": (1, 48), "walk": (61, 108), "tell_fist": (121, 144), "fist": (161, 184), "tell_slam": (201, 224), "slam": (241, 264),
    "tell_rush": (281, 304), "rush": (321, 344), "drum": (361, 384), "down": (401, 448),
    "hurt": (461, 484), "stagger": (501, 524), "broken": (541, 588), "tell_fast": (601, 624),
}
SPECS = {
    "idle": {"loop": True, "beats": 2, "per_beat": 4},
    "walk": {"loop": True, "beats": 2, "per_beat": 4},
    "tell_fist": {"loop": True, "beats": 1, "per_beat": 4},
    "fist": {"loop": False, "beats": 1, "marks": {"hit": 161}},
    "tell_slam": {"loop": True, "beats": 1, "per_beat": 4},
    "slam": {"loop": False, "beats": 1, "marks": {"hit": 241}},
    "tell_rush": {"loop": True, "beats": 1, "per_beat": 4},
    "rush": {"loop": True, "beats": 1, "per_beat": 4},
    "drum": {"loop": True, "beats": 1, "marks": {"hit": 361}},
    "down": {"loop": False, "beats": 2, "per_beat": 4},
    # Phase 5 の残り: 殴られた・崩れ(殴りを消された)・構えが崩れた・速い拳の予兆
    "hurt": {"loop": False, "beats": 1, "per_beat": 4},
    "stagger": {"loop": False, "beats": 1, "per_beat": 4},
    "broken": {"loop": True, "beats": 2, "per_beat": 2},
    "tell_fast": {"loop": True, "beats": 1, "per_beat": 4},
}

# 構え: 前かがみで長い腕を下げ、大きな拳を前に
STANCE = {"spine": 14, "head": -12, "arm_n": 24, "fore_n": 40, "arm_f": 34, "fore_f": 44,
          "thigh_n": 24, "shin_n": -30, "thigh_f": -18, "shin_f": -12}
WIND_FIST = {**STANCE, "spine": -18, "head": 10, "arm_n": 165, "fore_n": 30, "arm_f": 50, "fore_f": 50,
             "thigh_n": 30, "shin_n": -42, "thigh_f": -20, "shin_f": -18}
FIST = {**STANCE, "spine": 34, "head": -18, "arm_n": 92, "fore_n": 0, "arm_f": 10, "fore_f": 60,
        "thigh_n": 46, "shin_n": -18, "thigh_f": -32, "shin_f": -6}
WIND_SLAM = {**STANCE, "spine": -14, "head": 12, "arm_n": 172, "fore_n": 14, "arm_f": 168, "fore_f": 18,
             "thigh_n": 30, "shin_n": -46, "thigh_f": -24, "shin_f": -22}
SLAM = {**STANCE, "spine": 58, "head": -30, "arm_n": 38, "fore_n": 6, "arm_f": 30, "fore_f": 8,
        "thigh_n": 50, "shin_n": -60, "thigh_f": -14, "shin_f": -48}
WIND_RUSH = {**STANCE, "spine": 46, "head": -26, "arm_n": 70, "fore_n": 40, "arm_f": 62, "fore_f": 44,
             "thigh_n": 50, "shin_n": -64, "thigh_f": -34, "shin_f": -28}
RUSH = {"spine": 60, "head": -30, "arm_n": 82, "fore_n": 10, "arm_f": 72, "fore_f": 14,
        "thigh_n": 55, "shin_n": -30, "thigh_f": -40, "shin_f": -50}
DRUM_HIT = {**STANCE, "spine": 30, "head": -10, "arm_n": 70, "fore_n": 20, "arm_f": 40, "fore_f": 60}
DRUM_UP = {**STANCE, "spine": 4, "head": 4, "arm_n": 160, "fore_n": 40, "arm_f": 50, "fore_f": 70}
KNEEL = {**STANCE, "spine": 30, "head": 20, "arm_n": 5, "fore_n": 10, "arm_f": 0, "fore_f": 10,
         "thigh_n": 85, "shin_n": -120, "thigh_f": 20, "shin_f": -110}
FALL = {"hips": -55, "spine": -10, "head": 20, "arm_n": -110, "fore_n": 20, "arm_f": -120, "fore_f": 10,
        "thigh_n": 70, "shin_n": -80, "thigh_f": 40, "shin_f": -40}
# 殴られた: 頭と胸がのけぞる(拳は胸の高さまで。頭より上げると拳の予兆の形に見える)
FLINCH = {**STANCE, "spine": -18, "head": 32, "arm_n": 34, "fore_n": 78, "arm_f": 40, "fore_f": 70, "thigh_n": 30, "shin_n": -42}
# 崩れ(殴る拍の頭に先に当てられて殴りを消された): 大きくのけぞって後ずさり、両腕が後ろへ投げ出される → 前へ崩れて腕がだらり
# (拳を上げると予兆の「振り上げる」と同じ形に見えるので、腕は上げない)
REEL = {"spine": -34, "head": 34, "arm_n": -80, "fore_n": 20, "arm_f": -60, "fore_f": 24,
        "thigh_n": -28, "shin_n": -12, "thigh_f": 22, "shin_f": -42}
SLUMP = {**STANCE, "spine": 26, "head": 26, "arm_n": 2, "fore_n": 8, "arm_f": -4, "fore_f": 8,
         "thigh_n": 32, "shin_n": -54, "thigh_f": -12, "shin_f": -34}
# 構えが崩れた(構えの型で強い殴りを受けた): 腕を下ろして広げ、頭が揺れてふらつく(盾は画面が消す)
DAZED = {**STANCE, "spine": -2, "head": 20, "arm_n": -10, "fore_n": 8, "arm_f": -16, "fore_f": 6,
         "thigh_n": 16, "shin_n": -20, "thigh_f": -10, "shin_f": -14}
# 速い拳の予兆: 身を沈めて前へかがみ、手前の拳を腰の横へ引き絞る(拳の予兆の「頭の上へ振り上げる」と違う形)
WIND_FAST = {**STANCE, "spine": 28, "head": -18, "arm_n": -72, "fore_n": 104, "arm_f": 64, "fore_f": 72,
             "thigh_n": 42, "shin_n": -56, "thigh_f": -28, "shin_f": -20}
LIE = {"hips": -86, "spine": -4, "head": 14, "arm_n": -160, "fore_n": 10, "arm_f": -165, "fore_f": 5,
       "thigh_n": 26, "shin_n": -50, "thigh_f": 10, "shin_f": -24}


def bones():
    def p(x, z):
        return (x * S, z * S)
    return [
        ("hips", None, p(0, 0.92), p(0, 1.02), 0),
        ("spine", "hips", p(0, 1.02), p(0, 1.46), 0),
        ("head", "spine", p(0, 1.5), p(0, 1.74), 0),
        ("arm_n", "spine", p(0, 1.4), p(0, 1.04), NEAR),
        ("fore_n", "arm_n", p(0, 1.04), p(0, 0.7), NEAR),
        ("arm_f", "spine", p(0, 1.4), p(0, 1.04), FAR),
        ("fore_f", "arm_f", p(0, 1.04), p(0, 0.7), FAR),
        ("thigh_n", "hips", p(0, 0.92), p(0, 0.5), NEAR / 2),
        ("shin_n", "thigh_n", p(0, 0.5), p(0, 0.1), NEAR / 2),
        ("thigh_f", "hips", p(0, 0.92), p(0, 0.5), FAR / 2),
        ("shin_f", "thigh_f", p(0, 0.5), p(0, 0.1), FAR / 2),
    ]


def dark(hexcol, k=0.78):
    h = hexcol.lstrip("#")
    return "#" + "".join(f"{round(int(h[i:i + 2], 16) * k):02X}" for i in (0, 2, 4))


def build(kit, look):
    """look: {body, fist, legs, anims(描く動き), extras(kit, add) → None(頭・肩の飾り)}。add(種類, 名前, 大きさ, 位置, 色, 骨, ranges=None, **kw)。
    位置と大きさは殴る人と同じ縮尺の値で書き、ここで S 倍する。"""
    rig = kit.Rig(bones())
    anims = look["anims"]

    def add(kind, name, size, loc, col, bone, ranges=None, **kw):
        obj = kit.shape(kind, name, tuple(v * S for v in size), tuple(v * S for v in loc), col, line_w=0.04, **kw)
        rig.attach(obj, bone)
        if ranges is not None:
            kit.visible_in(obj, [RANGES[a] for a in ranges if a in anims])
        return obj

    body, fist, legs = look["body"], look["fist"], look.get("legs", dark(look["body"], 0.6))
    # 胴(大きな胸と腹)と頭
    add("box", "pelvis", (0.5, 0.44, 0.28), (0, 0, 0.95), legs, "hips")
    add("ball", "chest", (0.42, 0.34, 0.34), (0.06, 0, 1.3), body, "spine")
    add("ball", "belly", (0.32, 0.3, 0.24), (0.04, 0, 1.08), dark(body, 0.88), "spine")
    add("ball", "head", (0.15, 0.15, 0.16), (0.1, 0, 1.62), body, "head")
    add("box", "eye", (0.08, 0.05, 0.035), (0.21, -0.12, 1.64), P["boss_eye"], "head", line=None, steps=(1, 1, 1))
    add("box", "jaw", (0.14, 0.2, 0.07), (0.16, 0, 1.52), dark(body, 0.7), "head")
    # 手足(奥を先に)。腕は長く、拳は大きい
    for side, y in (("f", FAR), ("n", NEAR)):
        dk = (lambda c: c) if side == "n" else dark
        add("ball", f"shoulder_{side}", (0.18, 0.18, 0.17), (0, y, 1.38), dk(body), f"arm_{side}")
        add("box", f"uarm_{side}", (0.2, 0.2, 0.36), (0, y, 1.2), dk(body), f"arm_{side}")
        add("box", f"farm_{side}", (0.2, 0.2, 0.32), (0, y, 0.86), dk(dark(body, 0.9)), f"fore_{side}")
        add("ball", f"fist_{side}", (0.24, 0.22, 0.22), (0.04, y, 0.64), dk(fist), f"fore_{side}")
        add("box", f"thigh_{side}", (0.26, 0.24, 0.42), (0, y / 2, 0.72), dk(legs), f"thigh_{side}")
        add("box", f"shin_{side}", (0.22, 0.22, 0.36), (0, y / 2, 0.3), dk(legs), f"shin_{side}")
        add("box", f"foot_{side}", (0.34, 0.24, 0.14), (0.08, y / 2, 0.07), dk(dark(legs, 0.7)), f"shin_{side}")
    # 予兆の光る拳(使う拳を少し大きく包む)
    add("ball", "hot_n", (0.3, 0.28, 0.28), (0.04, NEAR - 0.03, 0.64), P["hot"], "fore_n", ranges=["tell_fist", "tell_slam", "tell_rush", "tell_fast"], steps=(1, 1, 1))
    add("ball", "hot_f", (0.29, 0.27, 0.27), (0.04, FAR - 0.03, 0.64), dark(P["hot"], 0.85), "fore_f", ranges=["tell_slam", "tell_rush"], steps=(1, 1, 1))
    if look.get("extras"):
        look["extras"](kit, add)

    def pose(f, a, off=(0.0, 0.0)):
        rig.pose(f, a, offset=(off[0] * S, off[1] * S))

    # 待機(2 拍): 拍の頭で重く沈む
    dip = {**STANCE, "spine": 18, "thigh_n": 34, "shin_n": -46, "thigh_f": -10, "shin_f": -26, "arm_n": 20, "arm_f": 30}
    for f, a, z in ((1, dip, -0.07), (13, STANCE, -0.02), (25, dip, -0.07), (37, STANCE, -0.02), (49, dip, -0.07)):
        pose(f, a, (0, z))
    # 歩く(2 拍、1 拍に 1 歩。のしのし)
    step_n = {**STANCE, "thigh_n": 30, "shin_n": -10, "thigh_f": -26, "shin_f": -20, "arm_n": 10, "arm_f": 44}
    pass_n = {**STANCE, "thigh_n": -2, "shin_n": -14, "thigh_f": 14, "shin_f": -50}
    step_f = {**STANCE, "thigh_n": -26, "shin_n": -20, "thigh_f": 30, "shin_f": -10, "arm_n": 40, "arm_f": 20}
    pass_f = {**STANCE, "thigh_n": 14, "shin_n": -50, "thigh_f": -2, "shin_f": -14}
    for f, a, z in ((61, step_n, -0.08), (73, pass_n, -0.01), (85, step_f, -0.08), (97, pass_f, -0.01), (109, step_n, -0.08)):
        pose(f, a, (0, z))
    # 予兆(1 拍の繰り返し、小刻みに震える)
    for start, wind, off in ((121, WIND_FIST, (-0.06, -0.1)), (201, WIND_SLAM, (-0.04, -0.12)), (281, WIND_RUSH, (-0.1, -0.16))):
        shake = {**wind, "spine": wind["spine"] - 4, "head": wind["head"] + 3}
        for k, a in enumerate((wind, shake, wind, shake, wind)):
            pose(start + 6 * k, a, (off[0] - 0.02 * (k % 2), off[1]))
    # 拳(1 拍): 拍の頭で手前の拳が伸び切って当たる → 戻す
    pose(161, FIST, (0.7, -0.06))
    pose(167, {**FIST, "arm_n": 88, "fore_n": 6}, (0.66, -0.06))
    pose(176, {**STANCE, "spine": 22, "arm_n": 50, "fore_n": 30}, (0.25, -0.03))
    pose(185, STANCE, (0, -0.02))
    # 地鳴らし(1 拍): 拍の頭で両拳が床に落ちる → 起き上がる
    pose(241, SLAM, (0.18, -0.2))
    pose(247, {**SLAM, "spine": 54}, (0.18, -0.18))
    pose(256, {**STANCE, "spine": 30, "arm_n": 40, "arm_f": 40}, (0.06, -0.06))
    pose(265, STANCE, (0, -0.02))
    # 突進(1 拍の繰り返し): 肩から前へ、脚を入れ替えて駆ける
    other = {**RUSH, "thigh_n": -40, "shin_n": -50, "thigh_f": 55, "shin_f": -30}
    for f, a, z in ((321, RUSH, -0.16), (327, {**RUSH, "thigh_n": 8, "thigh_f": 8}, -0.08), (333, other, -0.16),
                    (339, {**other, "thigh_n": 8, "thigh_f": 8}, -0.08), (345, RUSH, -0.16)):
        pose(f, a, (0.2, z))
    # 太鼓(1 拍の繰り返し): 拍の頭で手前の拳を前へ振り下ろす(画面が前に大太鼓を置く)→ 振り上げる
    for f, a, z in ((361, DRUM_HIT, -0.08), (367, {**DRUM_HIT, "arm_n": 90, "fore_n": 60}, -0.05), (373, DRUM_UP, -0.02),
                    (379, {**DRUM_UP, "arm_n": 140, "fore_n": 50}, -0.04), (385, DRUM_HIT, -0.08)):
        pose(f, a, (0.05, z))
    # 倒れる(2 拍): 膝をつく → 後ろへ倒れる → 仰向け
    pose(401, {**STANCE, "spine": -20, "head": 26}, (-0.05, -0.03))
    pose(411, KNEEL, (-0.05, -0.45))
    pose(423, FALL, (-0.3, -0.5))
    pose(435, LIE, (-0.4, -0.78))
    pose(449, LIE, (-0.4, -0.8))
    pose(453, LIE, (-0.4, -0.8))  # 後ろに動きを足しても倒れるの尻のコマを変えない(取っ手を平らに)
    # 殴られた(1 拍、最後のコマのまま)
    pose(461, FLINCH, (-0.14, -0.04))
    pose(467, {**FLINCH, "spine": -24, "head": 36}, (-0.18, -0.05))
    pose(475, {**FLINCH, "spine": -6, "head": 18}, (-0.1, -0.03))
    pose(485, {**FLINCH, "spine": 4, "head": 8, "fore_n": 60}, (-0.05, -0.02))
    # 崩れ(1 拍、最後のコマのまま)
    pose(501, REEL, (-0.16, -0.04))
    pose(507, {**REEL, "spine": -40, "head": 38, "arm_n": -95, "arm_f": -75}, (-0.3, -0.06))
    pose(515, {**SLUMP, "spine": 12, "head": 30}, (-0.36, -0.12))
    pose(525, SLUMP, (-0.36, -0.16))
    # 構えが崩れた(2 拍の繰り返し): 左右にふらつく
    for f, a, x in ((541, DAZED, 0.0), (553, {**DAZED, "spine": 6, "head": -6}, 0.06), (565, DAZED, 0.0),
                    (577, {**DAZED, "spine": -10, "head": 28}, -0.06), (589, DAZED, 0.0)):
        pose(f, a, (x, -0.04))
    # 速い拳の予兆(1 拍の繰り返し): 引き絞った拳が前後に速く震える
    shake = {**WIND_FAST, "spine": WIND_FAST["spine"] + 6, "arm_n": WIND_FAST["arm_n"] - 10}
    for k, a in enumerate((WIND_FAST, shake, WIND_FAST, shake, WIND_FAST)):
        pose(601 + 6 * k, a, (-0.04 - 0.05 * (k % 2), -0.16))

    return {
        "size_px": (880, 640),
        "center_m": (0.4, 1.7),  # 画の中心。足元(0, 0)は下から 48 px
        "pivot_m": (0.0, 0.0),
        "pack": "crop",
        "animations": {a: {"start": RANGES[a][0], "end": RANGES[a][1], **SPECS[a]} for a in anims},
    }
