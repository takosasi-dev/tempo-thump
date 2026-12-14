# 面の背景の共通の台本(Phase 5、FR-22): 画面 1 枚ぶん(横 16 m × 縦 9 m、床の線 z = 0 が画面の y 560)を 2 枚に分けて描く。
# far(コマ 1): 空・遠くの物・床(動かない)。mid(コマ 2): 手前の吊り物・柱など(画面が拍で少し揺らす。揺れの設定 0 なら揺れない)。
# 遊びの物より暗く・鈍い色(palette.py の bg*)で、輪郭は細いか無し(前景を読みやすく)。区域ごとの台本(bg_1.py など)が中身を渡す。
W, H = 16.0, 9.0
FLOOR_Y_PX = 560  # 床の線(画面の 1 倍の px)。ui/stage_view.gd の FLOOR_Y と同じ
LINE_W = 0.02


def build(kit, far, mid):
    """far(add)・mid(add) が物を置く。add(種類, 名前, 大きさ, 位置, 色, line=None, **kw)。位置の y は奥行き(far は 6〜12、mid は 3 前後)。"""
    layers = {"far": [], "mid": []}

    def make(layer):
        def add(kind, name, size, loc, col, line=None, **kw):
            o = kit.shape(kind, f"{layer}_{name}", size, loc, col, line=line, line_w=LINE_W, **kw)
            layers[layer].append(o)
            return o
        return add

    far(make("far"))
    mid(make("mid"))
    for o in layers["far"]:
        kit.visible_in(o, [(1, 1)])
    for o in layers["mid"]:
        kit.visible_in(o, [(2, 2)])
    below_m = (720 - FLOOR_Y_PX) / 80.0  # 床の線より下に見える長さ(m)
    return {
        "size_px": (2560, 1440),  # 画面の 2 倍
        "center_m": (W / 2, H / 2 - below_m),
        "pivot_m": (0.0, 0.0),  # 画面の (0, 560) に置く
        "pack": "crop",
        "animations": {
            "far": {"start": 1, "end": 1, "loop": False, "step": 1},
            "mid": {"start": 2, "end": 2, "loop": False, "step": 1},
        },
    }


def ground(add, col, seam, every, seed_rng=None):
    """床(z < 0)の帯と、継ぎ目の縦の線。"""
    add("box", "ground", (W + 2, 1.0, 2.4), (W / 2, 2.0, -1.2), col)
    x = 0.3
    i = 0
    while x < W:
        add("box", f"seam{i}", (0.035, 0.2, 2.2), (x, 1.4, -1.15), seam)
        x += every if seed_rng is None else every * seed_rng.uniform(0.7, 1.3)
        i += 1
