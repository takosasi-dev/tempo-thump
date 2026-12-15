# ボス 3「大太鼓」(赤い鬼。区域 3): 型は 太鼓・地鳴らし・突進(大太鼓は画面が props.py の絵を重ねる)。角と鉢巻き。台本は _boss.py。
import _boss
from palette import PALETTE as P


def _extras(kit, add):
    for side, y in (("f", 0.09), ("n", -0.09)):
        col = P["oni_horn"] if side == "n" else _boss.dark(P["oni_horn"])
        add("cone", f"horn_{side}", (0.05, 0.0, 0.2), (0.06, y, 1.8), col, "head", rot=(0, 12, 0))
    add("cyl", "hachimaki", (0.155, 0.05), (0.09, 0, 1.7), P["band"], "head")
    add("box", "hachimaki_tail", (0.14, 0.04, 0.05), (-0.1, 0.02, 1.68), P["band"], "head", rot=(0, -25, 0))
    add("box", "sash", (0.52, 0.46, 0.1), (0.0, 0, 1.0), P["gold"], "hips")


def build(kit):
    return _boss.build(kit, {"body": P["oni"], "fist": P["oni_dark"], "legs": P["oni_dark"], "extras": _extras,
                             "anims": ["idle", "tell_slam", "slam", "tell_rush", "rush", "drum", "down", "hurt", "stagger"]})
