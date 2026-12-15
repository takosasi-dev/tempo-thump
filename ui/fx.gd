# 手応えの演出(共通 §4・FR-5): world.events() を受けて、画面の揺れ・白く光る敵・当たりの印(ぴったり・良・外れで色と形が違う)・
# 押した時の判定の字・乗り続けた数の跳ね・倒れた敵の消え方を持つ。判定はしない(INV-3)。時間は画面の時計(ms)。
# 揺れ 0 ならずれは常に (0, 0)、光を切ったら光る敵を持たない。写し元: knock-chain の ui/fx.gd(コミット acc40f8)の揺れと光の形。
extends RefCounted

const B := preload("res://core/balance.gd")

var shake_scale := 1.0  # 0・0.5・1(B.SHAKE_LEVELS)
var flash_on := true
var flashes := {}  # 敵の id → 光り始めた ms
var downs := {}  # 敵の id → 倒れた ms
var hits := {}  # 敵の id → 殴られた ms(揺れ・吹き飛ぶ・殴られた絵。光の設定に関わらず持つ。盾に止められた殴りは入れない)
var staggers := {}  # ボスの id → 殴りを消された ms(崩れの絵)
var fast := {}  # 敵の id → いまの数えが縮んだ数え(半拍の刻み)か。数え 3 で決める(速い拳の予兆の絵)
var sparks: Array = []  # 当たりの印 {id, timing, heavy, guarded, at}
var counter_at := -100000  # 見切り避けをした ms(字を出す)
var judge_text := {}  # {timing, at}。押した時の判定
var bump_at := -100000  # 乗り続けた数が増えた ms
var break_at := -100000  # 乗り続けた数が切れた ms
const STAGGER_MS := 500  # ボスの崩れの絵を流す長さ(崩れの字 JUDGE_TEXT_MS より少し長く)
var _shake_at := -100000
var _shake_amp := 0.0


func on_event(e: Dictionary, now: int) -> void:
	match e["type"]:
		"hit":
			_flash(int(e["target"]), now)
			if not e.get("guarded", false):
				hits[int(e["target"])] = now
			var heavy: bool = e["by"] == "heavy"
			sparks.append({"id": int(e["target"]), "timing": e["timing"], "heavy": heavy, "guarded": bool(e.get("guarded", false)), "at": now})
			_shake(float(B.SHAKE_HIT[e["timing"]]) + (B.SHAKE_HEAVY_ADD if heavy and e["timing"] != "miss" else 0.0), now)
		"judge":
			judge_text = {"timing": e["timing"], "at": now}
		"streak":
			bump_at = now
		"streak_break":
			break_at = now
		"hurt":
			_shake(B.SHAKE_HURT, now)
		"dodge":
			if e["counter"]:
				counter_at = now
		"down":
			downs[int(e["id"])] = now
		"stagger":
			staggers[int(e["id"])] = now
		"enemy_count":  # 縮んだ数えは 3 を裏拍に出す(殴るのは拍の頭)
			if int(e["n"]) == 3:
				fast[int(e["id"])] = int(e["half"]) % 2 == 1


func _flash(id: int, now: int) -> void:
	if flash_on:
		flashes[id] = now


func _shake(amp: float, now: int) -> void:
	if amp > 0.0 and amp >= _remaining(now):
		_shake_amp = amp
		_shake_at = now


func _remaining(now: int) -> float:
	var t := float(now - _shake_at) / B.SHAKE_MS
	return 0.0 if t >= 1.0 or t < 0.0 else _shake_amp * (1.0 - t)


## カメラのずれ(px)。揺れ 0 なら必ず (0, 0)。
func offset(now: int) -> Vector2:
	if shake_scale <= 0.0:
		return Vector2.ZERO
	var a := _remaining(now) * shake_scale
	if a <= 0.0:
		return Vector2.ZERO
	return Vector2(sin(now * 0.091) * a, cos(now * 0.127) * a).round()


## いま白く光らせる敵の id。光を切っていれば空。
func flash_ids(now: int) -> Array:
	if not flash_on:
		return []
	return flashes.keys().filter(func(id: int) -> bool: return now - int(flashes[id]) < B.FLASH_MS)


## いま出す当たりの印 [{id, timing, heavy, t(0〜1)}]。古い物は捨てる。
func live_sparks(now: int) -> Array:
	sparks = sparks.filter(func(s: Dictionary) -> bool: return now - int(s["at"]) < B.SPARK_MS)
	return sparks.map(func(s: Dictionary) -> Dictionary: return {"id": s["id"], "timing": s["timing"], "heavy": s["heavy"],
		"guarded": s["guarded"], "t": float(now - int(s["at"])) / B.SPARK_MS})


## 見切り避けの字の進み(0〜1)。出していなければ -1。
func counter_t(now: int) -> float:
	var t := float(now - counter_at) / B.JUDGE_TEXT_MS
	return t if t >= 0.0 and t < 1.0 else -1.0


## 判定の字の進み(0〜1)。出していなければ -1。
func judge_t(now: int) -> float:
	if judge_text.is_empty():
		return -1.0
	var t := float(now - int(judge_text["at"])) / B.JUDGE_TEXT_MS
	return t if t < 1.0 else -1.0


## 倒れた敵の消え具合(0 = 倒れた直後、1 = 消えた)。倒れていなければ -1。
func down_t(id: int, now: int) -> float:
	if not downs.has(id):
		return -1.0
	return clampf(float(now - int(downs[id])) / B.DOWN_FADE_MS, 0.0, 1.0)


## 殴られた敵の絵の進み(0〜1。ENEMY_HURT_MS で 1)。殴られていない・過ぎた時は -1。
func hurt_t(id: int, now: int) -> float:
	if not hits.has(id):
		return -1.0
	var t := float(now - int(hits[id])) / B.ENEMY_HURT_MS
	return t if t >= 0.0 and t < 1.0 else -1.0


## ボスの崩れの絵の進み(0〜1。STAGGER_MS で 1)。無い・過ぎた時は -1。
func stagger_t(id: int, now: int) -> float:
	if not staggers.has(id):
		return -1.0
	var t := float(now - int(staggers[id])) / STAGGER_MS
	return t if t >= 0.0 and t < 1.0 else -1.0


## 画面が敵の絵を選ぶのに渡す物(ui/enemy_art.gd の pick の look)。
func look_of(id: int, now: int, boss_phase: String) -> Dictionary:
	return {"stagger_t": stagger_t(id, now), "fast": fast.get(id, false), "phase": boss_phase}


## 乗り続けた数の字の跳ね(1 が普段)。
func bump(now: int) -> float:
	var t := float(now - bump_at) / B.BUMP_MS
	return 1.0 if t < 0.0 or t >= 1.0 else 1.0 + B.BUMP_SCALE * (1.0 - t) * (1.0 - t)
