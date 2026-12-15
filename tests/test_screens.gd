# 画面のテスト(窓なし、ui/main.gd の切り替え): タイトル → 区域選択 → 面 → 結果 → 保存・次の面が開く・ボスで区域 2 が開く・読めない面は区域選択に理由・
# 一時停止(手で・窓から離れた・パッドが抜けた)と 1 小節の数え・押したままのボタンは面に漏れない・設定がすぐ効いて保存される(音量 0 でも曲の位置は進む AC-8)・
# タイミング合わせの承認でずれが入る・キーの割り当て・どの画面も開いた時にボタンが選ばれている。写し元: parry-storm の tests/test_screens.gd(コミット 1c0a1b5)。
extends "res://tests/suite.gd"

const B := preload("res://core/balance.gd")
const S := preload("res://core/strings.gd")
const Chart := preload("res://core/chart.gd")
const Bot := preload("res://core/bot.gd")
const Main := preload("res://ui/main.gd")
const Save := preload("res://save/save_store.gd")
const Kit := preload("res://ui/kit.gd")
const Title := preload("res://ui/title.gd")
const AreaSelect := preload("res://ui/area_select.gd")
const Result := preload("res://ui/result.gd")
const Pause := preload("res://ui/pause.gd")
const Settings := preload("res://ui/settings.gd")
const CalibView := preload("res://ui/calib_view.gd")
const KeysView := preload("res://ui/keys_view.gd")
const StageView := preload("res://ui/stage_view.gd")
const World := preload("res://core/world.gd")
const Beat := preload("res://core/beat.gd")
const TW := preload("res://tests/test_world.gd")

const PATH := "user://test_screens_save.json"


func _main() -> Node2D:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
	var m: Node2D = Main.new()
	m.save_path = PATH
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	return m


func _done(m: Node2D) -> void:
	m.save.reset_keys()
	m.apply_keys()
	m.save.set_setting("music", B.DEFAULT_MUSIC)
	m.save.set_setting("sfx", B.DEFAULT_SFX)
	m.apply_settings()
	if m.stage_view != null:
		m.stage_view.music.player.stop()
	m.free()
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)


## 面を bot の記録の結果で済ませる(曲を実時間で流さない。実時間の通しは smoke)。
func _finish_with_bot(m: Node2D) -> void:
	var rec := Bot.record(m.stage_view.stage)
	m.stage_view.finished.emit(rec["snapshot"]["result"])


func test_title_area_stage_result_saved() -> bool:
	var m := _main()
	ok(m.screen is Title, "最初はタイトル")
	ok(m.screen.first.has_focus(), "タイトルではじめるが選ばれている")
	m.screen.first.pressed.emit()
	ok(m.screen is AreaSelect, "はじめる → 区域選択")
	eq(m.screen.stage_buttons.size(), 4, "区域 1 の面 3 とボス 1")
	ok(m.screen.stage_buttons[0].has_focus(), "1-1 が選ばれている")
	eq(m.screen.stage_buttons.map(func(b: Button) -> bool: return b.disabled), [false, true, true, true], "最初は 1-1 だけ押せる")
	ok(m.screen.area_buttons[1].disabled, "区域 2 はまだ")
	m.screen.stage_buttons[0].pressed.emit()
	ok(m.screen is StageView and m.stage_view.stage_id == "1-1", "1-1 が始まる")
	_finish_with_bot(m)
	ok(m.screen is Result, "済むと結果の画面")
	if m.screen is Result:
		eq(m.screen.info["id"], "1-1", "結果の面")
		ok(m.screen.info["rec"]["new_best"], "初めては最高")
		ok(m.screen.first.disabled, "出た直後は決定を受けない")
		m.screen.enable()
		eq(m.screen.first.text, S.NEXT, "次の面が選ばれている")
		ok(m.screen.first.has_focus(), "次の面にフォーカス")
	var disk: Variant = Save.parse(FileAccess.get_file_as_string(PATH))
	ok(disk is Dictionary and disk["stages"].has("1-1"), "1-1 の記録が保存された")
	m.screen.first.pressed.emit()
	ok(m.screen is StageView and m.stage_view.stage_id == "1-2", "次の面 → 1-2")
	m.show_area(1)
	ok(m.screen.stage_buttons[0].text.contains(disk["stages"]["1-1"]["grade"]), "区域選択に最高が出る: " + m.screen.stage_buttons[0].text)
	ok(not m.screen.stage_buttons[1].disabled and m.screen.stage_buttons[1].has_focus(), "1-2 が開いて選ばれている")
	_done(m)
	return true


func test_boss_clear_opens_area_2() -> bool:
	var m := _main()
	m.start_stage("1-b")
	ok(m.screen is StageView, "ボス面")
	_finish_with_bot(m)
	ok(m.screen is Result, "ボスの結果")
	if m.screen is Result:
		eq(m.screen.info["rec"]["opened_area"], 2, "区域 2 が開いた")
		m.screen.enable()
		eq([m.screen.first.text, m.screen.info["next_id"]], [S.NEXT, "2-1"], "ボスの後の次の面は区域 2 の最初")
	eq(m.save.areas_open(), 2, "保存の区域")
	m.show_area(1)
	ok(not m.screen.area_buttons[1].disabled and m.screen.area_buttons[1].text == S.AREA_TAB % 2, "区域 2 の札を押せる")
	_done(m)
	return true


func test_unreadable_stage_goes_back_with_reason() -> bool:
	var m := _main()
	m.start_stage("1-9")
	ok(m.screen is AreaSelect, "区域選択へ戻る")
	ok(m.screen.error.begins_with(S.STAGE_ERROR), "理由を出す: " + m.screen.error)
	_done(m)
	return true


func test_pause_manual_focus_out_pad_out_and_count_in() -> bool:
	var m := _main()
	m.start_stage("1-1")
	var v: Node2D = m.stage_view
	v.pause_requested.emit()
	ok(m.top() is Pause, "一時停止の画面")
	eq(v.mode, "paused", "面は止まる")
	ok(not v.music.is_playing(), "曲も止める(§3 非スコープ: 一時停止の間は流さない)")
	eq(v.process_mode, Node.PROCESS_MODE_DISABLED, "面の処理も止まる")
	ok(v.visible, "面は見せたまま")
	ok(m.top().first.has_focus(), "続けるが選ばれている")
	m.top().chose.emit("resume", null)
	ok(m.stack.is_empty() and v.mode == "count_in", "続ける → 数え")
	ok(v.music.is_playing(), "数えの間は曲を流す")
	m.open_pause(S.PAUSE_FOCUS)  # 窓から離れた知らせは後回しでこれを呼ぶ(下の test_focus_out_via_propagate_keeps_pause_in_tree、通しは smoke)
	ok(m.top() is Pause and m.top().reason == S.PAUSE_FOCUS, "窓から離れると止まる(数えの間も)")
	m._on_joy(0, false)
	eq(m.stack.size(), 1, "止まっている時に重ねない")
	m.top().chose.emit("resume", null)
	m._on_joy(0, false)
	ok(m.top() is Pause and m.top().reason == S.PAUSE_PAD, "パッドが抜けると止まる")
	m.top().chose.emit("retry", null)
	ok(m.screen is StageView and m.stack.is_empty() and m.stage_view.world.tick == -1, "最初からやり直す")
	m.show_title()
	m.open_pause(S.PAUSE_FOCUS)
	ok(m.stack.is_empty(), "面の外では止めない")
	_done(m)
	return true


## 本物の窓では、窓から離れた知らせは propagate_notification で来る。その間 main は子を足せない(add_child が失敗し、面が止まったまま一時停止が
## 木に入らず Esc も効かなかった。兄弟の TrickTrail で 2026-12-15 に窓で見つけた)。知らせの中では一時停止を後回しにし、止まったのに画面に一時停止が無い形にしない。
func test_focus_out_via_propagate_keeps_pause_in_tree() -> bool:
	var m := _main()
	m.start_stage("1-1")
	m.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	ok(m.stack.all(func(n: Node) -> bool: return n.is_inside_tree()), "重ねた画面は全部木の中")
	ok(m.stage_view.mode == "play" or (m.top() is Pause and m.top().is_inside_tree()), "面が止まるなら一時停止が見えている")
	_done(m)
	return true


func test_count_in_rewinds_one_bar_and_waits() -> bool:
	var m := _main()
	m.start_stage("1-1")
	var v: Node2D = m.stage_view
	v.max_ms = 5300  # 拍 10.6 で止めた(120 BPM)
	v.pause()
	v.resume()
	eq(v._count_until, 5500.0, "次の拍の頭(拍 11)まで数える")
	var pos: float = v.music.player.get_playback_position()
	ok(pos >= 3.4 and pos < 3.7, "その 4 拍前(3500 ms)から曲を流す: %.3f" % pos)
	_done(m)
	return true


## 殴る拍の +20 ms で止めて続けても、曲が止めた所を越えた所で入力が返るので、窓の残りで避けられる(数えの間は core も入力も止まる)。
func test_pause_inside_attack_window_can_still_dodge() -> bool:
	var st := TW.stage_of([{"bar": 1, "enemies": [{"kind": "puncher", "x": 480}]}])
	var p: int = TW.of_type(TW.run(World.new(st, 1), [], 2400), "enemy_attack")[0]["beat"]
	var pm := int(Beat.beat_ms(p, 120, 0))
	for dodge: bool in [false, true]:
		var m := _main()
		m.start_stage("1-1")
		var v: Node2D = m.stage_view
		v.stage = st
		v.world = World.new(st, 1)
		TW.run(v.world, [], pm + 20)
		v.max_ms = pm + 20
		v.pause()
		v.resume()
		v.count_step(pm - 400)
		eq(v.mode, "count_in", "止めた所の手前は数え")
		var t: int = v.world.tick
		v.count_step(pm + 10)
		eq(v.world.tick, t, "数えの間は core が進まない")
		v.count_step(pm + 25)
		eq(v.mode, "play", "止めた所を越えたら入力が返る")
		ok(v.count_n == 1, "数えの字は拍の頭まで出したまま")
		var evs := TW.run(v.world, [TW.press("dodge" if dodge else "", pm + 25)], pm + 400)
		eq(TW.of_type(evs, "hurt").size(), 0 if dodge else 1, "避ければ当たらない(%s)" % dodge)
		_done(m)
	return true


## 押したままのボタン(面を始めた決定・一時停止を閉じた B)は、離すまで面に効かない。
func test_held_button_does_not_leak_into_stage() -> bool:
	var m := _main()
	Input.action_press("jump")
	m.start_stage("1-1")
	var v: Node2D = m.stage_view
	ok(v._blocked.has("jump"), "始めた時に押したままの跳ぶは数えない")
	ok(not v._pressed("jump"), "押したままでは跳ばない")
	Input.action_release("jump")
	ok(not v._pressed("jump"), "離した所では跳ばない")
	ok(not v._blocked.has("jump"), "離すと解ける(次の押しは数える。押し直しは input_probe が生の入力で通す)")
	_done(m)
	return true


func test_settings_apply_now_and_save() -> bool:
	var m := _main()
	m.start_stage("1-1")
	m.open_pause("")
	m.top().chose.emit("settings", null)
	var s: Node = m.top()
	ok(s is Settings, "一時停止から設定")
	ok(s.music.has_focus(), "曲の音量が選ばれている")
	s.shake.pressed.emit()
	eq(m.save.settings()["shake"], "half", "揺れ: 普通 → 半分")
	eq(m.stage_view.fx.shake_scale, 0.5, "面の揺れにすぐ効く")
	s.shake.pressed.emit()
	eq(m.stage_view.fx.shake_scale, 0.0, "なし")
	s.flash.button_pressed = false
	eq(m.stage_view.fx.flash_on, false, "白い光を切るとすぐ効く")
	s.offset.value = -35
	eq(m.stage_view.world.beat.judge_offset_ms, -35, "判定のずれがすぐ効く(押した位置にだけ足す)")
	s.music.value = 0.0
	ok(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "曲の音量 0 で消える")
	s.sfx.value = 0.5
	var sfx_bus := AudioServer.get_bus_index("SFX")
	ok(not AudioServer.is_bus_mute(sfx_bus) and absf(AudioServer.get_bus_volume_db(sfx_bus) - linear_to_db(0.5)) < 0.01, "効果音 0.5")
	var disk: Dictionary = Save.parse(FileAccess.get_file_as_string(PATH))
	eq(disk["settings"], {"music": 0.0, "sfx": 0.5, "shake": "0", "flash": false}, "保存された")
	eq(int(disk["offset_ms"]), -35, "ずれが保存された")
	s.chose.emit("back", null)
	ok(m.top() is Pause and m.top().visible and m.top().first.has_focus(), "設定から一時停止へ戻る")
	_done(m)
	return true


## AC-8: 曲の音量 0 でも曲は鳴り続け(母線を消すだけ)、曲の位置が進んで拍と数えの events が出る。
func test_ac8_music_volume_zero_keeps_clock() -> bool:
	var m := _main()
	m.save.set_setting("music", 0.0)
	m.apply_settings()
	m.start_stage("1-1")
	var v: Node2D = m.stage_view
	OS.delay_msec(700)
	v._process(0.0)
	ok(v.music.is_playing(), "曲は鳴り続ける")
	ok(v.world.tick > 0, "曲の位置で core が進む: tick %d" % v.world.tick)
	ok(int(v.seen.get("beat", 0)) >= 1, "拍の event が出る")
	_done(m)
	return true


## 決定 2(Phase 5): タイトルとメニューの曲。メニューの画面の間を移っても頭から鳴り直さず、面に入ると止まり(区域の曲)、結果で頭から。
## タイミング合わせ(自分の曲を鳴らす)の間は止めた所で待つ。曲の母線で鳴らす(曲の音量 0 で消える)。
func test_menu_music_runs_across_menus() -> bool:
	var m := _main()
	var mm: AudioStreamPlayer = m.menu_music
	ok(mm.stream is AudioStreamWAV and mm.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "曲を読み、繰り返す設定")
	eq(mm.bus, &"Music", "曲の母線")
	ok(mm.playing and m.menu_started == 1, "タイトルで鳴る")
	m.screen.first.pressed.emit()
	ok(m.screen is AreaSelect and mm.playing and m.menu_started == 1, "区域選択へ移っても頭から鳴り直さない")
	m.show_title()
	m.open_settings()
	m.open_keys()
	ok(mm.playing and m.menu_started == 1, "タイトル → 設定 → キーの割り当てでも鳴り続ける")
	m.pop()
	m.open_calib()
	ok(not mm.playing and mm.stream_paused, "タイミング合わせの間は止めて待つ")
	m.pop()
	ok(mm.playing and not mm.stream_paused and m.menu_started == 1, "設定へ戻ると続きから")
	m.start_stage("1-1")
	ok(not mm.playing, "面に入ると止まる")
	m.open_pause("")
	m.top().chose.emit("settings", null)
	ok(not mm.playing, "一時停止から設定に入っても鳴らさない(面の曲も止めたまま)")
	m.start_stage("1-1")
	_finish_with_bot(m)
	ok(m.screen is Result and mm.playing and m.menu_started == 2, "結果の画面で頭から")
	m.save.set_setting("music", 0.0)
	m.apply_settings()
	ok(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "曲の音量 0 でメニューの曲も消える")
	_done(m)
	return true


## メニューの曲は終わりの手前から鳴らすと、止まらずに頭へ戻る(取り込みは QOA。窓なしの音の出口でも再生の位置は進む)。
func test_menu_music_wraps_around() -> bool:
	var m := _main()
	var mm: AudioStreamPlayer = m.menu_music
	var len: float = mm.stream.get_length()
	mm.play(len - 0.3)
	var t0 := mm.get_playback_position()
	OS.delay_msec(700)
	var t1 := mm.get_playback_position()
	ok(mm.playing, "終わりを過ぎても鳴っている")
	ok(t0 > len - 1.0 and t1 < 1.0, "頭の近くへ戻った(%.2f → %.2f 秒、1 周 %.2f 秒)" % [t0, t1, len])
	_done(m)
	return true


## 決定 1(Phase 5): 前の版の形の save.json(settings に曲の音量が無い)で起動しても退避せず、曲の音量は既定で埋まり、ほかの値は残る。
func test_old_save_without_music_fills_default() -> bool:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string('{"version": 1, "areas_open": 2, "offset_ms": 15, "stages": {}, "settings": {"sfx": 0.3, "shake": "half", "flash": false}, "keymap": {}}')
	f.close()
	var m: Node2D = Main.new()
	m.save_path = PATH
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	ok(not m.save.broken, "退避しない")
	eq(m.save.settings(), {"music": B.DEFAULT_MUSIC, "sfx": 0.3, "shake": "half", "flash": false}, "曲の音量は既定・ほかは残る")
	eq([m.save.areas_open(), m.save.offset()], [2, 15], "前の記録とずれは残る")
	var i := AudioServer.get_bus_index("Music")
	ok(not AudioServer.is_bus_mute(i) and absf(AudioServer.get_bus_volume_db(i) - linear_to_db(B.DEFAULT_MUSIC)) < 0.01, "曲の母線は既定の音量")
	_done(m)
	return true


## 設定の画面(曲と効果音の 2 行・揺れ・光・ずれ)が 1280×720 に収まり、行の並びが下の注意書きとボタンに重ならない。
func test_settings_fit_on_screen() -> bool:
	var m := _main()
	m.open_settings()
	var s: Node = m.top()
	var grid: GridContainer = null
	var box: VBoxContainer = null
	for c: Node in s.get_children():
		if c is GridContainer:
			grid = c
		elif c is VBoxContainer:
			box = c
	ok(grid != null and box != null, "行の並びとボタンの箱がある")
	if grid != null and box != null:
		var grid_end := grid.position.y + grid.get_combined_minimum_size().y
		var box_end := box.position.y + box.get_combined_minimum_size().y
		ok(grid_end <= Settings.NOTE_Y, "行の並びは注意書きより上(%.0f px)" % grid_end)
		ok(grid.position.x + grid.get_combined_minimum_size().x <= 1280.0, "行の並びは横に収まる")
		ok(box.position.y >= Settings.NOTE_Y + 30.0 and box_end <= 720.0, "ボタンは注意書きの下で画面に収まる(%.0f px)" % box_end)
	_done(m)
	return true


func test_calib_approve_sets_offset() -> bool:
	var m := _main()
	m.open_settings()
	m.top().chose.emit("calib", null)
	ok(m.top() is CalibView, "設定からタイミング合わせ")
	ok(m.top().first.has_focus(), "もどるが選ばれている(測っている間)")
	m.top().chose.emit("back", null)
	eq(m.save.offset(), 0, "もどるだけなら変えない")
	m.top().chose.emit("calib", null)
	m.top().chose.emit("approve", -40)
	eq(m.save.offset(), -40, "承認するとずれが入る(FR-14)")
	ok(m.top() is Settings, "設定へ戻る")
	eq(int(m.top().offset.value), -40, "設定のつまみも −40")
	m.top().chose.emit("back", null)
	ok(m.screen is Title and m.stack.is_empty() and m.screen.first.has_focus(), "設定からタイトルへ")
	_done(m)
	return true


func test_calib_suggests_from_presses() -> bool:
	var m := _main()
	m.open_settings()
	m.top().chose.emit("calib", null)
	var c: Node = m.top()
	c.current_offset = 10
	c.start()
	for k in range(1, B.CALIB_PRESSES + 1):  # どの押しも拍 + 30 ms(今のずれ +10 を足して +40)
		c.calib.press(int(k * 500 + 30))
	c._finish()
	eq(c.suggestion, -30, "提案 = 今のずれ + (−中央値)= 10 − 40")
	ok(c.first.text == S.CALIB_APPROVE and c.first.has_focus(), "このずれにするが選ばれている")
	_done(m)
	return true


## キーの割り当ての動作の行は、字の左右に 12 px の隙間がある(選んだ行の枠が最初の字に掛かっていた。2026-12-15 に窓で見た)。
func test_key_rows_have_side_padding() -> bool:
	var m := _main()
	m.open_keys()
	var k: Node = m.top()
	for a: String in k.rows:
		for st: String in ["normal", "focus", "hover"]:
			var sb: StyleBox = k.rows[a].get_theme_stylebox(st)
			ok(sb.content_margin_left >= 12 and sb.content_margin_right >= 12, "%s の %s の隙間 %d・%d" % [a, st, sb.content_margin_left, sb.content_margin_right])
	_done(m)
	return true


## 画面から渡す押しの位置は、曲の位置が戻ったフレームでも前のフレームより戻らない(窓で最大 11 ms 戻った。2026-12-15)。
func test_press_position_never_goes_back() -> bool:
	Main.register_inputs()
	var v: Node2D = StageView.new()
	var got: Array = []
	for ms: int in [1000, 989, 1005, 1005, 994, 2000]:
		got.append(v.press_input(ms)["song_ms"])
	eq(got, [1000, 1000, 1005, 1005, 1005, 2000], "押しの位置は単調")
	for n: Node in [v.back, v.view, v.flash, v.top]:
		n.free()
	v.free()
	return true


func test_key_rebind_applies_to_input_map() -> bool:
	var m := _main()
	m.open_settings()
	m.top().chose.emit("keys", null)
	var k: Node = m.top()
	ok(k is KeysView, "設定からキーの割り当て")
	ok(k.rows["move_left"].has_focus(), "最初の動作が選ばれている")
	k._wait("light")
	var e := InputEventKey.new()
	e.physical_keycode = KEY_U
	e.pressed = true
	k._input(e)
	eq(m.save.keymap(), {"light": KEY_U}, "保存された")
	eq(Kit.key_name("light"), OS.get_keycode_string(KEY_U), "InputMap のキーが替わる")
	ok(InputMap.action_get_events("light").any(func(ev: InputEvent) -> bool: return ev is InputEventJoypadButton), "パッドはそのまま")
	k._wait("jump")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	k._input(esc)
	eq(Kit.key_name("jump"), OS.get_keycode_string(KEY_SPACE), "Esc でやめると変えない")
	m.save.reset_keys()
	m.apply_keys()
	eq(Kit.key_name("light"), OS.get_keycode_string(KEY_J), "初期に戻す")
	ok(InputMap.has_action("pause") and InputMap.has_action("dodge"), "初期に戻しても動作が全部ある")
	_done(m)
	return true


func test_pad_a_and_b_drive_menus() -> bool:
	var m := _main()
	ok(InputMap.action_get_events("ui_accept").any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton and e.button_index == JOY_BUTTON_A), "ui_accept にパッドの A")
	ok(InputMap.action_get_events("ui_cancel").any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton and e.button_index == JOY_BUTTON_B), "ui_cancel にパッドの B")
	Kit.add_pad_menu_keys()
	eq(InputMap.action_get_events("ui_accept").filter(func(e: InputEvent) -> bool: return e is InputEventJoypadButton).size(), 1, "何度足しても 1 つ")
	_done(m)
	return true
