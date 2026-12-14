# 木の人形(dummy、教える用。動かない・殴らない): 立っている(1 コマ)・殴られて揺れる(1 拍)・倒れる(1 拍)。右(+X)を向く。
# 台の上の柱に横木の腕と丸い頭。柱の根元を骨にして、揺れと倒れは根元で回す。
from palette import PALETTE as P

LINE = P["line"]


def build(kit):
    rig = kit.Rig([("post", None, (0, 0.08), (0, 1.0), 0)])
    s = kit.shape
    s("box", "base", (0.85, 0.5, 0.14), (0, 0, 0.07), P["wood_dark"])  # 台は動かない(骨に付けない)
    rig.attach(s("cyl", "pole", (0.08, 1.5), (0, 0, 0.82), P["wood_dark"]), "post")
    rig.attach(s("box", "body", (0.6, 0.34, 0.66), (0, 0, 1.12), P["wood"]), "post")
    rig.attach(s("box", "arms", (1.05, 0.12, 0.12), (0, -0.05, 1.3), P["wood_dark"]), "post")
    rig.attach(s("ball", "head", (0.23, 0.22, 0.23), (0, 0, 1.68), P["wood"]), "post")
    rig.attach(s("box", "rope", (0.62, 0.36, 0.06), (0, 0, 1.0), P["band"]), "post")  # 胴に巻いた縄(当てる所)
    rig.attach(s("box", "mark", (0.05, 0.05, 0.16), (0.22, -0.18, 1.7), LINE, line=None), "post")  # 顔の印
    still = {"post": 0}
    rig.pose(1, still)
    # 揺れる(1 拍): 殴られた向き(後ろ)へ傾いて戻り、少し前へ振れて止まる
    for f, deg in ((21, 0), (23, -14), (28, 8), (33, -5), (38, 3), (44, 0)):
        rig.pose(f, {"post": deg})
    # 倒れる(1 拍): 根元から後ろへ倒れる
    for f, deg in ((61, -10), (67, -40), (73, -78), (79, -88), (85, -88)):
        rig.pose(f, {"post": deg})
    return {
        "size_px": (600, 420),
        "center_m": (-0.35, 1.0),  # 倒れると根元から後ろ(-X)へ 1.9 m
        "pivot_m": (0.0, 0.0),
        "pack": "crop",
        "animations": {
            "idle": {"start": 1, "end": 1, "loop": True, "step": 1},
            "hurt": {"start": 21, "end": 44, "loop": False, "beats": 1},
            "down": {"start": 61, "end": 84, "loop": False, "beats": 1},
        },
    }
