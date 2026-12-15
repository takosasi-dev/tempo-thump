# 敵とボスの絵(ui/stage_view.gd の _draw_enemy・_draw_boss・背景・白く光る層)を窓なしで通す: 面 1-1(木の人形)・check(敵 6 種)・ボス面 1-b〜4-b を
# bot で進め、{種類・状態・構え・殴りの形・数え・双子の何体目・ボスの型} の組み合わせが初めて出た snapshot を面の画面に入れて描かせる。倒れた・吹き飛んだ敵も描くよう
# 倒れた時刻と殴られた時刻を入れ、白く光る層も通す。曲の頭の数秒しか流さない smoke では届かない所。
# 実行: python tools/gd.py run res://tools/boss_draw_probe.gd   描いた回数と組み合わせを印字し、SCRIPT ERROR が無く全部の型と状態を描けば BOSS_DRAW_OK。
extends SceneTree

const B := preload("res://core/balance.gd")
const Main := preload("res://ui/main.gd")
const StageView := preload("res://ui/stage_view.gd")
const Sprites := preload("res://ui/sprites.gd")
const World := preload("res://core/world.gd")
const Bot := preload("res://core/bot.gd")
const EnemyKinds := preload("res://core/enemy_kinds.gd")
const EnemyArt := preload("res://ui/enemy_art.gd")

const STAGES := ["1-1", "check", "1-b", "2-b", "3-b", "4-b"]


func _initialize() -> void:
	_run.call_deferred()


static func key_of(snap: Dictionary, e: Dictionary) -> String:
	var phase: String = snap["boss_phase"] if EnemyKinds.is_boss(e["kind"]) else ""
	return "%s/%s/%s/%s/%s/%s/%s" % [e["kind"], phase, e["state"], e["guard"], e["attack"], e["count"] != null, e["lead"]]


## 面 st を bot で通し、敵の組み合わせ(key_of)が初めて出た snapshot の列と、出た組み合わせ。
static func combo_snaps(st: Dictionary) -> Array:
	var w := World.new(st, 1)
	var bot := Bot.new(st)
	var seen := {}
	var out: Array = []
	var ms := Bot.START_MS
	var snap := w.snapshot()
	while w.state() == "playing":
		w.push_input(bot.decide(snap, ms))
		w.advance_to(ms)
		w.events()
		snap = w.snapshot()
		var fresh := false
		for e: Dictionary in snap["enemies"]:
			var k := key_of(snap, e)
			if not seen.has(k):
				seen[k] = true
				fresh = true
		if fresh:
			out.append(snap)
		ms += 17
	return [out, seen.keys()]


func _run() -> void:
	Main.register_inputs()
	Main.ensure_buses()
	var ok := true
	var phases_drawn := {}
	var anims_drawn := {}
	for id: String in STAGES:
		var v: Node2D = StageView.new()
		v.stage_id = id
		v.stage = StageView.load_checked(id)["stage"]
		v.sheet = Sprites.load_sheet("brawler")
		root.add_child(v)
		await process_frame
		v.music.player.stop()
		v.process_mode = Node.PROCESS_MODE_DISABLED  # 曲の位置で snapshot を上書きさせない(描くのは止まらない)
		var got := combo_snaps(v.stage)
		var snaps: Array = got[0]
		var before: int = v.draws
		for s: Dictionary in snaps:
			for k in 4:  # 同じ snapshot を 4 通りに: 崩れ・殴られた・どちらも無し(崩れた構え・待機)×速い拳の予兆と普段の予兆
				var now := Time.get_ticks_msec()
				for e: Dictionary in s["enemies"]:
					var eid := int(e["id"])
					v.fx.downs[eid] = now - 200  # 倒れる絵の途中
					v.fx.hits.erase(eid)
					v.fx.staggers.erase(eid)
					if k == 1 or e["state"] == "knock":
						v.fx.hits[eid] = now - 100
					if k == 0:
						v.fx.staggers[eid] = now - 100
					v.fx.flashes[eid] = now  # 白く光る層も通す
					v.fx.fast[eid] = k % 2 == 0
					var look: Dictionary = v.fx.look_of(eid, now, s["boss_phase"])
					anims_drawn["%s/%s" % [EnemyArt.thing_of(e), EnemyArt.pick(e, 0.25, 0.3, v.fx.hurt_t(eid, now), look)[0]]] = true
				v.snap = s
				v.back.queue_redraw()
				v.view.queue_redraw()
				v.flash.queue_redraw()
				v.top.queue_redraw()
				await process_frame
			if not str(s["boss_phase"]).is_empty():
				phases_drawn[s["boss_phase"]] = true
		var drawn: int = v.draws - before
		print("DRAW %s combos=%d snaps=%d drawn=%d art=%s" % [id, got[1].size(), snaps.size(), drawn, v.art.keys()])
		ok = ok and drawn >= snaps.size() * 4 and v.art.has(v.bg_name)
		if id.ends_with("-b"):
			ok = ok and v.art.has("boss_%s" % id.get_slice("-", 0)) and v.art.has("props")
		v.queue_free()
		await process_frame
	print("DRAW phases=%s" % [phases_drawn.keys()])
	print("DRAW anims=%s" % [anims_drawn.keys()])
	ok = ok and B.BOSS_FORMS.all(func(p: String) -> bool: return phases_drawn.has(p))
	for need: String in ["puncher/hurt", "boss_1/hurt", "boss_1/stagger", "boss_1/tell_fast", "boss_2/broken", "boss_2/tell_fast", "boss_4/broken"]:
		if not anims_drawn.has(need):
			print("DRAW 描いていない: ", need)
			ok = false
	if ok:
		print("BOSS_DRAW_OK")
	quit(0 if ok else 1)
