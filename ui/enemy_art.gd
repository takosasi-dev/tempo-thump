# 敵とボスの絵の選び方(Phase 5): snapshot の敵 1 体から、描くシートの物・動き・進み(0〜1)を決める。当たりと状態は core が決め、ここは見た目だけ。
# 繰り返す動き(待機・歩く・予兆・叩く・突進)は曲の拍の位置で進め(D-8)、殴る・地鳴らしは殴る拍の頭から 1 拍、倒れる・吹き飛ぶは画面の時計で。
# 予兆(数えの間)は形の違う動き(tell・tell_fist など)にし、色も数えが進むほど赤く寄せる(tell_tint)。
# Phase 5 の残り: 殴られた(hurt)・ボスの崩れ(stagger)・構えが崩れたボス(broken)・速い拳の予兆(tell_fast)。予兆と殴りの絵が先(殴られても予兆の形を消さない)。
extends RefCounted

const B := preload("res://core/balance.gd")
const EnemyKinds := preload("res://core/enemy_kinds.gd")

const BOSS_TELL := {"fist": "tell_fist", "slam": "tell_slam", "rush": "tell_rush"}  # 殴りの形 → ボスの予兆の動き
const BOSS_ACT := {"attack": "fist", "slam": "slam", "rush": "rush", "drum": "drum", "walk": "walk"}


## 敵 e の絵の物(assets/sprites の名前)。双子は 1 体目と 2 体目で色が違う。
static func thing_of(e: Dictionary) -> String:
	if e["kind"] == "twin":
		return "twin_a" if e["lead"] else "twin_b"
	return e["kind"]


## 面に出る敵の絵の物の並び(ボスが居れば持ち物の props も)。
static func things_in(stage: Dictionary) -> Array:
	var out: Array = []
	for w: Dictionary in stage.get("waves", []):
		for en: Dictionary in w["enemies"]:
			var names: Array = ["twin_a", "twin_b"] if en["kind"] == "twin" else [en["kind"]]
			if EnemyKinds.is_boss(en["kind"]):
				names.append("props")
			for n: String in names:
				if not n in out:
					out.append(n)
	return out


## [動き, 進み 0〜1)。beat_pos = 曲の拍の位置(拍の数)。down_t = 倒れてからの進み(倒れていなければ負)。hurt_t = 殴られてからの進み(無ければ負。盾に止められた殴りは入らない)。
## look(画面が events から持つ物): stagger_t = ボスの殴りを消してからの進み(無ければ負)・fast = いまの数えが縮んだ数え(半拍の刻み)・phase = ボスの型。
static func pick(e: Dictionary, beat_pos: float, down_t: float, hurt_t: float, look: Dictionary = {}) -> Array:
	var st: String = e["state"]
	var ph := fposmod(beat_pos, 1.0)
	var two := fposmod(beat_pos, 2.0) / 2.0
	if st == "down":
		return ["down", clampf(down_t / B.DOWN_ANIM_PART, 0.0, 0.999) if down_t >= 0.0 else 0.999]
	if EnemyKinds.is_boss(e["kind"]):
		if st == "count":
			# 縮んだ数え: 3 が裏拍に出る(fx が覚える)。3 が出る前の半拍(数えに入ったが数えがまだ無い)も縮んだ数えだけ。速い拳の型は必ず縮む
			var fast: bool = look.get("fast", false) or e["count"] == null or look.get("phase", "") == "fast"
			if e["attack"] == "fist" and fast:
				return ["tell_fast", ph]
			return [BOSS_TELL.get(e["attack"], "tell_fist"), ph]
		var act: String = BOSS_ACT.get(st, "idle")
		if act != "idle" and act != "walk":
			return [act, ph]
		var sg: float = look.get("stagger_t", -1.0)
		if sg >= 0.0 and sg < 1.0:
			return ["stagger", sg]
		if hurt_t >= 0.0:
			return ["hurt", hurt_t]
		if look.get("phase", "") == "guard" and not e["guard"]:  # 構えの型で構えが崩れている間(歩いていても)
			return ["broken", two]
		return [act, two]
	if st == "knock":
		return ["knock", clampf(hurt_t, 0.0, 0.999) if hurt_t >= 0.0 else 0.999]
	if e["kind"] == "dummy":
		return ["hurt", hurt_t] if hurt_t >= 0.0 else ["idle", 0.0]
	match st:
		"count":
			return ["tell", ph]
		"attack":
			return ["attack", ph]
		"rush":
			return ["rush", ph]
	if e["kind"] == "guard" and e["guard"]:  # 構えている間は殴られても盾で受けた姿のまま(弱い殴りは効かない)
		return ["idle", two]
	if hurt_t >= 0.0:
		return ["hurt", hurt_t]
	match e["kind"]:
		"guard":
			return ["broken", two]
		"drummer":
			return ["drum", ph] if st == "drum" else ["idle", two]
	return ["walk", two] if st == "walk" else ["idle", two]


## 予兆の色: 数えが進むほど赤く寄せる(数え 3・2・1。数えていなければ白 = そのまま)。a は透明さ。
static func tell_tint(e: Dictionary, a: float) -> Color:
	if e["state"] != "count":
		return Color(1, 1, 1, a)
	var k: float = B.TELL_TINT.get(e["count"], B.TELL_TINT[3])
	return Color(1.0, 1.0 - 0.4 * k, 1.0 - 0.5 * k, a)


## 動きの進み t のコマ(0〜コマの数 − 1)。
static func frame_of(sheet: Dictionary, anim: String, t: float) -> int:
	var n: int = sheet["frames"].get_frame_count(anim)
	return clampi(floori(t * n), 0, n - 1)
