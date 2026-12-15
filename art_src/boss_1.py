# ボス 1「石拳」(石の巨人。区域 1): 型は 拳・地鳴らし・速い拳。肩に岩、胸にひび。台本は _boss.py。
import _boss
from palette import PALETTE as P

N = _boss.NEAR


def _extras(kit, add):
    for side, y, col in (("f", -N, _boss.dark(P["stone_dark"])), ("n", N, P["stone_dark"])):
        add("ball", f"rock_{side}", (0.15, 0.13, 0.11), (-0.02, y, 1.54), col, "spine")
        add("ball", f"rock2_{side}", (0.09, 0.08, 0.07), (0.1, y, 1.58), col, "spine")
    add("box", "crack1", (0.03, 0.02, 0.2), (0.4, N - 0.05, 1.32), P["line"], "spine", line=None, rot=(0, 25, 0))
    add("box", "crack2", (0.03, 0.02, 0.12), (0.43, N - 0.05, 1.18), P["line"], "spine", line=None, rot=(0, -30, 0))


def build(kit):
    return _boss.build(kit, {"body": P["stone"], "fist": P["stone_dark"], "extras": _extras,
                             "anims": ["idle", "walk", "tell_fist", "fist", "tell_slam", "slam", "down", "hurt", "stagger", "tell_fast"]})
