# ボス 4「拍王」(紫の王。区域 4): 型は 6 つ全部(拳・構え・突進・太鼓・地鳴らし・速い拳)。金の冠・金の拳・背のマント。台本は _boss.py。
import _boss
from palette import PALETTE as P


def _extras(kit, add):
    add("cyl", "crown", (0.15, 0.07), (0.09, 0, 1.78), P["gold"], "head")
    for i, x in enumerate((-0.02, 0.09, 0.2)):
        add("cone", f"crown_tip{i}", (0.045, 0.0, 0.14), (x, -0.06 if i == 1 else 0, 1.88), P["gold"], "head")
    add("ball", "crown_gem", (0.03, 0.03, 0.03), (0.22, -0.12, 1.79), P["glove"], "head", line=None)
    add("box", "cape", (0.1, 0.7, 1.05), (-0.34, 0.12, 1.1), P["cape"], "spine", rot=(0, -8, 48))  # 縦の軸で斜めに(横から布の幅が見える)


def build(kit):
    return _boss.build(kit, {"body": P["king"], "fist": P["gold"], "extras": _extras,
                             "anims": list(_boss.RANGES)})
