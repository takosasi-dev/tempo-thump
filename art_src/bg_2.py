# 区域 2「港」の背景(夕暮れの埠頭): far = 夕空(上は紫・下は橙)・海・遠くの船・港のクレーン・板の床。mid = 木箱の山・係船柱・吊り荷の鉤(拍で揺れる)。台本は _bg.py。
import _bg
from palette import PALETTE as P

W = _bg.W


def far(add):
    add("box", "sky", (W + 4, 0.2, 9), (W / 2, 12, 6.5), P["bg2_sky"])
    add("box", "sky_low", (W + 4, 0.2, 3.2), (W / 2, 11.8, 2.4), P["bg2_sky_low"])
    add("box", "sea", (W + 4, 0.4, 1.8), (W / 2, 10, 0.6), P["bg2_sea"])
    for i, (x, w) in enumerate(((3.0, 3.4), (10.5, 2.4))):
        add("box", f"hull{i}", (w, 0.5, 0.55), (x, 9.6, 1.55), P["bg2_ship"])
        add("box", f"cabin{i}", (w * 0.35, 0.5, 0.5), (x - w * 0.15, 9.6, 2.05), P["bg2_ship"])
        add("box", f"mast{i}", (0.06, 0.2, 1.0), (x + w * 0.2, 9.6, 2.3), P["bg2_ship"])
    for i, x in enumerate((12.2, 14.6)):  # 岸壁のクレーンの脚と梁
        add("box", f"leg{i}", (0.22, 0.3, 5.4), (x, 8, 2.7), P["bg2_crane"])
    add("box", "beam", (4.6, 0.3, 0.32), (13.0, 8, 5.2), P["bg2_crane"])
    add("box", "boom", (3.4, 0.3, 0.22), (10.0, 8, 5.5), P["bg2_crane"], rot=(0, -6, 0))
    _bg.ground(add, P["bg2_ground"], P["bg2_ship"], 0.9)
    add("box", "edge", (W + 2, 0.6, 0.12), (W / 2, 1.6, -0.06), P["bg2_crate"])


def mid(add):
    for i, (x, z, s) in enumerate(((0.8, 0.45, 0.9), (1.9, 0.4, 0.8), (1.3, 1.25, 0.75))):
        add("box", f"crate{i}", (s, 0.8, s), (x, 3, z), P["bg2_crate"], line=P["line"])
        add("box", f"crate_band{i}", (s + 0.02, 0.82, 0.08), (x, 3, z), P["bg2_ship"])
    for i, x in enumerate((6.2, 10.8)):
        add("cyl", f"bollard{i}", (0.2, 0.55), (x, 3, 0.28), P["bg2_ship"], line=P["line"])
        add("cyl", f"bollard_cap{i}", (0.26, 0.1), (x, 3, 0.58), P["bg2_ship"], line=P["line"])
    add("box", "hook_rope", (0.04, 0.04, 3.4), (14.2, 3, 6.0), P["bg2_rope"], line=P["line"])
    add("box", "hook_block", (0.35, 0.25, 0.3), (14.2, 3, 4.25), P["bg2_crane"], line=P["line"])
    add("cone", "hook", (0.12, 0.02, 0.4), (14.2, 3, 3.9), P["bg2_rope"], line=P["line"], rot=(180, 0, 0))


def build(kit):
    return _bg.build(kit, far, mid)
