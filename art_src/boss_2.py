# ボス 2「鉄盾」(鉄の鎧。区域 2): 型は 構え・突進・速い拳(構えの盾は画面が props.py の絵を重ねる)。兜と面頬・肩当て・鋲。台本は _boss.py。
import _boss
from palette import PALETTE as P

N = _boss.NEAR


def _extras(kit, add):
    add("ball", "helm", (0.18, 0.18, 0.16), (0.08, 0, 1.68), _boss.dark(P["iron"], 0.8), "head")
    add("box", "visor", (0.06, 0.26, 0.05), (0.24, 0, 1.64), P["rust"], "head")
    for side, y, k in (("f", -N, 0.78), ("n", N, 1.0)):
        add("box", f"pauldron_{side}", (0.3, 0.26, 0.14), (0.0, y, 1.5), _boss.dark(P["rust"], k), "arm_" + side, rot=(0, 15, 0))
    for i, (x, z) in enumerate(((0.44, 1.38), (0.47, 1.24), (0.44, 1.1))):
        add("ball", f"rivet{i}", (0.035, 0.035, 0.035), (x, N - 0.02, z), P["rivet"], "spine", line=None)


def build(kit):
    return _boss.build(kit, {"body": P["iron"], "fist": P["rust"], "extras": _extras,
                             "anims": ["idle", "walk", "tell_fist", "fist", "tell_rush", "rush", "down", "hurt", "stagger", "broken", "tell_fast"]})
