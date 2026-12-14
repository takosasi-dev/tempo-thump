# 画面の側のテスト: 入力の割り当て(§9.1、キーボードとゲームパッド)・演出(揺れ 0 でカメラが動かない・光を切ったら重ねない)・
# 同じ音を同じフレームに重ねない(共通 §4)・効果音が割れない・高さの揺らし(Phase 5)・画面のスクリプトを読める。演出には bot が 1-1 を通した時の events を流す。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const Chart := preload("res://core/chart.gd")
const Bot := preload("res://core/bot.gd")
const Fx := preload("res://ui/fx.gd")
const Sfx := preload("res://audio/sfx.gd")
const TM := preload("res://tests/test_music.gd")  # WAV を読む read_wav
const Main := preload("res://ui/main.gd")


func test_inputs_keyboard_and_pad() -> bool:
	Main.register_inputs()
	var want := {"move_left": [KEY_A, JOY_BUTTON_DPAD_LEFT], "move_right": [KEY_D, JOY_BUTTON_DPAD_RIGHT], "jump": [KEY_SPACE, JOY_BUTTON_A],
		"light": [KEY_J, JOY_BUTTON_X], "heavy": [KEY_K, JOY_BUTTON_Y], "dodge": [KEY_L, JOY_BUTTON_B], "pause": [KEY_ESCAPE, JOY_BUTTON_START]}
	for action: String in want:
		ok(InputMap.has_action(action), "動作 %s が無い" % action)
		var got: Array = []
		var axis := false
		for ev: InputEvent in InputMap.action_get_events(action):
			if ev is InputEventKey:
				got.append(ev.physical_keycode)
			elif ev is InputEventJoypadButton:
				got.append(ev.button_index)
			elif ev is InputEventJoypadMotion:
				axis = ev.axis == JOY_AXIS_LEFT_X
		eq(got, want[action], "%s の割り当て(§9.1)" % action)
		if action.begins_with("move_"):
			ok(axis, "%s は左スティックでも" % action)
	return true


## bot が 1-1 を通した events を、tick を ms にして fx に流す。毎フレームのずれと光った数を返す。
static func feed(fx: Fx) -> Dictionary:
	var st: Dictionary = Chart.load_stage("1-1")["stage"]
	var rec := Bot.record(st)
	var offsets: Array = []
	var lit := 0
	var ms := 0
	for e: Dictionary in rec["events"]:
		if e["type"] == "beat":
			ms = int(e["index"]) * 500
		fx.on_event(e, ms)
		for d in [0, 8, 16, 40, 80]:
			offsets.append(fx.offset(ms + d))
			lit += fx.flash_ids(ms + d).size()
	return {"offsets": offsets, "lit": lit}


func test_shake_zero_never_moves_camera() -> bool:
	var fx := Fx.new()
	fx.shake_scale = float(B.SHAKE_LEVELS["0"])
	var r := feed(fx)
	ok(r["offsets"].size() > 500, "フレームが流れた")
	eq(r["offsets"].filter(func(o: Vector2) -> bool: return o != Vector2.ZERO).size(), 0, "揺れ 0 でずれたフレームの数")
	var full := feed(Fx.new())
	ok(full["offsets"].any(func(o: Vector2) -> bool: return o != Vector2.ZERO), "普通の揺れではずれる(テストが空振りしていない)")
	return true


func test_flash_off_never_lights() -> bool:
	var off := Fx.new()
	off.flash_on = false
	eq(feed(off)["lit"], 0, "光を切ったら光らせない")
	ok(feed(Fx.new())["lit"] > 0, "光を入れていれば光る")
	return true


func test_sparks_by_timing() -> bool:
	var fx := Fx.new()
	fx.on_event({"type": "hit", "target": 3, "timing": "perfect", "damage": 1.5, "by": "light"}, 100)
	fx.on_event({"type": "hit", "target": 4, "timing": "miss", "damage": 0.5, "by": "heavy"}, 100)
	var s := fx.live_sparks(150)
	eq(s.map(func(x: Dictionary) -> String: return x["timing"]), ["perfect", "miss"], "当たりの印は判定ごと(FR-5)")
	eq(fx.live_sparks(100 + B.SPARK_MS).size(), 0, "消える")
	fx.on_event({"type": "judge", "action": "light", "timing": "good", "diff_ms": 60.0, "beat": 1}, 200)
	ok(fx.judge_t(210) >= 0.0, "判定の字が出る")
	eq(fx.judge_t(200 + B.JUDGE_TEXT_MS), -1.0, "判定の字は消える")
	return true


func test_sfx_same_sound_not_doubled_in_frame() -> bool:
	var s := Sfx.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	ok(s.play("hit_perfect"), "鳴る")
	ok(not s.play("hit_perfect"), "同じフレームの同じ音は鳴らさない")
	ok(s.play("dodge"), "別の音は鳴る")
	ok(not s.play("no_such_sound"), "知らない音は鳴らさず続ける")
	eq(s.played, 2, "鳴らした数")
	for n: String in Sfx.NAMES:
		ok(ResourceLoader.exists(s.dir + n + ".wav"), "%s.wav がある" % n)
	s.free()
	return true


## Phase 5: 効果音の波形の最大は割れない(−1 dBFS 未満)・音の頭は 1 ms 以内に立ち上がる(拍に合わせて鳴らす音が遅れない)。
func test_sfx_peaks_do_not_clip() -> bool:
	var limit := roundi(32767.0 * pow(10.0, -1.0 / 20.0))
	for n: String in Sfx.NAMES:
		var w := TM.read_wav("res://assets/sfx/%s.wav" % n)
		ok(not w.is_empty(), "%s.wav を 16 bit の WAV として読める" % n)
		if w.is_empty():
			continue
		var peak := 0
		var first := -1  # 最大の 1 割を超える最初のサンプル
		var data: PackedByteArray = w["data"]
		for i in w["samples"]:
			peak = maxi(peak, absi(data.decode_s16(2 * i)))
		for i in w["samples"]:
			if absi(data.decode_s16(2 * i)) > peak / 10:
				first = i
				break
		ok(peak > 0 and peak < limit, "%s の最大 %d は −1 dBFS(%d)未満" % [n, peak, limit])
		ok(first >= 0 and first * 1000.0 / w["rate"] <= 1.0 if n in ["hit_good", "hit_perfect", "hit_miss", "heavy", "swing", "count"] else true,
			"%s の頭が 1 ms 以内(%d サンプル目)" % [n, first])
	return true


## Phase 5: 繰り返す音は高さを決まった並びで揺らし、高さを渡せばその高さ。ほかの音は 1。
func test_sfx_pitch_variation() -> bool:
	var s := Sfx.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(s)
	var got: Array = []
	for i in B.SFX_PITCH_VARY.size():
		got.append(s.pitch_for("hit_good"))
	got.sort()
	var want: Array = B.SFX_PITCH_VARY.duplicate()
	want.sort()
	eq(got, want, "一巡で全部の高さを使う")
	eq(s.pitch_for("boss_phase"), 1.0, "揺らさない音は 1")
	s.play("count", 1.26)
	ok(s._voices.any(func(v: AudioStreamPlayer) -> bool: return is_equal_approx(v.pitch_scale, 1.26)), "渡した高さで鳴らす")
	s.free()
	return true


func test_scene_scripts_load() -> bool:
	for p: String in ["res://ui/main.gd", "res://ui/stage_view.gd", "res://ui/title.gd", "res://ui/area_select.gd", "res://ui/result.gd",
			"res://ui/pause.gd", "res://ui/settings.gd", "res://ui/keys_view.gd", "res://ui/calib_view.gd", "res://ui/smoke.gd"]:
		var script := load(p) as Script
		ok(script != null and script.can_instantiate(), "%s を読める(構文エラーが無い)" % p)
	return true


func test_stage_from_args_and_phase2_fx() -> bool:
	eq(Main.stage_from_args([]), "", "既定はタイトルから")
	eq(Main.stage_from_args(["--stage=check"]), "check", "--stage=")
	var fx := Fx.new()
	fx.on_event({"type": "hit", "target": 1, "timing": "perfect", "damage": 0.0, "by": "light", "guarded": true, "counter": false}, 100)
	eq(fx.live_sparks(120)[0]["guarded"], true, "構えに止められた印")
	eq(fx.counter_t(100), -1.0, "見切りの字はまだ")
	fx.on_event({"type": "dodge", "timing": "perfect", "counter": true}, 200)
	ok(fx.counter_t(220) >= 0.0, "見切りの字が出る")
	eq(fx.counter_t(200 + B.JUDGE_TEXT_MS), -1.0, "消える")
	return true
