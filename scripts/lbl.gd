class_name Lbl
extends RefCounted
## Étiquette 2D (Control) accrochée à un point 3D : bulles, noms, barres de vie, stocks, textes flottants.
## Même charte que l'interface (registre.gd) : papier, encre brune, chiffres à la plume.

static var all: Array = []
static var layer: Control
static var _frame := 0

var anchor: Node3D
var ctrl: Control
var show := true
## affichée à la dernière image (update_all)
var on := false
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

## Pastille de classe au-dessus d'un héros : disque à la couleur de la classe (D.CLASS_COL), emblème à l'encre.
## Affichée en vue éloignée seulement (`far`, réglé par la caméra) ou touche Alt enfoncée.
static var far := false

class Badge extends Control:
	var cls := ""
	func _init(c: String) -> void:
		cls = c
		custom_minimum_size = Vector2(22, 22)
		size = custom_minimum_size
	func _draw() -> void:
		var o := Vector2(11, 11)
		var ink := Registre.ENCRE
		draw_circle(o, 11, ink)
		draw_circle(o, 9, U.col(D.CLASS_COL.get(cls, 0xffffff)))
		match cls:
			"guerrier":
				# épée
				draw_line(o + Vector2(-5, 5), o + Vector2(5, -5), ink, 2.4, true)
				draw_line(o + Vector2(-5, 0), o + Vector2(0, 5), ink, 2.4, true)
			"ranger":
				# arc bandé et sa flèche
				draw_arc(o + Vector2(-3, 0), 6.5, -1.1, 1.1, 10, ink, 2.0, true)
				draw_line(o + Vector2(-0.2, -5.8), o + Vector2(-0.2, 5.8), ink, 1.0, true)
				draw_line(o + Vector2(-5, 0), o + Vector2(6, 0), ink, 1.6, true)
			"magicien":
				# étoile
				var pts := PackedVector2Array()
				for i in 10:
					var a := -PI / 2 + i * PI / 5
					pts.append(o + Vector2(cos(a), sin(a)) * (7.0 if i % 2 == 0 else 3.0))
				draw_colored_polygon(pts, Color("#fff6e0"))
			"clerc":
				# cierge allumé
				draw_rect(Rect2(o + Vector2(-1.8, -1.5), Vector2(3.6, 7.5)), ink)
				draw_circle(o + Vector2(0, -4.2), 2.2, Color("#e89a1e"))
			"paladin":
				# croix
				draw_line(o + Vector2(0, -6), o + Vector2(0, 6), ink, 2.6)
				draw_line(o + Vector2(-4.5, -1.5), o + Vector2(4.5, -1.5), ink, 2.6)
			"arbaletrier":
				# arbalète
				draw_line(o + Vector2(0, -5), o + Vector2(0, 6), Color("#fff6e0"), 2.4)
				draw_arc(o + Vector2(0, 3), 7.0, -PI * 0.82, -PI * 0.18, 10, Color("#fff6e0"), 2.0, true)
			"lamesort":
				# losange runique
				draw_colored_polygon(PackedVector2Array([o + Vector2(0, -6.5), o + Vector2(4.5, 0), o + Vector2(0, 6.5), o + Vector2(-4.5, 0)]), Color("#fff6e0"))
				draw_line(o + Vector2(0, -3), o + Vector2(0, 3), ink, 1.6)
			"druide":
				# feuille
				draw_colored_polygon(PackedVector2Array([o + Vector2(0, -6.5), o + Vector2(4, -1), o + Vector2(0, 6), o + Vector2(-4, -1)]), Color("#e8f6c0"))
				draw_line(o + Vector2(0, -5), o + Vector2(0, 6), ink, 1.2)
			"traqueur":
				# pieu
				draw_line(o + Vector2(0, -3), o + Vector2(0, 6), Color("#fff6e0"), 2.8)
				draw_colored_polygon(PackedVector2Array([o + Vector2(-2.4, -3), o + Vector2(2.4, -3), o + Vector2(0, -7)]), Color("#fff6e0"))
				draw_line(o + Vector2(-3.5, 1), o + Vector2(3.5, 1), Color("#fff6e0"), 1.6)
			"necro":
				# crâne
				draw_circle(o + Vector2(0, -1), 5.0, Color("#fff6e0"))
				draw_rect(Rect2(o + Vector2(-2.5, 2.5), Vector2(5, 3)), Color("#fff6e0"))
				draw_circle(o + Vector2(-1.9, -1.2), 1.3, ink)
				draw_circle(o + Vector2(1.9, -1.2), 1.3, ink)

static func badge(parent: Node3D, y: float, cls: String) -> Lbl:
	return _attach(parent, y, Badge.new(cls), "badge")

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
		if r.size() > 2 and RES_COL.has(r[2]):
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
	_frame += 1
	while i >= 0:
		var l: Lbl = all[i]
		# étiquette masquée (le cas courant) : rien à calculer ; son ancre n'est vérifiée qu'une image sur huit
		# de même pour celles que le mode d'affichage écarte (Alt relâché, pastilles en vue rapprochée)
		if not l.on and (i + _frame) & 7 != 0 and (not l.show or (not stock_on and (l.kind == "stock" or l.alt_only or (l.kind == "badge" and not far)))):
			i -= 1
			continue
		if not is_instance_valid(l.anchor) or not is_instance_valid(l.ctrl):
			if is_instance_valid(l.ctrl):
				l.ctrl.queue_free()
			all.remove_at(i)
			i -= 1
			continue
		# la plupart des étiquettes sont masquées : on ne calcule leur position que si elles s'affichent
		var vis := l.show and (stock_on or (l.kind != "stock" and not l.alt_only and (far or l.kind != "badge"))) and l.anchor.is_visible_in_tree()
		var p := l.anchor.global_position if vis else Vector3.ZERO
		vis = vis and not cam.is_position_behind(p)
		l.ctrl.visible = vis
		l.on = vis
		if vis:
			var s := cam.unproject_position(p)
			var sz := l.ctrl.size
			l.ctrl.position = (s - sz * 0.5).round()
		i -= 1
