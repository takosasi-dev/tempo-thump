# 画面の色の表(art_src/palette.py の PALETTE と同じ値。tests/test_art.gd が食い違いを見る)と、メニューの画面の部品(字体・Theme・ボタン・字)。
# 写し元: knock-chain の ui/kit.gd(コミット 242bcba)。メニューの部品は parry-storm の ui/kit.gd(コミット 1c0a1b5)から。色はこのゲームの物。
extends RefCounted

const PALETTE := {
	"skin": "#E9B48A",
	"hair": "#2B2233",
	"band": "#F2E14C",
	"shirt": "#2FB5A8",
	"pants": "#3B3550",
	"glove": "#E8443A",
	"shoe": "#F4F1EA",
	"line": "#1A1420",
	"eye": "#1A1420",
	"foe_skin": "#C98E6A",
	"foe_pants": "#2E2A3A",
	"foe_shoe": "#4A4458",
	"foe_eye": "#FFF1C8",
	"hot": "#FF3B1F",
	"wood": "#B07A45",
	"wood_dark": "#7A5230",
	"puncher": "#8E5BD0",
	"puncher_fist": "#F0A040",
	"rusher": "#D9503A",
	"horn": "#F4F1EA",
	"guard": "#4F7FBF",
	"shield": "#C9D3E0",
	"drummer": "#3FA66B",
	"drum": "#C8813E",
	"drum_skin": "#EFE3C4",
	"twin_a": "#E07AB8",
	"twin_b": "#B06AE0",
	"stone": "#8A8F98",
	"stone_dark": "#5E636C",
	"iron": "#7C6A5A",
	"rust": "#B5643A",
	"rivet": "#D9D2C5",
	"oni": "#C8503C",
	"oni_dark": "#6E2A22",
	"oni_horn": "#F0E6C8",
	"king": "#5B3F8F",
	"gold": "#E0B440",
	"cape": "#8E2A4A",
	"boss_eye": "#F2E14C",
	"bg1_sky": "#1E1B33",
	"bg1_bldg": "#2B2843",
	"bg1_bldg2": "#363150",
	"bg1_win": "#7D6C45",
	"bg1_neon": "#6E3E66",
	"bg1_ground": "#25212E",
	"bg1_lamp": "#B9A472",
	"bg1_pole": "#3B3650",
	"bg2_sky": "#47354F",
	"bg2_sky_low": "#7E5648",
	"bg2_sea": "#233D47",
	"bg2_ship": "#2A2836",
	"bg2_crane": "#5F4639",
	"bg2_crate": "#5E5040",
	"bg2_ground": "#372F28",
	"bg2_rope": "#8A7C60",
	"bg3_sky": "#16152A",
	"bg3_tree": "#1E2C29",
	"bg3_shrine": "#532E2C",
	"bg3_roof": "#2A2532",
	"bg3_ground": "#2D2929",
	"bg3_lantern": "#5A3048",
	"bg3_glow": "#E0C8A0",
	"bg3_string": "#3A3040",
	"bg4_sky": "#283040",
	"bg4_cloud": "#394254",
	"bg4_city": "#1B1F2E",
	"bg4_light": "#6F7E94",
	"bg4_tank": "#463D36",
	"bg4_metal": "#535A69",
	"bg4_ground": "#2B2D35",
}


# 画面だけの色(絵の色の表 PALETTE とは別。当たりの印・字・数え)
const C_BG_FLOOR := Color(0.16, 0.14, 0.2)
const C_FLOOR_LINE := Color(1, 1, 1, 0.25)
const C_LINE := Color("#1A1420")
const C_TEXT := Color(0.96, 0.95, 0.92)
const C_DIM := Color(0.6, 0.58, 0.66)
const C_COUNT := Color("#F2E14C")
const C_ATTACK := Color("#FF5040")
const C_TIMING := {"perfect": Color("#FFD23C"), "good": Color("#5CE0D0"), "miss": Color("#9A96A6")}
const C_SHIELD := Color("#C9D3E0")
const C_FEVER := Color("#FF6FD8")
const C_HP := Color("#E8443A")
const C_HURT := Color(1.0, 0.7, 0.7)  # 被弾の絵に少し掛ける赤
const C_BG := Color(0.105, 0.094, 0.125)
const C_WARN := Color("#F2E14C")
const C_LOCK := Color(0.45, 0.43, 0.5)


static func color(key: String) -> Color:
	return Color(PALETTE[key])


const FONT := "res://assets/fonts/NotoSansJP-Subset.ttf"  # 同梱の字体(tools/subset_font.py で strings.gd の字に絞る)
static var _font: Font = null


## 画面の字体。project.godot の gui/theme/custom_font と同じ物(_draw で字を描く時に使う)。
static func font() -> Font:
	if _font == null:
		_font = load(FONT) if ResourceLoader.exists(FONT) else ThemeDB.fallback_font
	return _font


static var _theme: Theme = null


## メニューの画面の Theme: 同梱の字体と、読める大きさの既定の字の大きさ。
static func theme() -> Theme:
	if _theme == null:
		_theme = Theme.new()
		_theme.default_font = font()
		_theme.default_font_size = 26
	return _theme


## メニューの画面の土台: 1280×720 を覆う Control に Theme を付ける。bg が透明でなければ塗る。
static func fill(c: Control, bg: Color = C_BG) -> void:
	c.position = Vector2.ZERO
	c.size = Vector2(1280, 720)
	c.theme = theme()
	if bg.a > 0.0:
		var r := ColorRect.new()
		r.color = bg
		r.size = c.size
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(r)


## 縦に並べるボタンの箱。pos は左上、width は幅。
static func menu(parent: Node, pos: Vector2, width: float) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.position = pos
	box.size = Vector2(width, 0)
	box.add_theme_constant_override("separation", 12)
	parent.add_child(box)
	return box


static func button(parent: Node, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


## ゲームパッドでメニューを押せるようにする: ui_accept に A、ui_cancel に B を足す(Godot 4.7 の既定には無い)。何度呼んでも 1 つずつ。
static func add_pad_menu_keys() -> void:
	for pair: Array in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var has := InputMap.action_get_events(pair[0]).any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton and e.button_index == pair[1])
		if not has:
			var e := InputEventJoypadButton.new()
			e.button_index = pair[1]
			InputMap.action_add_event(pair[0], e)


## 動作の今のキーボードのキーの名前(無ければ "-")。
static func key_name(action: String) -> String:
	for e: InputEvent in InputMap.action_get_events(action):
		if e is InputEventKey:
			return OS.get_keycode_string((e as InputEventKey).physical_keycode)
	return "-"


## 横幅 1280 の中で揃える字。
static func label(parent: Node, text: String, pos: Vector2, font_size: int, col: Color = C_TEXT,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, width: float = 1280.0) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(width, font_size * 1.5)
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l
