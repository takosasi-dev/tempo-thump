# 絵の通り道のテスト: シートの表が共通 §5.3 の形(+ 拍の長さ beats、§9.9)で読め、動き(待機・弱い殴り・歩く・強い殴り・避ける)とコマの数・印・足元の点が合う。色の表が palette.py と同じ。
# Phase 5: 敵 6 種・ボス 4 体・持ち物・背景のシートがあり、core の状態ごとに選ぶ動きが全部シートにある・予兆は待機と違う絵で赤く寄る・背景の揺れは揺れの設定 0 で 0。
# 写し元: knock-chain の tests/test_art.gd(コミット 242bcba)。物と動きをこのゲームの物にした。
extends "res://tests/suite.gd"

const Sprites := preload("res://ui/sprites.gd")
const Actor := preload("res://ui/actor.gd")
const Kit := preload("res://ui/kit.gd")
const B := preload("res://core/balance.gd")
const EnemyArt := preload("res://ui/enemy_art.gd")
const EnemyKinds := preload("res://core/enemy_kinds.gd")
const StageView := preload("res://ui/stage_view.gd")

# 敵の種類ごとに core がとり得る状態(core/enemy_kinds.gd)。ボスは型ごと(BOSS_STATES)
const ENEMY_STATES := {
	"dummy": ["idle", "down"], "puncher": ["idle", "walk", "count", "attack", "knock", "down"], "twin": ["idle", "walk", "count", "attack", "knock", "down"],
	"rusher": ["idle", "count", "rush", "knock", "down"], "guard": ["idle", "knock", "down"], "drummer": ["idle", "drum", "knock", "down"],
}
# ボスの型 → [状態, 殴りの形]。どのボスも idle と down を持つ
const BOSS_STATES := {
	"fist": [["walk", ""], ["count", "fist"], ["attack", "fist"]], "fast": [["walk", ""], ["count", "fist"], ["attack", "fist"]],
	"guard": [["walk", ""], ["count", "fist"], ["attack", "fist"]], "slam": [["count", "slam"], ["slam", "slam"]],
	"charge": [["count", "rush"], ["rush", "rush"]], "drum": [["drum", ""]],
}


func test_brawler_sheet_loads() -> bool:
	var s := Sprites.load_sheet("brawler")
	ok(not s.is_empty(), "brawler のシートを読めない")
	if s.is_empty():
		return true
	var f: SpriteFrames = s["frames"]
	for anim: String in ["idle", "light", "walk", "heavy", "dodge"]:
		ok(f.has_animation(anim), "動き %s が無い" % anim)
	for anim: String in ["light", "heavy", "dodge"]:
		eq(f.get_animation_loop(anim), false, "%s は繰り返さない" % anim)
	for anim: String in ["idle", "walk"]:
		eq(f.get_animation_loop(anim), true, "%s は繰り返す" % anim)
	eq(float(s["scale"]), 0.5, "2 倍で描いて半分で出す(共通 §5.2)")
	return true


func test_frames_follow_beats() -> bool:
	# §9.9: 1 拍あたり FRAMES_PER_BEAT コマ。待機 2 拍・弱い殴り 1 拍・歩く 2 拍・強い殴り 2 拍(溜め 1 拍 + 当たって戻る 1 拍)・避ける 1 拍
	var s := Sprites.load_sheet("brawler")
	eq(s["beats"], {"idle": 2.0, "light": 1.0, "walk": 2.0, "heavy": 2.0, "dodge": 1.0, "jump": 1.0, "hurt": 1.0}, "動きの拍の長さ")
	for anim: String in s["beats"]:
		eq(s["frames"].get_frame_count(anim), int(s["beats"][anim]) * B.FRAMES_PER_BEAT, "%s のコマの数" % anim)
	return true


func test_sheet_counts_match_json() -> bool:
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/brawler.json"))
	var s := Sprites.load_sheet("brawler")
	for anim: String in doc["animations"]:
		eq(s["frames"].get_frame_count(anim), doc["animations"][anim]["frames"].size(), "%s のコマの数" % anim)
	return true


func test_light_hits_on_first_frame() -> bool:
	# §9.9: 殴る動きの当たる瞬間は拍の頭。弱い殴りは押した拍で当たるので、最初のコマに hit
	var s := Sprites.load_sheet("brawler")
	var at: Array = []
	for i in s["marks"]["light"].size():
		if "hit" in s["marks"]["light"][i]:
			at.append(i)
	eq(at, [0], "hit の印のコマ")
	return true


func test_heavy_hits_after_one_beat() -> bool:
	# FR-3: 強い殴りは押した拍の次の拍で当たる。絵は 1 拍目が溜め、2 拍目の頭(コマ FRAMES_PER_BEAT)に hit
	var s := Sprites.load_sheet("brawler")
	var at: Array = []
	for i in s["marks"]["heavy"].size():
		if "hit" in s["marks"]["heavy"][i]:
			at.append(i)
	eq(at, [B.FRAMES_PER_BEAT], "強い殴りの hit の印のコマ")
	return true


func test_actor_beat_speed() -> bool:
	# D-8: 拍の長さの動きは beats × 60 / bpm 秒。120 BPM の弱い殴り(1 拍 8 コマ)は 0.5 秒 = 16 コマ/秒
	var s := Sprites.load_sheet("brawler")
	var a: AnimatedSprite2D = Actor.new()
	a.setup(s, "idle", 1)
	a.play_beats("light", 120)
	eq(snappedf(a.speed_scale * s["frames"].get_animation_speed("light"), 0.001), 16.0, "120 BPM の弱い殴りのコマ/秒")
	a.play_beats("light", 60)
	eq(snappedf(a.speed_scale * s["frames"].get_animation_speed("light"), 0.001), 8.0, "60 BPM なら半分")
	a.show_beat("idle", 1.0)
	eq([a.animation, a.frame, a.is_playing()], [&"idle", 8, false], "待機は 2 拍 16 コマなので 1 拍目は 8 コマ目")
	a.show_beat("idle", 2.25)
	eq(a.frame, 2, "2 拍で 1 周")
	a.free()
	return true


func test_actor_stands_on_pivot() -> bool:
	var s := Sprites.load_sheet("brawler")
	var right: AnimatedSprite2D = Actor.new()
	var left: AnimatedSprite2D = Actor.new()
	right.setup(s, "idle", 1)
	left.setup(s, "idle", -1)
	var p: Vector2 = s["pivots"]["idle"][0]
	var w: float = s["size"]["idle"][0].x
	eq(right.offset, -p, "右向きの足元")
	eq(left.offset, Vector2(-(w - p.x), -p.y), "左向きは足元の点も左右を返す")
	right.free()
	left.free()
	return true


func test_palette_matches_art_src() -> bool:
	var text := FileAccess.get_file_as_string("res://art_src/palette.py")
	ok(not text.is_empty(), "art_src/palette.py を読めない")
	var re := RegEx.create_from_string("\"(\\w+)\":\\s*\"(#[0-9A-Fa-f]{6})\"")
	var py := {}
	for m in re.search_all(text):
		py[m.get_string(1)] = m.get_string(2).to_upper()
	eq(py, Kit.PALETTE, "palette.py と ui/kit.gd の色")
	return true


static func _enemy(kind: String, state: String, extra: Dictionary = {}) -> Dictionary:
	var e := {"id": 0, "kind": kind, "pos": [600.0, 0.0], "hp": 1.0, "count": 2 if state == "count" else null, "state": state, "facing": 1,
		"attack_half": -1, "guard": kind == "guard", "lead": true, "attack": ""}
	e.merge(extra, true)
	return e


## 敵 6 種: core がとり得る状態ごとに選ぶ動きが、その敵のシートにある(倒れる・吹き飛ぶ・揺れる・崩れた構え・双子の 2 体目も)。
func test_enemy_states_have_animations() -> bool:
	for kind: String in ENEMY_STATES:
		var cases: Array = []
		for st: String in ENEMY_STATES[kind]:
			cases.append(_enemy(kind, st))
		if kind == "guard":
			cases.append(_enemy(kind, "idle", {"guard": false}))
		if kind == "twin":
			cases.append(_enemy(kind, "count", {"lead": false}))
		for e: Dictionary in cases:
			for hurt: float in [-1.0, 0.5]:
				var sh := Sprites.load_sheet(EnemyArt.thing_of(e))
				var pk := EnemyArt.pick(e, 3.4, 0.3, hurt)
				ok(not sh.is_empty() and sh["frames"].has_animation(pk[0]), "%s(%s, 1 体目 %s)の %s" % [kind, e["state"], e["lead"], pk[0]])
				ok(pk[1] >= 0.0 and pk[1] < 1.0, "%s の進みは 0〜1: %s" % [kind, pk[1]])
	eq(EnemyArt.pick(_enemy("guard", "idle", {"guard": false}), 0.0, -1.0, -1.0)[0], "broken", "崩れた構え")
	eq(EnemyArt.pick(_enemy("dummy", "idle"), 0.0, -1.0, 0.2)[0], "hurt", "殴られた木の人形は揺れる")
	return true


## ボス 4 体: 型(BOSS_PHASES)ごとの状態で選ぶ動きがシートにあり、構え・太鼓の型の持ち物(盾・大太鼓)の絵がある。
func test_boss_forms_have_animations() -> bool:
	var props := Sprites.load_sheet("props")
	ok(not props.is_empty() and props["frames"].has_animation("shield") and props["frames"].has_animation("drum"), "盾と大太鼓の絵")
	for boss: String in B.BOSSES:
		var sh := Sprites.load_sheet(boss)
		ok(not sh.is_empty(), "%s のシート" % boss)
		if sh.is_empty():
			continue
		var cases: Array = [_enemy(boss, "idle"), _enemy(boss, "down")]
		for form: String in B.BOSS_PHASES[boss]:
			for c: Array in BOSS_STATES[form]:
				cases.append(_enemy(boss, c[0], {"attack": c[1]}))
		for e: Dictionary in cases:
			var pk := EnemyArt.pick(e, 5.7, 0.3, -1.0)
			ok(sh["frames"].has_animation(pk[0]), "%s(%s・%s)の %s" % [boss, e["state"], e["attack"], pk[0]])
	return true


## 予兆(数えの間)は待機と違う絵(形)で、数えが進むほど赤く寄る(色)。数えていなければ色はそのまま。
func test_tell_differs_in_shape_and_colour() -> bool:
	for thing: String in ["puncher", "rusher", "twin_a", "twin_b", "boss_1", "boss_2", "boss_3", "boss_4"]:
		var sh := Sprites.load_sheet(thing)
		var kind := "twin" if thing.begins_with("twin") else thing
		var tell: String = EnemyArt.pick(_enemy(kind, "count", {"attack": "slam" if thing == "boss_3" else "fist"}), 0.0, -1.0, -1.0)[0]
		var idle: AtlasTexture = sh["frames"].get_frame_texture("idle", 0)
		var t: AtlasTexture = sh["frames"].get_frame_texture(tell, 0)
		ok(tell.begins_with("tell") and t.region != idle.region, "%s の予兆 %s は待機と別の絵" % [thing, tell])
	var c3 := EnemyArt.tell_tint(_enemy("puncher", "count", {"count": 3}), 1.0)
	var c1 := EnemyArt.tell_tint(_enemy("puncher", "count", {"count": 1}), 1.0)
	ok(c1.g < c3.g and c3.g < 1.0 and c1.r == 1.0, "数えが進むほど赤い: %s → %s" % [c3, c1])
	eq(EnemyArt.tell_tint(_enemy("puncher", "idle"), 0.5), Color(1, 1, 1, 0.5), "数えていなければ色はそのまま")
	return true


## 区域 1〜4 の背景(奥と手前の 2 枚)があり、手前の層の拍の揺れは揺れの設定 0 で 0(共通 §4)。
func test_backgrounds_and_sway_setting() -> bool:
	for a in range(1, B.AREAS + 1):
		var sh := Sprites.load_sheet("bg_%d" % a)
		ok(not sh.is_empty() and sh["frames"].has_animation("far") and sh["frames"].has_animation("mid"), "区域 %d の背景" % a)
	var v: Node2D = StageView.new()
	v.snap = {"beat": {"phase": 0.0}}
	v.shake_scale = 1.0
	eq(v.bg_sway(), B.BG_SWAY_PX, "拍の頭で沈む")
	v.shake_scale = 0.0
	eq(v.bg_sway(), 0.0, "揺れ 0 なら動かない")
	v.snap = {"beat": {"phase": 0.5}}
	v.shake_scale = 1.0
	ok(v.bg_sway() < B.BG_SWAY_PX * 0.2, "拍の間に戻る")
	for n: Node in [v.back, v.view, v.flash, v.top]:  # 木に入れていないので一緒には消えない
		n.free()
	v.free()
	return true
