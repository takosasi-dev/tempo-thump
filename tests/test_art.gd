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
const Fx := preload("res://ui/fx.gd")
const Chart := preload("res://core/chart.gd")
const Bot := preload("res://core/bot.gd")
const World := preload("res://core/world.gd")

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


## Phase 5 の残り: 殴られた・ボスの崩れ・構えが崩れたボス・速い拳の予兆の絵がシートにあり、別の絵。予兆と殴りは殴られても消さない。
func test_hurt_stagger_broken_fast() -> bool:
	for kind: String in ["puncher", "twin", "rusher", "drummer"]:
		eq(EnemyArt.pick(_enemy(kind, "idle"), 0.0, -1.0, 0.3)[0], "hurt", "%s は殴られた絵" % kind)
	eq(EnemyArt.pick(_enemy("guard", "idle", {"guard": false}), 0.0, -1.0, 0.3)[0], "hurt", "構えの崩れた盾は殴られた絵")
	eq(EnemyArt.pick(_enemy("guard", "idle"), 0.0, -1.0, 0.3)[0], "idle", "構えた盾は受けた姿のまま")
	eq(EnemyArt.pick(_enemy("puncher", "count"), 0.0, -1.0, 0.3)[0], "tell", "数えの間は殴られても予兆の絵")
	eq(EnemyArt.pick(_enemy("puncher", "attack"), 0.0, -1.0, 0.3)[0], "attack", "殴る間は殴りの絵")
	for boss: String in B.BOSSES:
		var sh := Sprites.load_sheet(boss)
		var forms: Array = B.BOSS_PHASES[boss]
		var cases := {"hurt": [_enemy(boss, "idle"), -1.0, 0.3, {}], "stagger": [_enemy(boss, "idle"), -1.0, -1.0, {"stagger_t": 0.2}]}
		if "guard" in forms:
			cases["broken"] = [_enemy(boss, "walk", {"guard": false}), -1.0, -1.0, {"phase": "guard"}]
		if "fist" in forms or "fast" in forms or "guard" in forms:
			cases["tell_fast"] = [_enemy(boss, "count", {"attack": "fist"}), -1.0, -1.0, {"fast": true}]
		for want: String in cases:
			var c: Array = cases[want]
			var pk := EnemyArt.pick(c[0], 0.4, c[1], c[2], c[3])
			eq(pk[0], want, "%s の %s" % [boss, want])
			ok(sh["frames"].has_animation(want), "%s のシートに %s" % [boss, want])
			if sh["frames"].has_animation(want):
				var a: AtlasTexture = sh["frames"].get_frame_texture(want, 0)
				var idle: AtlasTexture = sh["frames"].get_frame_texture("idle", 0)
				ok(a.region != idle.region, "%s の %s は待機と別の絵" % [boss, want])
		eq(EnemyArt.pick(_enemy(boss, "count", {"attack": "slam"}), 0.0, -1.0, 0.3, {"stagger_t": 0.2, "fast": true})[0], "tell_slam",
			"%s: 数えの間は殴られても崩れても予兆の絵(縮んだ地鳴らしは地鳴らしの予兆)" % boss)
	eq(EnemyArt.pick(_enemy("boss_2", "idle", {"guard": true}), 0.0, -1.0, -1.0, {"phase": "guard"})[0], "idle", "構えている間は崩れの絵でない")
	eq(EnemyArt.pick(_enemy("boss_1", "idle"), 0.0, -1.0, -1.0, {"phase": "fist"})[0], "idle", "構えの型でなければ崩れの絵でない")
	# 画面の持ち物: 盾に止められた殴りは殴られた絵にしない・数え 3 が裏拍なら縮んだ数え・ボスの殴りを消したら崩れ
	var f := Fx.new()
	f.on_event({"type": "hit", "target": 1, "timing": "good", "by": "light", "guarded": true}, 1000)
	eq(f.hurt_t(1, 1050), -1.0, "盾に止められた殴りは殴られた絵にしない")
	f.on_event({"type": "hit", "target": 1, "timing": "good", "by": "light", "guarded": false}, 1000)
	ok(f.hurt_t(1, 1050) >= 0.0, "効いた殴りは殴られた絵")
	f.on_event({"type": "enemy_count", "id": 2, "n": 3, "half": 41}, 1000)
	ok(f.look_of(2, 1000, "")["fast"], "裏拍の数え 3 は縮んだ数え")
	f.on_event({"type": "enemy_count", "id": 2, "n": 2, "half": 42}, 1000)
	ok(f.look_of(2, 1000, "")["fast"], "続く数えもそのまま")
	f.on_event({"type": "enemy_count", "id": 2, "n": 3, "half": 60}, 1000)
	ok(not f.look_of(2, 1000, "")["fast"], "拍の頭の数え 3 は普段の数え")
	f.on_event({"type": "stagger", "id": 3}, 1000)
	ok(f.stagger_t(3, 1100) > 0.0 and f.stagger_t(3, 1000 + Fx.STAGGER_MS) < 0.0, "崩れの絵は STAGGER_MS の間")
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


## 速い拳の予兆は、world の events を画面の fx に流した通しの流れで、縮んだ数え(core の step が半拍)の間だけ出る(数えの最初の半拍も)。
## bot で 1-b(拳・地鳴らし・速い拳)と 4-b(全部の型)を通し、ボスが拳を数えている snapshot を全部見る。
func test_fast_fist_tell_through_events() -> bool:
	for id: String in ["1-b", "4-b"]:
		var st: Dictionary = Chart.load_stage(id)["stage"]
		var w := World.new(st, 1)
		var bot := Bot.new(st)
		var f := Fx.new()
		var ms := Bot.START_MS
		var snap := w.snapshot()
		var seen := {true: 0, false: 0}
		var wrong := 0
		while w.state() == "playing":
			w.push_input(bot.decide(snap, ms))
			w.advance_to(ms)
			for ev: Dictionary in w.events():
				f.on_event(ev, ms)
			snap = w.snapshot()
			var bp := float(snap["beat"]["index"]) + float(snap["beat"]["phase"])
			for e: Dictionary in snap["enemies"]:
				if not EnemyKinds.is_boss(e["kind"]) or e["state"] != "count" or e["attack"] != "fist":
					continue
				var truth := false
				for en: EnemyKinds.Enemy in w.enemies:
					if en.id == int(e["id"]):
						truth = en.step == B.COUNT_HALVES_DRUM
				var got: String = EnemyArt.pick(e, bp, -1.0, -1.0, f.look_of(int(e["id"]), ms, snap["boss_phase"]))[0]
				seen[truth] += 1
				if (got == "tell_fast") != truth:
					wrong += 1
			ms += 17
		ok(seen[true] > 0 and seen[false] > 0, "%s で縮んだ数えと普段の数えの両方を見た: %s" % [id, seen])
		eq(wrong, 0, "%s で速い拳の予兆の絵が縮んだ数えと食い違った snapshot の数" % id)
	return true


## Phase 5 の残り: 予兆の赤(光る拳・奥の拳・数え 3・2・1 で赤く寄せた色)と区域 3 の提灯(赤い提灯・灯った提灯。拍の間に BG_GLOW で暗くなった色も)が
## 紛らわしくない。RGB の距離・明るさの比(WCAG の式)・Lab の差(ΔE76)を、普段の見え方と 1 型・2 型(Machado 2009、強さ 1.0)で測る。
const TELL_MIN_DE := 30.0  # どの見え方でも Lab の差がこれ以上(0.5.1 の提灯は 1 型で 12.2)
const TELL_MIN_RATIO := 1.4  # どの見え方でも明るさの比がこれ以上(0.5.1 は 1.01)
const TELL_MIN_RGB := 50.0  # RGB(0〜255)の距離(0.5.1 は 1 型で 28.9)
const PROTAN := [Vector3(0.152286, 1.052583, -0.204868), Vector3(0.114503, 0.786281, 0.099216), Vector3(-0.003882, -0.048116, 1.051998)]
const DEUTAN := [Vector3(0.367322, 0.860646, -0.227968), Vector3(0.280085, 0.672501, 0.047413), Vector3(-0.011820, 0.042940, 0.968881)]


static func _lin(c: Color) -> Vector3:
	var f := func(v: float) -> float: return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
	return Vector3(f.call(c.r), f.call(c.g), f.call(c.b))


static func _srgb(l: Vector3) -> Color:
	var f := func(v: float) -> float:
		v = clampf(v, 0.0, 1.0)
		return v * 12.92 if v <= 0.0031308 else 1.055 * pow(v, 1.0 / 2.4) - 0.055
	return Color(f.call(l.x), f.call(l.y), f.call(l.z))


## 色覚の型の見え方(線形の RGB に行列を掛ける)。m が空なら普段の見え方。
static func _see(c: Color, m: Array) -> Color:
	if m.is_empty():
		return c
	var l := _lin(c)
	return _srgb(Vector3(m[0].dot(l), m[1].dot(l), m[2].dot(l)))


static func _lum(c: Color) -> float:
	return _lin(c).dot(Vector3(0.2126, 0.7152, 0.0722))


static func _lab(c: Color) -> Vector3:
	var l := _lin(c)
	var xyz := Vector3(Vector3(0.4124, 0.3576, 0.1805).dot(l) / 0.95047, Vector3(0.2126, 0.7152, 0.0722).dot(l), Vector3(0.0193, 0.1192, 0.9505).dot(l) / 1.08883)
	var f := func(v: float) -> float: return pow(v, 1.0 / 3.0) if v > 0.008856 else 7.787 * v + 16.0 / 116.0
	var fx: float = f.call(xyz.x)
	var fy: float = f.call(xyz.y)
	var fz: float = f.call(xyz.z)
	return Vector3(116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


## [RGB の距離, ΔE76, 明るさの比]。
static func color_gap(a: Color, b: Color) -> Array:
	var rgb := Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length() * 255.0
	var la := _lum(a)
	var lb := _lum(b)
	return [rgb, _lab(a).distance_to(_lab(b)), (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)]


func test_tell_red_apart_from_lanterns() -> bool:
	var hot := Kit.color("hot")
	var tells := {"光る拳": hot, "奥の光る拳": Color(hot.r * 0.85, hot.g * 0.85, hot.b * 0.85)}
	for n: int in [3, 2, 1]:
		var tint := EnemyArt.tell_tint(_enemy("puncher", "count", {"count": n}), 1.0)
		tells["数え %d の拳" % n] = Color(hot.r * tint.r, hot.g * tint.g, hot.b * tint.b)
	var lanterns := {}
	for key: String in ["bg3_lantern", "bg3_glow"]:
		var c := Kit.color(key)
		lanterns[key] = c
		lanterns[key + "(拍の間)"] = c.darkened(B.BG_GLOW)
	var worst := [1e9, 1e9, 1e9]
	for vision: Array in [["普段", []], ["1 型", PROTAN], ["2 型", DEUTAN]]:
		for tn: String in tells:
			for ln: String in lanterns:
				var g := color_gap(_see(tells[tn], vision[1]), _see(lanterns[ln], vision[1]))
				ok(g[0] >= TELL_MIN_RGB and g[1] >= TELL_MIN_DE and g[2] >= TELL_MIN_RATIO,
					"%s: %s と %s が近い(RGB %.1f・ΔE %.1f・明るさの比 %.2f)" % [vision[0], tn, ln, g[0], g[1], g[2]])
				for i in 3:
					worst[i] = minf(worst[i], g[i])
	print("  予兆の赤と提灯の差の最小: RGB %.1f・ΔE %.1f・明るさの比 %.2f" % worst)
	# 0.5.1 の提灯の色は 1 型で近かった(測り方が効いているかの確かめ)
	var old := color_gap(_see(Color("#B85A3A"), PROTAN), _see(hot, PROTAN))
	ok(old[1] < TELL_MIN_DE and old[2] < TELL_MIN_RATIO, "0.5.1 の提灯は 1 型で近い: %s" % [old])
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
