# 【窓を出す】本物の GPU と本物の音の出力で画面・時計・重さを確かめる台本(テスト・smoke ではない。窓なしの gd.py からは呼ばない)。2026-12-15 の窓での確認で作った。
# Godot を --headless なしで --path <正本> --script res://tools/window_tour.gd -- --out <dir> <mode> ... と起動する。user:// は手元の本物と分けて(APPDATA)。
#   ui                         : main を立て、タイトル・設定・キー・タイミング合わせ・区域選択 1〜4・面・一時停止・窓から離れた時・結果を <out>/<名前>.png に撮る
#   run <id> <skip秒> <秒>     : 面の画面だけ(main を通さない)を bot の記録で実時間に。skip 秒までは core だけ先に回し、曲をそこから流す。
#                                最初の BURST フレームの絵を <out>/fNNNNN.png に、混ぜた音(全体の母線の後)を <out>/f.wav に書く。
#                                --write-movie は使わない(録画中も曲の位置は実時間で進むので、1 コマの書き出しが遅いと面が飛ぶ)
#   clock <id> <skip秒> <秒>   : run と同じ面を実時間(録画なし)で。フレームごとの曲の位置の動き・出力の遅れ・記録どおりに進んだか。
#                                殴られた・崩れ・構えの崩れ・速い拳の予兆・白い光が描かれた最初のコマを <out> に撮る
#   perf <秒> <id ...>         : 垂直同期を切って、面ごとにフレームの時間と描く時間(CPU・GPU)の中央値・99%・最大
# 曲と効果音の母線は最大(1.0)にする(割れの見積りが一番厳しい形)。
extends SceneTree

const B := preload("res://core/balance.gd")
const Bot := preload("res://core/bot.gd")
const Chart := preload("res://core/chart.gd")
const EnemyKinds := preload("res://core/enemy_kinds.gd")
const Main := preload("res://ui/main.gd")
const StageView := preload("res://ui/stage_view.gd")
const EnemyArt := preload("res://ui/enemy_art.gd")
const Sprites := preload("res://ui/sprites.gd")
const Result := preload("res://ui/result.gd")
const Pause := preload("res://ui/pause.gd")

const BURST := 150  # run で続けて覚えるコマの数(1280x720 で約 550 MB)
const LOOKS := ["hurt", "stagger", "broken", "tell_fast", "tell_fist", "knock"]  # clock で撮る姿

var out := ""
var args: Array = []


func _initialize() -> void:
	args = Array(OS.get_cmdline_user_args())
	var i := args.find("--out")
	out = args[i + 1]
	args = args.slice(i + 2)
	_go.call_deferred()


func _frames(n: int) -> void:
	for k in n:
		await process_frame


func _snap(name: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(out.path_join(name + ".png"))
	print("SHOT %s %dx%d window=%s" % [name, img.get_width(), img.get_height(), DisplayServer.window_get_size()])


func _shot(name: String) -> void:
	await _frames(3)
	_snap(name)


func _go() -> void:
	match args[0]:
		"ui":
			await _ui()
		"run":
			await _run(args[1], float(args[2]), float(args[3]), false)
		"clock":
			await _run(args[1], float(args[2]), float(args[3]), true)
		"perf":
			await _perf(float(args[1]), args.slice(2))
	print("TOUR_DONE")
	quit(0)


func _loud() -> void:
	Main.ensure_buses()
	for bus: String in Main.BUSES:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), 0.0)


## 全体の母線の音を録る。母線の音量は効果の後に掛かるので、母線を 0 dB にし、同じ量(MASTER_DB)を効果で下げてから録る(聞こえる音と同じ)。
func _record() -> AudioEffectRecord:
	AudioServer.set_bus_volume_db(0, 0.0)
	var amp := AudioEffectAmplify.new()
	amp.volume_db = Main.MASTER_DB
	AudioServer.add_bus_effect(0, amp)
	var rec := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, rec)
	rec.set_recording_active(true)
	return rec


# ---------- メニュー(main を通す) ----------

func _ui() -> void:
	var main: Node2D = Main.new()
	root.add_child(main)
	await _frames(30)
	await _shot("title")
	main.open_settings()
	await _shot("settings")
	main.open_keys()
	await _shot("keys")
	main.show_title()
	main.open_calib()
	await create_timer(2.0).timeout
	await _shot("calib")
	main.show_title()
	main.save.data["areas_open"] = B.AREAS  # 撮るために全部の区域を開けておく(分けた保存)
	for a in range(1, B.AREAS + 1):
		for id: String in Chart.area_ids(a):
			main.save.data["stages"][id] = {"grade": ["S", "A", "B", "C"][(a + id.length()) % 4], "perfect_rate": 0.62, "good_rate": 0.31}
	for a in range(1, B.AREAS + 1):
		main.show_area(a)
		await _shot("area%d" % a)
	main.show_area(1, "面を読めませんでした\nres://data/stages/9-9/9-9.json: 曲の長さが面の長さより短い(試しの長い字で切れを見る)")
	await _shot("area_error")
	main.start_stage("3-1")
	await create_timer(5.0).timeout
	await _shot("stage_3-1")
	main.open_pause("")
	await _shot("pause")
	main.pop()
	main.stage_view.resume()
	await create_timer(3.0).timeout
	# 本物の窓と同じ道で窓から離れた知らせを送る(直す前は一時停止が木に入らず止まったままだった)
	main.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(3)
	print("FOCUS_OUT stack=%d top_pause=%s in_tree=%s mode=%s" % [main.stack.size(), main.top() is Pause,
		main.top().is_inside_tree(), main.stage_view.mode])
	await _shot("pause_focus")
	var stage: Dictionary = main.stage_view.stage
	main._on_stage_finished(Bot.record(stage)["snapshot"]["result"])
	await create_timer(1.0).timeout
	await _shot("result")
	main.start_stage("4-b")
	var got: Dictionary = Bot.record(main.stage_view.stage, 1)
	main._on_stage_finished(got["snapshot"]["result"])
	await create_timer(1.0).timeout
	await _shot("result_boss")


# ---------- 面の画面だけ ----------

func _make(id: String, skip: float) -> Node2D:
	_loud()
	Main.register_inputs()
	var v: Node2D = StageView.new()
	v.stage_id = id
	v.stage = StageView.load_checked(id)["stage"]
	v.sheet = Sprites.load_sheet("brawler")
	v.bot_inputs = Bot.record(v.stage)["inputs"]
	root.add_child(v)
	v.apply(1.0, true, 0)
	if skip > 0.0:  # core だけ先に回し(音と絵は出さない)、曲をそこから流す
		v.music.player.stop()
		var ms := int(skip * 1000.0)
		var upto: int = v.world.tick_of(ms)
		while v._bot_pos < v.bot_inputs.size() and v.world.tick_of(int(v.bot_inputs[v._bot_pos]["song_ms"])) <= upto:
			v.world.push_input(v.bot_inputs[v._bot_pos])
			v._bot_pos += 1
		while v.world.tick < upto and v.world.state() == "playing":
			v.world.advance_to(ms)
		v.world.events()
		v.snap = v.world.snapshot()
		v.max_ms = ms
		v.music.set_fever(bool(v.snap["fever"]["active"]))
		v.music.play_from(skip)
		v._last_advance_at = Time.get_ticks_msec()
	return v


func _run(id: String, skip: float, seconds: float, clock: bool) -> void:
	var v := _make(id, skip)
	var rec_fx: AudioEffectRecord = null if clock else _record()
	if not clock:
		Engine.max_fps = 60  # 続くコマは 60 Hz の画面と同じ間隔で
	print("RUN %s driver=%s mix_rate=%d latency_ms=%.2f tick=%d" % [id, AudioServer.get_driver_name(), AudioServer.get_mix_rate(),
		AudioServer.get_output_latency() * 1000.0, v.world.tick])
	var shots := {}
	var flash_shots := 0
	var forced := false
	var imgs: Array = []
	var seen_look := {}
	var last_ms := -1
	var backs := 0
	var max_back := 0
	var deltas: Array = []
	var frames := 0
	var t0 := Time.get_ticks_msec()
	var last_seen := {}
	var end_ms := int((skip + seconds) * 1000.0)
	while v.mode != "finished" and v.mode != "no_audio" and (Time.get_ticks_msec() - t0 < seconds * 1000.0 if clock else v.max_ms < end_ms):
		await process_frame
		frames += 1
		if v.music.is_playing():
			var ms: int = v.music.song_ms()
			if last_ms >= 0:
				if ms < last_ms:
					backs += 1
					max_back = maxi(max_back, last_ms - ms)
				deltas.append(ms - last_ms)
			last_ms = ms
		for key: String in v.seen:
			if int(v.seen[key]) != int(last_seen.get(key, 0)):
				print("EV frame=%d ms=%d %s=%d" % [Engine.get_frames_drawn(), v.max_ms, key, v.seen[key]])
		last_seen = v.seen.duplicate()
		if not clock:
			if imgs.size() < BURST:  # 書き出しは遅いので、続くコマは覚えておき後で書く
				imgs.append(root.get_texture().get_image())
			continue
		# 直前に描いたコマの姿(描く時と同じ選び方)。初めての姿を撮る
		var now := Time.get_ticks_msec()
		if not forced and now - t0 > 6000:  # bot はボスの殴りを消さない(崩れが出ない)ので、崩れの絵だけ画面の側で一度出して見る
			for e: Dictionary in v.snap.get("enemies", []):
				if EnemyKinds.is_boss(e["kind"]) and e["state"] in ["idle", "walk"]:
					v.fx.staggers[int(e["id"])] = now
					v._stagger_at = now
					forced = true
					print("FORCE stagger %s" % e["kind"])
		for e: Dictionary in v.snap.get("enemies", []):
			var p: Array = EnemyArt.pick(e, v._beat_pos(), 0.0 if e["state"] != "down" else 1.0, v.fx.hurt_t(int(e["id"]), now),
				v.fx.look_of(int(e["id"]), now, v.snap["boss_phase"]))
			var key := "%s_%s" % [EnemyArt.thing_of(e), p[0]]
			var was: int = seen_look.get(key, -9)
			seen_look[key] = frames
			# 白く光っていないコマで、2 フレーム続いた姿を撮る(撮れるのは前のフレームに描いた絵なので)
			if p[0] in LOOKS and not shots.has(key) and v._lit.is_empty() and was == frames - 1:
				shots[key] = true
				_snap("%s_%s" % [id, key])
				print("LOOK %s x=%.0f frame=%d" % [key, float(e["pos"][0]), Engine.get_frames_drawn()])
		if not v._lit.is_empty() and flash_shots < 3:
			flash_shots += 1
			_snap("%s_flash%d" % [id, flash_shots])
			print("FLASH %d at=%s" % [flash_shots, v._lit.map(func(l: Array) -> String: return "%.0f" % l[3].x)])
	deltas.sort()
	var rec: Dictionary = Bot.record(v.stage)["snapshot"]
	print("CLOCK %s frames=%d fps=%.0f song_ms_delta med=%d p99=%d max=%d backs=%d max_back=%d steps_max=%d capped=%d hurts=%d rec_hurts=%d state=%s grade=%s rec_grade=%s" % [
		id, frames, frames * 1000.0 / maxf(1.0, Time.get_ticks_msec() - t0), _pct(deltas, 0.5), _pct(deltas, 0.99), _pct(deltas, 1.0), backs, max_back,
		v.steps_max, v.capped, v.snap["hurts"], rec["hurts"], v.world.state(), v.world.result.get("grade", "-"), rec["result"].get("grade", "-")])
	v.music.player.stop()
	if rec_fx != null:
		rec_fx.set_recording_active(false)
		rec_fx.get_recording().save_to_wav(out.path_join("f.wav"))
		print("WAV saved mode=%s" % v.mode)
	for k in imgs.size():
		imgs[k].save_png(out.path_join("f%05d.png" % k))


# ---------- 重さ ----------

func _perf(seconds: float, ids: Array) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for id: String in ids:
		var v := _make(id, 30.0)
		await _frames(30)
		var frame: Array = []
		var gpu: Array = []
		var cpu: Array = []
		var t := Time.get_ticks_usec()
		var end := t + int(seconds * 1000000.0)
		while Time.get_ticks_usec() < end:
			await process_frame
			var now := Time.get_ticks_usec()
			frame.append(now - t)
			t = now
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
			cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
		print("PERF %s frames=%d frame_us med=%d p99=%d max=%d gpu_ms med=%.2f p99=%.2f cpu_ms med=%.2f p99=%.2f enemies=%d" % [id, frame.size(),
			_pct(frame, 0.5), _pct(frame, 0.99), _pct(frame, 1.0), _pct(gpu, 0.5), _pct(gpu, 0.99), _pct(cpu, 0.5), _pct(cpu, 0.99), v.snap["enemies"].size()])
		v.music.player.stop()
		v.queue_free()
		await process_frame


static func _pct(a: Array, p: float) -> float:
	if a.is_empty():
		return -1.0
	var s := a.duplicate()
	s.sort()
	return s[clampi(int(ceil(p * s.size())) - 1, 0, s.size() - 1)]
