# 人の形の敵の共通の台本(Phase 5): 骨・体・動き。種類ごとの台本(puncher.py など)が色・頭の物・持ち物・使う動きを渡す。右(+X)を向く。
# 動きは 1 拍 = 24 コマ(仕様書 §9.9)。予兆(数え 3・2・1 の間)は拳を後ろへ高く引いて身を沈め、拳が赤く光る(形と色。仕様書 D-5・共通 §4)。
# 骨と部品の組み方は art_src/brawler.py と同じ(写し元は knock-chain の art_src/player.py、コミット 242bcba)。render.py は _ で始まる台本を描かない。
from palette import PALETTE as P

NEAR, FAR = -0.2, 0.2  # 手前と奥の手足の奥行き(m)

# 動きのコマの範囲(1 拍 = 24 コマ)。種類ごとに使う物だけ描き出す
RANGES = {
    "idle": (1, 48), "walk": (61, 108), "tell": (121, 144), "attack": (161, 184), "knock": (201, 224),
    "down": (241, 264), "drum": (281, 304), "broken": (321, 368), "rush": (381, 404), "hurt": (421, 444),
}
# 拍の長さと 1 拍のコマ数(繰り返す動きは 1 拍 4 コマ、殴り・倒れるは 8 コマ)
SPECS = {
    "idle": {"loop": True, "beats": 2, "per_beat": 4},
    "walk": {"loop": True, "beats": 2, "per_beat": 4},
    "tell": {"loop": True, "beats": 1, "per_beat": 4},
    "attack": {"loop": False, "beats": 1, "marks": {"hit": 161}},
    "knock": {"loop": False, "beats": 1, "per_beat": 4},
    "down": {"loop": False, "beats": 1},
    "drum": {"loop": True, "beats": 1, "marks": {"hit": 281}},
    "broken": {"loop": True, "beats": 2, "per_beat": 4},
    "rush": {"loop": True, "beats": 1, "per_beat": 4},
    "hurt": {"loop": False, "beats": 1, "per_beat": 4},
}

# 構え(殴る人より背を丸め、拳を胸の前に)
STANCE = {"spine": 10, "head": -8, "arm_n": 28, "fore_n": 100, "arm_f": 42, "fore_f": 105,
          "thigh_n": 18, "shin_n": -22, "thigh_f": -14, "shin_f": -8}
# 予兆: 手前の拳を頭の上へ振り上げてのけぞり、膝を沈める(奥の腕は前で構えたまま)
WIND = {**STANCE, "spine": -16, "head": 8, "arm_n": 165, "fore_n": 35, "arm_f": 40, "fore_f": 100,
        "thigh_n": 28, "shin_n": -38, "thigh_f": -18, "shin_f": -16}
JAB = {**STANCE, "spine": 24, "head": -14, "arm_n": 95, "fore_n": 0, "arm_f": 30, "fore_f": 115,
       "thigh_n": 40, "shin_n": -16, "thigh_f": -26, "shin_f": -6}
KNOCK = {"spine": -38, "head": 28, "arm_n": -45, "fore_n": 35, "arm_f": -65, "fore_f": 25,
         "thigh_n": 32, "shin_n": -45, "thigh_f": -12, "shin_f": -30}
FALL = {"hips": -40, "spine": -20, "head": 18, "arm_n": -85, "fore_n": 20, "arm_f": -95, "fore_f": 10,
        "thigh_n": 50, "shin_n": -25, "thigh_f": 30, "shin_f": -12}
# 殴られた(吹き飛ばない弱い殴り。Phase 5 の残り): 頭がのけぞり、腕が胸の前へ縮む(吹き飛ぶ KNOCK より小さく、構えへ戻りかける)
FLINCH = {**STANCE, "spine": -22, "head": 30, "arm_n": 16, "fore_n": 70, "arm_f": 24, "fore_f": 80, "thigh_n": 26, "shin_n": -36}
LIE = {"hips": -84, "spine": -6, "head": 12, "arm_n": -150, "fore_n": 10, "arm_f": -160, "fore_f": 5,
       "thigh_n": 22, "shin_n": -45, "thigh_f": 8, "shin_f": -20}


def bones(s):
    def p(x, z):
        return (x * s, z * s)
    return [
        ("hips", None, p(0, 0.92), p(0, 1.02), 0),
        ("spine", "hips", p(0, 1.02), p(0, 1.42), 0),
        ("head", "spine", p(0, 1.46), p(0, 1.72), 0),
        ("arm_n", "spine", p(0, 1.38), p(0, 1.12), NEAR),
        ("fore_n", "arm_n", p(0, 1.12), p(0, 0.88), NEAR),
        ("arm_f", "spine", p(0, 1.38), p(0, 1.12), FAR),
        ("fore_f", "arm_f", p(0, 1.12), p(0, 0.88), FAR),
        ("thigh_n", "hips", p(0, 0.92), p(0, 0.5), NEAR / 2),
        ("shin_n", "thigh_n", p(0, 0.5), p(0, 0.1), NEAR / 2),
        ("thigh_f", "hips", p(0, 0.92), p(0, 0.5), FAR / 2),
        ("shin_f", "thigh_f", p(0, 0.5), p(0, 0.1), FAR / 2),
    ]


def dark(hexcol, k=0.78):
    h = hexcol.lstrip("#")
    return "#" + "".join(f"{round(int(h[i:i + 2], 16) * k):02X}" for i in (0, 2, 4))


def build(kit, look):
    """look: {body, fist, scale, gear(hood・cap・helmet・bandana・beanie), anims(描く動きの名前の並び), extras(kit, rig, s, add) → None}。
    extras は持ち物(盾・太鼓・角)を足す。add(種類, 名前, 大きさ, 位置, 色, 骨, ranges=None, **kw) は骨に付けて、ranges のコマだけ描く。"""
    s = look.get("scale", 1.0)
    rig = kit.Rig(bones(s))
    anims = look["anims"]

    def add(kind, name, size, loc, col, bone, ranges=None, **kw):
        size = tuple(v * s for v in size)
        obj = kit.shape(kind, name, size, tuple(v * s for v in loc), col, **kw)
        rig.attach(obj, bone)
        if ranges is not None:
            kit.visible_in(obj, [RANGES[a] for a in ranges if a in anims])
        return obj

    body = look["body"]
    # 胴と頭
    add("box", "pelvis", (0.4, 0.34, 0.24), (0, 0, 0.95), P["foe_pants"], "hips")
    add("box", "torso", (0.5, 0.4, 0.52), (0.0, 0, 1.22), body, "spine")
    add("box", "belt", (0.42, 0.36, 0.06), (0.0, 0, 0.99), dark(body, 0.55), "hips")
    add("ball", "head", (0.17, 0.16, 0.18), (0.02, 0, 1.6), P["foe_skin"], "head")
    add("box", "brow", (0.1, 0.05, 0.03), (0.13, -0.12, 1.66), P["line"], "head", line=None, rot=(0, 18, 0))
    add("box", "eye", (0.07, 0.04, 0.03), (0.14, -0.13, 1.61), P["foe_eye"], "head", line=None)
    gear = look.get("gear", "hood")
    if gear == "hood":
        add("ball", "hood", (0.21, 0.2, 0.21), (-0.04, 0.02, 1.63), body, "head")
    elif gear == "cap":
        add("cyl", "cap", (0.18, 0.1), (0.0, 0, 1.73), dark(body, 0.7), "head")
        add("box", "brim", (0.18, 0.2, 0.03), (0.15, 0, 1.69), dark(body, 0.7), "head")
    elif gear == "beanie":
        add("ball", "beanie", (0.185, 0.18, 0.13), (0.0, 0, 1.72), dark(body, 0.65), "head")
    elif gear == "bandana":
        add("ball", "hair", (0.18, 0.17, 0.1), (-0.02, 0, 1.73), P["hair"], "head")
        add("box", "mask", (0.22, 0.34, 0.09), (0.07, 0, 1.53), dark(body, 0.6), "head")
    elif gear == "helmet":
        add("ball", "helmet", (0.2, 0.19, 0.17), (0.0, 0, 1.66), dark(body, 0.7), "head")
    # 手足(奥を先に。手前ほど明るい)
    for side, y in (("f", FAR), ("n", NEAR)):
        dk = (lambda c: c) if side == "n" else dark
        add("box", f"uarm_{side}", (0.16, 0.16, 0.28), (0, y, 1.25), dk(body), f"arm_{side}")
        add("box", f"farm_{side}", (0.13, 0.13, 0.2), (0, y, 1.01), dk(P["foe_skin"]), f"fore_{side}")
        add("ball", f"fist_{side}", (0.14, 0.13, 0.13), (0.03, y, 0.86), dk(look.get("fist", P["puncher_fist"])), f"fore_{side}")
        add("box", f"thigh_{side}", (0.19, 0.18, 0.4), (0, y / 2, 0.72), dk(P["foe_pants"]), f"thigh_{side}")
        add("box", f"shin_{side}", (0.16, 0.16, 0.36), (0, y / 2, 0.3), dk(P["foe_pants"]), f"shin_{side}")
        add("box", f"shoe_{side}", (0.28, 0.18, 0.12), (0.06, y / 2, 0.06), dk(P["foe_shoe"]), f"shin_{side}")
    # 予兆の光る拳(手前の拳を少し大きく包む。数えの間だけ)
    if "tell" in anims and look.get("hot_fist", True):
        add("ball", "hot_fist", (0.22, 0.21, 0.21), (0.03, NEAR - 0.02, 0.86), P["hot"], "fore_n", ranges=["tell"], steps=(1, 1, 1))
    if look.get("extras"):
        look["extras"](kit, rig, s, add)

    poses = look.get("poses", {})
    stance = poses.get("stance", STANCE)

    last = [0, {}, (0.0, 0.0)]  # 一番後ろのキー(後ろに動きを足す前に同じ姿勢を置き、前の動きの尻のコマを変えない)

    def pose(f, angles, off=(0.0, 0.0)):
        rig.pose(f, angles, offset=(off[0] * s, off[1] * s))
        if f >= last[0]:
            last[:] = [f, angles, off]

    # 待機(2 拍): 拍の頭で沈み、肩をゆする
    dip = {**stance, "spine": stance.get("spine", 0) + 4, "thigh_n": 28, "shin_n": -40, "thigh_f": -8, "shin_f": -22}
    for f, a, down in ((1, dip, -0.06), (13, stance, -0.02), (25, {**dip, "arm_f": stance.get("arm_f", 0) - 8}, -0.06),
                       (37, stance, -0.02), (49, dip, -0.06)):
        pose(f, a, (0, down))
    # 歩く(2 拍、1 拍に 1 歩)
    step_n = {**stance, "thigh_n": 28, "shin_n": -6, "thigh_f": -24, "shin_f": -18}
    pass_n = {**stance, "thigh_n": -4, "shin_n": -12, "thigh_f": 12, "shin_f": -48}
    step_f = {**stance, "thigh_n": -24, "shin_n": -18, "thigh_f": 28, "shin_f": -6}
    pass_f = {**stance, "thigh_n": 12, "shin_n": -48, "thigh_f": -4, "shin_f": -12}
    for f, a, down in ((61, step_n, -0.06), (73, pass_n, -0.01), (85, step_f, -0.06), (97, pass_f, -0.01), (109, step_n, -0.06)):
        pose(f, a, (0, down))
    # 予兆(1 拍の繰り返し): 引いた拳が小刻みに震える
    wind = poses.get("wind", WIND)
    shake = {**wind, "arm_n": wind["arm_n"] - 7, "spine": wind["spine"] - 3}
    for f, a, x in ((121, wind, -0.05), (127, shake, -0.07), (133, wind, -0.05), (139, shake, -0.07), (145, wind, -0.05)):
        pose(f, a, (x, -0.09))
    # 殴る(1 拍): 拍の頭(最初のコマ)で腕が伸び切って当たる → 構えへ戻る
    pose(161, JAB, (0.12, -0.05))
    pose(166, {**JAB, "arm_n": 90, "fore_n": 8}, (0.11, -0.05))
    pose(175, {**stance, "spine": 16, "arm_n": 50, "fore_n": 80}, (0.04, -0.03))
    pose(185, stance, (0, -0.02))
    # 吹き飛ぶ(1 拍、最後のコマのまま): のけぞって腕が後ろへ流れる
    pose(201, {**KNOCK, "spine": -46, "head": 34}, (-0.08, -0.03))
    pose(213, KNOCK, (-0.12, -0.06))
    pose(225, KNOCK, (-0.12, -0.06))
    # 倒れる(1 拍): のけぞる → 後ろへ倒れる → 仰向け
    pose(241, KNOCK, (-0.1, -0.05))
    pose(249, FALL, (-0.25, -0.32))
    pose(257, LIE, (-0.3, -0.74))
    pose(265, LIE, (-0.3, -0.76))
    # 構えが崩れた(2 拍): 腕を下ろしてふらつく
    dazed = {**stance, "spine": -4, "head": 16, "arm_n": 8, "fore_n": 25, "arm_f": -6, "fore_f": 20, "thigh_n": 14, "shin_n": -16}
    for f, a, x in ((321, dazed, 0.0), (333, {**dazed, "spine": 4, "head": -6}, 0.04), (345, dazed, 0.0),
                    (357, {**dazed, "spine": -10, "head": 22}, -0.04), (369, dazed, 0.0)):
        pose(f, a, (x, -0.03))
    if look.get("pose_more"):
        look["pose_more"](pose, stance)
    # 殴られた(1 拍、最後のコマのまま。Phase 5 の残り)。手前に一番後ろのキーと同じ姿勢を置く(前の動きの尻の取っ手を平らに保つ)
    pose(last[0] + 4, last[1], last[2])
    pose(421, {**FLINCH, "arm_f": stance.get("arm_f", 0) - 10}, (-0.1, -0.04))
    pose(427, {**FLINCH, "spine": -26, "head": 34}, (-0.13, -0.05))
    pose(435, {**FLINCH, "spine": -6, "head": 12, "fore_n": 80}, (-0.06, -0.03))
    pose(445, {**FLINCH, "spine": -2, "head": 6, "fore_n": 90}, (-0.04, -0.02))

    return {
        "size_px": (480, 420),
        "center_m": (0.15, 1.0),  # 画の中心。足元(0, 0)は下から 50 px
        "pivot_m": (0.0, 0.0),
        "pack": "crop",
        "animations": {a: {"start": RANGES[a][0], "end": RANGES[a][1], **SPECS[a]} for a in anims},
    }
