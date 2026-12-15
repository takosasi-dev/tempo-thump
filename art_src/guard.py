# 盾(guard、青・大きな盾): 構えて待つ(盾を前に立てる)・構えが崩れた(盾を下ろしてふらつく)・吹き飛ぶ・倒れる。殴らない(仕様書 §9.8)。台本は _thug.py。
import _thug
from palette import PALETTE as P

NEAR = _thug.NEAR
HOLD = {**_thug.STANCE, "spine": 6, "head": -4, "arm_n": 55, "fore_n": 55, "arm_f": 70, "fore_f": 30}


def _shield(kit, rig, s, add):
    # 立てた盾(胴の前。構えている間と吹き飛ぶ間)。真横から見ても板の面が見えるよう、縦の軸で斜めに向ける
    up = ["idle", "knock"]
    add("box", "shield", (0.14, 0.62, 1.1), (0.46, NEAR - 0.12, 1.08), P["shield"], "spine", ranges=up, rot=(0, 0, 52), line_w=0.034)
    add("box", "shield_band", (0.15, 0.64, 0.1), (0.46, NEAR - 0.12, 1.42), _thug.dark(P["shield"], 0.62), "spine", ranges=up, rot=(0, 0, 52), line=None)
    add("ball", "shield_boss", (0.1, 0.1, 0.13), (0.52, NEAR - 0.42, 1.06), P["guard"], "spine", ranges=up)
    # 崩れた盾(腰の前に横倒し)
    add("box", "shield_low", (0.14, 0.62, 1.1), (0.42, NEAR - 0.12, 0.6), P["shield"], "hips", ranges=["broken", "hurt"], rot=(0, 75, 40), line_w=0.034)


def build(kit):
    return _thug.build(kit, {"body": P["guard"], "fist": P["guard"], "gear": "cap", "hot_fist": False, "extras": _shield,
                             "poses": {"stance": HOLD},
                             "anims": ["idle", "broken", "knock", "down", "hurt"]})
