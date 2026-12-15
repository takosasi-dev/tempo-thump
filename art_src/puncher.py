# 殴る敵(puncher、紫のパーカー): 待機・歩く・予兆(数え 3・2・1 の間、拳を引いて赤く光る)・殴る・吹き飛ぶ・倒れる。台本は _thug.py。
import _thug
from palette import PALETTE as P


def build(kit):
    return _thug.build(kit, {"body": P["puncher"], "fist": P["puncher_fist"], "gear": "hood",
                             "anims": ["idle", "walk", "tell", "attack", "knock", "down", "hurt"]})
