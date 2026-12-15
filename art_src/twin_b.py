# 双子の 2 体目(twin、紫・少し小さい。1 体目の 1 拍後に殴る): 1 体目(twin_a.py)と同じ形で色だけ違う。台本は _thug.py。
import _thug
from palette import PALETTE as P


def build(kit):
    return _thug.build(kit, {"body": P["twin_b"], "fist": P["puncher_fist"], "gear": "bandana", "scale": 0.86,
                             "anims": ["idle", "walk", "tell", "attack", "knock", "down", "hurt"]})
