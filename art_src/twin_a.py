# 双子の 1 体目(twin、桃色・少し小さい): 殴る敵と同じ動き(待機・歩く・予兆・殴る・吹き飛ぶ・倒れる)。2 体目は twin_b.py(紫)。台本は _thug.py。
import _thug
from palette import PALETTE as P


def build(kit):
    return _thug.build(kit, {"body": P["twin_a"], "fist": P["puncher_fist"], "gear": "bandana", "scale": 0.86,
                             "anims": ["idle", "walk", "tell", "attack", "knock", "down", "hurt"]})
