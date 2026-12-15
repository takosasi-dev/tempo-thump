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


## Phase 5 の残り: 曲の拍の頭に効果音を重ねても割れない(−1 dBFS 未満)。全部の面の曲(base と fever を両方鳴らす)の全部の拍の頭に、
## 作り直した 8 音と、同じ拍で重なりうる組を頭をそろえて足す。音量の設定は両方最大(1.0)、効果音は SFX_VOLUME_DB、全体は Main.MASTER_DB。
## 曲は 22050 Hz なので 1 つのサンプルを 2 回使う。高さの揺らし(±6%)は最大の値をほとんど変えないので 1 で見る。
const MIX_SETS := [["hit_good"], ["hit_perfect"], ["hit_miss"], ["heavy"], ["dodge"], ["swing"], ["hurt"], ["down"],
	["heavy", "swing", "count", "clang"], ["hit_perfect", "swing", "count", "hurt"], ["dodge", "counter", "swing", "count"],
	["hit_perfect", "fever_start", "swing", "count"], ["heavy", "down", "swing", "count"],
	["heavy", "clang", "swing", "count", "boss_phase", "fever_start"]]  # 小節の頭(ボスの型・フィーバー)に殴りが重なる
const MIX_BLOCK := 256


func test_sfx_over_music_beats_do_not_clip() -> bool:
	Main.ensure_buses()
	eq(AudioServer.get_bus_volume_db(0), Main.MASTER_DB, "全体の母線は MASTER_DB に下げてある")
	var limit := db_to_linear(-1.0)
	var sets: Array = []  # [名前, 足した波形(44100 Hz、SFX_VOLUME_DB を掛けた), ブロックごとの最大]
	for names: Array in MIX_SETS:
		var s := PackedFloat32Array()
		for n: String in names:
			var w := TM.read_wav("res://assets/sfx/%s.wav" % n)
			eq(w.get("rate", 0), 44100, "%s.wav は 44100 Hz" % n)
			if s.size() < w["samples"]:
				s.resize(w["samples"])
			for i in w["samples"]:
				s[i] += w["data"].decode_s16(2 * i) / 32768.0 * db_to_linear(B.SFX_VOLUME_DB)
		var bmax := PackedFloat32Array()
		bmax.resize(ceili(s.size() / float(MIX_BLOCK)))
		for i in s.size():
			bmax[i / MIX_BLOCK] = maxf(bmax[i / MIX_BLOCK], absf(s[i]))
		sets.append(["+".join(names), s, bmax])
	var songs: Array = []  # [面, base + fever(22050 Hz), ブロック(128)ごとの最大, 拍の秒, offset 秒]
	for id: String in Chart.list_ids():
		var st: Dictionary = Chart.load_stage(id)["stage"]
		var dir := Chart.path_of(id).get_base_dir()
		var base := TM.read_wav(dir.path_join(st["music"]["base"]))
		var fever := TM.read_wav(dir.path_join(st["music"]["fever"])) if st["music"].has("fever") else {}
		ok(not base.is_empty() and base["rate"] * 2 == 44100, "%s の曲は 22050 Hz の WAV" % id)
		if base.is_empty():
			continue
		var m := PackedFloat32Array()
		m.resize(base["samples"])
		for i in base["samples"]:
			m[i] = (base["data"].decode_s16(2 * i) + (fever["data"].decode_s16(2 * i) if not fever.is_empty() else 0)) / 32768.0
		var mmax := PackedFloat32Array()
		mmax.resize(ceili(m.size() / float(MIX_BLOCK / 2)) + 1)
		for i in m.size():
			mmax[i / (MIX_BLOCK / 2)] = maxf(mmax[i / (MIX_BLOCK / 2)], absf(m[i]))
		songs.append([id, m, mmax, 60.0 / float(st["bpm"]), float(st.get("offset_ms", 0)) / 1000.0])
	var got := mix_worst(songs, sets, db_to_linear(Main.MASTER_DB), limit)
	print("  拍の頭に効果音を重ねた最大(全体 %.0f dB): %.3f(%.1f dBFS、%s)・見積りの最大 %.3f・サンプルで足したブロック %d" %
		[Main.MASTER_DB, got[2], linear_to_db(maxf(got[2], 1e-6)), got[4], got[0], got[3]])
	ok(got[2] < limit, "拍の頭に効果音を重ねると割れる: %.3f(%s)" % [got[2], got[4]])
	# 全体を下げなければ割れる(0.5.1 の形。測り方が効いているかの確かめ)
	var flat := mix_worst(songs, sets.slice(8, 9), 1.0, limit)  # 強い殴り+崩し+敵の殴り+数えの組だけ(全部の組だと遅い)
	print("  全体 0 dB なら: サンプルで足した最大 %.3f(%.1f dBFS、%s)" % [flat[2], linear_to_db(flat[2]), flat[4]])
	ok(flat[2] >= 1.0, "全体 0 dB なら割れるはず: %.3f" % flat[2])
	return true


## 全部の面の全部の拍の頭に、効果音の組を頭をそろえて足す(全体の音量 master を曲と効果音の両方に掛ける。曲と効果音の設定は 1.0)。
## [ブロックの見積りの最大, その場所, サンプルで足した最大, サンプルで足したブロックの数, その場所]。見積り(曲のブロックの最大 + 効果音のブロックの最大)が
## limit の 9 割に届くブロックだけサンプルごとに足す(見積りが limit に届かないブロックは割れようがないので、サンプルで足した最大 < limit なら全部 < limit)。
static func mix_worst(songs: Array, sets: Array, master: float, limit: float) -> Array:
	var bound := 0.0
	var bound_at := ""
	var worst := 0.0
	var worst_at := ""
	var exact := 0
	var half := MIX_BLOCK / 2
	for song: Array in songs:
		var m: PackedFloat32Array = song[1]
		var mmax: PackedFloat32Array = song[2]
		var beats := floori((m.size() / 22050.0 - song[4]) / song[3])
		for b in beats:
			var h := roundi((song[4] + b * song[3]) * 44100.0)  # 拍の頭(44100 Hz のサンプル)
			for mix_set: Array in sets:
				if b % 4 != 0 and ("boss_phase" in mix_set[0] or "fever_start" in mix_set[0]):
					continue  # ボスの型とフィーバーの始まりは小節の頭(拍 0・4・8…)にだけ鳴る
				var s: PackedFloat32Array = mix_set[1]
				var bmax: PackedFloat32Array = mix_set[2]
				for j in bmax.size():
					var a := (h + j * MIX_BLOCK) / 2 / half  # 曲のブロック(このブロックは曲のブロック 2 つにまたがりうる)
					if a + 1 >= mmax.size():
						break
					var est := (maxf(mmax[a], mmax[a + 1]) + bmax[j]) * master
					if est > bound:
						bound = est
						bound_at = "%s の拍 %d に %s" % [song[0], b, mix_set[0]]
					if est < limit * 0.9:
						continue
					exact += 1
					for k in MIX_BLOCK:
						var i := j * MIX_BLOCK + k
						var mi := (h + i) / 2
						if i >= s.size() or mi >= m.size():
							break
						var v := absf(m[mi] + s[i]) * master
						if v > worst:
							worst = v
							worst_at = "%s の拍 %d に %s" % [song[0], b, mix_set[0]]
	return [bound, bound_at, worst, exact, worst_at]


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
