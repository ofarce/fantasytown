class_name Lbl
extends RefCounted
## Étiquette 2D (Control) accrochée à un point 3D : bulles, noms, barres de vie, stocks, textes flottants.

static var all: Array = []
static var layer: Control

var anchor: Node3D
var ctrl: Control
var show := true
var label: Label
var fill: ColorRect
var kind := ""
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
	lb.add_theme_font_override("font", G.ui_font)
	lb.add_theme_font_size_override("font_size", 14)
	lb.add_theme_color_override("font_color", Color("#2a1a0c"))
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(lb)
	var l := _attach(parent, y, p, "bub")
	l.label = lb
	l.show = false
	l.set_style("")
	return l

func set_style(cls: String) -> void:
	var bg := Color.WHITE
	if cls == "sad": bg = Color("#cfe0ff")
	elif cls == "win": bg = Color("#fff2b0")
	elif cls == "herald": bg = Color("#ffe9c4")
	ctrl.add_theme_stylebox_override("panel", _sb(bg, Color("#2a1a0c"), 2, 12, Vector2(9, 3)))
	if cls == "herald":
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 300
		label.add_theme_font_size_override("font_size", 15)
	else:
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.custom_minimum_size.x = 0

func say(text: String, cls: String = "") -> void:
	label.text = text
	set_style(cls)
	show = true
	ctrl.reset_size()

static func tag(parent: Node3D, y: float, text: String) -> Lbl:
	var lb := Label.new()
	lb.text = text
	lb.add_theme_font_override("font", G.ui_font)
	lb.add_theme_font_size_override("font_size", 13)
	lb.add_theme_color_override("font_color", Color.WHITE)
	lb.add_theme_color_override("font_outline_color", Color("#1a0f05"))
	lb.add_theme_constant_override("outline_size", 5)
	var l := _attach(parent, y, lb, "tag")
	l.label = lb
	return l

func set_text(t: String) -> void:
	label.text = t
	ctrl.reset_size()

static func hp_bar(parent: Node3D, y: float, big: bool = false) -> Lbl:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(90, 9) if big else Vector2(46, 7)
	p.size = p.custom_minimum_size
	p.add_theme_stylebox_override("panel", _sb(Color("#3a1010"), Color("#1a0808"), 1, 4, Vector2.ZERO))
	var f := ColorRect.new()
	f.color = Color("#7be05a")
	f.position = Vector2(1, 1)
	f.size = p.size - Vector2(2, 2)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(f)
	var l := _attach(parent, y, p, "hp")
	l.fill = f
	return l

func set_hp(r: float) -> void:
	r = clampf(r, 0, 1)
	fill.size.x = (ctrl.size.x - 2) * r
	fill.color = Color("#7be05a") if r > 0.5 else (Color("#ffc23a") if r > 0.25 else Color("#ff4b3a"))

static func stock(parent: Node3D, y: float) -> Lbl:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	return _attach(parent, y, v, "stock")

const STOCK_COL := {"no": ["#ffd6cc", "#8a1a0a"], "away": ["#fff0b0", "#3b2412"], "ok": ["#d8f0c8", "#3b2412"], "": ["#f4e4c1", "#3b2412"]}
const RES_COL := {"stone": "#c8c4b8", "wood": "#9a6434", "ore": "#4a4650", "ing": "#d8dce6", "orge": "#e8c04a", "beer": "#f5a623", "food": "#6fae3a"}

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
		p.add_theme_stylebox_override("panel", _sb(Color(c[0]), Color(c[1]) if r[1] == "no" else Color("#3a2314"), 2, 8, Vector2(7, 1)))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 5)
		if r.size() > 2 and r[2] != "":
			var sw := ColorRect.new()
			sw.color = Color(RES_COL[r[2]])
			sw.custom_minimum_size = Vector2(10, 10)
			sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(sw)
		var lb := Label.new()
		lb.text = r[0]
		lb.add_theme_font_override("font", G.ui_font)
		lb.add_theme_font_size_override("font_size", 12)
		lb.add_theme_color_override("font_color", Color(c[1]))
		h.add_child(lb)
		p.add_child(h)
		ctrl.add_child(p)
	ctrl.reset_size()

const FL_COL := {"": ["#ffd447", "#3a2008"], "w": ["#ffffff", "#2a2420"], "g": ["#9dff8a", "#123a0a"], "r": ["#ff8a7a", "#4a1010"], "lvl": ["#ffe14a", "#3a1a5a"]}

## Texte flottant qui monte et s'efface.
static func float_text(pos: Vector3, text: String, cls: String = "") -> void:
	var root: Node3D = G.world
	var a := Node3D.new()
	a.position = pos
	root.add_child(a)
	var lb := Label.new()
	lb.text = text
	var c: Array = FL_COL.get(cls, FL_COL[""])
	lb.add_theme_font_override("font", G.ui_font)
	lb.add_theme_font_size_override("font_size", 22 if cls == "lvl" else 19)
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
	var i := all.size() - 1
	while i >= 0:
		var l: Lbl = all[i]
		if not is_instance_valid(l.anchor) or not is_instance_valid(l.ctrl):
			if is_instance_valid(l.ctrl):
				l.ctrl.queue_free()
			all.remove_at(i)
			i -= 1
			continue
		var p := l.anchor.global_position if l.anchor.is_inside_tree() else Vector3.ZERO
		var vis := l.show and l.anchor.is_inside_tree() and l.anchor.is_visible_in_tree() and not cam.is_position_behind(p)
		l.ctrl.visible = vis
		if vis:
			var s := cam.unproject_position(p)
			var sz := l.ctrl.size
			l.ctrl.position = (s - sz * 0.5).round()
		i -= 1
