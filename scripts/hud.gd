extends CanvasLayer
## Interface : barre du haut, panneau de la grotte, fiche du personnage, barre de construction, écrans.

const WOOD := Color("#3a2314")
const WOOD2 := Color("#5b3a22")
const PARCH := Color("#f4e4c1")
const PARCH2 := Color("#e8d2a4")
const INK := Color("#3b2412")
const GOLD := Color("#f5b82e")
const RED := Color("#d4432c")
const GREEN := Color("#5c9e3c")
const BROWN := Color("#8a5a00")
const TRAY_H := 110
const HOVER_W := 330
## catégories de la barre de construction (« garde » : recrutement, pas un bâtiment)
const CATS := [
	{"name": "Ville", "icon": "taverne", "ids": ["taverne", "maison", "auberge", "guilde", "arene", "ecurie"]},
	{"name": "Vivres", "icon": "ferme", "ids": ["ferme", "champ", "brasserie"]},
	{"name": "Artisanat", "icon": "forgeron", "ids": ["bucheron", "carriere", "mine", "fonderie", "forgeron", "archerie", "temple", "echoppe"]},
	{"name": "Défense", "icon": "tour", "ids": ["tour", "muraille", "porte", "poste", "garde"]},
]
## noms courts des cartes (le nom complet est dans la fiche au survol)
const SHORT := {"route": "Route", "demolir": "Démolir", "garde": "Recruter", "guilde": "Guilde", "arene": "Bagarres", "echoppe": "Échoppe", "tour": "Tour", "poste": "Gardes"}

const VIGNETTE := """
shader_type canvas_item;
void fragment() {
	vec2 d = UV - 0.5;
	float v = smoothstep(0.85, 0.25, length(d * vec2(1.15, 1.0)));
	COLOR = vec4(0.0, 0.0, 0.0, (1.0 - mix(0.72, 1.0, v)));
}
"""

const ICONS := {
	"gold": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><circle cx="12" cy="12" r="9" fill="#f5b82e" stroke="#3a2314" stroke-width="2"/><circle cx="12" cy="12" r="5" fill="none" stroke="#b07a10" stroke-width="2"/></svg>',
	"stone": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M3 18 L6 9 L13 6 L20 10 L21 18z" fill="#b4b0a4" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M6 9 L12 12 L20 10 M12 12 V18" stroke="#3a2314" stroke-width="1.5" fill="none"/></svg>',
	"rep": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M12 2l2.9 6.3 6.9.7-5.2 4.6 1.5 6.8L12 17l-6.1 3.4 1.5-6.8L2.2 9l6.9-.7z" fill="#ffd447" stroke="#3a2314" stroke-width="1.8" stroke-linejoin="round"/></svg>',
	"vil": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M3 11 L12 3 L21 11 V21 H3z" fill="#d9b25a" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><rect x="10" y="14" width="4" height="7" fill="#6b3f20"/></svg>',
	"adv": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><circle cx="12" cy="8" r="5" fill="#ffcfa8" stroke="#3a2314" stroke-width="2"/><path d="M4 22c0-5 4-8 8-8s8 3 8 8z" fill="#4b7fd1" stroke="#3a2314" stroke-width="2"/></svg>',
	"beer": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><rect x="4" y="6" width="12" height="15" rx="2" fill="#f5b82e" stroke="#3a2314" stroke-width="2"/><path d="M16 9h3v7h-3" fill="none" stroke="#3a2314" stroke-width="2"/><path d="M3 7c1-4 12-4 14 0z" fill="#ffffff" stroke="#3a2314" stroke-width="1.5"/></svg>',
	"food": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M4 12c0-5 4-8 8-8 5 0 8 4 8 8 0 5-4 9-8 9s-8-4-8-9z" fill="#e8463a" stroke="#3a2314" stroke-width="2"/><path d="M12 4c0-2 1-3 3-3" stroke="#3a2314" stroke-width="2" fill="none"/><path d="M13 4c2-2 5-1 5 1-2 1-4 1-5-1z" fill="#5aa83a" stroke="#3a2314" stroke-width="1.2"/></svg>',
	"threat": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M12 2c4 4 7 7 7 12a7 7 0 01-14 0c0-3 2-5 3-6 0 2 1 3 2 3 0-4 1-6 2-9z" fill="#f08a24" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/></svg>',
}

var labels: Control
var s_gold: Label
var s_stone: Label
var s_rep: Label
var s_vil: Label
var s_adv: Label
var s_beer: Label
var s_food: Label
var info_btn: Button
var ov: Control
var ov_cls: VBoxContainer
var ov_lvl: VBoxContainer
var ov_list: VBoxContainer
var ov_title: Label
var s_wave: Label
var threat_fill: ColorRect
var speed_btns: Array = []
var stars: Label
var cxp_label: Label
var cxp_fill: ColorRect
var cxp_small: Label
var floors_box: VBoxContainer
var info: PanelContainer
var info_title: Label
var info_cls: Label
var info_text: RichTextLabel
var info_meter: ColorRect
var info_small: Label
var bottom_box: HBoxContainer
var toast_l: Label
var toast_p: PanelContainer
var gold_chip: Control
var s_food_cap: Label
var s_vil_cap: Label
var cave_toggle: Button
var cat := 0
var cat_rows: Array = []
var tab_btns: Array = []
var cards := {}
var mode_l: Label
var shown_mode := "?"
var hover: PanelContainer
var hover_id := ""
var h_title: Label
var h_key: Label
var h_cost: Label
var h_desc: Label
var h_note: Label
var h_why: Label
var toast_t := 0.0
var banner_l: Label
var reward_p: PanelContainer
var reward_title: Label
var reward_list: VBoxContainer
var reward_t := 0.0
var drag_rect: Panel
var start_screen: Control
var over_screen: Control
var over_text: Label
var last_sig := ""
var icon_cache := {}

## ----------------------------------------------------------- styles
func sb(bg: Color, border: Color = WOOD, bw: int = 3, radius: int = 14, pad: float = 8, shadow: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	if shadow:
		s.shadow_color = Color(0.12, 0.06, 0.02, 0.35)
		s.shadow_size = 6
		s.shadow_offset = Vector2(0, 5)
	return s

func lbl(text: String = "", size: int = 16, color: Color = INK, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font if font != null else G.ui_font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func icon(svg: String, scale_k: float = 1.0) -> Texture2D:
	var k := svg + str(scale_k)
	if icon_cache.has(k):
		return icon_cache[k]
	var img := Image.new()
	img.load_svg_from_string(svg, scale_k)
	var t := ImageTexture.create_from_image(img)
	icon_cache[k] = t
	return t

func icon_rect(svg: String, sz: Vector2, scale_k: float = 1.0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = icon(svg, scale_k)
	r.custom_minimum_size = sz
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

func style_button(b: Button, bg: Color = Color("#fff6dd"), hover: Color = Color("#ffe9a8"), radius: int = 9, bw: int = 2) -> void:
	b.add_theme_stylebox_override("normal", sb(bg, WOOD, bw, radius, 5))
	b.add_theme_stylebox_override("hover", sb(hover, WOOD, bw, radius, 5))
	b.add_theme_stylebox_override("pressed", sb(hover.darkened(0.08), WOOD, bw, radius, 5))
	b.add_theme_stylebox_override("disabled", sb(Color(bg, 0.45), Color(WOOD, 0.45), bw, radius, 5))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_font_override("font", G.ui_font)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_disabled_color", Color(INK, 0.45))

func panel(shadow: bool = true) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(PARCH, WOOD, 3, 14, 8, shadow))
	return p

## ----------------------------------------------------------- construction de l'interface
func _ready() -> void:
	layer = 1
	var th := Theme.new()
	th.set_stylebox("panel", "TooltipPanel", sb(PARCH, WOOD, 2, 8, 6))
	th.set_color("font_color", "TooltipLabel", INK)
	th.set_font("font", "TooltipLabel", G.ui_font_reg)
	th.set_font_size("font_size", "TooltipLabel", 14)
	get_window().theme = th
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = VIGNETTE
	sm.shader = sh
	vig.material = sm
	add_child(vig)
	labels = Control.new()
	labels.set_anchors_preset(Control.PRESET_FULL_RECT)
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(labels)
	Lbl.layer = labels
	_build_top()
	_build_cave()
	_build_info()
	_build_bottom()
	_build_overlays()
	_build_overview()
	_build_screens()

## Jeton de la barre du haut : icône, valeur, petite légende.
func _chip(svg: String, caption: String, tip: String) -> Array:
	var p := PanelContainer.new()
	var s := sb(PARCH, WOOD, 2, 10, 3)
	s.content_margin_left = 8
	s.content_margin_right = 11
	p.add_theme_stylebox_override("panel", s)
	p.tooltip_text = tip
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 7)
	h.add_child(icon_rect(svg, Vector2(26, 26), 1.5))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -5)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := lbl("0", 18)
	v.add_child(l)
	var c := lbl(caption, 11, Color(INK, 0.62))
	v.add_child(c)
	h.add_child(v)
	p.add_child(h)
	return [p, l, c, v]

func _gap(box: HBoxContainer, w: float = 8) -> void:
	var g := Control.new()
	g.custom_minimum_size.x = w
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(g)

func _build_top() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(WOOD2, WOOD, 3, 16, 6, true))
	p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.position.y = 10
	add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	p.add_child(h)
	# trésor et réserves
	var a := _chip(ICONS.gold, "or", "Or")
	s_gold = a[1]
	s_gold.custom_minimum_size.x = 44
	gold_chip = a[0]
	h.add_child(a[0])
	a = _chip(ICONS.stone, "pierre", "Pierre en stock dans les carrières : sert aux tours, murailles et portes")
	s_stone = a[1]
	h.add_child(a[0])
	a = _chip(ICONS.beer, "bière", "Bière locale en réserve (1 par chope servie)")
	s_beer = a[1]
	h.add_child(a[0])
	a = _chip(ICONS.food, "vivres", "Nourriture : chaque aventurier mange 1 par cycle de 30 s ; une ferme en produit 10")
	s_food = a[1]
	s_food_cap = a[2]
	h.add_child(a[0])
	_gap(h)
	# la ville
	a = _chip(ICONS.rep, "réputation", "Réputation de la ville")
	s_rep = a[1]
	h.add_child(a[0])
	a = _chip(ICONS.vil, "habitants", "Habitants (dont sans abri)")
	s_vil = a[1]
	s_vil_cap = a[2]
	h.add_child(a[0])
	a = _chip(ICONS.adv, "aventuriers", "Aventuriers en ville / places · TAB : vue d'ensemble")
	s_adv = a[1]
	h.add_child(a[0])
	_gap(h)
	# menace
	a = _chip(ICONS.threat, "", "Menace : à 100 %, une vague est annoncée")
	var tv: VBoxContainer = a[3]
	tv.remove_child(a[1])
	a[1].queue_free()
	tv.add_theme_constant_override("separation", 1)
	var bar := Panel.new()
	bar.custom_minimum_size = Vector2(150, 13)
	bar.add_theme_stylebox_override("panel", sb(Color("#c9b48b"), WOOD, 2, 7, 0))
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	threat_fill = ColorRect.new()
	threat_fill.color = Color("#e5632a")
	threat_fill.position = Vector2(2, 2)
	threat_fill.size = Vector2(0, 9)
	threat_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(threat_fill)
	tv.add_child(bar)
	tv.move_child(bar, 0)
	s_wave = a[2]
	h.add_child(a[0])
	_gap(h)
	# vitesse
	for s in [0, 1, 2, 3]:
		var b := Button.new()
		b.text = "II" if s == 0 else "x%d" % s
		b.tooltip_text = "Pause (P)" if s == 0 else "Vitesse x%d" % s
		b.custom_minimum_size = Vector2(40, 0)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func(): set_speed(s))
		h.add_child(b)
		speed_btns.append(b)
	set_speed(1)

func set_speed(s: int) -> void:
	G.speed = s
	for i in speed_btns.size():
		style_button(speed_btns[i], GOLD if i == s else PARCH2, GOLD.lightened(0.2), 9, 2)

func _build_cave() -> void:
	var p := panel()
	p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.offset_right = -12
	p.offset_top = 84
	p.custom_minimum_size.x = 280
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	p.add_child(v)
	var t := HBoxContainer.new()
	t.add_theme_constant_override("separation", 8)
	var title := lbl("La Grotte", 30, INK, G.title_font)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(title)
	stars = lbl("", 20, GOLD)
	stars.add_theme_color_override("font_outline_color", WOOD)
	stars.add_theme_constant_override("outline_size", 3)
	t.add_child(stars)
	cave_toggle = Button.new()
	cave_toggle.text = "–"
	cave_toggle.tooltip_text = "Replier / déplier le panneau"
	cave_toggle.custom_minimum_size = Vector2(28, 28)
	cave_toggle.focus_mode = Control.FOCUS_NONE
	cave_toggle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cave_toggle.add_theme_font_size_override("font_size", 16)
	style_button(cave_toggle, PARCH2, GOLD.lightened(0.2), 8, 2)
	cave_toggle.pressed.connect(func():
		floors_box.visible = not floors_box.visible
		cave_toggle.text = "–" if floors_box.visible else "+"
		p.reset_size())
	t.add_child(cave_toggle)
	v.add_child(t)
	var x := HBoxContainer.new()
	x.add_theme_constant_override("separation", 8)
	cxp_label = lbl("Niveau 1", 14)
	x.add_child(cxp_label)
	var bar := Panel.new()
	bar.custom_minimum_size = Vector2(60, 12)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("panel", sb(Color("#c9b48b"), WOOD, 2, 6, 0))
	cxp_fill = ColorRect.new()
	cxp_fill.color = Color("#b872ec")
	cxp_fill.position = Vector2(2, 2)
	cxp_fill.size = Vector2(0, 8)
	bar.add_child(cxp_fill)
	x.add_child(bar)
	cxp_small = lbl("", 13, Color(INK, 0.75), G.ui_font_reg)
	x.add_child(cxp_small)
	v.add_child(x)
	floors_box = VBoxContainer.new()
	floors_box.add_theme_constant_override("separation", 6)
	v.add_child(floors_box)

func _build_info() -> void:
	info = panel()
	info.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	info.grow_vertical = Control.GROW_DIRECTION_BEGIN
	info.offset_left = 12
	info.offset_bottom = -(12 + TRAY_H + 46)
	info.custom_minimum_size.x = 340
	info.visible = false
	add_child(info)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	info.add_child(v)
	var top := HBoxContainer.new()
	info_title = lbl("", 26, INK, G.title_font)
	info_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_title.clip_text = true
	top.add_child(info_title)
	var close := Button.new()
	close.text = "×"
	close.tooltip_text = "Fermer (Échap)"
	close.custom_minimum_size = Vector2(28, 28)
	close.focus_mode = Control.FOCUS_NONE
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close.add_theme_font_size_override("font_size", 18)
	style_button(close, PARCH2, Color("#f0a090"), 8, 2)
	close.pressed.connect(func(): G.set_focus(null))
	top.add_child(close)
	v.add_child(top)
	info_cls = lbl("", 14, Color("#8a5a00"))
	info_cls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info_cls)
	v.add_child(HSeparator.new())
	info_text = RichTextLabel.new()
	info_text.bbcode_enabled = true
	info_text.fit_content = true
	info_text.scroll_active = false
	info_text.custom_minimum_size.x = 320
	info_text.add_theme_font_override("normal_font", G.ui_font_reg)
	info_text.add_theme_font_override("bold_font", G.ui_font)
	info_text.add_theme_font_size_override("normal_font_size", 14)
	info_text.add_theme_font_size_override("bold_font_size", 14)
	info_text.add_theme_color_override("default_color", INK)
	info_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(info_text)
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 8)
	info_small = lbl("", 13, INK)
	info_small.custom_minimum_size.x = 132
	mrow.add_child(info_small)
	var bar := Panel.new()
	bar.custom_minimum_size = Vector2(0, 12)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.clip_contents = true
	bar.add_theme_stylebox_override("panel", sb(Color("#c9b48b"), WOOD, 2, 6, 0))
	info_meter = ColorRect.new()
	info_meter.color = GREEN
	info_meter.position = Vector2(2, 2)
	info_meter.size = Vector2(0, 8)
	bar.add_child(info_meter)
	mrow.add_child(bar)
	v.add_child(mrow)
	info_btn = Button.new()
	info_btn.add_theme_font_size_override("font_size", 15)
	info_btn.custom_minimum_size.y = 38
	info_btn.focus_mode = Control.FOCUS_NONE
	style_button(info_btn, GOLD, GOLD.lightened(0.2), 10, 2)
	info_btn.visible = false
	info_btn.pressed.connect(func():
		if G.focus is Building:
			G.focus.upgrade()
			render_info())
	v.add_child(info_btn)

## Barre de construction : outils (route, démolir) à gauche, puis les bâtiments de la
## catégorie choisie par les onglets. Les cartes sont créées une fois, puis mises à jour.
func _build_bottom() -> void:
	var p := panel()
	p.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	p.offset_left = 12
	p.offset_right = -12
	p.offset_bottom = -12
	p.offset_top = -12 - TRAY_H
	add_child(p)
	bottom_box = HBoxContainer.new()
	bottom_box.add_theme_constant_override("separation", 8)
	p.add_child(bottom_box)
	for id in ["route", "demolir"]:
		bottom_box.add_child(_make_card(id))
	var sep := ColorRect.new()
	sep.color = Color(WOOD, 0.35)
	sep.custom_minimum_size.x = 3
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_box.add_child(sep)
	for ct in CATS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		for id in ct.ids:
			row.add_child(_make_card(id))
		bottom_box.add_child(row)
		cat_rows.append(row)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_box.add_child(sp)
	var help := Button.new()
	help.text = "?"
	help.custom_minimum_size = Vector2(38, 38)
	help.focus_mode = Control.FOCUS_NONE
	help.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	help.add_theme_font_size_override("font_size", 20)
	style_button(help, PARCH2, GOLD.lightened(0.2), 19, 2)
	help.mouse_entered.connect(_hover_show.bind("aide", help))
	help.mouse_exited.connect(_hover_hide.bind("aide"))
	bottom_box.add_child(help)
	# onglets posés sur le bord supérieur du plateau (ajoutés après lui pour le recouvrir)
	var tabs := HBoxContainer.new()
	tabs.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	tabs.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tabs.offset_left = 12 + 2 * 102 + 22
	tabs.offset_bottom = -(12 + TRAY_H - 3)
	tabs.add_theme_constant_override("separation", 4)
	tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tabs)
	for i in CATS.size():
		var b := Button.new()
		b.text = CATS[i].name
		b.icon = icon(BMesh.icon_svg(CATS[i].icon), 0.5)
		b.tooltip_text = "Raccourci : %d" % (i + 1)
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_vertical = Control.SIZE_SHRINK_END
		b.add_theme_font_override("font", G.ui_font)
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_constant_override("h_separation", 6)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.pressed.connect(set_cat.bind(i))
		tabs.add_child(b)
		tab_btns.append(b)
	mode_l = lbl("", 14, Color.WHITE)
	mode_l.add_theme_color_override("font_outline_color", WOOD)
	mode_l.add_theme_constant_override("outline_size", 6)
	mode_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gap(tabs, 10)
	tabs.add_child(mode_l)
	# fiche au survol d'une carte
	hover = PanelContainer.new()
	hover.add_theme_stylebox_override("panel", sb(PARCH, WOOD, 3, 12, 10, true))
	hover.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hover.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover.visible = false
	add_child(hover)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 3)
	hv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover.add_child(hv)
	var ht := HBoxContainer.new()
	ht.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h_title = lbl("", 24, INK, G.title_font)
	h_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ht.add_child(h_title)
	h_key = lbl("", 12, Color(INK, 0.6))
	ht.add_child(h_key)
	hv.add_child(ht)
	h_cost = lbl("", 14, BROWN)
	hv.add_child(h_cost)
	h_desc = lbl("", 14, INK, G.ui_font_reg)
	h_note = lbl("", 13, Color(INK, 0.7), G.ui_font_reg)
	h_why = lbl("", 14, RED)
	for l in [h_desc, h_note, h_why]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = HOVER_W - 26
		hv.add_child(l)
	set_cat(0)

func _tab_style(bg: Color) -> StyleBoxFlat:
	var s := sb(bg, WOOD, 3, 10, 5)
	s.corner_radius_bottom_left = 0
	s.corner_radius_bottom_right = 0
	s.border_width_bottom = 0
	s.content_margin_left = 12
	s.content_margin_right = 14
	return s

func set_cat(i: int) -> void:
	cat = i
	for j in cat_rows.size():
		cat_rows[j].visible = j == i
		var b: Button = tab_btns[j]
		var on := j == i
		var st := _tab_style(PARCH if on else WOOD2)
		st.content_margin_top = 8 if on else 5
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("pressed", st)
		var hs := _tab_style(PARCH if on else WOOD2.lightened(0.15))
		hs.content_margin_top = st.content_margin_top
		b.add_theme_stylebox_override("hover", hs)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, INK if on else PARCH)

func _build_overlays() -> void:
	toast_p = PanelContainer.new()
	var ts := sb(Color(0.17, 0.1, 0.05, 0.9), Color(GOLD, 0.8), 2, 14, 7)
	ts.content_margin_left = 16
	ts.content_margin_right = 16
	toast_p.add_theme_stylebox_override("panel", ts)
	toast_p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_p.position.y = 78
	toast_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_p.modulate.a = 0
	add_child(toast_p)
	toast_l = lbl("", 17, Color("#fff3d6"))
	toast_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_p.add_child(toast_l)
	banner_l = lbl("", 36, Color("#ffdf6b"), G.title_font)
	banner_l.add_theme_color_override("font_outline_color", Color("#5a0d05"))
	banner_l.add_theme_constant_override("outline_size", 10)
	banner_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner_l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner_l.custom_minimum_size.x = 640
	banner_l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner_l.position.y = 132
	add_child(banner_l)
	reward_p = PanelContainer.new()
	var rs := sb(PARCH, WOOD, 4, 16, 14)
	rs.shadow_color = Color(1, 0.78, 0.24, 0.6)
	rs.shadow_size = 20
	reward_p.add_theme_stylebox_override("panel", rs)
	reward_p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	reward_p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	reward_p.position.y = 196
	reward_p.custom_minimum_size.x = 320
	reward_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward_p.modulate.a = 0
	add_child(reward_p)
	var rv := VBoxContainer.new()
	reward_p.add_child(rv)
	reward_title = lbl("", 32, GREEN, G.title_font)
	reward_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(reward_title)
	reward_list = VBoxContainer.new()
	rv.add_child(reward_list)
	drag_rect = Panel.new()
	var ds := StyleBoxFlat.new()
	ds.bg_color = Color(0.49, 1, 0.54, 0.15)
	ds.border_color = Color("#7dff8a")
	ds.set_border_width_all(2)
	drag_rect.add_theme_stylebox_override("panel", ds)
	drag_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_rect.visible = false
	add_child(drag_rect)

func _screen(title: String, title_size: int) -> Array:
	var s := ColorRect.new()
	s.color = Color(0.1, 0.05, 0.02, 0.7)
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(s)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.add_child(c)
	var card := PanelContainer.new()
	var cs := sb(PARCH, WOOD, 4, 18, 28, true)
	cs.shadow_size = 18
	card.add_theme_stylebox_override("panel", cs)
	card.custom_minimum_size.x = 620
	c.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)
	var t := lbl(title, title_size, RED, G.title_font)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_color_override("font_outline_color", WOOD)
	t.add_theme_constant_override("outline_size", 4)
	v.add_child(t)
	return [s, v]

func _big_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 22)
	style_button(b, GOLD, GOLD.lightened(0.2), 12, 3)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size = Vector2(240, 54)
	return b

func _build_screens() -> void:
	var a := _screen("La Grotte Rentable", 64)
	start_screen = a[0]
	var v: VBoxContainer = a[1]
	var sub := lbl("Une grotte pleine de monstres. Des héros pleins d'or. Vous, au milieu, avec une taverne.", 18)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.add_theme_font_override("normal_font", G.ui_font_reg)
	rt.add_theme_font_override("bold_font", G.ui_font)
	rt.add_theme_font_size_override("normal_font_size", 16)
	rt.add_theme_font_size_override("bold_font_size", 16)
	rt.add_theme_color_override("default_color", INK)
	rt.text = "• Posez la [b]Taverne[/b] (elle vend la bière, et si elle tombe, c'est perdu).\n• Les aventuriers arrivent, boivent, vont se battre, reviennent victorieux… ou en caleçon.\n• Recrutez et entraînez des monstres : une grotte mieux notée attire des héros plus riches.\n• Votre richesse attire aussi les jaloux. Tours, gardes et monstres défendent la ville."
	v.add_child(rt)
	var go := _big_button("Ouvrir boutique")
	go.pressed.connect(_on_go)
	v.add_child(go)
	a = _screen("La taverne est tombée", 54)
	over_screen = a[0]
	over_screen.visible = false
	v = a[1]
	over_text = lbl("", 18)
	over_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(over_text)
	var again := _big_button("Rouvrir une taverne")
	again.pressed.connect(func(): get_tree().reload_current_scene())
	v.add_child(again)

func _on_go() -> void:
	start_screen.visible = false
	G.started = true
	G.message("Posez votre Taverne le long de la route principale. Vert : relié à la route. Orange : isolé.", 7)
	G.start_build("taverne")

func show_over(text: String) -> void:
	over_text.text = text
	over_screen.visible = true

## ----------------------------------------------------------- messages
func toast(t: String, dur: float) -> void:
	toast_l.text = t
	var wide: bool = G.ui_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > 700
	toast_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide else TextServer.AUTOWRAP_OFF
	toast_l.custom_minimum_size.x = 700 if wide else 0
	toast_p.reset_size()
	toast_p.modulate.a = 1
	toast_t = dur

func banner(t: String) -> void:
	banner_l.text = t

func reward(title: String, lines: Array, dur: float) -> void:
	reward_title.text = title
	Gfx.clear_children(reward_list)
	for ln in lines:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 24)
		var a := lbl(ln[0], 16)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(a)
		h.add_child(lbl(ln[1], 16, Color("#8a5a00")))
		reward_list.add_child(h)
		var sep := HSeparator.new()
		reward_list.add_child(sep)
	reward_p.reset_size()
	reward_t = dur

func bump_gold() -> void:
	var p: Control = gold_chip
	p.pivot_offset = p.size / 2
	var tw := create_tween()
	p.scale = Vector2.ONE * 1.18
	tw.tween_property(p, "scale", Vector2.ONE, 0.25)

func set_stars(r: int) -> void:
	if stars != null:
		stars.text = "★".repeat(r) + "☆".repeat(5 - r)

## ----------------------------------------------------------- barre de construction
func _make_card(id: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(94, 0)
	b.focus_mode = Control.FOCUS_NONE
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 3
	v.offset_bottom = -4
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(icon_rect(BMesh.icon_svg(id), Vector2(54, 42), 2.0))
	var t := lbl(SHORT[id] if SHORT.has(id) else D.B[id].name, 13)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.clip_text = true
	v.add_child(t)
	var c := HBoxContainer.new()
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_theme_constant_override("separation", 3)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inf := _card_info(id)
	var gl: Label = null
	var sl: Label = null
	if inf.gold > 0:
		c.add_child(icon_rect(ICONS.gold, Vector2(14, 14), 1.0))
		gl = lbl(str(inf.gold), 13, BROWN)
		c.add_child(gl)
	else:
		c.add_child(lbl("remboursé", 12, BROWN))
	if inf.stone > 0:
		_gap(c, 2)
		c.add_child(icon_rect(ICONS.stone, Vector2(15, 15), 1.0))
		sl = lbl(str(inf.stone), 13, BROWN)
		c.add_child(sl)
	v.add_child(c)
	b.add_child(v)
	b.mouse_entered.connect(_hover_show.bind(id, b))
	b.mouse_exited.connect(_hover_hide.bind(id))
	b.pressed.connect(_on_bld.bind(id))
	cards[id] = {"b": b, "inner": v, "gold": gl, "stone": sl, "on": -1}
	return b

## Tout ce que la carte et la fiche au survol affichent ; `why` : raison du blocage (vide si disponible).
func _card_info(id: String) -> Dictionary:
	var r := {"name": "", "desc": "", "gold": 0, "stone": 0, "unit": "", "note": "", "why": "", "key": ""}
	match id:
		"aide":
			r.name = "Commandes"
			r.desc = "Clic gauche : choisir, poser\nGlisser : sélectionner les gardes, tracer routes et murailles\nClic droit : déplacer les gardes\nMolette : zoom · ZQSD / WASD / flèches : caméra\n1 à %d : catégories · R : route · X : démolir\nTAB : aventuriers · P : pause · Échap : annuler" % CATS.size()
			return r
		"route":
			r.name = "Route"
			r.desc = "Paver un tronçon de 2×2 cases, identique à la route principale. Personne ne marche dans l'herbe."
			r.gold = D.ROAD_COST * 4
			r.unit = " par tronçon"
			r.note = "Glissez pour tracer."
			r.key = "R"
		"demolir":
			r.name = "Démolir"
			r.desc = "Démolir un bâtiment ou une route. Coût remboursé à 100 %."
			r.note = "Glissez pour raser plusieurs cases."
			r.key = "X"
		"garde":
			r.name = "Recruter un garde"
			r.desc = "Ouvre un poste au corps de garde : un habitant libre vient s'engager. Sélection au clic gauche, déplacement au clic droit."
			r.gold = D.GUARD_COST
			r.note = "4 gardes par poste de garde."
			if G.find_b("poste") == null:
				r.why = "Il faut d'abord un poste de garde."
		_:
			var d: Dictionary = D.B[id]
			r.name = d.name
			r.desc = d.desc
			r.gold = d.cost
			r.stone = d.get("stone", 0)
			if D.needs_worker(id):
				r.note = "Besoin d'un employé et d'une route reliée."
			if id != "taverne" and G.taverne() == null:
				r.why = "Posez d'abord la taverne."
	if r.why == "":
		if G.gold < r.gold:
			r.why = "Il manque %d or." % (r.gold - G.gold)
		elif r.stone > 0 and G.stone_total() < r.stone:
			var n: int = r.stone - G.stone_total()
			r.why = "Il manque %d pierre%s : bâtissez une carrière." % [n, "s" if n > 1 else ""]
	return r

func _hover_show(id: String, b: Control) -> void:
	hover_id = id
	var x := clampf(b.global_position.x + b.size.x / 2 - HOVER_W / 2.0, 12, get_viewport().get_visible_rect().size.x - HOVER_W - 12)
	hover.offset_left = x
	hover.offset_right = x + HOVER_W
	_hover_fill()
	hover.visible = true

func _hover_hide(id: String) -> void:
	if hover_id == id:
		hover_id = ""
		hover.visible = false

func _hover_fill() -> void:
	var inf := _card_info(hover_id)
	h_title.text = inf.name
	h_key.text = ("touche %s" % inf.key) if inf.key != "" else ""
	var cost := ""
	if inf.gold > 0:
		cost = "%d or%s" % [inf.gold, inf.unit]
	if inf.stone > 0:
		cost += " + %d pierre%s" % [inf.stone, "s" if inf.stone > 1 else ""]
	h_cost.text = cost
	h_cost.visible = cost != ""
	h_desc.text = inf.desc
	h_note.text = inf.note
	h_note.visible = inf.note != ""
	h_why.text = inf.why
	h_why.visible = inf.why != ""
	# ancrée en bas : la fiche repousse vers le haut selon son contenu
	hover.offset_bottom = -(12 + TRAY_H + 44)
	hover.offset_top = hover.offset_bottom

func render_build() -> void:
	if hover == null:
		return
	var m: String = G.build_mode
	if m != shown_mode:
		shown_mode = m
		for i in CATS.size():
			if CATS[i].ids.has(m) and i != cat:
				set_cat(i)
		if m == "":
			mode_l.text = ""
		else:
			var nm: String = _card_info(m).name
			mode_l.text = "%s : %s · Échap pour annuler" % [nm, "glissez pour tracer" if D.PAINT.has(m) else "cliquez pour poser"]
	var st: int = G.stone_total()
	for id in cards:
		var c: Dictionary = cards[id]
		var inf := _card_info(id)
		var b: Button = c.b
		var on := 1 if m == id else 0
		b.disabled = inf.why != ""
		if c.on != on:
			c.on = on
			style_button(b, GOLD if on else Color("#fff6dd"), Color("#ffe48a"), 12, 3)
		c.inner.modulate.a = 0.5 if b.disabled else 1.0
		if c.gold != null:
			c.gold.add_theme_color_override("font_color", RED if G.gold < inf.gold else BROWN)
		if c.stone != null:
			c.stone.add_theme_color_override("font_color", RED if st < inf.stone else BROWN)
	if hover_id != "":
		_hover_fill()

func _on_bld(id: String) -> void:
	if id == "garde":
		G.recruit_guard()
	elif G.build_mode == id:
		G.cancel_build()
	else:
		G.start_build(id)

func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or not G.started or G.over or ov.visible:
		return
	match k.physical_keycode:
		KEY_1, KEY_2, KEY_3, KEY_4:
			set_cat(k.physical_keycode - KEY_1)
		KEY_R:
			_on_bld("route")
		KEY_X:
			_on_bld("demolir")

## ----------------------------------------------------------- panneau de la grotte
func render_cave() -> void:
	if floors_box == null or G.cave == null:
		return
	var cv: Cave = G.cave
	cxp_label.text = "Niveau %d" % cv.lvl
	cxp_fill.size.x = (cxp_fill.get_parent().size.x - 4) * clampf(float(cv.xp) / cv.need(), 0, 1)
	cxp_small.text = "%d/%d XP" % [cv.xp, cv.need()]
	set_stars(cv.rating())
	Gfx.clear_children(floors_box)
	for i in cv.floors.size():
		var f: Dictionary = cv.floors[i]
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", sb(PARCH2 if f.on else Color(PARCH2, 0.55), PARCH2, 0, 10, 8))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 3)
		p.add_child(v)
		var head := HBoxContainer.new()
		var hl := lbl("Étage %d" % (i + 1), 16)
		hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(hl)
		v.add_child(head)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		if not f.on:
			var prev: bool = i == 0 or cv.floors[i - 1].on
			var lk: bool = cv.lvl < D.FLOOR_LVL[i]
			head.add_child(lbl("fermé · héros niv. %d+" % D.FLOOR_BASE[i], 13, Color(INK, 0.65)))
			var b := _floor_btn("Grotte niveau %d requis" % D.FLOOR_LVL[i] if lk else "Ouvrir (%d or)" % D.FLOOR_UNLOCK[i], G.gold < D.FLOOR_UNLOCK[i] or not prev or lk, true)
			b.pressed.connect(func(): cv.action("open", i))
			row.add_child(b)
		else:
			head.add_child(lbl("%d/%d monstres" % [f.m.size(), cv.max_per()], 13, BROWN))
			var ratio := ("%d %%" % roundi(100.0 * f.wins / f.tries)) if f.tries else "–"
			v.add_child(lbl("%d tentatives · %d victoires · réussite %s" % [f.tries, f.wins, ratio], 13, Color("#5a3a8a")))
			var lv := []
			for m in f.m:
				lv.append("niv. %d" % m.level if m.alive else "niv. %d (en pause)" % m.level)
			var ml := lbl(", ".join(lv) if lv.size() else "aucun monstre", 13, Color(INK, 0.8), G.ui_font_reg)
			ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ml.custom_minimum_size.x = 240
			v.add_child(ml)
			var rc := cv.recruit_cost(i)
			var tc := cv.train_cost(i)
			var b1 := _floor_btn("+ Monstre (%d)" % rc, G.gold < rc or f.m.size() >= cv.max_per(), false)
			b1.pressed.connect(func(): cv.action("recruit", i))
			row.add_child(b1)
			var b2 := _floor_btn("Entraîner (%s)" % ("–" if tc == 9999 else str(tc)), G.gold < tc, false)
			b2.pressed.connect(func(): cv.action("train", i))
			row.add_child(b2)
		v.add_child(row)
		floors_box.add_child(p)

func _floor_btn(text: String, disabled: bool, primary: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = disabled
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 34
	b.add_theme_font_size_override("font_size", 13)
	if primary and not disabled:
		style_button(b, GOLD, GOLD.lightened(0.2))
	else:
		style_button(b)
	return b

## ----------------------------------------------------------- fiche du personnage
func show_info(on: bool) -> void:
	info.visible = on
	render_info()

func render_info() -> void:
	var a = G.focus
	if a == null:
		return
	info_btn.visible = false
	info_title.text = a.name
	if a is Building:
		_render_building(a)
		return
	if a.is_v:
		var P: Dictionary = a.prof
		info_cls.text = "Habitant · ancien %s %s de niveau %d" % [D.RACES[P.race].n.to_lower(), D.CLASSES[P.cls].n.to_lower(), P.level]
		var t := "[b]Rôle[/b]  %s\n[b]Logement[/b]  %s\n[b]État[/b]  %s\n" % [a.role(), "une maison" if a.home != null else "dort dehors", a.status_text()]
		t += "[b]Atout[/b]  %s\n[b]Puissance[/b]  %s\n[b]Équipement[/b]  %s\n[b]Affinité[/b]  %s\n" % [D.RACES[P.race].atout, str(snappedf(P.power, 0.1)), P.equip, D.WEAPONS[P.aff].aff]
		t += "[b]Carrière[/b]  %d expéditions (%d victoires, %d défaites)\n[b]Économies[/b]  %d or" % [P.exped, P.wins, P.losses, P.purse]
		if P.horse != "":
			t += "\n[b]Ancienne monture[/b]  %s (vendue)" % P.horse
		info_text.text = t
		var e := 100 - minf(100, a.fatigue)
		info_meter.size.x = (info_meter.get_parent().size.x - 4) * e / 100
		info_meter.color = GREEN
		info_small.text = "Énergie %d %%" % roundi(e)
		return
	var needs := []
	if a.thirst > 50: needs.append("soif")
	if a.hungry: needs.append("faim")
	if a.fatigue > 70: needs.append("fatigue")
	if a.injured: needs.append("blessé et honteux")
	if a.wep == null: needs.append("veut %s" % D.WEAPONS[a.aff].want)
	info_cls.text = "%s · %s · niveau %d · puissance %s" % [D.RACES[a.race].n, a.cls_name(), a.level, str(snappedf(a.power(), 0.1))]
	var t := ""
	var ch: Dictionary = G.cave.chance_for(a)
	if ch.empty:
		t += "[b]Réussite théorique[/b]  [color=#2f7a2a]100 %%[/color] (étage %d vide, butin maigre)\n" % (ch.f + 1)
	else:
		var pc := roundi(ch.chance * 100)
		var colr := "#2f7a2a" if pc >= 60 else ("#b07a10" if pc >= 40 else "#b8301a")
		t += "[b]Réussite théorique[/b]  [color=%s]%d %%[/color] à l'étage %d%s\n" % [colr, pc, ch.f + 1, " (en groupe)" if ch.group else ""]
	if a.horse != null:
		t += "[b]Monture[/b]  %s, %s\n" % [a.horse_name, "en selle" if a.riding() else ("à l'écurie" if a.horse_at != null and a.horse_at.has("b") else "attaché dehors")]
	t += "[b]Atout[/b]  %s\n" % D.RACES[a.race].atout
	if a.party != null:
		t += "[b]Groupe[/b]  %s (%d)\n" % [a.party.name, a.party.ms.size()]
	t += "[b]Bourse[/b]  %d or\n[b]Affinité[/b]  %s\n[b]Équipement[/b]  %s\n" % [a.purse, D.WEAPONS[a.aff].aff, a.equip_text()]
	t += "[b]Expéditions[/b]  %d (%d victoires, %d défaites)\n" % [a.exped, a.wins, a.losses]
	t += "[b]Besoins[/b]  %s\n[b]État[/b]  %s" % [", ".join(needs) if needs.size() else "aucun", a.status_text()]
	info_text.text = t
	info_meter.size.x = (info_meter.get_parent().size.x - 4) * a.sat / 100
	info_meter.color = GREEN if a.sat > 50 else (Color("#e0a020") if a.sat > 25 else RED)
	info_small.text = "Satisfaction %d %%" % roundi(a.sat)

func _render_building(b: Building) -> void:
	info_cls.text = b.d.desc
	var t := "[b]État[/b]  %s\n" % b.status_text()
	if b.needs:
		var fk := {"green": "[color=#2f7a2a]vert : au travail[/color]", "orange": "[color=#b07a10]orange : employé absent[/color]", "red": "[color=#b8301a]rouge : pas d'employé[/color]"}
		t += "[b]Drapeau[/b]  %s\n" % fk[b.flag_kind() if b.connected else "red"]
	if b.id == "maison":
		t += "[b]Niveau[/b]  %d / %d\n[b]Habitants[/b]  %d / %d\n" % [b.lvl, D.HOUSE_MAX_LVL, b.res.size(), b.res_cap()]
		if b.res.size():
			t += "[b]Occupants[/b]  %s\n" % ", ".join(b.res.map(func(v): return v.first))
		if b.can_upgrade():
			info_btn.visible = true
			info_btn.text = "Agrandir : +2 places (%d or)" % b.upgrade_cost()
			info_btn.disabled = G.gold < b.upgrade_cost()
	if b.id == "taverne" or b.id == "auberge":
		t += "[b]Clients[/b]  %d / %d\n" % [b.guests.size(), b.room()]
	if b.id == "taverne":
		t += "[b]Bière locale[/b]  %d chopes en réserve\n" % G.beer
	if b.id == "guilde":
		t += "[b]Inscrits[/b]  %d\n" % b.queue.size()
	if b.id == "arene":
		t += "[b]Bagarres organisées[/b]  %d\n" % b.fights
	info_text.text = t
	info_meter.size.x = (info_meter.get_parent().size.x - 4) * b.hp / b.max_hp
	info_meter.color = GREEN if b.hp > b.max_hp * 0.5 else RED
	info_small.text = "Solidité %d / %d" % [roundi(b.hp), roundi(b.max_hp)]

## ----------------------------------------------------------- vue d'ensemble (TAB)
func _build_overview() -> void:
	ov = PanelContainer.new()
	var st := sb(PARCH, WOOD, 4, 16, 16, true)
	ov.add_theme_stylebox_override("panel", st)
	ov.set_anchors_preset(Control.PRESET_CENTER)
	ov.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ov.grow_vertical = Control.GROW_DIRECTION_BOTH
	ov.custom_minimum_size = Vector2(1180, 620)
	ov.visible = false
	add_child(ov)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	ov.add_child(v)
	ov_title = lbl("", 34, INK, G.title_font)
	v.add_child(ov_title)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 300
	left.add_theme_constant_override("separation", 4)
	h.add_child(left)
	left.add_child(lbl("Par classe", 20, Color("#8a5a00")))
	ov_cls = VBoxContainer.new()
	left.add_child(ov_cls)
	left.add_child(HSeparator.new())
	left.add_child(lbl("Par niveau", 20, Color("#8a5a00")))
	ov_lvl = VBoxContainer.new()
	left.add_child(ov_lvl)
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(sc)
	ov_list = VBoxContainer.new()
	ov_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ov_list.add_theme_constant_override("separation", 2)
	sc.add_child(ov_list)
	v.add_child(lbl("TAB pour fermer · cliquez une ligne pour voir la fiche", 13, Color(INK, 0.7), G.ui_font_reg))

func toggle_overview() -> void:
	ov.visible = not ov.visible
	if ov.visible:
		render_overview()

func _bar_row(box: VBoxContainer, text: String, n: int, tot: int, col: Color) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l := lbl(text, 14)
	l.custom_minimum_size.x = 120
	h.add_child(l)
	var bar := ColorRect.new()
	bar.color = col
	bar.custom_minimum_size = Vector2(maxf(3, 130.0 * n / maxi(1, tot)), 14)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bar)
	h.add_child(lbl(str(n), 14))
	box.add_child(h)

func render_overview() -> void:
	if ov == null or not ov.visible:
		return
	var advs: Array = G.advs.filter(func(x): return x.entered)
	ov_title.text = "Aventuriers en ville : %d" % advs.size()
	Gfx.clear_children(ov_cls)
	Gfx.clear_children(ov_lvl)
	Gfx.clear_children(ov_list)
	var cols := {"apprenti": Color("#b9a27c"), "ranger": Color("#2f7a3a"), "guerrier": Color("#9aa0aa"), "magicien": Color("#5a3aa0"), "clerc": Color("#e0c050")}
	for k in D.CLASSES:
		var n := advs.filter(func(x): return x.cls == k).size()
		if n or k == "apprenti" or G.unlocked.get(k, false):
			_bar_row(ov_cls, D.CLASSES[k].n, n, advs.size(), cols[k])
	var lv := {}
	for x in advs:
		lv[x.level] = lv.get(x.level, 0) + 1
	var ks := lv.keys()
	ks.sort()
	for k in ks:
		_bar_row(ov_lvl, "Niveau %d" % k, lv[k], advs.size(), Color("#b872ec"))
	if ks.is_empty():
		ov_lvl.add_child(lbl("personne", 14, Color(INK, 0.6)))
	var sorted := advs.duplicate()
	sorted.sort_custom(func(a, b): return a.level > b.level or (a.level == b.level and a.name < b.name))
	var head := _ov_line(["Nom", "Race", "Classe", "Niv.", "Groupe", "Réussite", "État"], true)
	ov_list.add_child(head)
	for x in sorted:
		var ch: Dictionary = G.cave.chance_for(x)
		var line := _ov_line([x.name, D.RACES[x.race].n, x.cls_name(), str(x.level), x.party.name if x.party != null else "–", "%d %%" % roundi(ch.chance * 100), x.status_text()], false)
		var who = x
		line.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and G.advs.has(who):
				ov.visible = false
				G.set_focus(who))
		ov_list.add_child(line)

func _ov_line(cells: Array, head: bool) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(PARCH2 if head else Color(PARCH2, 0.45), PARCH2, 0, 6, 3))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	p.add_child(h)
	var w := [200, 100, 110, 36, 150, 66, 0]
	for i in cells.size():
		var l := lbl(cells[i], 13, INK, G.ui_font if head else G.ui_font_reg)
		l.clip_text = true
		if w[i]:
			l.custom_minimum_size.x = w[i]
		else:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
	return p

## ----------------------------------------------------------- rafraîchissement
func render_hud() -> void:
	s_gold.text = str(G.gold)
	s_stone.text = str(G.stone_total())
	s_rep.text = str(roundi(G.rep))
	s_adv.text = "%d / %d" % [G.advs.size(), G.adv_cap()]
	s_beer.text = str(G.beer)
	s_beer.add_theme_color_override("font_color", RED if G.beer < 50 else INK)
	s_food.text = str(G.food)
	s_food_cap.text = "vivres −%d" % G.advs.size()
	s_food.add_theme_color_override("font_color", RED if G.food < G.advs.size() else INK)
	var out: int = G.vills.filter(func(v): return v.home == null).size()
	s_vil.text = str(G.vills.size())
	s_vil_cap.text = ("%d sans abri" % out) if out else "habitants"
	s_vil_cap.add_theme_color_override("font_color", RED if out else Color(INK, 0.62))
	threat_fill.size.x = 146 * clampf(G.threat / 100.0, 0, 1)
	threat_fill.color = RED if G.countdown >= 0 or G.enemies.size() else Color("#e5632a")
	if G.countdown >= 0:
		s_wave.text = "attaque dans %d s" % ceili(G.countdown)
	elif G.enemies.size():
		s_wave.text = "%d ennemis !" % G.enemies.size()
	elif G.calm > 0:
		s_wave.text = "accalmie : %d min" % ceili(G.calm / 60)
	else:
		s_wave.text = "%d vague%s repoussée%s" % [G.waves_won, "s" if G.waves_won > 1 else "", "s" if G.waves_won > 1 else ""]
	var sig := str([G.stone_total(), G.gold / 25, G.taverne() != null, G.find_b("poste") != null, G.build_mode, cards.keys().filter(func(id): return _card_info(id).why == "")])
	if sig != last_sig:
		last_sig = sig
		render_build()
		render_cave()
	render_info()
	render_overview()

func step(real: float) -> void:
	if toast_t > 0:
		toast_t -= real
		if toast_t < 0.6:
			toast_p.modulate.a = maxf(0, toast_t / 0.6)
	if reward_t > 0:
		reward_t -= real
		reward_p.modulate.a = minf(1, reward_p.modulate.a + real * 3)
	else:
		reward_p.modulate.a = maxf(0, reward_p.modulate.a - real * 3)
