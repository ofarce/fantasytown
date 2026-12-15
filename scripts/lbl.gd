class_name Lbl
extends RefCounted
## Étiquette 2D (Control) accrochée à un point 3D : bulles, noms, barres de vie, stocks, textes flottants.
## Même charte que l'interface (registre.gd) : papier, encre brune, chiffres à la plume.

static var all: Array = []
static var layer: Control

var anchor: Node3D
var ctrl: Control
var show := true
var label: Label
var fill: ColorRect
var kind := ""
## n'apparaît que touche Alt enfoncée (bulles des héros)
var alt_only := false
var sig := ""

static func _sb(bg: Color, border: Color, bw: int, radius: int, pad: Vector2 = Vector2(8, 3)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	return s

static func _attach(parent: Node3D, y: float, ctrl: Control, kind: String) -> Lbl:
	var l := Lbl.new()
	l.anchor = Node3D.new()
	l.anchor.position.y = y
	parent.add_child(l.anchor)
	l.ctrl = ctrl
	l.kind = kind
	ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl.visible = false
	layer.add_child(ctrl)
	all.append(l)
	return l

static func bubble(parent: Node3D, y: float) -> Lbl:
	var p := PanelContainer.new()
	var lb := Label.new()
	lb.add_theme_font_override("font", Registre.txt)
	lb.add_theme_font_size_override("font_size", 16)
	lb.add_theme_color_override("font_color", Registre.ENCRE)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(lb)
	var l := _attach(parent, y, p, "bub")
	l.label = lb
	l.show = false
	l.set_style("")
	return l

func set_style(cls: String) -> void:
	var bg := Color("#fdf7e6")
	if cls == "sad": bg = Color("#dbe2e8")
	elif cls == "win": bg = Color("#fae6a2")
	elif cls == "herald": bg = Color("#f8dcbc")
	ctrl.add_theme_stylebox_override("panel", _sb(bg, Registre.ENCRE, 2, 8, Vector2(9, 1)))
	if cls == "herald":
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 300
		label.add_theme_font_size_override("font_size", 17)
	else:
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.custom_minimum_size.x = 0
		label.add_theme_font_size_override("font_size", 16)

func say(text: String, cls: String = "") -> void:
	label.text = text
	set_style(cls)
	show = true
	ctrl.reset_size()

static func tag(parent: Node3D, y: float, text: String) -> Lbl:
	var lb := Label.new()
	lb.text = text
	lb.add_theme_font_override("font", Registre.txt)
	lb.add_theme_font_size_override("font_size", 15)
	lb.add_theme_color_override("font_color", Color("#fff6e0"))
	lb.add_theme_color_override("font_outline_color", Color("#24170f"))
	lb.add_theme_constant_override("outline_size", 5)
	var l := _attach(parent, y, lb, "tag")
	l.label = lb
	return l

func set_text(t: String) -> void:
	label.text = t
	ctrl.reset_size()

## Jauge tracée à l'encre, comme celles de l'interface.
static func hp_bar(parent: Node3D, y: float, big: bool = false) -> Lbl:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(92, 11) if big else Vector2(48, 9)
	p.size = p.custom_minimum_size
	p.add_theme_stylebox_override("panel", _sb(Color("#e9dab5"), Registre.ENCRE, 2, 3, Vector2.ZERO))
	var f := ColorRect.new()
	f.color = HP_COL[0]
	f.position = Vector2(2, 2)
	f.size = p.size - Vector2(4, 4)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(f)
	var l := _attach(parent, y, p, "hp")
	l.fill = f
	return l

const HP_COL := [Color("#55a03c"), Color("#e0a020"), Registre.ROUGE]

func set_hp(r: float) -> void:
	r = clampf(r, 0, 1)
	fill.size.x = (ctrl.size.x - 4) * r
	fill.color = HP_COL[0] if r > 0.5 else (HP_COL[1] if r > 0.25 else HP_COL[2])

static func stock(parent: Node3D, y: float) -> Lbl:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	return _attach(parent, y, v, "stock")

## fond et encre : le rouge est réservé à ce qui bloque, l'ocre à ce qui sature
const STOCK_COL := {"no": ["#fbe0d4", "#b3261a"], "away": ["#f8e2a6", "#33241c"], "ok": ["#f5eacf", "#33241c"], "": ["#f5eacf", "#33241c"]}
static var _tail: RegEx
const RES_COL := {"stone": "#c8c4b8", "wood": "#9a6434", "ore": "#4a4650", "ing": "#d8dce6", "orge": "#e8c04a", "beer": "#f5a623", "food": "#6fae3a",
	"plank": "#d8a860", "mandra": "#8a5aa0", "ess": "#9a5aff", "wax": "#f2c040", "candle": "#fff6dc"}

## Sépare le libellé du nombre final : « Lingots 0/12 » → [« Lingots », « 0/12 »].
static func _split(text: String) -> Array:
	if _tail == null:
		_tail = RegEx.create_from_string("^(.*?\\D)(\\d+(?:/\\d+)?(?: %)?)$")
	var m := _tail.search(text)
	return [m.get_string(1).strip_edges(), m.get_string(2)] if m != null else [text, ""]

static func _text(s: String, font: Font, size: int, col: Color) -> Label:
	var lb := Label.new()
	lb.text = s
	lb.add_theme_font_override("font", font)
	lb.add_theme_font_size_override("font_size", size)
	lb.add_theme_color_override("font_color", col)
	return lb

## rows : liste de [texte, classe, ressource]
func set_rows(rows: Array) -> void:
	var s := str(rows)
	if s == sig:
		return
	sig = s
	Gfx.clear_children(ctrl)
	for r in rows:
		var c: Array = STOCK_COL.get(r[1], STOCK_COL[""])
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", _sb(Color(c[0]), Color(c[1]), 2, 4, Vector2(7, 0)))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 5)
		if r.size() > 2 and r[2] != "":
			var sw := ColorRect.new()
			sw.color = Color(RES_COL[r[2]])
			sw.custom_minimum_size = Vector2(10, 10)
			sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(sw)
		var parts := _split(r[0])
		h.add_child(_text(parts[0], Registre.txt, 14, Color(c[1])))
		if parts[1] != "":
			h.add_child(_text(parts[1], Registre.num, 16, Color(c[1])))
		p.add_child(h)
		ctrl.add_child(p)
	ctrl.reset_size()

const FL_COL := {"": ["#ffd873", "#33200f"], "w": ["#fff6e0", "#33241c"], "g": ["#c3ea9c", "#1f3a14"], "r": ["#ffa48f", "#5a120c"], "lvl": ["#ffe38a", "#3d2a66"]}

## Texte flottant qui monte et s'efface.
static func float_text(pos: Vector3, text: String, cls: String = "") -> void:
	var root: Node3D = G.world
	var a := Node3D.new()
	a.position = pos
	root.add_child(a)
	var lb := Label.new()
	lb.text = text
	var c: Array = FL_COL.get(cls, FL_COL[""])
	lb.add_theme_font_override("font", Registre.num)
	lb.add_theme_font_size_override("font_size", 26 if cls == "lvl" else 22)
	lb.add_theme_color_override("font_color", Color(c[0]))
	lb.add_theme_color_override("font_outline_color", Color(c[1]))
	lb.add_theme_constant_override("outline_size", 6)
	var l := Lbl.new()
	l.anchor = a
	l.ctrl = lb
	l.label = lb
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(lb)
	all.append(l)
	var y0 := pos.y
	var step := func(k: float):
		a.position.y = y0 + k * 1.8
		lb.modulate.a = 1.0 if k < 0.6 else 1.0 - (k - 0.6) / 0.4
	G.anim(1.4, step, a.queue_free)

static func update_all(cam: Camera3D) -> void:
	# les étiquettes des bâtiments ne s'affichent que touche Alt enfoncée
	var stock_on := Input.is_key_pressed(KEY_ALT)
	var i := all.size() - 1
	while i >= 0:
		var l: Lbl = all[i]
		if not is_instance_valid(l.anchor) or not is_instance_valid(l.ctrl):
			if is_instance_valid(l.ctrl):
				l.ctrl.queue_free()
			all.remove_at(i)
			i -= 1
			continue
		# la plupart des étiquettes sont masquées : on ne calcule leur position que si elles s'affichent
		var vis := l.show and (stock_on or (l.kind != "stock" and not l.alt_only)) and l.anchor.is_visible_in_tree()
		var p := l.anchor.global_position if vis else Vector3.ZERO
		vis = vis and not cam.is_position_behind(p)
		l.ctrl.visible = vis
		if vis:
			var s := cam.unproject_position(p)
			var sz := l.ctrl.size
			l.ctrl.position = (s - sz * 0.5).round()
		i -= 1
