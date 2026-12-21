extends CanvasLayer
## Interface « registre relié » (styles : registre.gd) : caisse en haut à gauche, temps au centre,
## colonne de la ville et du donjon à droite, doléances à gauche, fiche et barre de construction en bas, écrans.

const WOOD := Registre.ENCRE
const PARCH := Registre.PAPIER
const PARCH2 := Color("#e9dab5")
const INK := Registre.ENCRE
## bouton principal, carte ou onglet choisi : encre rouge (voir style_button)
const GOLD := Color("#f5b82e")
const RED := Registre.ROUGE
const BLUE := Registre.BLEU
const GREEN := Color("#3f7a34")
const BROWN := Color("#7a5630")
const VIOLET := Color("#6b4a96")
const OCRE := Color("#b5791a")
## largeur de la tranche de signets, collée au bord gauche
const TR_W := 56
## marge de l'interface au bord de l'écran, et largeur de la fiche
const EDGE := 20
const INFO_W := 330
const HOVER_W := 340
## catégories du menu de construction : un signet par catégorie sur la tranche gauche (« floors » : volet rangé par niveau du donjon)
const CATS := [
	{"name": "Voirie", "col": "#6b5a45", "icon": "route", "ids": ["route", "route_emp", "pont", "canal", "tourniquet", "ru_pont", "ru_tunnel", "demolir"]},
	{"name": "Accueil", "col": "#2f6b4a", "icon": "taverne", "ids": ["taverne", "boutique", "auberge", "bains", "fripier", "comptoir", "guilde", "arene", "camp", "ecurie", "maison", "entrepot", "buvette", "balayeur"]},
	{"name": "Vivres", "col": "#8a6414", "icon": "ferme", "ids": ["ferme", "champ", "brasserie"]},
	{"name": "Guerrier", "col": "#b8571c", "icon": "forgeron", "ids": ["mine", "fonderie", "forgeron"]},
	{"name": "Ranger", "col": "#3d7a3a", "icon": "archerie", "ids": ["bucheron", "scierie", "archerie"]},
	{"name": "Magicien", "col": "#54348a", "icon": "echoppe", "ids": ["mandragore", "alambic", "echoppe"]},
	{"name": "Prêtre", "col": "#857b62", "icon": "temple", "ids": ["rucher", "ciergerie", "temple"]},
	{"name": "Hybrides", "col": "#8b4a20", "icon": "arbaleterie", "ids": ["arbaleterie", "forge_benie", "fourbisseur", "serre", "tonnelier", "funebre"]},
	{"name": "Légende", "col": "#a8801a", "icon": "lg_lame", "ids": ["lg_lame", "lg_arba", "lg_druide", "lg_traqueur", "lg_paladin", "lg_necro"]},
	{"name": "Donjon", "col": "#39404e", "icon": "crypte", "floors": true, "ids": ["rats", "clocher", "puits", "plongeoir", "crypte", "corbillard", "tombe", "ogres", "monteplats", "marmite",
		"faille", "ascenseur", "toboggan", "embarcadere", "cloche", "plongeon", "galerie", "wagonnet", "tyrolienne", "bibliotheque", "portail", "trappe",
		"escalier", "wyverne", "gueule"]},
	{"name": "Garde", "col": "#a5301f", "icon": "tour", "ids": ["tour", "muraille", "porte", "poste", "prison", "carriere", "magetour"]},
	{"name": "Décor", "col": "#2c6a7c", "icon": "fleurs", "ids": ["fleurs", "lampion", "fontaine", "statue", "kiosque"]},
]
## noms courts des cartes (le nom complet est dans la fiche au survol)
const SHORT := {"rats": "Fromagerie", "clocher": "Clocher", "puits": "Monte-seau", "plongeoir": "Saut", "crypte": "Mausolée", "corbillard": "Corbillard", "tombe": "Tombe",
	"ogres": "Portail", "monteplats": "Monte-plats", "marmite": "Marmite", "faille": "Basalte", "ascenseur": "Ascenseur", "toboggan": "Toboggan",
	"embarcadere": "Barque", "cloche": "Cloche", "plongeon": "Plongeoir", "galerie": "Galerie", "wagonnet": "Wagonnet", "tyrolienne": "Tyrolienne",
	"bibliotheque": "Passage", "portail": "Runes", "trappe": "Trappe", "escalier": "Escalier", "wyverne": "Wyverne", "gueule": "Gueule", "recherche": "Recherche", "mandragore": "Mandragores", "alambic": "Alambic", "rucher": "Rucher", "route": "Route", "route_emp": "Employés", "demolir": "Démolir", "prison": "Prison", "guilde": "Guilde", "arene": "Bagarres", "camp": "Entraînement", "echoppe": "Enchanteur", "comptoir": "Comptoir", "tour": "Tour", "poste": "Gardes", "balayeur": "Balayeur", "buvette": "Buvette", "bains": "Bains", "pont": "Pont", "canal": "Canal", "tourniquet": "Tourniquet", "ru_pont": "Pont de ru", "ru_tunnel": "Tunnel de ru", "maison": "Maison", "entrepot": "Entrepôt", "fleurs": "Fleurs", "kiosque": "Barde", "arbaleterie": "Arbalèterie", "forge_benie": "Forge bénie", "fourbisseur": "Fourbisseur", "serre": "Serre", "tonnelier": "Pieux", "funebre": "Funèbre", "lg_lame": "Forge-étoile", "lg_arba": "Horlogerie", "lg_druide": "Bosquet", "lg_traqueur": "Spectres", "lg_paladin": "Jugement", "lg_necro": "Observatoire"}

const VIGNETTE := """
shader_type canvas_item;
void fragment() {
	vec2 d = UV - 0.5;
	float v = smoothstep(0.85, 0.25, length(d * vec2(1.15, 1.0)));
	COLOR = vec4(0.0, 0.0, 0.0, (1.0 - mix(0.72, 1.0, v)));
}
"""

const ICONS := {
	"tale": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M2 5c4-2 7-1 10 1 3-2 6-3 10-1v14c-4-2-7-1-10 1-3-2-6-3-10-1z" fill="#fff6dd" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M12 6v14M5 9h4M5 12h4M15 9h4M15 12h4" stroke="#8a5a00" stroke-width="1.5"/></svg>',
	"rare": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M2 5c4-2 7-1 10 1 3-2 6-3 10-1v14c-4-2-7-1-10 1-3-2-6-3-10-1z" fill="#d9ccff" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M12 6v14" stroke="#5b3fa8" stroke-width="1.5"/><circle cx="17" cy="15" r="4.2" fill="#7b4fd6" stroke="#3a2314" stroke-width="1.6"/><path d="M17 12.6l.8 1.6 1.7.2-1.3 1.1.4 1.7-1.6-.9-1.6.9.4-1.7-1.3-1.1 1.7-.2z" fill="#ffe27a"/></svg>',
	"epic": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M2 5c4-2 7-1 10 1 3-2 6-3 10-1v14c-4-2-7-1-10 1-3-2-6-3-10-1z" fill="#ffe08a" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M12 6v14" stroke="#a86a00" stroke-width="1.5"/><path d="M17 9.5l1.6 3.2 3.4.5-2.5 2.4.6 3.4-3.1-1.6-3.1 1.6.6-3.4-2.5-2.4 3.4-.5z" fill="#e0402a" stroke="#3a2314" stroke-width="1.2" stroke-linejoin="round"/></svg>',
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
## niveau de ville, au-dessus des chiffres de la colonne
var town_l: Label
var s_beer: Label
var s_food: Label
var s_tales: Label
var s_rare: Label
var rep_chip: Control
var tree_rare: Label
var tree_epic: Label
var tree_epic_icon: Control
var s_epic: Label
var epic_chip: Control
## barre de récolte à la main (suit la souris)
var harvest_p: PanelContainer
var harvest_fill: ColorRect
var harvest_l: Label
## bannière : portraits, bouton « Poser maintenant », cartes qui volent vers la barre
var reward_icons: HBoxContainer
var reward_btn: Button
var reward_build := ""
var reward_fly: Array = []
## cartes neuves (débloquées, jamais posées) : badge « Nouveau ! »
var new_cards := {}
var tales_chip: Control
var hint_l: Label
var tree: Control
var tree_tabs := {}
var tree_pages := {}
## cadre de chaque page (la page elle-même, ou le défilement qui la contient)
var tree_boxes := {}
var tree_nodes := {}
var tree_tales: Label
var tree_gold: Label
var tree_branch := "heros"
var info_sell: GridContainer
## Boutique : un bouton par étal (clic : réserver l'étal à une arme)
var info_etals: GridContainer
## consignes de livraison (fournisseur) ou matières acceptées (entrepôt spécialisé) : un bouton par client ou par matière
var info_opts: GridContainer
var info_opts_t: Label
var info_up: Button
var ov: Control
var ov_cls: VBoxContainer
var ov_lvl: VBoxContainer
var ov_list: VBoxContainer
var ov_title: Label
var s_wave: Label
var threat_fill: ColorRect
var threat_box: HBoxContainer
## recherche en cours (barre du haut, visible seulement pendant une recherche)
var study_chips := {}
var speed_btns: Array = []
var stars: Label
## niveau du donjon déplié dans le panneau de droite
var sel_floor := 0
var dg_crowd: Label = null
var cxp_label: Label
var cxp_fill: ColorRect
var cxp_small: Label
var floors_box: VBoxContainer
var info: PanelContainer
var info_title: Label
var info_cls: Label
var info_tiles: HBoxContainer
var info_rows: VBoxContainer
var info_meter: ColorRect
var info_small: Label
var toast_l: Label
var toast_p: PanelContainer
var gold_chip: Control
var s_food_cap: Label
var s_beer_cap: Label
## dernier total de bière vu : ses variations alimentent G.flow("beer")
var beer_seen := -1
## bandeau du temps (la météo y glisse son jeton) et lignes de paie au pied de la colonne
var sky_box: HBoxContainer
var foot: VBoxContainer
var foot_pay: Label
var foot_tax: Label
var foot_fee: Label
## éphéméride : jour affiché, page qui s'envole (1 → 0)
var cal: Control
var cal_day := 0
var cal_flip := 0.0
var info_alert: Label
var s_gold_cap: Label
var cave_toggle: Button
## fiche du donjon (rang, expérience, note), ouverte d'un clic sur la grotte
var rank_panel: PanelContainer
var rank_note: Label
## menu de construction : signets de la tranche (`tab_btns`), un volet par catégorie (`volets`), catégorie ouverte `cat` (-1 : aucune),
## épinglée d'un clic `pin` ; lignes du volet Donjon (`floor_rows`)
var cat := -1
var pin := -1
var tranche: VBoxContainer
var tab_btns: Array = []
var volets: Array = []
var floor_rows: Array = []
var res_btn: Button
var volet_t := 0.0
var mute_rect := Rect2()
var hover_y := 0.0
var cards := {}
var mode_l: Label
var shown_mode := "?"
var quality_btn: Button = null
var hover: PanelContainer
var hover_id := ""
var h_title: Label
var h_key: Label
var h_cost: Label
var h_desc: Label
var h_note: Label
var h_why: Label
var toast_t := 0.0
var banner_p: PanelContainer
var banner_l: Label
var reward_p: PanelContainer
## Fronde des Tabliers : panneau de réponse
var fronde_p: PanelContainer
var fronde_text: Label
var fronde_btns := {}
var reward_title: Label
var reward_list: VBoxContainer
var reward_t := 0.0
var toast_dark: StyleBox = null
var toast_gold: StyleBoxFlat = null
var reward_x: Button
var drag_rect: Panel
## registre des doléances
const BOOK_ROWS := 6
const BOOK_W := 300
var book: PanelContainer
var book_body: VBoxContainer
var book_toggle: Button
var book_state: Label
var book_none: Label
var book_rows: Array = []
var book_order: Array = []
var start_screen: Control
var over_screen: Control
var over_text: Label
## menu d'Échap (Reprendre, Sauvegarder, Charger) et écran de chargement des dernières sauvegardes
var pause_menu: Control
var load_screen: Control
var load_row: HBoxContainer
var load_none: Label
var load_btn: Button
var last_sig := ""
var icon_cache := {}

## ----------------------------------------------------------- styles
func sb(bg: Color, border: Color = WOOD, bw: int = 3, radius: int = 14, pad: float = 8, shadow: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(mini(bw, 2))
	s.set_corner_radius_all(mini(radius, 6))
	s.set_content_margin_all(pad)
	if shadow:
		s.shadow_color = Color(0.12, 0.06, 0.02, 0.35)
		s.shadow_size = 6
		s.shadow_offset = Vector2(0, 4)
	return s

func lbl(text: String = "", size: int = 16, color: Color = INK, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font if font != null else Registre.txt)
	l.add_theme_font_size_override("font_size", Registre.fs(size) if font != Registre.num else size)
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

## Icône d'un bâtiment : portrait du modèle 3D (Portrait), SVG pour les outils.
func bicon(id: String) -> Texture2D:
	return Portrait.get_tex(id) if Portrait.has_model(id) else icon(BMesh.icon_svg(id), 2.0)

func bicon_rect(id: String, sz: Vector2) -> TextureRect:
	var r := icon_rect("", sz)
	r.texture = bicon(id)
	return r

func icon_rect(svg: String, sz: Vector2, scale_k: float = 1.0) -> TextureRect:
	var r := TextureRect.new()
	if svg != "":
		r.texture = icon(svg, scale_k)
	r.custom_minimum_size = sz
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

## GOLD désigne le bouton principal : encre rouge sur papier clair. Les autres sont à l'encre brune.
func style_button(b: Button, bg: Color = Color("#fffaf0"), hover: Color = Color("#fff3d0"), radius: int = 9, bw: int = 2) -> void:
	var ink := INK
	if bg == GOLD:
		bg = Color("#fffaf0")
		hover = Color("#fde3d6")
		ink = RED
	b.add_theme_stylebox_override("normal", sb(bg, ink, bw, radius, 5))
	b.add_theme_stylebox_override("hover", sb(hover, ink, bw, radius, 5))
	b.add_theme_stylebox_override("pressed", sb(hover.darkened(0.08), ink, bw, radius, 5))
	b.add_theme_stylebox_override("disabled", sb(Color(bg, 0.35), Color(WOOD, 0.35), bw, radius, 5))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_font_override("font", Registre.txt)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, ink)
	b.add_theme_color_override("font_disabled_color", Color(INK, 0.45))

func panel(pad: Vector2 = Vector2(12, 8)) -> PanelContainer:
	var p := PanelContainer.new()
	Registre.page(p, pad)
	return p

## ----------------------------------------------------------- construction de l'interface
func _ready() -> void:
	layer = 1
	Registre.init_fonts()
	# petit clic sur tous les boutons de l'interface, y compris ceux créés plus tard
	get_tree().node_added.connect(func(n: Node):
		if n is BaseButton and is_ancestor_of(n) and not n.has_meta("click"):
			n.set_meta("click", true)
			(n as BaseButton).pressed.connect(Fx.sfx.bind("click")))
	var th := Theme.new()
	th.set_stylebox("panel", "TooltipPanel", sb(PARCH, WOOD, 2, 8, 6))
	th.set_color("font_color", "TooltipLabel", INK)
	th.set_font("font", "TooltipLabel", Registre.reg)
	th.set_font_size("font_size", "TooltipLabel", 16)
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
	_build_book()
	_build_info()
	_build_bottom()
	_build_overlays()
	_build_overview()
	_build_tree()
	_build_fronde()
	_build_repair()
	_build_screens()

## Jeton de la barre du haut : icône, valeur, petite légende.
## Jeton : icône, valeur à la plume, petite note à côté (cachée si vide). Rend [jeton, valeur, note, boîte des deux].
func _chip(svg: String, caption: String, tip: String, icon_px: int = 26, num_px: int = 25) -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	p.tooltip_text = tip
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	h.add_child(icon_rect(svg, Vector2(icon_px, icon_px), 1.5))
	var v := BoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := lbl("0", num_px, INK, Registre.num)
	v.add_child(l)
	var c := lbl(caption, 18, RED, Registre.num)
	c.visible = caption != ""
	v.add_child(c)
	h.add_child(v)
	p.add_child(h)
	return [p, l, c, v]

## Jeton d'une recherche en cours, caché tant que sa file est vide ; un clic ouvre l'arbre.
func _study_chip(h: HBoxContainer, slot: String, svg: String, tip: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Registre.feuillet())
	p.tooltip_text = tip + " · clic : arbre de recherche (T)"
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(r)
	r.add_child(icon_rect(svg, Vector2(24, 24), 1.5))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(v)
	var l := lbl("", 14)
	v.add_child(l)
	var g := _gauge(Vector2(150, 8), RED)
	v.add_child(g.get_parent())
	p.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not tree.visible:
			toggle_tree()
			set_branch(slot))
	p.visible = false
	h.add_child(p)
	study_chips[slot] = {"p": p, "l": l, "fill": g, "tip": p.tooltip_text, "id": ""}

## Jauge tracée à l'encre ; rend le remplissage (largeur utile : parent − 4).
func _gauge(sz: Vector2, col: Color) -> ColorRect:
	var bar := Panel.new()
	bar.custom_minimum_size = sz
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.clip_contents = true
	bar.add_theme_stylebox_override("panel", sb(Color(1, 1, 1, 0.35), WOOD, 2, 2, 0))
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := ColorRect.new()
	fill.color = col
	fill.position = Vector2(2, 2)
	fill.size = Vector2(0, sz.y - 4)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(fill)
	return fill

func _gap(box: HBoxContainer, w: float = 8) -> void:
	var g := Control.new()
	g.custom_minimum_size.x = w
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(g)

func _build_top() -> void:
	# la caisse et les réserves
	var p := panel(Vector2(14, 1))
	p.position = Vector2(EDGE, 16)
	p.custom_minimum_size.y = 64
	add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	p.add_child(h)
	var a := _chip(ICONS.gold, "", "Or")
	s_gold = a[1]
	gold_chip = a[0]
	s_gold_cap = a[2]
	h.add_child(a[0])
	a = _chip(ICONS.beer, "", "Bière locale dans les caves des tavernes (1 par chope servie).\nLa brasserie remplit des tonneaux de %d chopes ; les feux follets les livrent par l'entrée des employés, derrière la taverne." % D.KEG)
	s_beer = a[1]
	s_beer_cap = a[2]
	h.add_child(a[0])
	a = _chip(ICONS.food, "", "Nourriture : chaque aventurier mange 1 par cycle de 30 s ; une ferme en produit 50, +50 par niveau")
	s_food = a[1]
	s_food_cap = a[2]
	h.add_child(a[0])
	a = _chip(ICONS.stone, "", "Pierre en stock dans les carrières : sert aux tours, murailles et portes")
	s_stone = a[1]
	h.add_child(a[0])
	# le temps : météo (glissée ici par Meteo), menace, vitesse
	p = panel(Vector2(14, 1))
	p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.offset_top = 16
	p.offset_left = 15
	p.offset_right = 15
	p.custom_minimum_size.y = 64
	add_child(p)
	h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	p.add_child(h)
	sky_box = h
	_build_calendar(h)
	var t := PanelContainer.new()
	t.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	t.tooltip_text = "Menace : à 100 %, une vague est annoncée"
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(t)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 7)
	th.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# jauge de menace masquée tant que les vagues d'attaque sont désactivées
	th.visible = D.WAVES
	threat_box = th
	t.add_child(th)
	th.add_child(icon_rect(ICONS.threat, Vector2(28, 28), 1.5))
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", -1)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	th.add_child(tv)
	threat_fill = _gauge(Vector2(136, 13), RED)
	tv.add_child(threat_fill.get_parent())
	s_wave = lbl("", 12, Color(INK, 0.65))
	tv.add_child(s_wave)
	var sp := HBoxContainer.new()
	sp.add_theme_constant_override("separation", 0)
	sp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(sp)
	for s in [0, 1, 2, 3]:
		var b := Button.new()
		b.text = "II" if s == 0 else "x%d" % s
		b.tooltip_text = "Pause (P ou Échap)" if s == 0 else "Vitesse x%d" % s
		b.custom_minimum_size = Vector2(38, 38)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", Registre.txt)
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(func(): set_speed(s))
		sp.add_child(b)
		speed_btns.append(b)
	set_speed(1)
	# recherches en cours (une par branche) : feuillets sous le bandeau
	var st := HBoxContainer.new()
	st.set_anchors_preset(Control.PRESET_CENTER_TOP)
	st.grow_horizontal = Control.GROW_DIRECTION_BOTH
	st.offset_top = 88
	st.offset_left = 15
	st.offset_right = 15
	st.add_theme_constant_override("separation", 10)
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(st)
	_study_chip(st, "heros", ICONS.tale, "Recherche de héros en cours")
	_study_chip(st, "ville", ICONS.rare, "Recherche de la ville en cours")
	_study_chip(st, "donjon", ICONS.rare, "Recherche du donjon en cours")

## ----------------------------------------------------------- éphéméride
## Un jour = un cycle de D.FOOD_CYCLE s : les héros mangent, les fermes récoltent. La page se détache à chaque cycle ;
## le trait rouge au pied de la page avance pendant le jour, la pastille d'or annonce la paie du jour.
func _build_calendar(h: HBoxContainer) -> void:
	cal = Control.new()
	cal.custom_minimum_size = Vector2(42, 54)
	cal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cal.mouse_filter = Control.MOUSE_FILTER_STOP
	cal.draw.connect(_draw_calendar)
	h.add_child(cal)

func _cal_page(day: int, k: float, alpha: float, off: Vector2, rot: float) -> void:
	cal.draw_set_transform(off + Vector2(21, 30), rot, Vector2.ONE)
	var r := Rect2(-18, -20, 36, 42)
	cal.draw_rect(Rect2(r.position + Vector2(2, 2), r.size), Color(0, 0, 0, 0.18 * alpha))
	cal.draw_rect(r, Color(Color("#fffaf0"), alpha))
	cal.draw_rect(Rect2(r.position, Vector2(r.size.x, 11)), Color(RED, alpha))
	cal.draw_rect(r, Color(INK, alpha), false, 1.5)
	cal.draw_string(Registre.txt, Vector2(r.position.x, r.position.y + 9), "JOUR", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 9, Color(Color("#fffaf0"), alpha))
	var n := str(day)
	var fs := 22 if n.length() < 3 else (17 if n.length() < 4 else 13)
	cal.draw_string(Registre.num, Vector2(r.position.x, r.position.y + 33), n, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, Color(INK, alpha))
	# le jour qui passe
	cal.draw_line(Vector2(r.position.x + 5, r.end.y - 4), Vector2(r.end.x - 5, r.end.y - 4), Color(INK, 0.15 * alpha), 2.0)
	if k > 0:
		cal.draw_line(Vector2(r.position.x + 5, r.end.y - 4), Vector2(r.position.x + 5 + (r.size.x - 10) * k, r.end.y - 4), Color(RED, alpha), 2.0)
	# la paie tombe avant la fin du jour : pastille d'or à l'endroit du trait où elle tombera
	if G.first_hero and not G.strike and alpha >= 1.0:
		var left := D.PAY_CYCLE - G.pay_t
		var at := k + left / D.FOOD_CYCLE
		if at <= 1.0:
			var p := Vector2(r.position.x + 5 + (r.size.x - 10) * at, r.end.y - 4)
			cal.draw_circle(p, 3.2, Color("#ffd447"))
			cal.draw_arc(p, 3.2, 0, TAU, 12, INK, 1.0)
	# anneaux de reliure
	for x in [-9, 9]:
		cal.draw_arc(Vector2(x, r.position.y), 3.0, PI, TAU, 8, Color(INK, alpha), 1.6)
	cal.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _draw_calendar() -> void:
	var k := clampf(G.food_t / D.FOOD_CYCLE, 0, 1)
	_cal_page(cal_day, k, 1.0, Vector2.ZERO, 0)
	if cal_flip > 0:
		var t := 1.0 - cal_flip
		_cal_page(cal_day - 1, 1.0, cal_flip, Vector2(t * 10, -t * 26), -t * 0.6)

func _render_calendar() -> void:
	if cal == null:
		return
	if G.day != cal_day:
		var turn := cal_day > 0 and G.day == cal_day + 1
		cal_day = G.day
		if turn:
			cal_flip = 1.0
			var tw := cal.create_tween()
			tw.tween_method(func(v: float):
				cal_flip = v
				cal.queue_redraw(), 1.0, 0.0, 0.7).set_ease(Tween.EASE_IN)
	cal.queue_redraw()
	var meal := ceili(D.FOOD_CYCLE - G.food_t)
	var pay := "la paie commence avec le premier héros" if not G.first_hero else ("GRÈVE : la paie est retentée chaque seconde" if G.strike else "paie dans %d s (%d or)" % [ceili(D.PAY_CYCLE - G.pay_t), G.payroll().total])
	cal.tooltip_text = "Jour %d\nUn jour = un cycle de %d s : chaque héros mange 1 nourriture, chaque ferme récolte.\nFin du jour dans %d s · %s.\nLa pastille d'or marque l'instant de la paie, quand elle tombe dans la journée." % [G.day, roundi(D.FOOD_CYCLE), meal, pay]

## La vitesse choisie est entourée à l'encre rouge.
func set_speed(s: int) -> void:
	G.speed = s
	for i in speed_btns.size():
		var b: Button = speed_btns[i]
		var on: bool = i == s
		var ring := StyleBoxFlat.new()
		ring.bg_color = Color(1, 1, 1, 0.4 if on else 0.0)
		ring.border_color = RED
		ring.set_border_width_all(3 if on else 0)
		ring.set_corner_radius_all(19)
		for k in ["normal", "pressed"]:
			b.add_theme_stylebox_override(k, ring)
		var hv: StyleBoxFlat = ring.duplicate()
		hv.bg_color = Color(1, 1, 1, 0.6)
		b.add_theme_stylebox_override("hover", hv)
		for c in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(c, RED if on else Color(INK, 0.6))

func _build_cave() -> void:
	var p := panel(Vector2(13, 9))
	p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.offset_right = -EDGE
	p.offset_top = 16
	p.custom_minimum_size.x = 326
	p.draw.connect(Registre.ruban.bind(p))
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	p.add_child(v)
	# en tête, toujours visibles : réputation, récits, habitants, héros (et de quoi replier la colonne)
	var t := HBoxContainer.new()
	t.add_theme_constant_override("separation", 8)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 0)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(h)
	cave_toggle = Button.new()
	cave_toggle.text = "–"
	cave_toggle.tooltip_text = "Replier / déplier la colonne"
	cave_toggle.custom_minimum_size = Vector2(28, 28)
	cave_toggle.focus_mode = Control.FOCUS_NONE
	cave_toggle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cave_toggle.add_theme_font_size_override("font_size", 18)
	style_button(cave_toggle)
	t.add_child(cave_toggle)
	v.add_child(t)
	# niveau de ville
	town_l = lbl("", 17, INK, Registre.reg)
	town_l.mouse_filter = Control.MOUSE_FILTER_PASS
	town_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(town_l)
	# la ville en cinq chiffres
	var a := _chip(ICONS.rep, "", "Réputation de la ville", 22, 21)
	s_rep = a[1]
	rep_chip = a[0]
	var all := [a[0]]
	a = _chip(ICONS.tale, "", "Récits ordinaires : +1 par histoire partagée en terrasse. Ils paient l'arbre de recherche (T)", 22, 21)
	s_tales = a[1]
	tales_chip = a[0]
	all.append(a[0])
	a = _chip(ICONS.rare, "", "Récits peu communs : exploits du donjon racontés à la taverne par les guerriers et les rangers.\nIls débloquent la mine, le bûcheron, les chaînes du magicien et du prêtre, le donjon et la suite de l'arbre (T)", 22, 21)
	s_rare = a[1]
	all.append(a[0])
	a = _chip(ICONS.epic, "", "Récits épiques : exploits du donjon des classes de niveau 2 (arbalétriers, paladins…), racontés à la taverne.\nIls ouvrent les classes avancées et l'entrepôt spécialisé (T)", 22, 21)
	s_epic = a[1]
	epic_chip = a[0]
	all.append(a[0])
	a = _chip(ICONS.vil, "", "Habitants : un employé par bâtiment, plus les transporteurs", 22, 21)
	s_vil = a[1]
	all.append(a[0])
	a = _chip(ICONS.adv, "", "Aventuriers en ville · TAB : vue d'ensemble", 22, 21)
	s_adv = a[1]
	all.append(a[0])
	for i in all.size():
		if i:
			var gap := Control.new()
			gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_child(gap)
		all[i].get_child(0).add_theme_constant_override("separation", 3)
		h.add_child(all[i])
	# le donjon : rang, expérience, note ; fiche ouverte d'un clic sur la grotte (`show_rank`)
	rank_panel = panel(Vector2(14, 10))
	rank_panel.visible = false
	rank_panel.custom_minimum_size.x = 320
	add_child(rank_panel)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 4)
	rank_panel.add_child(rv)
	var rt := HBoxContainer.new()
	var rtl := lbl("Le donjon", 22, INK, Registre.tit)
	rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt.add_child(rtl)
	var rx := Button.new()
	rx.text = "✕"
	rx.focus_mode = Control.FOCUS_NONE
	rx.custom_minimum_size = Vector2(26, 26)
	rx.add_theme_font_override("font", G.ui_font)
	style_button(rx, PARCH2, Color("#f0a090"), 8, 2)
	rx.pressed.connect(func(): rank_panel.visible = false)
	rt.add_child(rx)
	rv.add_child(rt)
	var x := HBoxContainer.new()
	x.add_theme_constant_override("separation", 8)
	cxp_label = lbl("Rang 1", 15)
	x.add_child(cxp_label)
	cxp_fill = _gauge(Vector2(50, 10), Color("#7a4bb0"))
	var bar: Control = cxp_fill.get_parent()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	x.add_child(bar)
	cxp_small = lbl("", 13, Color(INK, 0.75), Registre.reg)
	x.add_child(cxp_small)
	stars = lbl("", 14, OCRE)
	x.add_child(stars)
	rv.add_child(x)
	rank_note = lbl("", 13, Color(INK, 0.8), Registre.reg)
	rank_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rank_note.custom_minimum_size.x = 300
	rv.add_child(rank_note)
	floors_box = VBoxContainer.new()
	floors_box.add_theme_constant_override("separation", 0)
	# marge rouge du papier à comptes, entre les numéros et les noms
	floors_box.draw.connect(func(): floors_box.draw_line(Vector2(28, 0), Vector2(28, floors_box.size.y), Color(0.79, 0.34, 0.29, 0.6), 1.5))
	v.add_child(floors_box)
	foot = VBoxContainer.new()
	foot.add_theme_constant_override("separation", -2)
	v.add_child(foot)
	var rule := Control.new()
	rule.custom_minimum_size.y = 8
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.draw.connect(func():
		rule.draw_line(Vector2(0, 2), Vector2(rule.size.x, 2), INK, 1.2)
		rule.draw_line(Vector2(0, 5), Vector2(rule.size.x, 5), INK, 1.2))
	foot.add_child(rule)
	# droit d'entrée au donjon : − et + (Maj : par 10)
	var fr := HBoxContainer.new()
	fr.add_theme_constant_override("separation", 6)
	fr.tooltip_text = "Droit d'entrée au donjon, payé par chaque héros qui descend, par la grotte ou par un accès.\nUn débutant trouve correct %d or, et chaque niveau ajoute %d or (double pour un Héros de Renom).\nAu-delà, il hésite et peut repartir fâché ; au double, il refuse toujours.\nClic : ±1 · Maj+clic : ±10 · 1 or au minimum." % [roundi(D.ENTRY_FAIR), roundi(D.ENTRY_FAIR_LV)]
	fr.mouse_filter = Control.MOUSE_FILTER_STOP
	var fl := lbl("Entrée au donjon", 16)
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fl.mouse_filter = Control.MOUSE_FILTER_PASS
	fr.add_child(fl)
	for d in [-1, 1]:
		var fb := Button.new()
		fb.text = "–" if d < 0 else "+"
		fb.custom_minimum_size = Vector2(26, 24)
		fb.focus_mode = Control.FOCUS_NONE
		fb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fb.add_theme_font_size_override("font_size", 16)
		style_button(fb)
		for k in ["normal", "hover", "pressed"]:
			fb.get_theme_stylebox(k).set_content_margin_all(0)
		fb.pressed.connect(func():
			G.set_entry_fee(G.entry_fee + d * (10 if Input.is_key_pressed(KEY_SHIFT) else 1))
			foot_fee.text = "%d or" % G.entry_fee)
		if d > 0:
			foot_fee = lbl("%d or" % G.entry_fee, 21, BLUE, Registre.num)
			foot_fee.custom_minimum_size.x = 58
			foot_fee.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			fr.add_child(foot_fee)
		fr.add_child(fb)
	foot.add_child(fr)
	for nm in ["Prochaine paie", "Impôt du Baron"]:
		var r := HBoxContainer.new()
		var l := lbl(nm, 16)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(l)
		var n := lbl("", 21, RED, Registre.num)
		r.add_child(n)
		foot.add_child(r)
		if foot_pay == null:
			foot_pay = n
		else:
			foot_tax = n
	cave_toggle.pressed.connect(func():
		floors_box.visible = not floors_box.visible
		foot.visible = floors_box.visible
		cave_toggle.text = "–" if floors_box.visible else "+"
		p.reset_size())

## Registre des doléances : les plaintes récentes, regroupées. Un clic montre le lieu concerné.
func _build_book() -> void:
	book = PanelContainer.new()
	book.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	book.position = Vector2(EDGE, 92)
	add_child(book)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	book.add_child(v)
	# feuillet de tête : état de la ville, et de quoi replier les plaintes
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", Registre.feuillet())
	top.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(top)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 10)
	top.add_child(th)
	book_state = lbl("", 14, BROWN)
	book_state.mouse_filter = Control.MOUSE_FILTER_STOP
	book_state.tooltip_text = "Propreté : baisse avec les saletés dans les rues.\nCharme : part des bâtiments situés dans un quartier décoré.\nPersonnel : moral moyen des employés et transporteurs. Sous 50 %, ils travaillent au ralenti ; sous 25 %, ils servent mal ; à 0, ils démissionnent."
	th.add_child(book_state)
	book_toggle = Button.new()
	book_toggle.text = "–"
	book_toggle.tooltip_text = "Replier / déplier les doléances (L)"
	book_toggle.custom_minimum_size = Vector2(24, 24)
	book_toggle.focus_mode = Control.FOCUS_NONE
	book_toggle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	style_button(book_toggle)
	for k in ["normal", "hover", "pressed"]:
		book_toggle.get_theme_stylebox(k).set_content_margin_all(0)
	book_toggle.pressed.connect(toggle_book)
	th.add_child(book_toggle)
	book_body = VBoxContainer.new()
	book_body.add_theme_constant_override("separation", 7)
	book_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(book_body)
	book_none = lbl("Personne ne se plaint. C'est louche.", 14, Color(INK, 0.8), Registre.reg)
	book_none.add_theme_stylebox_override("normal", Registre.feuillet())
	book_none.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	book_body.add_child(book_none)
	for i in BOOK_ROWS:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.add_theme_stylebox_override("normal", Registre.feuillet())
		b.add_theme_stylebox_override("hover", Registre.feuillet(Color("#fffaf0")))
		b.add_theme_stylebox_override("pressed", Registre.feuillet(PARCH2))
		b.pressed.connect(_on_gripe.bind(i))
		b.visible = false
		var h := HBoxContainer.new()
		h.position = Vector2(Registre.BORD + 9, 3)
		h.add_theme_constant_override("separation", 10)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(h)
		var n := lbl("", 28, RED, Registre.num)
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(n)
		var tv := VBoxContainer.new()
		tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tv.add_theme_constant_override("separation", -4)
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(tv)
		var t := lbl("", 16)
		tv.add_child(t)
		var q := lbl("", 13, Color(INK, 0.7), Registre.reg)
		tv.add_child(q)
		book_body.add_child(b)
		book_rows.append({"b": b, "h": h, "n": n, "t": t, "q": q})

func toggle_book() -> void:
	book_body.visible = not book_body.visible
	book_toggle.text = "–" if book_body.visible else "+"
	book.reset_size()

func render_book() -> void:
	var sm: float = G.city.staff_morale()
	book_state.text = "Propreté %d %% · Charme %d %%%s" % [G.city.cleanliness(), G.city.charm(), (" · Personnel %d %%" % roundi(sm)) if sm >= 0 else ""]
	if not book_body.visible:
		return
	if not ov.visible:
		return
	var most := BOOK_ROWS
	# l'ordre ne change pas sous la souris : on cliquerait sur la mauvaise plainte
	var hovered := book.get_global_rect().has_point(book.get_global_mouse_position())
	var ks: Array = G.city.top_gripes().map(func(x): return x[0])
	if hovered:
		book_order = book_order.filter(func(k): return ks.has(k))
		book_order.append_array(ks.filter(func(k): return not book_order.has(k)))
	else:
		book_order = ks
	var shown := 0
	for i in BOOK_ROWS:
		var r: Dictionary = book_rows[i]
		var on: bool = i < mini(most, book_order.size())
		r.b.visible = on
		if not on:
			continue
		shown += 1
		var k: String = book_order[i]
		var n: int = G.city.gripes[k].size()
		var l: Dictionary = G.city.last_gripe(k)
		var st: bool = D.STAFF_GRIPES.has(k)
		r.n.text = str(n)
		r.n.add_theme_color_override("font_color", BLUE if st else RED)
		r.t.text = ("Personnel : " if st else "") + D.GRIPES[k][1 if n > 1 else 0]
		r.q.text = "« %s »" % l.text if l.text != "" else l.who
		# seule la première plainte est citée ; les autres le sont au survol
		r.q.visible = shown == 1
		r.b.custom_minimum_size = r.h.get_combined_minimum_size() + Vector2(Registre.BORD + 9 + 16, 7)
		r.b.tooltip_text = "%s\n%d %s %s.\n%s\nCliquez pour voir où." % [r.q.text, n, ("employés" if n > 1 else "employé") if st else "héros", D.GRIPES[k][1 if n > 1 else 0], D.GRIPES[k][2]]
	book_none.visible = shown == 0
	if book.size.y > book.get_combined_minimum_size().y + 1:
		book.reset_size()

func _on_gripe(i: int) -> void:
	if i >= book_order.size():
		return
	var pl: Dictionary = G.city.gripe_place(book_order[i])
	if pl.is_empty():
		return
	ov.visible = false
	G.set_focus(pl.b)
	G.main.show_place(pl.pos)
	G.message("Conseil : %s" % D.GRIPES[book_order[i]][2], 5)

func _build_info() -> void:
	info = panel()
	info.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	info.grow_vertical = Control.GROW_DIRECTION_BEGIN
	info.offset_left = TR_W + 10
	info.offset_bottom = -14
	info.custom_minimum_size.x = INFO_W
	info.visible = false
	add_child(info)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	info.add_child(v)
	var top := HBoxContainer.new()
	info_title = lbl("", 26, INK, Registre.tit)
	info_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_title.clip_text = true
	top.add_child(info_title)
	# ce qui cloche, noté en rouge de travers
	info_alert = lbl("", 20, RED, Registre.num)
	info_alert.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_alert.resized.connect(func():
		info_alert.pivot_offset = info_alert.size / 2
		info_alert.rotation = -0.06)
	top.add_child(info_alert)
	var close := Button.new()
	close.text = "×"
	close.tooltip_text = "Fermer (Échap)"
	close.custom_minimum_size = Vector2(28, 28)
	close.focus_mode = Control.FOCUS_NONE
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close.add_theme_font_size_override("font_size", Registre.fs(18))
	style_button(close, PARCH2, Color("#f0a090"), 8, 2)
	close.pressed.connect(func(): G.set_focus(null))
	top.add_child(close)
	v.add_child(top)
	info_cls = lbl("", 14, BROWN, Registre.reg)
	info_cls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info_cls)
	v.add_child(HSeparator.new())
	# fiche d'un personnage : pavés de chiffres, puis lignes « libellé / valeur » alignées
	info_tiles = HBoxContainer.new()
	info_tiles.add_theme_constant_override("separation", 6)
	v.add_child(info_tiles)
	for i in 4:
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.size_flags_stretch_ratio = 1.0
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_theme_stylebox_override("panel", sb(PARCH2, Color(WOOD, 0.35), 1, 8, 4))
		var tv := VBoxContainer.new()
		tv.add_theme_constant_override("separation", -2)
		tv.add_child(_center_lbl("", 21, INK, Registre.num))
		tv.add_child(_center_lbl("", 12, BROWN))
		tile.add_child(tv)
		info_tiles.add_child(tile)
	info_rows = VBoxContainer.new()
	info_rows.add_theme_constant_override("separation", 4)
	v.add_child(info_rows)
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 8)
	info_small = lbl("", 13, INK)
	info_small.custom_minimum_size.x = 120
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
	# comptoir commercial : un bouton par lot à vendre
	info_sell = GridContainer.new()
	info_sell.columns = 2
	info_sell.add_theme_constant_override("h_separation", 6)
	info_sell.add_theme_constant_override("v_separation", 6)
	info_sell.visible = false
	for lot in D.SELL_LOTS:
		var sbtn := Button.new()
		sbtn.add_theme_font_size_override("font_size", Registre.fs(13))
		sbtn.custom_minimum_size = Vector2(130, 34)
		sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbtn.focus_mode = Control.FOCUS_NONE
		sbtn.text = "%d %s → %d or" % [lot[1], D.GOODS[lot[0]][1], lot[2]]
		sbtn.tooltip_text = "Vendre %d %s aux marchands pour %d or" % [lot[1], D.GOODS[lot[0]][1], lot[2]]
		style_button(sbtn, GOLD, GOLD.lightened(0.2), 9, 2)
		sbtn.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		sbtn.pressed.connect(func():
			if G.focus is Building and G.sell(G.focus, lot[0], lot[1], lot[2]):
				render_hud())
		info_sell.add_child(sbtn)
	v.add_child(info_sell)
	info_etals = GridContainer.new()
	info_etals.columns = 2
	info_etals.add_theme_constant_override("h_separation", 6)
	info_etals.add_theme_constant_override("v_separation", 6)
	info_etals.visible = false
	for i in D.ETAL_MAX:
		var eb := Button.new()
		eb.add_theme_font_size_override("font_size", Registre.fs(13))
		eb.custom_minimum_size = Vector2(130, 34)
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eb.focus_mode = Control.FOCUS_NONE
		eb.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		eb.tooltip_text = "Clic : réserver cet étal à une arme (libre, puis chaque arme connue, puis libre)"
		style_button(eb)
		eb.pressed.connect(func():
			if G.focus is Building and G.focus.id == "boutique" and i < G.focus.n_etals():
				G.focus.cycle_lock(i)
				render_hud())
		info_etals.add_child(eb)
	v.add_child(info_etals)
	info_opts_t = lbl("", 14, INK)
	info_opts_t.visible = false
	v.add_child(info_opts_t)
	info_opts = GridContainer.new()
	info_opts.columns = 2
	info_opts.add_theme_constant_override("h_separation", 6)
	info_opts.add_theme_constant_override("v_separation", 6)
	info_opts.visible = false
	for i in 24:
		var ob := Button.new()
		ob.add_theme_font_size_override("font_size", Registre.fs(13))
		ob.custom_minimum_size = Vector2(130, 30)
		ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ob.focus_mode = Control.FOCUS_NONE
		style_button(ob)
		# agit dès l'appui, comme « Agrandir » : la fiche, recalculée cinq fois par seconde, perdrait le clic avant le relâchement
		ob.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		ob.pressed.connect(func():
			if not (G.focus is Building) or not ob.has_meta("opt"):
				return
			var o: String = ob.get_meta("opt")
			if o == "repair":
				Ruine.repair(G.focus)
			elif G.focus.id == "magetour":
				_mage_click(o)
			elif D.STAFF_ONLY.has(G.focus.id):
				G.focus.toggle_accept(o)
			else:
				G.focus.cycle_order(o)
			render_hud())
		info_opts.add_child(ob)
	v.add_child(info_opts)
	# ferme : agrandir d'un niveau
	info_up = Button.new()
	info_up.add_theme_font_size_override("font_size", Registre.fs(14))
	info_up.custom_minimum_size = Vector2(0, 34)
	info_up.focus_mode = Control.FOCUS_NONE
	info_up.visible = false
	style_button(info_up, GOLD, GOLD.lightened(0.2), 9, 2)
	# agit dès l'appui : la fiche est recalculée en continu, un relâchement tardif manquerait le bouton
	info_up.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	info_up.pressed.connect(func():
		if not (G.focus is Building):
			return
		var fb: Building = G.focus
		var cost: int = fb.up_cost()
		if cost > 0 and fb.lv >= G.lv_cap(fb):
			G.message("Il faut la recherche Étages (touche T).", 2.5)
		elif cost > 0 and G.gold < cost:
			G.message("Il manque %d or pour agrandir." % (cost - G.gold), 2.5)
		elif G.upgrade(fb):
			render_hud())
	v.add_child(info_up)

## Fiche de la Tour du mage fou : menu des ordres (`mage_menu` : "" racine, "meteo", "sorts").
var mage_menu := ""

func _mage_opts(b) -> Array:
	var opts: Array = []
	if G.mage() == null:
		info_opts_t.text = "Le mage n'est pas encore à son poste."
		return opts
	var gold := func(n: int) -> String: return "%d or" % n
	match mage_menu:
		"meteo":
			info_opts_t.text = "Quel temps commander ? (%s)" % gold.call(Mage.weather_cost())
			opts.append(["menu:", "← Retour", ""])
			var lw: String = Mage.longer_why()
			opts.append(["longer", "Prolonger · %s" % gold.call(Mage.weather_cost() / 2), "Le temps en cours dure %d s de plus.%s" % [int(Mage.LONGER), "" if lw == "" else "\n" + lw]])
			for w in Mage.weathers():
				opts.append(["wx:" + w, Meteo.WX[w].n, "%s\n· %s" % [Meteo.INFO[w][0], "\n· ".join(Meteo.INFO[w][1])]])
		"sorts":
			info_opts_t.text = "Sorts du mage (un par étage de la tour) :"
			opts.append(["menu:", "← Retour", ""])
			for id in Mage.SPELLS:
				var S: Dictionary = Mage.SPELLS[id]
				var why: String = Mage.spell_why(id)
				var tag: String = gold.call(Mage.spell_cost(id))
				if b.lv < S.lv:
					tag = "étage %d" % S.lv
				elif Mage.on(id):
					tag = "en cours, %d s" % ceili(G.spell_t[id])
				elif why != "":
					tag = "dans %d s" % ceili(G.spell_cd.get(id, 0.0))
				opts.append(["cast:" + id, "%s · %s" % [S.n, tag], "%s%s" % [S.desc, "" if why == "" else "\n" + why]])
		_:
			var why: String = G.siege_why()
			info_opts_t.text = "Ordres au mage (chaque ordre attise sa folie) :"
			opts.append(["siege", "Grande attaque", "%d ennemis arrivent de trois côtés ; les héros de toute la ville accourent. Repoussée : +%d récits, +%d récit peu commun.%s" % [G.siege_size(), D.SIEGE_TALES, D.SIEGE_RARE, "" if why == "" else "\n" + why]])
			var bk: int = Boss.next_i()
			var BL: Dictionary = Boss.LIST[bk]
			var bw: String = Boss.why()
			if bw != "":
				info_opts_t.text += "\nBoss %d indisponible : %s" % [bk + 1, bw]
			opts.append(["boss", "Boss %d · %d or" % [bk + 1, Boss.cost(bk)], "Invoquer %s, %s.\n%s\nVaincu : récits, récits épiques, matériaux. S'il met la taverne à sac, il repart avec une part de la caisse.%s" % [BL.n, BL.sub, BL.tip, "" if bw == "" else "\n" + bw]])
			opts.append(["menu:meteo", "Commander un temps ▸", "Choisir le prochain temps, ou prolonger celui qui est en cours. Le prix monte avec la caisse et à chaque commande."])
			opts.append(["menu:sorts", "Sorts ▸", "Fête, Hâte, Torpeur, Réveil du donjon : un sort par étage de la tour."])
			opts.append(["calm_gold", "Calmer · %s" % gold.call(Mage.calm_gold_cost()), "Folie −%d. À 100 %%, le mage rate une expérience." % int(Mage.CALM_GOLD_BY)])
			if Ruine.damaged().size():
				opts.append(["fixall", "Tout réparer · %d or" % Ruine.repair_all_cost(), "%d bâtiments abîmés remis à neuf d'un coup (les moins chers d'abord si l'or manque)." % Ruine.damaged().size()])
			if G.ruins.size():
				opts.append(["rebuildall", "Tout rebâtir · %d or" % Ruine.rebuild_all_cost(), "%d ruines relevées à leur place, niveaux compris, à %d %% du prix." % [G.ruins.size(), roundi(D.REBUILD_K * 100)]])
			opts.append(["calm_beer", "Calmer · %d chopes" % Mage.CALM_BEER, "Folie −%d, contre %d chopes tirées des caves." % [int(Mage.CALM_BEER_BY), Mage.CALM_BEER]])
	return opts

func _mage_click(o: String) -> void:
	if o.begins_with("menu:"):
		mage_menu = o.substr(5)
	elif o.begins_with("wx:"):
		if Mage.order_weather(o.substr(3)):
			mage_menu = ""
	elif o.begins_with("cast:"):
		Mage.cast(o.substr(5))
	elif o == "longer":
		Mage.longer()
	elif o == "siege":
		G.start_siege()
	elif o == "boss":
		Boss.summon()
	elif o == "fixall":
		Ruine.repair_all()
	elif o == "rebuildall":
		Ruine.rebuild_all()
	elif o == "calm_gold":
		Mage.calm_gold()
	elif o == "calm_beer":
		Mage.calm_beer()

## Consignes de livraison d'un fournisseur, ou matières acceptées par un entrepôt spécialisé.
const ORDER_W := ["jamais", "un peu", "autant", "plus", "beaucoup"]
func _render_opts(b) -> void:
	var opts: Array = []
	if b.id != "magetour":
		mage_menu = ""
	if b.id == "magetour" and b.build_k >= 1.0:
		opts = _mage_opts(b)
	elif D.STAFF_ONLY.has(b.id) and b.id == "entrepot" and G.research.has("entrepot_spe"):
		info_opts_t.text = "Matières acceptées (%s) :" % ("toutes" if b.accept.is_empty() else ("une seule : place doublée" if b.accept.size() == 1 else "%d" % b.accept.size()))
		var have := {}
		for x in G.buildings:
			for ch in D.CHAINS:
				if ch[0] == x.id:
					have[ch[2]] = true
		for k in Building.depot_kinds():
			if have.has(k) or b.accept.has(k) or b.store.get(k, 0) > 0:
				opts.append([k, ("✓ " if b.accept.has(k) else "") + D.KIND[k][1].capitalize(), "Clic : accepter ou refuser les %s" % D.KIND[k][1]])
	elif b.orders_on():
		info_opts_t.text = "Consignes de livraison (part visée) :"
		for c in Chaland.clients(b.id):
			opts.append([c, "%s : %s · %d %%" % [SHORT.get(c, D.B[c].name), ORDER_W[b.order_w(c)], roundi(b.order_share(c) * 100)], "Clic : changer la part de la production envoyée à %s (jamais, un peu, autant, plus, beaucoup)" % D.B[c].name])
	# bâtiment abîmé : réparation à l'or (scripts/ruine.gd)
	if b.build_k >= 1.0 and b.hp > 0 and b.hp < b.max_hp:
		if opts.is_empty() and b.id != "magetour":
			info_opts_t.text = "Bâtiment abîmé (%d %%) :" % ceili(100.0 * b.hp / b.max_hp)
		opts.append(["repair", "Réparer · %d or" % Ruine.repair_cost(b), "Remet le bâtiment à neuf. Un bâtiment détruit laisse une ruine, à rebâtir depuis la Tour du mage fou ou l'offre d'après bataille."])
	if opts.is_empty() and not (b.id == "magetour" and b.build_k >= 1.0):
		return
	info_opts_t.visible = true
	info_opts.visible = true
	for i in info_opts.get_child_count():
		var ob := info_opts.get_child(i) as Button
		ob.visible = i < opts.size()
		if i < opts.size():
			ob.set_meta("opt", opts[i][0])
			ob.text = opts[i][1]
			ob.tooltip_text = opts[i][2]

## Barre de construction : outils (route, démolir) à gauche, puis les bâtiments de la
## catégorie choisie par les onglets. Les cartes sont créées une fois, puis mises à jour.
func _build_bottom() -> void:
	# tranche : un signet par catégorie, collé au bord gauche ; son volet s'ouvre au survol
	tranche = VBoxContainer.new()
	tranche.position = Vector2(0, 96)
	tranche.add_theme_constant_override("separation", 3)
	tranche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tranche)
	for i in CATS.size():
		var ct: Dictionary = CATS[i]
		var b := _tranche_btn(Color(ct.col))
		b.icon = bicon(ct.icon)
		b.pressed.connect(_on_tab.bind(i))
		tranche.add_child(b)
		tab_btns.append(b)
		var p := panel(Vector2(8, 6))
		p.visible = false
		add_child(p)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		p.add_child(v)
		var head := HBoxContainer.new()
		var t := lbl(ct.name, 22, Color(ct.col).darkened(0.2), Registre.tit)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(t)
		if i < 9:
			head.add_child(lbl("touche %d" % (i + 1), 12, Color(INK, 0.6)))
		v.add_child(head)
		if ct.get("floors", false):
			# le donjon se range par niveau : numéro, monstre, puis les accès de ce niveau
			for fi in range(1, D.FLOORS.size()):
				var f: Dictionary = D.FLOORS[fi]
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 2)
				var n := lbl(str(fi + 1), 21, INK, Registre.num)
				n.custom_minimum_size.x = 26
				n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				row.add_child(n)
				var mr := _mon_rect(f.mon)
				mr.custom_minimum_size = Vector2(42, 34)
				mr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				mr.tooltip_text = "Niveau %d, %s" % [fi + 1, f.n]
				row.add_child(mr)
				for id in f.acc:
					row.add_child(_make_card(id, true))
				v.add_child(row)
				floor_rows.append({"row": row, "ids": f.acc})
		else:
			var g := GridContainer.new()
			g.columns = 3
			g.add_theme_constant_override("h_separation", 2)
			g.add_theme_constant_override("v_separation", 2)
			for id in ct.ids:
				g.add_child(_make_card(id))
			v.add_child(g)
		volets.append(p)
	var gap := Control.new()
	gap.custom_minimum_size.y = 10
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tranche.add_child(gap)
	res_btn = _tranche_btn(Registre.CUIR)
	res_btn.icon = bicon("recherche")
	res_btn.pressed.connect(toggle_tree)
	res_btn.mouse_entered.connect(_hover_show.bind("recherche", res_btn))
	res_btn.mouse_exited.connect(_hover_hide.bind("recherche"))
	tranche.add_child(res_btn)
	var help := _tranche_btn(Color("#4a3a2c"))
	help.text = "?"
	help.add_theme_font_override("font", Registre.num)
	help.add_theme_font_size_override("font_size", 22)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		help.add_theme_color_override(c, Color("#fff5df"))
	help.mouse_entered.connect(_hover_show.bind("aide", help))
	help.mouse_exited.connect(_hover_hide.bind("aide"))
	tranche.add_child(help)
	# ligne du bas : ce qu'on a en main, ou l'invitation à chercher
	var line := HBoxContainer.new()
	line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	line.grow_vertical = Control.GROW_DIRECTION_BEGIN
	line.offset_left = TR_W + 10 + INFO_W + 20
	line.offset_right = -EDGE - 360
	line.offset_bottom = -12
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)
	mode_l = lbl("", 15, Color.WHITE)
	hint_l = lbl("Rien à bâtir pour l'instant : ouvrez l'arbre de recherche et dépensez votre premier récit.", 16, Color.WHITE)
	for l in [mode_l, hint_l]:
		l.add_theme_color_override("font_outline_color", WOOD)
		l.add_theme_constant_override("outline_size", 6)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(l)
	# fiche au survol d'une carte
	hover = panel(Vector2(11, 7))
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
	h_title = lbl("", 25, INK, Registre.tit)
	h_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ht.add_child(h_title)
	h_key = lbl("", 12, Color(INK, 0.6))
	ht.add_child(h_key)
	hv.add_child(ht)
	h_cost = lbl("", 20, BLUE, Registre.num)
	hv.add_child(h_cost)
	h_desc = lbl("", 14, INK, Registre.reg)
	h_note = lbl("", 13, Color(INK, 0.7), Registre.reg)
	h_why = lbl("", 14, RED)
	for l in [h_desc, h_note, h_why]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = HOVER_W - 36
		hv.add_child(l)
	set_cat(-1)

## Signet de la tranche : icône seule, arrondi côté ville.
func _tranche_btn(col: Color) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(TR_W - 8, 40)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.focus_mode = Control.FOCUS_NONE
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width", 32)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_tranche_style(b, col, false)
	return b

func _tranche_style(b: Button, col: Color, on: bool) -> void:
	b.custom_minimum_size.x = TR_W if on else TR_W - 8
	var c := col.lightened(0.14) if on else col
	b.add_theme_stylebox_override("normal", Registre.tranche(c))
	b.add_theme_stylebox_override("pressed", Registre.tranche(c))
	b.add_theme_stylebox_override("hover", Registre.tranche(col.lightened(0.14)))

## Catégorie d'un bâtiment ou d'un outil (-1 : aucune).
func cat_of(id: String) -> int:
	for i in CATS.size():
		if CATS[i].ids.has(id):
			return i
	return -1

## Ouvre le volet de la catégorie `i` (-1 : aucun).
func set_cat(i: int) -> void:
	cat = i
	for j in volets.size():
		volets[j].visible = j == i
		_tranche_style(tab_btns[j], Color(CATS[j].col), j == i)
	if hover != null and hover_id != "" and hover_id != "aide" and hover_id != "recherche":
		hover_id = ""
		hover.visible = false
	if i >= 0:
		_place_volet()

## Le volet se pose à côté de son signet, à la taille de son contenu, sans sortir de l'écran.
func _place_volet() -> void:
	var p: PanelContainer = volets[cat]
	p.reset_size()
	var h := get_viewport().get_visible_rect().size.y
	var sz := p.get_combined_minimum_size()
	p.position = Vector2(TR_W + 6, clampf(tab_btns[cat].global_position.y - 34, 86, maxf(86, h - sz.y - 14)))

## Clic sur un signet : épingle son volet (il reste ouvert), un second clic le libère.
func _on_tab(i: int) -> void:
	pin = -1 if pin == i else i
	mute_rect = Rect2()
	set_cat(i)

## Survol : le volet s'ouvre sous le signet survolé, reste tant que la souris est dessus, puis se referme (sauf épinglé).
func _step_volet(real: float) -> void:
	if tranche == null or hover == null:
		return
	tranche.visible = G.started and not G.over
	if not tranche.visible or ov.visible or tree.visible:
		if cat != -1:
			set_cat(-1)
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
		return
	var mp := get_viewport().get_mouse_position()
	var want := -2
	for j in tab_btns.size():
		if tab_btns[j].visible and tab_btns[j].get_global_rect().grow(1.5).has_point(mp):
			want = j
	# le volet vient de servir : il ne se rouvre pas tant que la souris n'a pas quitté sa place
	if mute_rect.has_area():
		if want == -2 and mute_rect.has_point(mp):
			return
		mute_rect = Rect2()
	if want == -2 and cat >= 0 and volets[cat].get_global_rect().grow(12).merge(tab_btns[cat].get_global_rect()).has_point(mp):
		want = cat
	if want == -2:
		volet_t += real
		if volet_t > 0.3 and cat != pin:
			set_cat(pin)
	else:
		volet_t = 0
		if want != cat:
			set_cat(want)

func _build_overlays() -> void:
	toast_p = PanelContainer.new()
	var ts := sb(Color(Registre.CUIR.darkened(0.15), 0.94), Registre.FIL, 2, 14, 6)
	ts.content_margin_left = 16
	ts.content_margin_right = 16
	toast_p.add_theme_stylebox_override("panel", ts)
	toast_p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_p.position.y = 142
	toast_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_p.modulate.a = 0
	add_child(toast_p)
	toast_l = lbl("", 17, Color("#fff3d6"))
	toast_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_p.add_child(toast_l)
	banner_p = PanelContainer.new()
	Registre.bandeau(banner_p)
	banner_p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner_p.position.y = 188
	banner_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_p.visible = false
	add_child(banner_p)
	banner_l = lbl("", 30, Color("#fff3d6"), Registre.tit)
	banner_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_p.add_child(banner_l)
	reward_p = panel(Vector2(18, 12))
	var rs: StyleBoxFlat = reward_p.get_theme_stylebox("panel")
	rs.shadow_color = Color(1, 0.78, 0.24, 0.6)
	rs.shadow_size = 20
	reward_p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	reward_p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	reward_p.position.y = 262
	reward_p.custom_minimum_size.x = 320
	reward_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward_p.modulate.a = 0
	add_child(reward_p)
	var rv := VBoxContainer.new()
	rv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward_p.add_child(rv)
	reward_icons = HBoxContainer.new()
	reward_icons.alignment = BoxContainer.ALIGNMENT_CENTER
	reward_icons.add_theme_constant_override("separation", 14)
	reward_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rv.add_child(reward_icons)
	reward_title = lbl("", 26, GREEN, Registre.tit)
	reward_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(reward_title)
	reward_list = VBoxContainer.new()
	reward_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rv.add_child(reward_list)
	reward_btn = Button.new()
	reward_btn.custom_minimum_size = Vector2(240, 42)
	reward_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	reward_btn.focus_mode = Control.FOCUS_NONE
	reward_btn.add_theme_font_size_override("font_size", Registre.fs(17))
	style_button(reward_btn, GOLD, GOLD.lightened(0.2), 10, 2)
	reward_btn.pressed.connect(func():
		var id := reward_build
		reward_t = 0
		if id != "" and G.started and not G.over:
			tree.visible = false
			G.start_build(id))
	rv.add_child(reward_btn)
	# croix de fermeture, en haut à droite (Échap aussi)
	reward_x = Button.new()
	reward_x.text = "×"
	reward_x.focus_mode = Control.FOCUS_NONE
	reward_x.tooltip_text = "Fermer (Échap)"
	reward_x.custom_minimum_size = Vector2(28, 28)
	reward_x.add_theme_font_size_override("font_size", Registre.fs(18))
	style_button(reward_x, PARCH2, Color("#f0a090"), 8, 2)
	reward_x.size_flags_horizontal = Control.SIZE_SHRINK_END
	reward_x.pressed.connect(close_reward)
	rv.add_child(reward_x)
	rv.move_child(reward_x, 0)
	rv.add_theme_constant_override("separation", 0)
	# barre de récolte à la main, sous le curseur
	harvest_p = PanelContainer.new()
	harvest_p.add_theme_stylebox_override("panel", sb(PARCH, WOOD, 2, 8, 4))
	harvest_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	harvest_p.visible = false
	add_child(harvest_p)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 2)
	hv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	harvest_p.add_child(hv)
	harvest_l = lbl("", 13)
	hv.add_child(harvest_l)
	harvest_fill = _gauge(Vector2(112, 10), GREEN)
	hv.add_child(harvest_fill.get_parent())
	drag_rect = Panel.new()
	var ds := StyleBoxFlat.new()
	ds.bg_color = Color(PARCH, 0.18)
	ds.border_color = Color("#fff3d6")
	ds.set_border_width_all(2)
	# liseré d'encre, pour rester net sur l'herbe claire
	ds.shadow_color = Color(INK, 0.8)
	ds.shadow_size = 2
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
	var card := panel(Vector2(28, 22))
	card.custom_minimum_size.x = 640
	c.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)
	var t := lbl(title, title_size, RED, Registre.tit)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	return [s, v]

func _big_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", Registre.fs(22))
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
	rt.add_theme_font_override("normal_font", Registre.reg)
	rt.add_theme_font_override("bold_font", Registre.txt)
	rt.add_theme_font_size_override("normal_font_size", 18)
	rt.add_theme_font_size_override("bold_font_size", 18)
	rt.add_theme_color_override("default_color", INK)
	rt.text = "• Dépensez votre premier [b]récit[/b] dans l'arbre de recherche, puis posez la [b]Taverne[/b] (si elle tombe, c'est perdu).\n• Les histoires partagées en terrasse donnent des récits : ils attirent de nouvelles classes de héros.\n• Les aventuriers arrivent, boivent, vont se battre, reviennent victorieux… ou en caleçon.\n• Recrutez et entraînez des monstres : une grotte mieux notée attire des héros plus riches.\n• Votre richesse attire aussi les jaloux. Tours, gardes et monstres défendent la ville."
	v.add_child(rt)
	var go := _big_button("Ouvrir boutique")
	go.pressed.connect(_on_go)
	v.add_child(go)
	var mh := HBoxContainer.new()
	mh.alignment = BoxContainer.ALIGNMENT_CENTER
	mh.add_theme_constant_override("separation", 14)
	v.add_child(mh)
	mh.add_child(lbl("Carte classique" if U.SEED == 0 else "Carte n° %d" % U.SEED, 16))
	var reroll := Button.new()
	reroll.text = "Autre carte"
	reroll.add_theme_font_size_override("font_size", Registre.fs(16))
	style_button(reroll)
	reroll.tooltip_text = "Tire une nouvelle carte : route, grotte, collines et lacs changent."
	reroll.pressed.connect(func():
		U.NEXT_SEED = randi_range(1, 99999)
		get_tree().reload_current_scene())
	mh.add_child(reroll)
	var qh := HBoxContainer.new()
	qh.alignment = BoxContainer.ALIGNMENT_CENTER
	qh.add_theme_constant_override("separation", 14)
	v.add_child(qh)
	qh.add_child(lbl("Qualité graphique", 16))
	quality_btn = Button.new()
	quality_btn.add_theme_font_size_override("font_size", Registre.fs(16))
	quality_btn.custom_minimum_size.x = 130
	style_button(quality_btn)
	quality_btn.pressed.connect(func():
		Quality.cycle()
		render_quality())
	qh.add_child(quality_btn)
	render_quality()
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
	_build_pause()

## Libellé et explication du bouton de qualité graphique (écran d'accueil ; touche G en jeu).
func render_quality() -> void:
	if quality_btn == null:
		return
	quality_btn.text = Quality.NAMES[Quality.level]
	quality_btn.tooltip_text = Quality.HINTS[Quality.level] + "\nCliquez pour changer (G en cours de partie)."

func _on_go() -> void:
	start_screen.visible = false
	G.started = true
	Fx.set_music(not G.muted)
	G.start_build("taverne")
	# première taverne en main : pas de grille sur la carte, le jeu s'ouvre sur un paysage dégagé
	G.grid.visible = false
	G.message("Posez la taverne au bord de la route : les premiers héros sont en chemin. Vos trois récits attendent dans l'arbre de recherche (T).", 8)

## ----------------------------------------------------------- menu d'Échap
func _build_pause() -> void:
	var a := _screen("Pause", 48)
	pause_menu = a[0]
	pause_menu.visible = false
	var v: VBoxContainer = a[1]
	v.get_parent().custom_minimum_size.x = 420
	var sub := lbl("La grotte attend, les héros aussi.", 17, BROWN)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var resume := _big_button("Reprendre")
	resume.pressed.connect(close_pause)
	v.add_child(resume)
	var save := _menu_button("Sauvegarder")
	save.tooltip_text = "Garde la partie et une capture de l'écran (les %d dernières sauvegardes sont conservées). F7 en jeu." % Save.KEEP
	save.pressed.connect(_on_save)
	v.add_child(save)
	load_btn = _menu_button("Charger")
	load_btn.tooltip_text = "Reprendre l'une des dernières sauvegardes. F8 en jeu : la plus récente."
	load_btn.pressed.connect(open_load)
	v.add_child(load_btn)
	var hint := lbl("Échap : reprendre", 14, Color(INK, 0.6))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	a = _screen("Charger une partie", 44)
	load_screen = a[0]
	load_screen.visible = false
	v = a[1]
	v.get_parent().custom_minimum_size.x = 1080
	load_none = lbl("Aucune sauvegarde pour l'instant.", 18, BROWN)
	load_none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(load_none)
	load_row = HBoxContainer.new()
	load_row.alignment = BoxContainer.ALIGNMENT_CENTER
	load_row.add_theme_constant_override("separation", 18)
	v.add_child(load_row)
	var back := _menu_button("Retour")
	back.pressed.connect(func():
		load_screen.visible = false
		pause_menu.visible = true)
	v.add_child(back)

func _menu_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", Registre.fs(20))
	style_button(b, Color("#fffaf0"), Color("#fff3d0"), 12, 2)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size = Vector2(240, 46)
	return b

func pause_open() -> bool:
	return pause_menu != null and (pause_menu.visible or load_screen.visible)

## Échap sans rien à annuler : le jeu s'arrête et le menu s'ouvre ; Échap ou « Reprendre » rend la vitesse d'avant.
func open_pause() -> void:
	if pause_open() or G.over:
		return
	if G.speed:
		G.main._speed_before = G.speed
	set_speed(0)
	load_btn.disabled = not Save.exists()
	pause_menu.visible = true
	load_screen.visible = false

func close_pause() -> void:
	if not pause_open():
		return
	pause_menu.visible = false
	load_screen.visible = false
	set_speed(G.main._speed_before if G.main._speed_before > 0 else 1)

## Échap dans le menu : l'écran de chargement revient au menu, le menu se referme.
func pause_back() -> void:
	if load_screen.visible:
		load_screen.visible = false
		pause_menu.visible = true
	else:
		close_pause()

## Capture de la vue sans l'interface (une image), puis sauvegarde.
var _saving := false
func _on_save() -> void:
	if _saving:
		return
	_saving = true
	var shot: Image = null
	if DisplayServer.get_name() != "headless":
		visible = false
		await RenderingServer.frame_post_draw
		shot = get_viewport().get_texture().get_image()
		visible = true
	_saving = false
	if Save.save(shot):
		load_btn.disabled = false

func open_load() -> void:
	for c in load_row.get_children():
		c.queue_free()
	var l := Save.list().slice(0, Save.KEEP)
	load_none.visible = l.is_empty()
	for e in l:
		load_row.add_child(_save_card(e))
	pause_menu.visible = false
	load_screen.visible = true

## Une sauvegarde : capture, date, jour et ville, caisse ; un clic sur la carte la charge.
func _save_card(e: Dictionary) -> Control:
	var info: Dictionary = e.info
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(330, 0)
	style_button(b, Color("#fffaf0"), Color("#fff3d0"), 10, 2)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 10
	v.offset_right = -10
	v.offset_top = 10
	v.offset_bottom = -10
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(310, 174)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.clip_contents = true
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var img := Image.new()
	if e.shot != "" and img.load(e.shot) == OK:
		pic.texture = ImageTexture.create_from_image(img)
	else:
		var none := ColorRect.new()
		none.color = Color(PARCH2.darkened(0.1))
		none.set_anchors_preset(Control.PRESET_FULL_RECT)
		none.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.add_child(none)
		var nl := lbl("sans capture", 15, Color(INK, 0.5))
		nl.set_anchors_preset(Control.PRESET_FULL_RECT)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pic.add_child(nl)
	v.add_child(pic)
	var when: String = info.get("date", Time.get_datetime_string_from_unix_time(int(info.unix), true))
	v.add_child(lbl(when, 18, INK, Registre.tit))
	if info.has("day"):
		var t := "Jour %d · %s" % [info.day, info.town]
		v.add_child(lbl(t, 15, BROWN))
		var g := HBoxContainer.new()
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.add_child(lbl("Caisse ", 15, BROWN))
		g.add_child(lbl("%d or" % info.gold, 17, INK, Registre.num))
		g.add_child(lbl("  ·  Héros ", 15, BROWN))
		g.add_child(lbl("%d" % info.heroes, 17, INK, Registre.num))
		v.add_child(g)
		v.add_child(lbl("Carte classique" if int(info.seed) == 0 else "Carte n° %d" % info.seed, 13, Color(INK, 0.6)))
	else:
		v.add_child(lbl("Ancienne sauvegarde", 15, BROWN))
	b.tooltip_text = "Charger cette partie (la partie en cours sera perdue si elle n'est pas sauvegardée)."
	var path: String = e.path
	b.pressed.connect(func():
		pause_menu.visible = false
		load_screen.visible = false
		if not Save.load_game(path):
			open_pause())
	# la taille du bouton suit son contenu
	v.resized.connect(func(): b.custom_minimum_size.y = v.get_combined_minimum_size().y + 20)
	b.custom_minimum_size.y = 330
	return b

func show_over(text: String) -> void:
	over_text.text = text
	over_screen.visible = true

## ----------------------------------------------------------- messages
## Ajuste un panneau à son contenu et le recentre en largeur.
func _center_top(p: Control) -> void:
	if not is_inside_tree():
		return  # rappel différé arrivé après un rechargement de la scène
	p.reset_size()
	p.position.x = (get_viewport().get_visible_rect().size.x - p.size.x) / 2

## gold : même habillage que la bannière de récompense (papier, lueur dorée, titre vert), pour une annonce qui n'a pas besoin d'une bannière.
func toast(t: String, dur: float, gold := false) -> void:
	if toast_dark == null:
		toast_dark = toast_p.get_theme_stylebox("panel")
		toast_gold = (reward_p.get_theme_stylebox("panel") as StyleBoxFlat).duplicate()
		toast_gold.shadow_size = 12
	toast_p.add_theme_stylebox_override("panel", toast_gold if gold else toast_dark)
	toast_l.add_theme_color_override("font_color", GREEN if gold else Color("#fff3d6"))
	toast_l.add_theme_font_override("font", Registre.tit if gold else Registre.txt)
	toast_l.add_theme_font_size_override("font_size", Registre.fs(22 if gold else 17))
	toast_l.text = t
	_wrap_over(toast_l, Registre.txt, Registre.fs(17), 700)
	_center_top(toast_p)
	# la hauteur d'un texte renvoyé à la ligne n'est juste qu'après la mise en page : on recadre une image plus tard
	_center_top.call_deferred(toast_p)
	toast_p.modulate.a = 1
	toast_t = dur

func banner(t: String) -> void:
	if t == banner_l.text:
		return
	banner_l.text = t
	banner_p.visible = t != ""
	_wrap_over(banner_l, Registre.tit, 30, 640)
	_center_top(banner_p)

## Passe à la ligne au-delà de w ; en deçà, l'étiquette garde la largeur de son texte.
func _wrap_over(l: Label, font: Font, size: int, w: float) -> void:
	var wide: bool = font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide else TextServer.AUTOWRAP_OFF
	l.custom_minimum_size.x = w if wide else 0.0

## Bannière de récompense. icons : bâtiments montrés en grand (portraits 3D) ;
## build : bâtiments débloqués, qui ajoutent « Poser maintenant » et volent ensuite vers la barre de construction.
func reward(title: String, lines: Array, dur: float, icons = [], build: Array = []) -> void:
	if icons is String:
		icons = [D.RESEARCH[icons].ids[-1]] if D.RESEARCH.has(icons) and D.RESEARCH[icons].ids.size() else []
	reward_title.text = title
	Gfx.clear_children(reward_icons)
	for id in icons.slice(0, 4):
		var r := bicon_rect(id, Vector2(116, 80) if icons.size() < 3 else Vector2(92, 64))
		r.set_meta("bid", id)
		reward_icons.add_child(r)
	reward_icons.visible = icons.size() > 0
	reward_build = ""
	for id in build:
		if D.B.has(id):
			reward_build = id
			break
	# plus de bouton « Poser maintenant » : la carte vole vers la barre de construction ; croix ou Échap pour fermer
	reward_btn.visible = false
	reward_p.mouse_filter = Control.MOUSE_FILTER_STOP
	reward_p.visible = true
	Gfx.clear_children(reward_list)
	for ln in lines:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 24)
		var a := lbl(ln[0], 14)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(a)
		h.add_child(lbl(ln[1], 14, Color("#8a5a00")))
		reward_list.add_child(h)
		var sep := HSeparator.new()
		reward_list.add_child(sep)
	_center_top(reward_p)
	reward_t = dur
	# les cartes neuves s'envolent vers la barre de construction peu après l'apparition
	for id in build:
		if cards.has(id):
			new_cards[id] = true
	if build.any(func(x): return cards.has(x)):
		get_tree().create_timer(1.6).timeout.connect(_fly_cards.bind(build.filter(func(x): return cards.has(x))))

## Cartes débloquées sans bannière : badge « Nouveau ! » et onglet qui clignote jusqu'à la première pose.
func mark_new(ids: Array) -> void:
	for id in ids:
		if cards.has(id):
			new_cards[id] = true
	render_build()

func close_reward() -> void:
	reward_t = 0
	reward_p.mouse_filter = Control.MOUSE_FILTER_IGNORE

## Bannière de récompense à l'écran (Échap la ferme avant tout le reste).
func reward_open() -> bool:
	return reward_p.visible and reward_t > 0

## Les portraits de la bannière s'envolent vers leur carte ; l'onglet s'ouvre sur la première.
func _fly_cards(ids: Array) -> void:
	if ids.is_empty() or G.over:
		return
	var ci := cat_of(ids[0])
	if ci >= 0:
		pin = ci
		set_cat(ci)
		get_tree().create_timer(4.0).timeout.connect(func():
			if pin == ci:
				pin = -1)
	render_build()
	await get_tree().process_frame
	var srcs := {}
	for r in reward_icons.get_children():
		srcs[r.get_meta("bid", "")] = r
	var k := 0
	for id in ids:
		var c: Button = cards[id].b
		if not c.is_visible_in_tree():
			continue
		var from: Vector2
		var sz := Vector2(118, 84)
		if srcs.has(id) and reward_p.modulate.a > 0.2:
			from = srcs[id].global_position
			sz = srcs[id].size
		else:
			from = get_viewport().get_visible_rect().size / 2 - sz / 2
		var f := bicon_rect(id, sz)
		f.position = from
		f.size = sz
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(f)
		reward_fly.append(f)
		var to := c.global_position + Vector2(5, 3)
		var tw := create_tween()
		tw.tween_interval(0.12 * k)
		tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(f, "position", to, 0.8)
		tw.parallel().tween_property(f, "size", Vector2(84, 46), 0.8)
		tw.tween_callback(func():
			reward_fly.erase(f)
			f.queue_free()
			Fx.sfx("click")
			c.pivot_offset = c.size / 2
			var t2 := create_tween()
			c.scale = Vector2.ONE * 1.22
			t2.tween_property(c, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK))
		k += 1
## ----------------------------------------------------------- Fronde des Tabliers
func _build_fronde() -> void:
	fronde_p = panel()
	fronde_p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	fronde_p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	fronde_p.position.y = 262
	fronde_p.custom_minimum_size.x = 520
	fronde_p.visible = false
	add_child(fronde_p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	fronde_p.add_child(v)
	var t := lbl("La Fronde des Tabliers", 30, RED, Registre.tit)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	fronde_text = lbl("", 15, INK, Registre.reg)
	fronde_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fronde_text.custom_minimum_size.x = 500
	v.add_child(fronde_text)
	for k in ["payer", "ceder", "gardes"]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(500, 40)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", Registre.fs(16))
		style_button(b)
		b.pressed.connect(func(): G.end_fronde(k))
		v.add_child(b)
		fronde_btns[k] = b

## ----------------------------------------------------------- réparations d'après bataille
var repair_p: PanelContainer
var repair_text: Label
var repair_btns := {}

func _build_repair() -> void:
	repair_p = panel()
	repair_p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	repair_p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	repair_p.position.y = 120
	repair_p.visible = false
	add_child(repair_p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	repair_p.add_child(v)
	var t := lbl("Après la bataille", 22, RED, Registre.tit)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	repair_text = lbl("", 14, INK, Registre.reg)
	repair_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(repair_text)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	for k in ["fix", "rebuild", "close"]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(190 if k != "close" else 90, 34)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", Registre.fs(14))
		if k == "close":
			style_button(b)
			b.text = "Plus tard"
		else:
			style_button(b, GOLD, GOLD.lightened(0.2), 9, 2)
		b.pressed.connect(func():
			if k == "fix":
				Ruine.repair_all()
			elif k == "rebuild":
				Ruine.rebuild_all()
			else:
				G.repair_ask = false
			render_repair())
		h.add_child(b)
		repair_btns[k] = b

## Offre « Tout réparer / Tout rebâtir » (G.repair_ask, posée par Ruine.ask après une vague, une grande attaque ou un boss).
func render_repair() -> void:
	if repair_p == null:
		return
	var nd: int = Ruine.damaged().size()
	var nr: int = G.ruins.size()
	repair_p.visible = G.repair_ask and nd + nr > 0 and G.boss == null and G.enemies.is_empty()
	if not repair_p.visible:
		return
	repair_text.text = "%d bâtiment%s abîmé%s, %d en ruine." % [nd, "s" if nd > 1 else "", "s" if nd > 1 else "", nr]
	var fb: Button = repair_btns.fix
	fb.visible = nd > 0
	fb.text = "Tout réparer · %d or" % Ruine.repair_all_cost()
	var rb: Button = repair_btns.rebuild
	rb.visible = nr > 0
	rb.text = "Tout rebâtir · %d or" % Ruine.rebuild_all_cost()
	_center_top(repair_p)

func render_fronde() -> void:
	if fronde_p == null:
		return
	var F: Dictionary = G.fronde
	fronde_p.visible = F.size() > 0
	if F.is_empty():
		return
	fronde_text.text = "%d habitants ont posé les outils devant la taverne : « On bosse, ils boivent ! » Leurs bâtiments sont fermés. Sans réponse, ils rentreront bredouilles dans %d s." % [F.ms.size(), maxi(0, ceili(D.FRONDE_TIMEOUT - F.t))]
	var pb: Button = fronde_btns.payer
	pb.text = "Payer : %d or (moral +%d)" % [F.cost, int(D.FRONDE_GAIN)]
	pb.disabled = G.gold < F.cost
	var cb: Button = fronde_btns.ceder
	var extra: int = 5 * F.ms.size() if F.ask[0] == "prime" else 0
	cb.text = "Céder : %s%s (moral +%d)" % [F.ask[1].to_lower(), " (%d or)" % extra if extra else "", int(D.FRONDE_CEDE)]
	cb.disabled = G.gold < extra
	var gb: Button = fronde_btns.gardes
	gb.text = "Envoyer les gardes (moral au plancher)" if G.guard_list().size() else "Envoyer les gardes (il faut des gardes)"
	gb.disabled = G.guard_list().is_empty()
	_center_top(fronde_p)

func bump_gold() -> void:
	var p: Control = gold_chip
	p.pivot_offset = p.size / 2
	var tw := create_tween()
	p.scale = Vector2.ONE * 1.18
	tw.tween_property(p, "scale", Vector2.ONE, 0.25)

## les récits épiques ne s'affichent qu'une fois la première classe de niveau 2 recherchée
func epic_known() -> bool:
	return G.epic_total > 0 or D.CLASS2.keys().any(func(c): return G.research.has(c))

func bump_tales() -> void:
	var p: Control = tales_chip
	p.pivot_offset = p.size / 2
	var tw := create_tween()
	p.scale = Vector2.ONE * 1.25
	tw.tween_property(p, "scale", Vector2.ONE, 0.35)

## ----------------------------------------------------------- arbre de recherche (T)
## Maquettes : rendus-da/recherche/ (pistes 3 et 4). À gauche l'arbre, sous les deux files d'étude ; à droite la fiche
## de la recherche sélectionnée (un clic sélectionne, le bouton de la fiche ou un double clic lance).
const TREE_W := 1400.0
const TREE_H := 760.0
## fiche de détail à droite, et largeur laissée à l'arbre
const FICHE_W := 372.0
const TREE_TW := TREE_W - FICHE_W - 14.0
## bandeau des deux files au-dessus de l'arbre
const SLOT_H := 52.0
## case d'une recherche de la ville et du donjon (carte, ou médaillon une fois acquise)
const NODE_S := 92.0
const NODE_CH := 104.0
const MEDAL := 60.0
## carte d'une classe de héros (classes de niveau 2 : HERO_C2 de large)
const HERO_C := 200.0
const HERO_C2 := 156.0
const HERO_CH := 124.0
## palier de l'arbre (D.RESEARCH[..].palier) : grande carte au cadre doré, à PALIER_GAP sous la dernière ligne
const PALIER_W := 210.0
const PALIER_H := 150.0
const PALIER_GAP := 70.0
const PALIER_C := Color("#c9962a")
const NEXT_C := Color("#e07a1a")
const DONE_BG := Color("#e9dfc4")
const DONE_EDGE := Color("#b7a27a")
const GHOST_C := Color("#a8946e")

var tree_sel := ""
var tree_hover := ""
var tree_badges := {}
var tree_slots := {}
var fiche := {}

func _build_tree() -> void:
	tree = ColorRect.new()
	tree.color = Color(0.1, 0.05, 0.02, 0.55)
	tree.set_anchors_preset(Control.PRESET_FULL_RECT)
	tree.visible = false
	tree.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			toggle_tree())
	add_child(tree)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tree.add_child(cc)
	var p := panel(Vector2(14, 8))
	cc.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(lbl("Arbre de recherche", 38, INK, Registre.tit))
	_gap(head, 16)
	for br in D.BRANCHES:
		var b := Button.new()
		b.text = D.BRANCHES[br].n
		b.custom_minimum_size = Vector2(130, 42)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", Registre.fs(18))
		b.pressed.connect(set_branch.bind(br))
		head.add_child(b)
		tree_tabs[br] = b
		# pastille : nombre de recherches payables de la branche
		var bd := lbl("", 15, Color.WHITE, Registre.num)
		bd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bd.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var bs := StyleBoxFlat.new()
		bs.bg_color = BLUE
		bs.set_corner_radius_all(11)
		bs.content_margin_left = 6
		bs.content_margin_right = 6
		bd.add_theme_stylebox_override("normal", bs)
		bd.custom_minimum_size = Vector2(22, 22)
		bd.position = Vector2(116, -9)
		bd.visible = false
		b.add_child(bd)
		tree_badges[br] = bd
		_gap(head, 6)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(sp)
	head.add_child(icon_rect(ICONS.tale, Vector2(30, 30), 1.5))
	tree_tales = lbl("0", 22)
	head.add_child(tree_tales)
	_gap(head, 8)
	head.add_child(icon_rect(ICONS.rare, Vector2(30, 30), 1.5))
	tree_rare = lbl("0", 22)
	head.add_child(tree_rare)
	_gap(head, 8)
	tree_epic_icon = icon_rect(ICONS.epic, Vector2(30, 30), 1.5)
	head.add_child(tree_epic_icon)
	tree_epic = lbl("0", 22)
	head.add_child(tree_epic)
	_gap(head, 8)
	head.add_child(icon_rect(ICONS.gold, Vector2(30, 30), 1.5))
	tree_gold = lbl("0", 22)
	head.add_child(tree_gold)
	_gap(head, 8)
	var close := Button.new()
	close.text = "×"
	close.tooltip_text = "Fermer (T ou Échap)"
	close.custom_minimum_size = Vector2(38, 38)
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close.focus_mode = Control.FOCUS_NONE
	close.add_theme_font_size_override("font_size", Registre.fs(22))
	style_button(close, PARCH2, Color("#f0a090"), 10, 2)
	close.pressed.connect(toggle_tree)
	head.add_child(close)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	v.add_child(body)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	body.add_child(left)
	# les trois files d'étude (une par branche), toujours visibles
	var sl := HBoxContainer.new()
	sl.add_theme_constant_override("separation", 12)
	sl.custom_minimum_size.y = SLOT_H
	left.add_child(sl)
	_tree_slot(sl, "heros", "File Héros")
	_tree_slot(sl, "ville", "File Ville")
	_tree_slot(sl, "donjon", "File Donjon")
	for br in D.BRANCHES:
		var pg := Control.new()
		pg.custom_minimum_size = Vector2(TREE_TW - 14, TREE_H - SLOT_H - 8)
		pg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sc := ScrollContainer.new()
		sc.custom_minimum_size = Vector2(TREE_TW, TREE_H - SLOT_H - 8)
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.theme = Registre.scroll_theme()
		left.add_child(sc)
		sc.add_child(pg)
		tree_boxes[br] = sc
		tree_pages[br] = pg
		pg.draw.connect(_draw_links.bind(br))
	_tree_heros(tree_pages.heros)
	_tree_grid(tree_pages.ville, "ville")
	_tree_grid(tree_pages.donjon, "donjon")
	var dl := lbl("Un seul donjon s'étend sous la ville. La grotte mène au niveau 1 ; chaque accès bâti conduit droit à un niveau plus profond.", 16, Color(INK, 0.7))
	dl.custom_minimum_size = Vector2(300, 0)
	dl.position = Vector2(0, 0)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tree_pages.donjon.add_child(dl)
	_build_fiche(body)
	set_branch("heros")

## Bandeau d'une file d'étude : recherche en cours et barre, ou « libre » ; un clic montre la recherche.
func _tree_slot(box: HBoxContainer, slot: String, title: String) -> void:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(330, SLOT_H)
	p.add_theme_stylebox_override("panel", Registre.feuillet())
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var l := lbl("", 15, INK, Registre.reg)
	l.clip_text = true
	v.add_child(l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(row)
	var g := _gauge(Vector2(236, 9), NEXT_C)
	row.add_child(g.get_parent())
	var sub := lbl("", 13, BROWN)
	row.add_child(sub)
	p.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var id := G.studying(slot)
			if id != "":
				tree_sel = id
			set_branch(slot))
	box.add_child(p)
	tree_slots[slot] = {"p": p, "l": l, "fill": g, "sub": sub, "title": title}

func _center_lbl(text: String, size: int, col: Color = INK, font: Font = null) -> Label:
	var l := lbl(text, size, col, font)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func _wrap_lbl(text: String, size: int, w: float, col: Color = INK) -> Label:
	var l := _center_lbl(text, size, col, Registre.reg)
	l.add_theme_constant_override("line_spacing", -4)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = w
	return l

## Suite de bâtiments : icône et nom, reliés par des flèches si c'est une chaîne de production.
func _chain_row(ids: Array, arrows: bool, w: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 2)
	for i in ids.size():
		if arrows and i:
			var ar := lbl("→", 18, BROWN)
			ar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(ar)
		var c := VBoxContainer.new()
		c.custom_minimum_size.x = w
		c.mouse_filter = Control.MOUSE_FILTER_PASS
		c.tooltip_text = "%s (%d or)\n%s" % [D.B[ids[i]].name, D.B[ids[i]].cost, D.B[ids[i]].desc]
		c.add_theme_constant_override("separation", 0)
		c.add_child(bicon_rect(ids[i], Vector2(w, 44)))
		c.add_child(_center_lbl(SHORT.get(ids[i], D.B[ids[i]].name), 12))
		row.add_child(c)
	return row

## Nœud de l'arbre : un bouton (clic : sélection, double clic : lancer) qui porte une carte (`card`) et, pour la
## ville et le donjon, un médaillon (`medal`) montré à sa place une fois la recherche acquise.
func _tree_node(pg: Control, id: String, rect: Rect2, hero: bool) -> Dictionary:
	var b := Button.new()
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(select_research.bind(id))
	b.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.double_click and e.button_index == MOUSE_BUTTON_LEFT:
			_on_research(id))
	b.mouse_entered.connect(func():
		tree_hover = id
		pg.queue_redraw())
	b.mouse_exited.connect(func():
		if tree_hover == id:
			tree_hover = ""
			pg.queue_redraw())
	b.draw.connect(_draw_node.bind(id))
	pg.add_child(b)
	var card := VBoxContainer.new()
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.offset_left = 4
	card.offset_right = -4
	card.add_theme_constant_override("separation", 0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(card)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.custom_minimum_size.y = 24
	foot.add_theme_constant_override("separation", 3)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var N := {"rect": rect, "btn": b, "card": card, "foot": foot, "hero": hero, "sig": "", "state": "", "medal": null}
	tree_nodes[id] = N
	return N

func _tree_heros(pg: Control) -> void:
	# la tournée, guerrier et ranger, magicien et prêtre, puis les six classes de niveau 2 : tout tient sans défiler
	var c := (TREE_TW - 14) / 2.0 - HERO_C / 2
	var py := HERO_CH + 40.0
	var at := {"base": Vector2(c, 0), "guerrier": Vector2(c - 230, py), "ranger": Vector2(c + 230, py), "magicien": Vector2(c - 115, 2 * py), "clerc": Vector2(c + 115, 2 * py)}
	var slots := ["lamesort", "paladin", "arbaletrier", "druide", "traqueur", "necro"]
	for i in slots.size():
		at[slots[i]] = Vector2(i * (TREE_TW - 14 - HERO_C2) / (slots.size() - 1), 3 * py)
	for id in at:
		if not D.RESEARCH.has(id):
			continue
		var R: Dictionary = D.RESEARCH[id]
		var w := HERO_C2 if D.CLASS2.has(id) else HERO_C
		var N := _tree_node(pg, id, Rect2(at[id], Vector2(w, HERO_CH)), true)
		var card: VBoxContainer = N.card
		var t := _center_lbl(R.n, 22, INK, Registre.tit)
		t.add_theme_font_size_override("font_size", Registre.fit(Registre.tit, R.n, w - 12, 22, 15))
		card.add_child(t)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 1)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ch: Array = R.get("chain", [])
		for i in ch.size():
			if i and id != "base":
				var ar := lbl("→", 16, BROWN)
				ar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				row.add_child(ar)
			row.add_child(bicon_rect(ch[i], Vector2(minf(52, (w - 40) / ch.size()), 46)))
		card.add_child(row)
		N.port = row
		N.nm = t
		card.add_child(N.foot)
	pg.custom_minimum_size.y = 3 * py + HERO_CH + 8

func _tree_grid(pg: Control, br: String) -> void:
	# arbre vertical : la ligne (pos[0]) descend, toujours sous les préalables ; les voies (pos[1]) forment les colonnes.
	var cols := 3
	var rows := 1
	for k in D.RESEARCH:
		if D.RESEARCH[k].branch == br:
			cols = maxi(cols, D.RESEARCH[k].pos[1])
			rows = maxi(rows, D.RESEARCH[k].pos[0] + 1)
	var px := (TREE_TW - 14 - NODE_S - 6) / float(cols)
	var py := NODE_CH + 30.0
	pg.custom_minimum_size.y = maxf(TREE_H - SLOT_H - 16, (rows - 1) * py + NODE_CH + 16)
	for id in D.RESEARCH:
		var R: Dictionary = D.RESEARCH[id]
		if R.branch != br:
			continue
		# palier : carte deux fois plus grande, seule sur sa ligne, sous un trait et son titre
		var big: bool = R.has("palier")
		var nw := PALIER_W if big else NODE_S
		var rect := Rect2(3 + R.pos[1] * px - (nw - NODE_S) / 2, 6 + R.pos[0] * py, nw, PALIER_H if big else NODE_CH)
		if big:
			rect.position.y -= py - PALIER_GAP
			pg.custom_minimum_size.y = maxf(pg.custom_minimum_size.y, rect.end.y + 16)
			var rule := ColorRect.new()
			rule.color = PALIER_C
			rule.position = Vector2(20, rect.position.y - 34)
			rule.size = Vector2(TREE_TW - 60, 2)
			rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pg.add_child(rule)
			var head := lbl("✦  %s  ✦" % R.palier, 17, PALIER_C.darkened(0.35), Registre.tit)
			head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			head.add_theme_stylebox_override("normal", sb(PARCH, Color(0, 0, 0, 0), 0, 0, 0))
			head.size = Vector2(190, 24)
			head.position = Vector2(rect.get_center().x - 95, rect.position.y - 46)
			head.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pg.add_child(head)
		var N := _tree_node(pg, id, rect, false)
		var card: VBoxContainer = N.card
		var ic: String = R.get("icons", R.ids.slice(0, 1) if R.ids.size() else ["forgeron"])[0]
		var port := bicon_rect(ic, Vector2(nw - 10, 84 if big else 44))
		card.add_child(port)
		var nl := _center_lbl(R.n, 13)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nl.custom_minimum_size.x = nw - 10
		nl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nl.add_theme_constant_override("line_spacing", -6)
		nl.max_lines_visible = 2
		# le plus long mot doit tenir dans la carte
		var fs := 19 if big else 15
		for wd in R.n.split(" "):
			fs = mini(fs, Registre.fit(Registre.txt, wd, nw - 10, fs, 11))
		nl.add_theme_font_size_override("font_size", fs)
		card.add_child(nl)
		card.add_child(N.foot)
		N.port = port
		N.nm = nl
		# médaillon : portrait dans un rond, coche, nom dessous sur fond de papier (cache le lien qui descend)
		var medal := Control.new()
		medal.set_anchors_preset(Control.PRESET_FULL_RECT)
		medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		medal.visible = false
		N.btn.add_child(medal)
		var ring := Panel.new()
		var rs := StyleBoxFlat.new()
		rs.bg_color = DONE_BG
		rs.border_color = DONE_EDGE
		rs.set_border_width_all(2)
		rs.set_corner_radius_all(int(MEDAL / 2))
		ring.add_theme_stylebox_override("panel", rs)
		ring.position = Vector2((NODE_S - MEDAL) / 2, 0)
		ring.size = Vector2(MEDAL, MEDAL)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		medal.add_child(ring)
		var mp := bicon_rect(ic, Vector2(46, 40))
		mp.position = Vector2(7, 9)
		mp.size = Vector2(46, 40)
		ring.add_child(mp)
		var ck := lbl("✓", 12, Color.WHITE, G.ui_font)
		ck.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ck.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var cs := StyleBoxFlat.new()
		cs.bg_color = GREEN
		cs.set_corner_radius_all(9)
		ck.add_theme_stylebox_override("normal", cs)
		ck.position = Vector2(MEDAL - 16, MEDAL - 18)
		ck.size = Vector2(18, 18)
		ring.add_child(ck)
		var mn := _center_lbl(R.n, 11, BROWN)
		mn.add_theme_font_size_override("font_size", 13)
		mn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mn.add_theme_constant_override("line_spacing", -5)
		mn.max_lines_visible = 2
		var ms := StyleBoxFlat.new()
		ms.bg_color = PARCH
		mn.add_theme_stylebox_override("normal", ms)
		mn.position = Vector2(-8, MEDAL + 2)
		mn.size = Vector2(NODE_S + 16, 0)
		mn.custom_minimum_size.x = NODE_S + 16
		medal.add_child(mn)
		N.medal = medal
		N.ring = rs

## Recherches qui demandent `id` (celles qu'il ouvre).
func _next_of(id: String) -> Array:
	return D.RESEARCH.keys().filter(func(k): return D.RESEARCH[k].req.has(id))

## Préalable en cours d'étude (vide sinon) : la recherche est la suivante de la file.
func _next_after(id: String) -> String:
	for r in D.RESEARCH[id].req:
		if G.is_studying(r):
			return r
	return ""

## Une recherche est « à portée » quand elle est acquise, à l'étude, ou que ses préalables sont acquis.
func _in_reach(id: String) -> bool:
	return G.research_done(id) or G.is_studying(id) or D.RESEARCH[id].req.all(func(r): return G.research.has(r))

## Un cran plus loin : pas encore à portée, mais tous ses préalables le sont (montrée en silhouette).
func _ahead(id: String) -> bool:
	return not _in_reach(id) and D.RESEARCH[id].req.all(_in_reach)

## Préalables de `id`, de proche en proche, lui compris (chemin encré au survol).
func _path_to(id: String) -> Dictionary:
	var out := {}
	var todo := [id]
	while todo.size():
		var k: String = todo.pop_back()
		if out.has(k) or not D.RESEARCH.has(k):
			continue
		out[k] = true
		todo.append_array(D.RESEARCH[k].req)
	return out

## Cadre d'un nœud : pointillés d'une silhouette, pastilles de rang, liseré de la sélection.
func _draw_node(id: String) -> void:
	var N: Dictionary = tree_nodes[id]
	var b: Button = N.btn
	var sz := b.size
	if D.RESEARCH[id].has("palier"):
		# palier : double cadre doré, même en silhouette
		var gc := PALIER_C if N.state != "ghost" else Color(PALIER_C, 0.6)
		b.draw_rect(Rect2(Vector2(-5, -5), sz + Vector2(10, 10)), gc, false, 3.0)
		b.draw_rect(Rect2(Vector2(-10, -10), sz + Vector2(20, 20)), Color(gc, gc.a * 0.5), false, 1.5)
		for c in [Vector2(-10, -10), Vector2(sz.x + 10, -10), Vector2(-10, sz.y + 10), sz + Vector2(10, 10)]:
			b.draw_colored_polygon([c + Vector2(0, -7), c + Vector2(7, 0), c + Vector2(0, 7), c + Vector2(-7, 0)], gc)
	if N.state == "ghost":
		var col := NEXT_C if _next_after(id) != "" else GHOST_C
		for seg in [[Vector2.ZERO, Vector2(sz.x, 0)], [Vector2(sz.x, 0), sz], [sz, Vector2(0, sz.y)], [Vector2(0, sz.y), Vector2.ZERO]]:
			b.draw_dashed_line(seg[0], seg[1], col, 2.0, 6.0)
	var R: Dictionary = D.RESEARCH[id]
	if R.get("repeat", false) and R.has("max") and N.state != "done" and N.state != "ghost":
		var rk: int = G.research_rank(id)
		for i in R.max:
			var c := Vector2(8 + i * 8.0, 7)
			if i < rk:
				b.draw_circle(c, 3.0, INK)
			else:
				b.draw_arc(c, 2.6, 0, TAU, 12, INK, 1.2)
	if tree_sel == id:
		var r := Rect2(Vector2(-4, -4), sz + Vector2(8, 8))
		if N.state == "done" and not N.hero and not R.has("palier"):
			r = Rect2(Vector2((sz.x - MEDAL) / 2 - 5, -5), Vector2(MEDAL + 10, MEDAL + 10))
		b.draw_rect(r, RED, false, 3.0)

## Liens entre recherches : encre pleine depuis un acquis, orange depuis la recherche à l'étude, pointillés sinon ;
## le chemin de la recherche survolée (à défaut, de la sélection) s'encre en rouge et les autres pâlissent.
func _draw_links(br: String) -> void:
	var pg: Control = tree_pages[br]
	var focus := tree_hover if tree_hover != "" and D.RESEARCH[tree_hover].branch == br else (tree_sel if tree_sel != "" and D.RESEARCH[tree_sel].branch == br else "")
	var path := _path_to(focus) if focus != "" else {}
	for id in tree_nodes:
		var R: Dictionary = D.RESEARCH[id]
		if R.branch != br or not tree_nodes[id].get("shown", true):
			continue
		var to: Rect2 = tree_nodes[id].rect
		for r in R.req:
			if D.RESEARCH[r].branch != br or not tree_nodes[r].get("shown", true):
				continue
			var from: Rect2 = tree_nodes[r].rect
			var a := Vector2(from.get_center().x, from.position.y + MEDAL if tree_nodes[r].state == "done" and not tree_nodes[r].hero else from.end.y)
			var z := Vector2(to.get_center().x, to.position.y)
			var my := z.y - 14 if br != "heros" or D.CLASS2.has(id) else (a.y + z.y) / 2
			if br == "heros" and D.CLASS2.has(id):
				my -= 8 * R.req.find(r)
			var pts: PackedVector2Array = [a, Vector2(a.x, my), Vector2(z.x, my), z]
			var hot: bool = path.has(id) and path.has(r)
			var fade := 0.4 if path.size() and not hot else 1.0
			if hot:
				pg.draw_polyline(pts, RED, 5.0)
			elif G.is_studying(r):
				pg.draw_polyline(pts, Color(NEXT_C, fade), 3.0)
			elif G.has_research(r) and tree_nodes[id].state != "ghost":
				pg.draw_polyline(pts, Color(INK, fade), 2.5)
			else:
				for i in pts.size() - 1:
					if pts[i].distance_to(pts[i + 1]) > 1:
						pg.draw_dashed_line(pts[i], pts[i + 1], Color(GHOST_C, fade), 2.5, 6.0)

func set_branch(br: String) -> void:
	tree_branch = br
	for k in tree_tabs:
		tree_boxes[k].visible = k == br
		style_button(tree_tabs[k], GOLD if k == br else Color("#fffaf0"))
	if tree_sel == "" or D.RESEARCH[tree_sel].branch != br:
		tree_sel = _default_sel(br)
	_refresh_sel()

## Recherche montrée d'office dans la fiche : celle à l'étude dans la branche, sinon la première payable.
func _default_sel(br: String) -> String:
	var cur := G.studying(br)
	if cur != "":
		return cur
	var first := ""
	for id in D.RESEARCH:
		if D.RESEARCH[id].branch != br or G.research_done(id) or not _in_reach(id):
			continue
		if G.can_research(id):
			return id
		if first == "":
			first = id
	return first

func select_research(id: String) -> void:
	tree_sel = id
	_refresh_sel()

func _refresh_sel() -> void:
	fiche.sig = ""
	for id in tree_nodes:
		tree_nodes[id].btn.queue_redraw()
	for br in tree_pages:
		tree_pages[br].queue_redraw()
	render_fiche()

func toggle_tree() -> void:
	if not G.started or G.over:
		return
	tree.visible = not tree.visible
	if tree.visible:
		ov.visible = false
		G.cancel_build()
		render_tree()
		# à l'ouverture, la fiche montre ce qui reste à faire
		if tree_sel != "" and G.research_done(tree_sel):
			tree_sel = ""
		set_branch(tree_branch)

func _on_research(id: String) -> void:
	# un clic sur la recherche en cours la met en pause
	if G.is_studying(id):
		G.pause_study(G.study_slot(id))
		return
	if not G.do_research(id):
		return
	if id == D.FIRST_RESEARCH:
		tree.visible = false

## Recherche acquise (après son délai) : la première ouvre la pose de la taverne.
func on_research_done(id: String) -> void:
	if id == D.FIRST_RESEARCH and G.build_mode == "" and not G.over:
		tree.visible = false
		G.start_build("taverne")
		G.message("Posez votre Taverne le long de la route principale. Vert : relié à la route. Orange : isolé.", 7)

## Avancement de la recherche en cours : jeton de la barre du haut, files et carte de l'arbre.
func render_study() -> void:
	for slot in study_chips:
		var C: Dictionary = study_chips[slot]
		var id: String = G.studying(slot)
		C.p.visible = id != ""
		if id == "":
			continue
		var k := G.study_k(slot)
		C.l.text = D.RESEARCH[id].n
		C.fill.size.x = 146 * k
		if C.id != id:
			C.id = id
			var nx: Array = _next_of(id).map(func(k2): return D.RESEARCH[k2].n)
			C.p.tooltip_text = C.tip + ("\nEnsuite : " + ", ".join(nx) if nx.size() else "\nDernière recherche de sa voie.")
	if tree == null or not tree.visible:
		return
	for slot in tree_slots:
		var S: Dictionary = tree_slots[slot]
		var id: String = G.studying(slot)
		var k := G.study_k(slot)
		S.fill.get_parent().visible = id != ""
		if id != "":
			S.l.text = "%s : %s" % [S.title, D.RESEARCH[id].n]
			S.fill.size.x = 232 * k
			S.sub.text = "%d %%" % roundi(k * 100)
			var N: Dictionary = tree_nodes[id]
			if N.has("fill") and is_instance_valid(N.fill):
				N.fill.size.x = (N.fill.get_parent().custom_minimum_size.x - 4) * k
				N.pct.text = "%d %%" % roundi(k * 100)
		else:
			var n := 0
			for r in D.RESEARCH:
				if G.study_slot(r) == slot and G.can_research(r):
					n += 1
			S.l.text = "%s : libre" % S.title
			S.sub.text = "aucune recherche payable" if n == 0 else ("%d recherche%s payable%s" % [n, "s" if n > 1 else "", "s" if n > 1 else ""])

## Pied d'une carte : prix (bleu si la caisse suffit, rouge sinon), barre d'étude, pause, ou « après … ».
func _node_foot(N: Dictionary, id: String, st: String) -> void:
	var foot: HBoxContainer = N.foot
	for c in foot.get_children():
		foot.remove_child(c)
		c.queue_free()
	N.erase("fill")
	var w: float = N.rect.size.x
	match st:
		"done":
			foot.add_child(lbl("✓", 12, GREEN, G.ui_font))
			foot.add_child(lbl("acquise", 12, GREEN))
		"busy":
			var g := _gauge(Vector2(w - 56, 9), NEXT_C)
			foot.add_child(g.get_parent())
			N.fill = g
			N.pct = lbl("", 12)
			foot.add_child(N.pct)
		"held":
			foot.add_child(lbl("en pause · %d %%" % roundi(G.paused[id].t / G.paused[id].len * 100), 12, BROWN))
		"ghost":
			var req: Array = D.RESEARCH[id].req.filter(func(r): return not G.research.has(r))
			var t: String = "après " + D.RESEARCH[req[0]].n if req.size() else ""
			var l := lbl(t, 11, GHOST_C.darkened(0.25))
			l.add_theme_font_size_override("font_size", Registre.fit(Registre.txt, t, w - 12, 13, 11))
			l.custom_minimum_size.x = w - 12
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			foot.add_child(l)
		_:
			var lock: bool = st == "lock"
			for it in [[ICONS.tale, G.research_cost(id), G.tales], [ICONS.rare, G.research_rare(id), G.rare], [ICONS.epic, G.research_epic(id), G.epic]]:
				if it[1] <= 0:
					continue
				foot.add_child(icon_rect(it[0], Vector2(17, 17), 1.5))
				foot.add_child(lbl(str(it[1]), 17, Color(BROWN, 0.8) if lock else (BLUE if it[2] >= it[1] else RED), Registre.num))
			if foot.get_child_count() == 0:
				foot.add_child(lbl("gratuit", 12, BLUE))

## Met à jour l'arbre sans recréer les boutons (un clic en cours ne doit pas se perdre).
func render_tree() -> void:
	if tree == null or not tree.visible:
		return
	tree_tales.text = str(G.tales)
	tree_rare.text = str(G.rare)
	tree_epic.text = str(G.epic)
	tree_epic.visible = epic_known()
	tree_epic_icon.visible = tree_epic.visible
	tree_gold.text = str(G.gold)
	var count := {}
	for id in tree_nodes:
		var N: Dictionary = tree_nodes[id]
		var R: Dictionary = D.RESEARCH[id]
		var done: bool = G.research_done(id)
		var busy: bool = G.is_studying(id)
		var held: bool = G.is_paused(id)
		var lock: String = G.research_lock(id)
		var can: bool = G.can_research(id)
		var reach: bool = _in_reach(id)
		# un palier se voit en silhouette dès le début de la partie
		var ghost: bool = not reach and (_ahead(id) or R.has("palier"))
		N.shown = reach or ghost
		N.btn.visible = N.shown
		if can:
			count[R.branch] = count.get(R.branch, 0) + 1
		var st := "ghost" if ghost else ("done" if done else ("busy" if busy else ("held" if held else ("lock" if lock != "" else ("open" if can else "poor")))))
		var sig := str([st, G.research_cost(id), G.tales, G.rare, G.epic, G.research_rank(id), _next_after(id), held])
		if sig == N.sig:
			continue
		N.sig = sig
		N.state = st
		var b: Button = N.btn
		var medal: bool = st == "done" and not N.hero and not R.has("palier")
		N.card.visible = not medal
		if N.medal != null:
			N.medal.visible = medal
		b.tooltip_text = "Double clic : lancer la recherche." if st == "open" else ""
		if medal or st == "ghost":
			for k in ["normal", "pressed", "disabled", "focus"]:
				b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
			b.add_theme_stylebox_override("hover", sb(Color(1, 1, 1, 0.25), Color(0, 0, 0, 0), 0, 6, 0))
		else:
			var bg := DONE_BG if st == "done" else (Color("#fff3d6") if st == "busy" else (Color("#fffaf0") if st == "open" or st == "held" else Color("#f6eeda")))
			var edge := DONE_EDGE if st == "done" else (NEXT_C if st == "busy" else (INK if st == "open" or st == "held" else BROWN))
			for k in ["normal", "pressed", "disabled"]:
				b.add_theme_stylebox_override(k, sb(bg, edge, 2, 6, 3))
			b.add_theme_stylebox_override("hover", sb(bg.lightened(0.35), edge, 2, 6, 3))
			b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		(N.port as Control).modulate = Color(0.55, 0.52, 0.48, 0.55) if st == "ghost" else (Color(0.9, 0.9, 0.9) if st == "done" else Color.WHITE)
		(N.nm as Label).add_theme_color_override("font_color", GHOST_C.darkened(0.2) if st == "ghost" else (BROWN if st == "done" else INK))
		_node_foot(N, id, st)
		b.queue_redraw()
	for br in tree_badges:
		tree_badges[br].visible = count.get(br, 0) > 0
		tree_badges[br].text = str(count.get(br, 0))
	if tree_sel != "" and not tree_nodes[tree_sel].shown:
		tree_sel = _default_sel(tree_branch)
	for br in tree_pages:
		tree_pages[br].queue_redraw()
	render_study()
	render_fiche()

## ----------------------------------------------------------- fiche de la recherche sélectionnée
func _build_fiche(body: HBoxContainer) -> void:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(FICHE_W, TREE_H)
	var s := sb(Color("#f7eed6"), Registre.CUIR, 2, 6, 14)
	p.add_theme_stylebox_override("panel", s)
	body.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	p.add_child(v)
	var w := FICHE_W - 32
	var port := HBoxContainer.new()
	port.alignment = BoxContainer.ALIGNMENT_CENTER
	port.custom_minimum_size.y = 128
	port.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(port)
	var tag := lbl("", 12, BROWN)
	v.add_child(tag)
	var title := lbl("", 28, INK, Registre.tit)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = w
	title.add_theme_constant_override("line_spacing", -6)
	v.add_child(title)
	var desc := lbl("", 14, INK, Registre.reg)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = w
	desc.add_theme_constant_override("line_spacing", -3)
	v.add_child(desc)
	var rule := ColorRect.new()
	rule.color = Color(INK, 0.25)
	rule.custom_minimum_size.y = 1
	v.add_child(rule)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.theme = Registre.scroll_theme()
	v.add_child(sc)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 3)
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(lines)
	var lock := lbl("", 14, RED, Registre.reg)
	lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lock.custom_minimum_size.x = w
	lock.add_theme_constant_override("line_spacing", -3)
	v.add_child(lock)
	var b := Button.new()
	b.custom_minimum_size = Vector2(w, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", Registre.fs(18))
	b.clip_text = true
	style_button(b, GOLD)
	b.pressed.connect(func():
		if tree_sel != "":
			_on_research(tree_sel))
	v.add_child(b)
	var warn := lbl("", 13, BROWN, Registre.reg)
	warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warn.custom_minimum_size = Vector2(w, 34)
	warn.add_theme_constant_override("line_spacing", -3)
	v.add_child(warn)
	fiche = {"port": port, "tag": tag, "title": title, "desc": desc, "lines": lines, "lock": lock, "btn": b, "warn": warn, "sig": "", "w": w}

func _fiche_line(k: String, val: String, col: Color = INK) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var a := lbl(k, 13, BROWN)
	a.custom_minimum_size.x = 118
	a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	a.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	a.add_theme_constant_override("line_spacing", -4)
	row.add_child(a)
	var b := lbl(val, 13, col, Registre.reg)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_constant_override("line_spacing", -4)
	row.add_child(b)
	fiche.lines.add_child(row)

## Ce qui manque en caisse pour payer la recherche (vide si elle est payable).
func _missing(id: String) -> String:
	var miss: Array = []
	for it in [[G.research_cost(id) - G.tales, "récit", ""], [G.research_rare(id) - G.rare, "récit", " peu commun"], [G.research_epic(id) - G.epic, "récit", " épique"]]:
		if it[0] > 0:
			miss.append("%d %s%s%s%s" % [it[0], it[1], "s" if it[0] > 1 else "", it[2], "s" if it[0] > 1 and it[2] != "" else ""])
	return "" if miss.is_empty() else "Il manque " + " et ".join(miss) + "."

func render_fiche() -> void:
	if fiche.is_empty() or tree == null or not tree.visible:
		return
	var id := tree_sel
	var sig := str([id, tree_nodes[id].sig if id != "" else "", G.studies.keys().map(G.studying)])
	if sig == fiche.sig:
		return
	fiche.sig = sig
	for box in [fiche.port, fiche.lines]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	fiche.btn.visible = false
	fiche.lock.text = ""
	fiche.warn.text = ""
	if id == "":
		fiche.tag.text = ""
		fiche.title.text = "Tout est acquis"
		fiche.desc.text = "Plus rien à rechercher dans cette branche pour l'instant."
		return
	var R: Dictionary = D.RESEARCH[id]
	var st: String = tree_nodes[id].state
	var ic: Array = R.get("chain", R.get("icons", R.ids.slice(0, 1) if R.ids.size() else ["forgeron"]))
	for k in ic:
		fiche.port.add_child(bicon_rect(k, Vector2(190, 128) if ic.size() == 1 else Vector2(minf(104, (fiche.w - 8) / ic.size()), 96)))
	var floor_i: int = D.floor_of(R.ids[0]) if R.branch == "donjon" and R.ids.size() else -1
	var kind := "Classe de héros" if R.branch == "heros" and id != "base" else ("Accès au donjon · niveau %d" % (floor_i + 1) if floor_i >= 0 else ("Amélioration à rangs" if R.get("repeat", false) else ("Bâtiment" if R.ids.size() else "Amélioration")))
	fiche.tag.text = kind.to_upper()
	fiche.title.text = R.n
	fiche.desc.text = R.get("desc", D.B[R.ids[0]].desc if R.ids.size() else "")
	var names: Array = R.ids.map(func(k): return D.B[k].name)
	if R.ids.size():
		_fiche_line("Débloque", ", ".join(R.ids.map(func(k): return "%s (%d or)" % [D.B[k].name, D.B[k].cost])))
	for ln in G.research_lines(id, names):
		if ln[0] != "À bâtir":
			_fiche_line(ln[0], ln[1])
	if R.get("repeat", false) and R.has("max"):
		_fiche_line("Rang", "%d sur %d" % [G.research_rank(id), R.max])
	var nx: Array = _next_of(id).filter(func(k): return D.RESEARCH[k].branch == R.branch).map(func(k): return D.RESEARCH[k].n)
	if nx.size():
		_fiche_line("Ouvre ensuite", ", ".join(nx))
	var b: Button = fiche.btn
	if st == "done":
		_fiche_line("État", "Acquise", GREEN)
		return
	var cost: int = G.research_cost(id)
	var rc: int = G.research_rare(id)
	var ec: int = G.research_epic(id)
	if st != "held" and st != "busy":
		var have: Array = ["%d récit%s" % [G.tales, "s" if G.tales > 1 else ""]]
		if rc > 0:
			have.append("%d peu commun%s" % [G.rare, "s" if G.rare > 1 else ""])
		if ec > 0:
			have.append("%d épique%s" % [G.epic, "s" if G.epic > 1 else ""])
		_fiche_line("Prix", G.price_text(cost, rc, ec), BLUE if G.research_afford(id) else RED)
		_fiche_line("En caisse", " + ".join(have))
		_fiche_line("Durée", "%d s" % roundi(maxf(cost * D.RESEARCH_SEC + (rc + 2 * ec) * D.RESEARCH_RARE_SEC, D.RESEARCH_MIN)))
	var slot := G.study_slot(id)
	var cur := G.studying(slot)
	b.visible = true
	b.disabled = false
	if st == "busy":
		b.text = "Mettre en pause"
		fiche.warn.text = "L'avancement est gardé : elle se reprend sans repayer."
	elif st == "held":
		b.text = "Reprendre · %d %%" % roundi(G.paused[id].t / G.paused[id].len * 100)
		fiche.warn.text = "Déjà payée." + ("" if cur == "" else " « %s » sera mise en pause." % D.RESEARCH[cur].n)
	elif st == "ghost" or st == "lock":
		b.visible = false
		var lock := G.research_lock(id)
		fiche.lock.text = (lock + ".") if lock != "" else ""
	else:
		b.text = "Rechercher · " + G.price_text(cost, rc, ec)
		b.disabled = st != "open"
		fiche.lock.text = _missing(id)
		if st == "open" and cur != "":
			fiche.warn.text = "File occupée : « %s » (%d %%) sera mise en pause, sans rien perdre." % [D.RESEARCH[cur].n, roundi(G.study_k(slot) * 100)]

## Fiche du donjon, ouverte près du clic sur la grotte.
func show_rank(sp: Vector2) -> void:
	render_cave()
	rank_panel.visible = true
	rank_panel.reset_size()
	var vs := get_viewport().get_visible_rect().size
	rank_panel.position = (sp + Vector2(20, -rank_panel.size.y - 20)).clamp(Vector2(8, 90), vs - rank_panel.size - Vector2(8, 8))

func set_stars(r: int) -> void:
	if stars != null:
		stars.text = "★".repeat(r) + "☆".repeat(5 - r)

## ----------------------------------------------------------- barre de construction
func _make_card(id: String, mini: bool = false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(74, 58) if mini else Vector2(88, 98)
	b.focus_mode = Control.FOCUS_NONE
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(bicon_rect(id, Vector2(62, 38) if mini else Vector2(78, 54)))
	if not mini:
		var nm: String = SHORT[id] if SHORT.has(id) else D.B[id].name
		var t := _center_lbl(nm, 14)
		t.add_theme_font_size_override("font_size", Registre.fit(Registre.txt, nm, 84, 17))
		v.add_child(t)
	var c := HBoxContainer.new()
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_theme_constant_override("separation", 3)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inf := _card_info(id)
	var gl: Label = null
	var sl: Label = null
	if inf.gold > 0:
		gl = lbl(str(inf.gold), 19, BLUE, Registre.num)
		c.add_child(gl)
	else:
		c.add_child(lbl({"route": "gratuit", "route_emp": "gratuit", "demolir": "rendu"}.get(id, "T"), 18, BLUE, Registre.num))
	if inf.stone > 0:
		_gap(c, 2)
		c.add_child(icon_rect(ICONS.stone, Vector2(15, 15), 1.0))
		sl = lbl(str(inf.stone), 19, BLUE, Registre.num)
		c.add_child(sl)
	v.add_child(c)
	b.add_child(v)
	b.mouse_entered.connect(_hover_show.bind(id, b))
	b.mouse_exited.connect(_hover_hide.bind(id))
	b.pressed.connect(_on_bld.bind(id))
	cards[id] = {"b": b, "inner": v, "gold": gl, "stone": sl, "on": -1}
	return b

## Carte imprimée à même la page : un cadre n'apparaît qu'au survol, rouge si elle est choisie.
func _card_style(b: Button, on: bool) -> void:
	b.add_theme_stylebox_override("normal", sb(Color(1, 1, 1, 0.55), RED, 2, 6, 2) if on else StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", sb(Color(1, 1, 1, 0.6), RED if on else Color(WOOD, 0.6), 2, 6, 2))
	b.add_theme_stylebox_override("pressed", sb(PARCH2, RED, 2, 6, 2))
	for k in ["disabled", "focus"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())

## Tout ce que la carte et la fiche au survol affichent ; `why` : raison du blocage (vide si disponible).
func _card_info(id: String) -> Dictionary:
	var r := {"name": "", "desc": "", "gold": 0, "stone": 0, "unit": "", "note": "", "why": "", "key": ""}
	match id:
		"aide":
			r.name = "Commandes"
			r.desc = "Clic gauche : choisir, poser\nGlisser : sélectionner les gardes, tracer routes et murailles\nClic droit : annuler, déplacer les gardes\nClic droit maintenu : pivoter la caméra\nClic du milieu maintenu : déplacer la caméra · Molette : zoom\nZQSD / WASD / flèches : caméra\n1 à 9 : volets du menu (clic sur un signet : l'épingler) · R : route · E : route des employés · B : pont · C : canal · X : démolir · T : recherche\nAlt maintenu : indications des bâtiments\nTAB : aventuriers et doléances · P : pause · Échap : annuler en cours, sinon menu (reprendre, sauvegarder, charger)\nF7 : sauvegarder · F8 : charger la dernière · G : qualité graphique · M : son · F11 : plein écran"
			return r
		"route":
			r.name = "Route"
			r.desc = "Tracer un chemin de terre, case par case. Gratuit. Personne ne marche dans l'herbe."
			r.note = "Glissez pour tracer."
			r.key = "R"
		"route_emp":
			r.name = "Route des employés"
			r.desc = "Allée pavée réservée aux feux follets : les héros n'y passent pas. Elle mène à l'entrée des employés (flèche au sol, derrière les ateliers), seul accès pour la matière première."
			r.note = "Glissez pour tracer."
			r.key = "E"
		"pont":
			r.name = "Pont"
			r.desc = "Fait passer une route au-dessus d'une autre, sans carrefour. Posez-le sur une route droite, puis tracez l'autre route par-dessus, dans l'autre sens : les follets passent dessous sans croiser les héros."
			r.gold = D.BRIDGE_COST
			r.note = "Démolir le pont rend son prix ; la route du dessous reste."
			r.key = "B"
		"canal":
			r.name = "Ru enchanté"
			r.desc = "Canal de grès creusé dans le sol. Le sens du tracé donne celui du courant : partez du flanc d'un producteur, arrivez à la porte de service (ou contre le mur) d'un client. Les chargements y flottent sur des feuilles de nénuphar, sans limite de distance. Une route tracée par-dessus couvre le canal."
			r.gold = D.CANAL_COST
			r.note = "Prix par case, rendu à la démolition. Repasser sur une case la réoriente."
			r.key = "C"
		"tourniquet":
			r.name = "Tourniquet"
			r.desc = "À poser sur un canal : il envoie les chargements tour à tour vers chacune de ses sorties (canaux qui en partent, ou client contre lui)."
			r.gold = D.TOURNIQUET_COST
			r.note = "Cliquez de nouveau pour le retirer (prix rendu)."
		"ru_pont", "ru_tunnel":
			var pont := id == "ru_pont"
			r.name = "Pont de ru" if pont else "Tunnel de ru"
			r.desc = ("Une auge de grès sur piles fait passer un ru au-dessus des routes, des routes des employés et des autres rus ; l'eau y monte par une colonne enchantée." if pont else "Le ru plonge sous terre et ressort plus loin : il passe sous les routes, les routes des employés et les autres rus.") + " Cliquez l'entrée, puis la sortie dans l'axe (%d cases au plus entre les deux) : le courant va de l'une à l'autre. Une même case peut porter un ru, un pont de ru et un tunnel de ru." % D.RU_LINK_MAX
			r.gold = D.RU_LINK_COST[id]
			r.note = "Prix par case enjambée (plus le ru de l'entrée et de la sortie), rendu à la démolition."
		"demolir":
			r.name = "Démolir"
			r.desc = "Démolir un bâtiment ou une route. Coût remboursé à 100 %."
			r.note = "Glissez pour raser plusieurs cases."
			r.key = "X"
		"recherche":
			r.name = "Arbre de recherche"
			r.desc = "Tout se paie en récits : ordinaires (racontés en terrasse) et peu communs (exploits du donjon des guerriers et rangers, racontés à la taverne). L'or sert aux bâtiments et à l'entretien."
			r.key = "T"
		_:
			var d: Dictionary = D.B[id]
			r.name = d.name
			r.desc = d.desc
			r.gold = d.cost
			r.stone = d.get("stone", 0)
			if D.DECOR.has(id):
				r.note = "Ne demande ni route ni employé. Rayon d'effet : %d cases." % roundi(d.r / 2)
			if D.needs_worker(id):
				r.note = "Livré avec son employé. Doit toucher une route reliée."
			var pl := Chaland.rule(id)
			if pl != "" and not d.desc.contains("Se bâtit"):
				r.note = pl + " " + r.note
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
	var gr := b.get_global_rect()
	var x := gr.end.x + 10
	if cat >= 0 and volets[cat].is_ancestor_of(b):
		x = volets[cat].get_global_rect().end.x + 8
	hover_y = gr.position.y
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
	# à la hauteur de la carte survolée, sans sortir de l'écran (ancrée en bas, elle pousse vers le haut)
	var vh := get_viewport().get_visible_rect().size.y
	var hh := maxf(hover.size.y, hover.get_combined_minimum_size().y)
	hover.offset_bottom = clampf(hover_y, 86, maxf(86, vh - hh - 14)) + hh - vh
	hover.offset_top = hover.offset_bottom

func render_build() -> void:
	if hover == null:
		return
	var m: String = G.build_mode
	if m != shown_mode:
		shown_mode = m
		if m == "":
			mode_l.text = ""
		else:
			var nm: String = _card_info(m).name
			mode_l.text = "%s : %s (Échap : annuler)" % [nm, "cliquez sur une route droite" if m == "pont" else "cliquez sur un canal" if m == "tourniquet" else "cliquez l'entrée puis la sortie" if m == "ru_pont" or m == "ru_tunnel" else "glissez pour tracer" if D.PAINT.has(m) else ("cliquez pour poser" if Site.FIXED.has(m) else "cliquez pour poser · R ou molette : tourner")]
	var st: int = G.stone_total()
	# on ne montre que ce que la recherche a débloqué
	var first_cat := -1
	for i in CATS.size():
		var any: bool = CATS[i].ids.any(func(x): return G.bld_known(x))
		tab_btns[i].visible = any
		if any and first_cat < 0:
			first_cat = i
	hint_l.visible = first_cat < 0
	if pin >= 0 and not tab_btns[pin].visible:
		pin = -1
	if cat >= 0 and not tab_btns[cat].visible:
		set_cat(-1)
	for fr in floor_rows:
		fr.row.visible = fr.ids.any(func(x): return G.bld_known(x))
	var todo: bool = D.RESEARCH.keys().any(func(r): return G.can_research(r) and G.research_rank(r) == 0)
	for id in cards:
		var c: Dictionary = cards[id]
		var inf := _card_info(id)
		var b: Button = c.b
		var on := 1 if m == id else 0
		b.visible = G.bld_known(id)
		b.disabled = inf.why != ""
		if c.on != on:
			c.on = on
			_card_style(b, on == 1)
		c.inner.modulate.a = 0.5 if b.disabled else 1.0
		if c.gold != null:
			c.gold.add_theme_color_override("font_color", RED if G.gold < inf.gold else BLUE)
		if c.stone != null:
			c.stone.add_theme_color_override("font_color", RED if st < inf.stone else BLUE)
	_tranche_style(res_btn, RED if todo else Registre.CUIR, tree.visible)
	if cat >= 0:
		_place_volet()
	if hover_id != "":
		_hover_fill()

func _on_bld(id: String) -> void:
	if id == "recherche":
		toggle_tree()
	elif G.build_mode == id:
		G.cancel_build()
	else:
		G.start_build(id)
		# le bâtiment est en main : le volet se referme, sauf s'il est épinglé
		if cat >= 0 and cat != pin:
			mute_rect = volets[cat].get_global_rect().grow(12)
			set_cat(pin)

func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or not G.started or G.over or pause_open():
		return
	if k.physical_keycode == KEY_T:
		toggle_tree()
		return
	if ov.visible or tree.visible:
		return
	match k.physical_keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
			if tab_btns[k.physical_keycode - KEY_1].visible:
				_on_tab(k.physical_keycode - KEY_1)
		KEY_R:
			if G.ghost != null and not Site.FIXED.has(G.build_mode):
				G.rotate_ghost(-1 if k.shift_pressed else 1)
			else:
				_on_bld("route")
		KEY_E:
			_on_bld("route_emp")
		KEY_B:
			if G.bld_known("pont"):
				_on_bld("pont")
		KEY_X:
			_on_bld("demolir")
		KEY_C:
			if G.bld_known("canal"):
				_on_bld("canal")

## ----------------------------------------------------------- panneau du donjon
func render_cave() -> void:
	if floors_box == null or G.cave == null:
		return
	var cv: Cave = G.cave
	cxp_label.text = "Rang %d" % cv.lvl
	cxp_fill.size.x = (cxp_fill.get_parent().size.x - 4) * clampf(float(cv.xp) / cv.need(), 0, 1)
	cxp_small.text = "%d/%d XP" % [cv.xp, cv.need()]
	rank_note.text = "Chaque expédition rapporte de l'XP au donjon, d'autant plus que le combat est serré (réussite proche de 50 %%). Rang %d : jusqu'à %d monstres par niveau.\nÉtoiles : la note du donjon, qui monte avec les niveaux ouverts et leurs monstres." % [cv.lvl, cv.max_per()]
	var mats_l: Array = []
	for m in D.MATERIALS:
		if G.mats.get(m, 0) > 0 or G.legend_seen.has(m):
			mats_l.append("%s %d" % [D.MATERIALS[m].n, G.mats.get(m, 0)])
	if mats_l.size():
		rank_note.text += "\nMatériaux remontés (objets de légende) : " + " · ".join(mats_l)
	set_stars(cv.rating())
	Gfx.clear_children(floors_box)
	dg_crowd = null
	if not cv.floors[sel_floor].on:
		sel_floor = 0
	var deep := 0
	for i in cv.floors.size():
		var f: Dictionary = cv.floors[i]
		if not f.on:
			deep += 1
			continue
		var p := PanelContainer.new()
		var ls := StyleBoxFlat.new()
		ls.bg_color = Color(RED, 0.1) if i == sel_floor else Color(1, 1, 1, 0)
		ls.border_color = Color("#8fa9c9")
		ls.border_width_bottom = 1
		ls.content_margin_top = 3
		ls.content_margin_bottom = 3
		p.add_theme_stylebox_override("panel", ls)
		floors_box.add_child(p)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		p.add_child(v)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 6)
		v.add_child(head)
		var hl := lbl(str(i + 1), 20, INK, Registre.num)
		hl.custom_minimum_size.x = 28
		head.add_child(hl)
		var nl := lbl(f.K.n, 15)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.add_theme_font_size_override("font_size", Registre.fit(Registre.txt, f.K.n, 176, 18))
		head.add_child(nl)
		head.add_child(_mon_rect(f.K.mon))
		head.add_child(lbl("%d/%d" % [f.m.size(), cv.max_per()] if f.open else "fermé", 19, INK if f.open else RED, Registre.num))
		if i != sel_floor:
			p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			for c in [v, head]:
				c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.gui_input.connect(func(e):
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
					show_floor(i))
			continue
		if not f.open:
			var lost := lbl("Accès perdu. Rebâtissez : %s." % D.B[f.K.b].name, 13, RED)
			lost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_floor_detail(v).add_child(lost)
			continue
		v = _floor_detail(v)
		dg_crowd = lbl("", 13, BROWN)
		v.add_child(dg_crowd)
		_render_crowd()
		var ratio := ("%d %%" % roundi(100.0 * f.wins / f.tries)) if f.tries else "–"
		v.add_child(lbl("%d passages · %d victoires · réussite %s" % [f.tries, f.wins, ratio], 13, Color("#5a3a8a"), Registre.reg))
		var lv := []
		for m in f.m:
			lv.append("niv. %d" % m.level if m.alive else "niv. %d (en pause)" % m.level)
		var ml := lbl("Monstres : " + (", ".join(lv) if lv.size() else "aucun"), 13, Color(INK, 0.8), Registre.reg)
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(ml)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		v.add_child(row)
		var rc := cv.recruit_cost(i)
		var tc := cv.train_cost(i)
		var b1 := _floor_btn("+ Monstre %d" % rc, G.gold < rc or f.m.size() >= cv.max_per(), true)
		b1.pressed.connect(func(): cv.action("recruit", i))
		row.add_child(b1)
		var b2 := _floor_btn("Entraîner %s" % ("–" if tc == 9999 else str(tc)), G.gold < tc, false)
		b2.pressed.connect(func(): cv.action("train", i))
		row.add_child(b2)
	if deep:
		var dl := lbl("%d niveau%s sans accès, plus bas…" % [deep, "x" if deep > 1 else ""], 13, Color(INK, 0.65), Registre.reg)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		floors_box.add_child(dl)

## Détail du niveau déplié, à droite de la marge rouge.
func _floor_detail(v: VBoxContainer) -> VBoxContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 34)
	m.add_theme_constant_override("margin_bottom", 3)
	v.add_child(m)
	var d := VBoxContainer.new()
	d.add_theme_constant_override("separation", 0)
	m.add_child(d)
	return d

func _mon_rect(mon: String) -> TextureRect:
	var r := icon_rect("", Vector2(34, 28))
	r.texture = Portrait.get_tex("mon_" + mon)
	return r

func show_floor(i: int) -> void:
	sel_floor = i
	render_cave()

## Affluence du niveau déplié, tous accès confondus.
func _render_crowd() -> void:
	if dg_crowd == null or not is_instance_valid(dg_crowd):
		return
	if sel_floor == 0:
		dg_crowd.text = "Accès : la grotte"
		return
	var n := 0
	var cap := 0
	var w := 0
	var ac := G.cave.accesses(sel_floor)
	for b in ac:
		n += b.guests.size()
		cap += b.room()
		w += b.line_count()
	dg_crowd.text = "%d accès · %d/%d héros · file : %d" % [ac.size(), n, cap, w]
	dg_crowd.add_theme_color_override("font_color", RED if w >= 6 else BROWN)

func _floor_btn(text: String, disabled: bool, primary: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = disabled
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 34
	b.add_theme_font_size_override("font_size", Registre.fs(13))
	if primary and not disabled:
		style_button(b, GOLD, GOLD.lightened(0.2))
	else:
		style_button(b)
	return b

## ----------------------------------------------------------- fiche du personnage
func show_info(on: bool) -> void:
	info.visible = on
	render_info()

## Remplit les quatre pavés : [valeur, légende, couleur facultative].
func _info_tiles(tiles: Array) -> void:
	for i in info_tiles.get_child_count():
		var tv: Node = info_tiles.get_child(i).get_child(0)
		var val: Label = tv.get_child(0)
		val.text = tiles[i][0]
		val.add_theme_color_override("font_color", tiles[i][2] if tiles[i].size() > 2 else INK)
		(tv.get_child(1) as Label).text = tiles[i][1]

## Remplit les lignes : [libellé, valeur, couleur facultative] ; [] trace un filet.
## Les lignes sont réutilisées d'un rendu à l'autre.
func _info_rows(rows: Array) -> void:
	while info_rows.get_child_count() < rows.size():
		var box := VBoxContainer.new()
		var line := ColorRect.new()
		line.color = Color(WOOD, 0.25)
		line.custom_minimum_size.y = 1
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(line)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var k := lbl("", 13, BROWN)
		k.custom_minimum_size.x = 84
		k.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		k.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(k)
		var val := lbl("", 14, INK, Registre.reg)
		val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h.add_child(val)
		box.add_child(h)
		info_rows.add_child(box)
	for i in info_rows.get_child_count():
		var box: Control = info_rows.get_child(i)
		box.visible = i < rows.size()
		if not box.visible:
			continue
		var row: Array = rows[i]
		box.get_child(0).visible = row.is_empty()
		box.get_child(1).visible = not row.is_empty()
		if row.is_empty():
			continue
		(box.get_child(1).get_child(0) as Label).text = row[0]
		var val: Label = box.get_child(1).get_child(1)
		val.text = row[1]
		val.add_theme_color_override("font_color", row[2] if row.size() > 2 else INK)

func _dec(x: float) -> String:
	return str(snappedf(x, 0.1)).replace(".", ",")

func _exped_text(wins: int, losses: int) -> String:
	return "%d victoire%s, %d défaite%s" % [wins, "s" if wins > 1 else "", losses, "s" if losses > 1 else ""]

func render_info() -> void:
	var a = G.focus
	if a == null:
		return
	info_small.get_parent().visible = true
	info_sell.visible = false
	info_etals.visible = false
	info_opts.visible = false
	info_opts_t.visible = false
	info_up.visible = false
	info_title.text = a.name
	# un nom trop long est réduit plutôt que coupé
	info_alert.text = _building_alert(a) if a is Building else ""
	info_alert.visible = info_alert.text != ""
	var room := INFO_W - 84.0 - (Registre.num.get_string_size(info_alert.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 8 if info_alert.visible else 0.0)
	info_title.add_theme_font_size_override("font_size", Registre.fit(Registre.tit, a.name, room, 28, 16))
	info_tiles.visible = not a is Building
	if a is Building:
		_render_building(a)
		return
	if a.is_v and a.magic:
		info_cls.text = "Balai enchanté · ne dort jamais, ne se plaint jamais"
		_info_tiles([[str(G.city.swept), "balayées"], [str(G.city.dirt.size()), "saletés"], ["%d %%" % G.city.cleanliness(), "propreté"], ["0 or", "salaire"]])
		_info_rows([["Rôle", a.role()], ["État", a.status_text()], [], ["Matière", "Paille de premier choix, manche de frêne"], ["Magie", "Ensorcelé par un apprenti trop paresseux pour balayer"]])
		info_small.get_parent().visible = false
		return
	if a.is_v:
		var P: Dictionary = a.prof
		var flame := "Haute et claire" if a.morale >= D.MORALE_SLOW else ("Pâlotte, elle vacille" if a.morale >= D.MORALE_RUDE else "Presque éteinte")
		var vrows := [["Rôle", a.role()], ["État", a.status_text()], ["Flamme", flame]]
		if P.has("born"):
			info_cls.text = "Feu follet · né d'une braise de la ville"
			var pay: int = (G.payroll().salaire if a.job != null else D.PAY.transporteur) + (D.PRIME_PAY if G.has_research("prime") else 0)
			_info_tiles([["%d %%" % roundi(a.morale), "moral"], ["%d %%" % roundi(a.work_k() * 100), "cadence"], ["%d or" % pay, "salaire"], ["%d or" % P.purse, "économies"]])
		else:
			info_cls.text = "Feu follet · ancien %s %s" % [D.RACES[P.race].n.to_lower(), D.CLASSES[P.cls].n.to_lower()]
			_info_tiles([[str(P.level), "niveau"], [_dec(P.power), "puissance"], ["%d or" % P.purse, "économies"], [str(P.exped), "expéditions"]])
			vrows.append_array([[], ["Équipement", P.equip], ["Affinité", D.WEAPONS[P.aff].aff], ["Atout", D.RACES[P.race].atout], [],
				["Carrière", _exped_text(P.wins, P.losses)]])
		if P.horse != "":
			vrows.append(["Monture", "%s (vendue)" % P.horse])
		if a.morale_why != "":
			vrows.append(["Dernier coup", D.STAFF_MOODS[a.morale_why]])
		_info_rows(vrows)
		info_small.get_parent().visible = true
		info_meter.size.x = (info_meter.get_parent().size.x - 4) * a.morale / 100
		info_meter.color = GREEN if a.morale >= D.MORALE_SLOW else (Color("#e0a020") if a.morale >= D.MORALE_RUDE else RED)
		info_small.text = "Moral %d %%%s" % [roundi(a.morale), " · au ralenti" if a.morale < D.MORALE_SLOW else ""]
		return
	var needs := []
	if a.thirst > 50: needs.append("soif")
	if a.hungry: needs.append("faim")
	if a.fatigue > 70: needs.append("fatigue")
	if a.naked: needs.append("en caleçon")
	if a.injured: needs.append("blessé et honteux")
	if a.wep == null: needs.append("veut %s" % D.WEAPONS[a.aff].want)
	info_cls.text = "%s · %s" % [D.RACES[a.race].n, a.cls_name()]
	var ch: Dictionary = G.cave.chance_for(a)
	var pc := 100 if ch.empty else roundi(ch.chance * 100)
	var colr := Color("#2f7a2a") if pc >= 60 else (Color("#b07a10") if pc >= 40 else Color("#b8301a"))
	_info_tiles([[str(a.level), "niveau"], [_dec(a.power()), "puissance"], ["%d or" % a.purse, "bourse"], ["%d %%" % pc, "réussite", colr]])
	var goal := "niveau %d, %s" % [ch.f + 1, D.FLOORS[ch.f].n]
	if ch.empty:
		goal += " (vide, butin maigre)"
	elif ch.group:
		goal += ", en groupe"
	var rows := [["État", a.status_text()],
		["Besoins", ", ".join(needs) if needs.size() else "aucun", Color("#b8301a") if needs.size() else Color("#2f7a2a")],
		["Objectif", goal], [],
		["Équipement", a.equip_text()], ["Affinité", D.WEAPONS[a.aff].aff], ["Atout", D.RACES[a.race].atout]]
	if a.horse != null:
		rows.append(["Monture", "%s, %s" % [a.horse_name, "en selle" if a.riding() else ("à l'écurie" if a.horse_at != null and a.horse_at.has("b") else "attaché dehors")]])
	rows.append([])
	if a.party != null:
		rows.append(["Groupe", "%s (%d)" % [a.party.name, a.party.ms.size()]])
	rows.append(["Expéditions", "%d (%s)" % [a.exped, _exped_text(a.wins, a.losses)] if a.exped else "aucune"])
	_info_rows(rows)
	info_meter.size.x = (info_meter.get_parent().size.x - 4) * a.sat / 100
	info_meter.color = GREEN if a.sat > 50 else (Color("#e0a020") if a.sat > 25 else RED)
	info_small.text = "Satisfaction %d %%" % roundi(a.sat)

## Panne à signaler en tête de fiche (vide si tout va bien).
func _building_alert(b: Building) -> String:
	if b.build_k < 1.0:
		return "en chantier"
	if not b.connected:
		return "non relié"
	if b.needs and b.worker == null and b.homeless:
		return "aucune maison des follets à portée"
	if b.needs and b.worker == null:
		return "sans employé"
	if G.strike and b.needs:
		return "en grève"
	if b.id == "poste" and not b.entry_linked():
		return "entrée des employés non reliée"
	if b.id == "prison" and G.post_near(b.pos) == null:
		return "aucun poste de garde à portée"
	if b.id == "poste" and b.helpers.size() < b.staff_need():
		var gm: int = b.staff_need() - b.helpers.size()
		return "il manque %d garde%s (niveau %d)" % [gm, "s" if gm > 1 else "", b.lv]
	if b.needs and not b.staff_ok() and b.helpers.size() < b.staff_need():
		return "il manque %d employé%s (niveau %d)" % [b.staff_need() - b.helpers.size(), "s" if b.staff_need() - b.helpers.size() > 1 else "", b.lv]
	# la taverne ne s'en soucie qu'une fois la brasserie connue
	var ent: bool = D.STAFF_IN.has(b.id) and b.id != "entrepot" and G.bld_known(Chaland.supplier(b.id))
	if ent and not b.entry_free():
		return "entrée des employés bouchée"
	if ent and not b.entry_linked():
		return "entrée des employés non reliée"
	if b.id == "taverne" and b.beer_left() == 0:
		return "cave vide"
	if D.LEGEND.has(b.id) and G.mats.get(D.LEGEND[b.id].mat, 0) <= 0:
		return "aucun %s en réserve (rapporté du donjon)" % D.MATERIALS[D.LEGEND[b.id].mat].n.to_lower()
	if b.inp == 0 and Chaland.supplier(b.id) != "" and G.bld_known(Chaland.supplier(b.id)) and Chaland.suppliers_of(b).is_empty():
		return "aucun fournisseur à portée"
	# atelier à deux entrées : il lui faut les deux
	for s in Chaland.lacking(b):
		if D.RECIPE.has(b.id) and G.bld_known(s):
			return "aucune %s à portée" % D.B[s].name.to_lower()
	if b.id == "boutique" and b.shelf_total() == 0:
		return "étals vides : aucun atelier ne la livre"
	return ""

func _render_building(b: Building) -> void:
	info_cls.text = b.d.desc
	var red := Color("#b8301a")
	var rows := [["État", b.status_text(), INK if b.connected else red]]
	if b.needs:
		var fk := {"green": ["vert : au travail", Color("#2f7a2a")], "orange": ["orange : employé absent", Color("#b07a10")], "red": ["rouge : pas d'employé", red]}
		var fkk: String = b.flag_kind() if b.connected else "red"
		rows.append(["Drapeau"] + fk[fkk])
		var why := b.absence()
		if fkk == "orange" and why != "":
			rows.append(["Absence", why, Color("#b07a10")])
		if b.staff_need() > 0:
			var hn: int = b.helpers_in() + (1 if b.worker != null else 0)
			if b.id == "poste":
				rows.append(["Gardes", "%d / %d (%d par niveau)" % [b.guards().size(), b.staff_need() + 1, D.GUARD_PER_LV], INK if b.guards().size() > b.staff_need() else red])
			else:
				rows.append(["Employés", "%d / %d (un par niveau)" % [hn, b.lv], INK if b.staff_ok() else red])
	var more := []
	for l in b.stock_lines():
		var full: bool = l[2] > 0 and l[1] >= l[2]
		var q := ("%d / %d" % [l[1], l[2]]) if l[2] > 0 else str(l[1])
		more.append([l[0], "%s%s · %s" % [q, " (plein)" if full else "", l[3]], red if full else INK])
	if Chaland.supplier(b.id) != "":
		var sup: Array = Chaland.suppliers_of(b)
		if Chaland.suppliers(b.id).size() > 1:
			# un fournisseur de chaque sorte
			# la Boutique est livrée sans zone : seuls les ateliers débloqués sont listés, sans rouge
			var free: bool = Chaland.FREE.has(b.id)
			for sid in Chaland.suppliers(b.id):
				var n: int = sup.filter(func(x): return x.id == sid).size()
				if free and n == 0 and not G.bld_known(sid):
					continue
				more.append([D.B[sid].name, "%d à portée" % n if n else "aucune à portée", INK if n or free else red])
		else:
			more.append(["Fournisseurs", "%d à portée" % sup.size() if sup.size() else "aucun à portée", INK if sup.size() else red])
	if Chaland.client(b.id) != "":
		var cli: Array = Chaland.clients_of(b)
		more.append(["Chalandise", "%d cases autour" % roundi(D.REACH / 2)])
		var parts := []
		for cid in Chaland.clients(b.id):
			var n: int = cli.filter(func(x): return x.id == cid).size()
			if n:
				parts.append("%d × %s" % [n, D.B[cid].name.to_lower()])
		more.append(["Livre", ", ".join(parts) if parts.size() else "personne : pas de %s dans la zone" % D.B[Chaland.client(b.id)].name.to_lower(), INK if parts.size() else red])
	if b.id == "magetour" and G.mage() == b:
		more.append(["Folie", Mage.folie_text(), red if G.folie >= 75 else INK])
		more.append(["Ciel", Mage.forecast()])
		more.append(["Menace", Mage.wave_eta()])
		more.append(["Boss", "%d / %d vaincus%s" % [mini(G.boss_lv, Boss.LIST.size()), Boss.LIST.size(), " · dragon ×%d" % G.dragon_wins if G.dragon_wins > 1 else ""]])
		var live: Array = G.spell_t.keys().map(func(k): return "%s (%d s)" % [Mage.SPELLS[k].n, ceili(G.spell_t[k])])
		if live.size():
			more.append(["Sorts en cours", ", ".join(live)])
	if b.id == "comptoir":
		more.append(["À vendre", "%d bières · %d vivres" % [G.beer, G.food]])
		if not b.connected:
			more.append(["Commerce", "reliez-le à la route pour commercer", red])
		info_sell.visible = true
		for i in D.SELL_LOTS.size():
			var lot: Array = D.SELL_LOTS[i]
			var have: int = G.beer if lot[0] == "beer" else G.food
			(info_sell.get_child(i) as Button).disabled = not b.connected or have < lot[1]
	if b.id == "temple" and b.connected:
		more.append(["Soins", "ouverts aux héros" if b.hero_door() else "aucun : reliez-le à une route des héros"])
	if b.id == "boutique":
		var en: String = b.enseigne_name()
		more.append(["Enseigne", en if en != "" else "aucune : %d étals d'une même classe" % D.ENSEIGNE_N])
		info_etals.visible = true
		var ne: int = b.n_etals()
		for i in D.ETAL_MAX:
			var eb := info_etals.get_child(i) as Button
			eb.visible = i < ne
			if i < ne:
				var e: Dictionary = b.etals[i]
				var w: String = e.w if e.w != "" else e.lock
				eb.text = ("%s %d/%d" % [Building.etal_label(w), e.n, D.ETAL_CAP] if w != "" else "Étal libre") + (" · réservé" if e.lock != "" else "")
	_render_opts(b)
	if b.id == "ferme":
		more.append(["Niveau", "%d / %d · %d nourriture par cycle" % [b.lv, D.FARM_MAX_LV, b.farm_food()]])
	elif D.PUBLIC.has(b.id) or b.id == "balayeur" or b.id == "maison" or b.id == "champ":
		more.append(["Niveau", "%d / %d · %s" % [b.lv, b.max_lv(), b.cap_text()]])
	if b.max_lv() > 1:
		var uc: int = b.up_cost()
		info_up.visible = b.build_k >= 1.0
		var capped: bool = uc > 0 and b.lv >= G.lv_cap(b)
		info_up.disabled = uc == 0
		var gain := "+%d nourriture" % D.FARM_LV_FOOD if b.id == "ferme" else ("+1 balai enchanté" if b.id == "balayeur" else ("+%d lits" % D.HOUSE_CAP if b.id == "maison" else ("+50 % de récolte" if b.id == "champ" else "+50 % de capacité")))
		info_up.text = "Niveau maximal" if uc == 0 else ("Agrandir : recherche" if capped else "Agrandir · %d or" % uc)
		info_up.tooltip_text = "" if uc == 0 else ("Niveau %d : il faut la recherche Étages, rang %d (touche T)." % [b.lv + 1, b.lv] if capped else "Niveau %d : %s" % [b.lv + 1, gain])
	if b.id == "taverne" or b.id == "auberge":
		more.append(["Clients", "%d / %d" % [b.guests.size(), b.room()]])
	if b.id == "taverne":
		more.append(["Bière locale", "%d chopes en cave" % b.beer_left(), INK if b.beer_left() > 0 else red])
	if b.line.size():
		var longest := 0.0
		for e in b.line:
			longest = maxf(longest, e.t)
		more.append(["File d'attente", "%d héros%s" % [b.line_count(), ", distraits par le barde" if G.city.bard_near(b.door()) else (", qui s'impatientent" if longest > D.LINE_CALM else "")], red if b.line_count() > 5 else INK])
	if b.needs and b.worker != null and not b.worker.magic:
		var mv: float = b.worker.morale
		var why: String = b.worker.morale_why
		more.append(["Moral", "%d %%%s%s" % [roundi(mv), (" · " + D.STAFF_MOODS[why].to_lower()) if why != "" else "", " · travaille au ralenti" if mv < D.MORALE_SLOW else ""],
			red if mv < D.MORALE_RUDE else (Color("#b07a10") if mv < D.MORALE_SLOW else INK)])
	if D.PRODUCERS.has(b.id) and G.haul_n() > 0:
		var hn: int = G.haulers_of(b).size()
		more.append(["Transporteurs", "%d / %d%s" % [hn, G.haul_n(), " · remplaçant dans %d s" % ceili(b.haul_t) if b.haul_t > 0 else (" · aucune maison à portée" if b.homeless and hn < G.haul_n() else "")], INK if hn >= G.haul_n() else red])
	if b.id == "maison":
		var rs: Array = G.residents(b)
		more.append(["Habitants", "%d / %d" % [rs.size(), b.house_cap()], red if rs.size() >= b.house_cap() else INK])
		more.append(["Zone", "%d cases autour" % roundi(D.HOUSE_R / 2)])
		if not b.connected:
			more.append(["Accès", "à relier par une route ou une route des employés", red])
	if D.STAFF_ONLY.has(b.id):
		more.append(["Zone", "%d cases autour" % roundi(D.DEPOT_R / 2)])
		var rl: Array = Chaland.relays_of(b)
		more.append(["Relaie", ", ".join(rl.map(func(r): return "%s → %s" % [D.B[r[0]].name.to_lower(), D.B[r[1]].name.to_lower()])) if rl.size() else "rien : ni fournisseur et client dans la zone"])
		if not b.connected:
			more.append(["Accès", "à relier par une route des employés (les routes des héros ne comptent pas)", red])
	if b.needs and b.worker == null and b.homeless:
		more.append(["Maison", "aucune à 10 cases avec un lit libre", red])
	if b.id == "buvette":
		more.append(["En pause", "%d / %d employés" % [b.guests.size(), D.BREAK_ROOM]])
		more.append(["Pauses prises", str(G.city.breaks)])
	if b.id == "auberge":
		more.append(["Zone", "%d cases autour" % roundi(D.INN_R / 2)])
	if b.id == "balayeur":
		more.append(["Zone", "%d cases autour" % roundi(D.BROOM_R / 2)])
		more.append(["Dans la zone", str(G.city.dirt_near(b).size())])
		more.append(["En ville", "%d saleté%s" % [G.city.dirt.size(), "s" if G.city.dirt.size() > 1 else ""]])
		more.append(["Ramassées", str(G.city.swept)])
	if b.floor_i > 0:
		var fl: Dictionary = G.cave.floors[b.floor_i]
		more.append(["Accès", "niveau %d, %s" % [b.floor_i + 1, fl.K.n]])
		var kd: String = D.ACCESS.get(b.id, {}).get("kind", "")
		if kd != "":
			more.append(["Type", D.KINDS[kd].n])
		more.append(["Héros", "%d / %d" % [b.guests.size(), b.room()]])
		more.append(["Monstres", "%d, de niveau %d et plus" % [fl.m.size(), fl.K.base]])
	if b.id == "guilde":
		more.append(["Inscrits", str(b.queue.size())])
	if b.id == "camp":
		more.append(["Élèves", "%d / %d" % [b.guests.size(), b.room()]])
		more.append(["Séances", "%d données" % b.fights])
	if b.id == "arene":
		more.append(["Bagarres", "%d organisée%s" % [b.fights, "s" if b.fights > 1 else ""]])
	if more.size():
		rows.append([])
		rows.append_array(more)
	_info_rows(rows)
	info_meter.size.x = (info_meter.get_parent().size.x - 4) * b.hp / b.max_hp
	info_meter.color = GREEN if b.hp > b.max_hp * 0.5 else RED
	info_small.text = "Solidité %d / %d" % [roundi(b.hp), roundi(b.max_hp)]

## ----------------------------------------------------------- vue d'ensemble (TAB)
## Graphe de la satisfaction moyenne (et de la réputation) avec arrivées et départs à chaque relevé.
class SatGraph extends Control:
	func _draw() -> void:
		var h: Array = G.city.history
		var font: Font = Registre.reg
		var r := Rect2(Vector2(34, 6), size - Vector2(44, 26))
		var top := Rect2(r.position, Vector2(r.size.x, r.size.y * 0.68))
		var bot := Rect2(Vector2(r.position.x, top.end.y + 8), Vector2(r.size.x, r.end.y - top.end.y - 8))
		draw_rect(r, Color(1, 1, 1, 0.25))
		for v in [0, 50, 100]:
			var y: float = top.end.y - top.size.y * v / 100.0
			draw_line(Vector2(top.position.x, y), Vector2(top.end.x, y), Color(0.23, 0.14, 0.07, 0.18), 1)
			draw_string(font, Vector2(2, y + 4), str(v), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.23, 0.14, 0.07, 0.7))
		# seuil de départ des mécontents
		var y15: float = top.end.y - top.size.y * 0.15
		draw_dashed_line(Vector2(top.position.x, y15), Vector2(top.end.x, y15), RED, 1, 6)
		draw_string(font, Vector2(top.position.x + 6, y15 - 3), "seuil de départ", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, RED)
		var mid: float = bot.position.y + bot.size.y * 0.5
		draw_line(Vector2(bot.position.x, mid), Vector2(bot.end.x, mid), Color(0.23, 0.14, 0.07, 0.3), 1)
		draw_string(font, Vector2(2, bot.position.y + 10), "arr.", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, GREEN)
		draw_string(font, Vector2(2, bot.end.y), "dép.", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, RED)
		var n: int = City.SAMPLES
		var dx: float = r.size.x / float(n - 1)
		var x0: float = r.end.x - dx * (h.size() - 1)
		var mx := 3
		for e in h:
			mx = maxi(mx, maxi(e.arr, e.dep))
		var sat_pts := PackedVector2Array()
		var rep_pts := PackedVector2Array()
		for i in h.size():
			var e: Dictionary = h[i]
			var x: float = x0 + dx * i
			var bw: float = maxf(2, dx * 0.35)
			if e.arr:
				draw_rect(Rect2(x - bw, mid - bot.size.y * 0.5 * e.arr / mx, bw, bot.size.y * 0.5 * e.arr / mx), GREEN)
			if e.dep:
				draw_rect(Rect2(x, mid, bw, bot.size.y * 0.5 * e.dep / mx), RED)
			rep_pts.append(Vector2(x, top.end.y - top.size.y * e.rep / 100.0))
			if e.sat >= 0:
				sat_pts.append(Vector2(x, top.end.y - top.size.y * e.sat / 100.0))
		if rep_pts.size() > 1:
			draw_polyline(rep_pts, VIOLET, 2, true)
		if sat_pts.size() > 1:
			draw_polyline(sat_pts, OCRE, 3, true)
		for pt in sat_pts:
			draw_circle(pt, 2.5, OCRE)
		if h.size() < 2:
			draw_string(font, top.get_center() - Vector2(150, 0), "Premier relevé dans quelques secondes…", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.23, 0.14, 0.07, 0.7))
		draw_string(font, Vector2(r.position.x, size.y - 4), "il y a %d min" % roundi(City.SAMPLE * (n - 1) / 60.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.23, 0.14, 0.07, 0.7))
		draw_string(font, Vector2(r.end.x - 70, size.y - 4), "maintenant", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.23, 0.14, 0.07, 0.7))

var ov_graph: Control
var ov_why: VBoxContainer

func _build_overview() -> void:
	ov = panel(Vector2(14, 10))
	ov.set_anchors_preset(Control.PRESET_CENTER)
	ov.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ov.grow_vertical = Control.GROW_DIRECTION_BOTH
	ov.custom_minimum_size = Vector2(1420, 820)
	ov.visible = false
	ov.theme = Registre.scroll_theme()
	add_child(ov)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	ov.add_child(v)
	ov_title = lbl("", 30, INK, Registre.tit)
	v.add_child(ov_title)
	# haut : graphe de satisfaction, puis ce qui la fait bouger
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	v.add_child(top)
	var gv := VBoxContainer.new()
	gv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gv.add_theme_constant_override("separation", 2)
	top.add_child(gv)
	var leg := HBoxContainer.new()
	leg.add_theme_constant_override("separation", 14)
	leg.add_child(lbl("Satisfaction et fréquentation", 20, BROWN))
	for it in [["satisfaction moyenne", OCRE], ["réputation", VIOLET], ["arrivées", GREEN], ["départs", RED]]:
		var sw := ColorRect.new()
		sw.color = it[1]
		sw.custom_minimum_size = Vector2(14, 6)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		leg.add_child(sw)
		leg.add_child(lbl(it[0], 13, INK, Registre.reg))
	gv.add_child(leg)
	ov_graph = SatGraph.new()
	ov_graph.custom_minimum_size = Vector2(0, 300)
	gv.add_child(ov_graph)
	var wsc := ScrollContainer.new()
	wsc.custom_minimum_size = Vector2(470, 330)
	wsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	top.add_child(wsc)
	ov_why = VBoxContainer.new()
	ov_why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ov_why.add_theme_constant_override("separation", 3)
	wsc.add_child(ov_why)
	v.add_child(HSeparator.new())
	# bas : répartition, puis la liste des héros du moins au plus satisfait
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 280
	left.add_theme_constant_override("separation", 4)
	h.add_child(left)
	left.add_child(lbl("Par classe", 18, BROWN))
	ov_cls = VBoxContainer.new()
	left.add_child(ov_cls)
	left.add_child(HSeparator.new())
	left.add_child(lbl("Par niveau", 18, BROWN))
	ov_lvl = VBoxContainer.new()
	left.add_child(ov_lvl)
	# le registre des doléances n'apparaît qu'ici
	var bk := VBoxContainer.new()
	bk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bk.add_theme_constant_override("separation", 4)
	h.add_child(bk)
	bk.add_child(lbl("Doléances", 18, BROWN))
	book.get_parent().remove_child(book)
	book.position = Vector2.ZERO
	bk.add_child(book)
	book_toggle.visible = false
	v.add_child(lbl("TAB pour fermer · cliquez une doléance pour voir où · causes et départs : 5 dernières minutes", 13, Color(INK, 0.7), Registre.reg))

func toggle_overview() -> void:
	tree.visible = false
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
	var avg := 0.0
	for x in advs:
		avg += x.sat
	ov_title.text = "Aventuriers en ville : %d   ·   satisfaction moyenne : %s" % [advs.size(), str(roundi(avg / advs.size())) if advs.size() else "–"]
	Gfx.clear_children(ov_cls)
	Gfx.clear_children(ov_lvl)
	var cols := {"apprenti": Color("#b9a27c"), "ranger": Color("#2f7a3a"), "guerrier": Color("#9aa0aa"), "magicien": Color("#5a3aa0"), "clerc": Color("#e0c050"), "arbaletrier": Color("#6a7a3a"), "paladin": Color("#e8b030"), "lamesort": Color("#3a6ad8"), "druide": Color("#6a9a2a"), "traqueur": Color("#8a2a2a"), "necro": Color("#5a2a7a")}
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
		_bar_row(ov_lvl, "Niveau %d" % k, lv[k], advs.size(), VIOLET)
	if ks.is_empty():
		ov_lvl.add_child(lbl("personne", 14, Color(INK, 0.6)))
	ov_graph.queue_redraw()
	_render_why(advs)
	render_book()

func _ov_line(cells: Array, head: bool) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(PARCH2 if head else Color(PARCH2, 0.45), PARCH2, 0, 6, 3))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	p.add_child(h)
	var w := [70, 190, 100, 110, 36, 150, 66, 0]
	for i in cells.size():
		var l := lbl(cells[i], 13, INK, Registre.txt if head else Registre.reg)
		if i == 0 and not head:
			var v := float(cells[0])
			l.add_theme_color_override("font_color", Color("#b8260f") if v < 30 else (Color("#8a5a00") if v < 55 else Color("#2c6418")))
			l.add_theme_font_override("font", Registre.txt)
		l.clip_text = true
		if w[i]:
			l.custom_minimum_size.x = w[i]
		else:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
	return p

## Ce qui fait bouger la satisfaction, les venues et les départs, et quoi corriger en premier.
func _render_why(advs: Array) -> void:
	Gfx.clear_children(ov_why)
	var sums: Array = G.city.mood_sums()
	var bad := sums.filter(func(e): return e[1] < -0.5)
	var good := sums.filter(func(e): return e[1] > 0.5)
	good.reverse()
	ov_why.add_child(lbl("À régler en priorité", 20, BROWN))
	if bad.is_empty():
		ov_why.add_child(lbl("Rien ne fâche les héros en ce moment. Bravo !", 14, GREEN, Registre.reg))
	for e in bad.slice(0, 4):
		var m: Array = D.MOODS.get(e[0], [e[0], ""])
		var tip: String = m[1] if m[1] != "" else (D.GRIPES[e[0]][2] if D.GRIPES.has(e[0]) else "")
		var t := lbl("%s  −%d pts (%d fois)" % [m[0], roundi(-e[1]), e[2]], 15, RED)
		ov_why.add_child(t)
		if tip != "":
			var c := lbl("→ " + tip, 13, INK, Registre.reg)
			c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			c.custom_minimum_size.x = 440
			ov_why.add_child(c)
	if good.size():
		ov_why.add_child(lbl("Ce qui leur plaît", 17, BROWN))
		var parts := []
		for e in good.slice(0, 4):
			parts.append("%s +%d" % [D.MOODS.get(e[0], [e[0]])[0], roundi(e[1])])
		var g := lbl(" · ".join(parts), 13, GREEN, Registre.reg)
		g.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		g.custom_minimum_size.x = 440
		ov_why.add_child(g)
	ov_why.add_child(lbl("Venues et départs", 17, BROWN))
	var every := maxf(3, 12 - G.rep / 10)
	var arr := 0
	for e in G.city.history.slice(-30):
		arr += e.arr
	var info := lbl("Réputation %d : un groupe arrive toutes les %d s environ (%d héros en 5 min). Un héros qui repart content (satisfaction > 50) fait monter la réputation, un mécontent la fait baisser." % [roundi(G.rep), roundi(every), arr], 13, INK, Registre.reg)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size.x = 440
	ov_why.add_child(info)
	var deps := []
	for k in G.city.departures:
		deps.append([k, G.city.departures[k].size()])
	deps.sort_custom(func(x, y): return x[1] > y[1])
	for e in deps:
		ov_why.add_child(lbl("%d %s" % [e[1], D.LEAVES.get(e[0], e[0])], 13, GREEN if e[0] in ["comble", "reconverti"] else RED, Registre.reg))
	var low := advs.filter(func(x): return x.sat < 30).size()
	if low:
		ov_why.add_child(lbl("%d héros sous 30 : ils partiront fâchés sous 15." % low, 13, RED, Registre.txt))

## ----------------------------------------------------------- rafraîchissement
## Solde signé d'un compteur : « +12 » ou « −5 ».
func _signed(n: int) -> String:
	return ("+%d" % n) if n >= 0 else "−%d" % -n

func render_hud() -> void:
	s_gold.text = str(G.gold)
	var pr := G.payroll()
	var paid: bool = G.first_hero and pr.total > 0
	var net := roundi(G.flow_rate("or"))
	s_gold_cap.text = "GRÈVE" if G.strike else _signed(net)
	s_gold_cap.visible = G.strike or paid or net != 0
	s_gold_cap.add_theme_color_override("font_color", RED if G.strike or net < 0 else GREEN)
	foot_pay.text = "GRÈVE" if G.strike else ("− %d" % pr.total if paid else "–")
	foot_tax.text = "− %d" % G.tax_due() if G.tax_due() > 0 else "–"
	foot_fee.text = "%d or" % G.entry_fee
	_render_calendar()
	s_gold.add_theme_color_override("font_color", RED if G.strike or (paid and G.gold < pr.total) else INK)
	gold_chip.tooltip_text = "Or\nPaie toutes les %d s : %d or\n  employés %d (%d chacun) · gardes %d · transporteurs %d · monstres %d%s" % [D.PAY_CYCLE, pr.total, pr.employes, pr.salaire, pr.gardes, pr.transporteurs, pr.monstres, "\nGRÈVE : ateliers à l'arrêt et monstres à moitié en forme jusqu'à la prochaine paie." if G.strike else ("" if G.first_hero else "\n(la paie commence avec le premier héros)")]
	gold_chip.tooltip_text = "Or : solde réel par cycle de %d s (recettes − paie, impôt et entretien, sur les dernières %d s)\n" % [D.PAY_CYCLE, roundi(G.FLOW_WINDOW)] + gold_chip.tooltip_text.trim_prefix("Or\n")
	gold_chip.tooltip_text += "\nImpôt du Baron après chaque paie : %d %% de l'or au-delà de %d%s" % [roundi(D.TAX_RATE * 100), D.TAX_FREE, (" (prochain : %d)" % G.tax_due()) if G.tax_due() > 0 else ""]
	s_stone.text = str(G.stone_total())
	s_tales.text = str(G.tales)
	s_rare.text = str(G.rare)
	s_epic.text = str(G.epic)
	epic_chip.visible = epic_known()
	s_rep.text = str(roundi(G.rep))
	var cr: Array = []
	for c in G.crep:
		if G.unlocked.get(c, false):
			cr.append("  %ss : %d" % [D.CLASSES[c].n, roundi(G.crep[c])])
	rep_chip.tooltip_text = "Réputation de la ville : rythme des arrivées" + ("\nRéputation par classe (objets en rayon : elle monte ; rayons vides : elle baisse) :\n" + "\n".join(cr) if cr.size() else "")
	s_adv.text = str(G.advs.size())
	var nx: int = G.town_lv + 1
	town_l.text = G.town_name() + (" · %d / %d héros vers %s" % [G.advs.size(), D.TOWN[nx][1], G.town_name(nx)] if nx < D.TOWN.size() else " · niveau maximal")
	var tl: Array = []
	for i in D.TOWN.size():
		tl.append("%s %s : %d héros en ville%s" % ["▸" if i == G.town_lv else " ", D.TOWN[i][0], D.TOWN[i][1], {D.TOWN_CLASS: " · classes de héros", D.TOWN_WAVES: " · vagues d'attaque et bagarres de rue"}.get(i, "")])
	town_l.tooltip_text = "Niveau de la ville (acquis une fois atteint)\n" + "\n".join(tl)
	s_beer.text = str(G.beer)
	if beer_seen >= 0 and G.beer != beer_seen:
		G.flow("beer", G.beer - beer_seen)
	beer_seen = G.beer
	var bnet := roundi(G.flow_rate("beer"))
	s_beer_cap.text = _signed(bnet)
	s_beer_cap.visible = bnet != 0 or G.advs.size() > 0
	s_beer_cap.add_theme_color_override("font_color", RED if bnet < 0 else GREEN)
	s_beer.add_theme_color_override("font_color", RED if G.beer < 50 else INK)
	s_food.text = str(G.food)
	var fnet := roundi(G.flow_rate("food"))
	s_food_cap.text = _signed(fnet)
	s_food_cap.visible = fnet != 0 or G.advs.size() > 0
	s_food_cap.add_theme_color_override("font_color", RED if fnet < 0 else GREEN)
	s_food_cap.tooltip_text = ""
	s_food.add_theme_color_override("font_color", RED if G.food < G.advs.size() else INK)
	s_vil.text = str(G.vills.size())
	threat_box.visible = G.waves_on() or G.countdown >= 0 or G.enemies.size() > 0
	threat_fill.size.x = 132 * clampf(G.threat / 100.0, 0, 1)
	threat_fill.color = RED if G.countdown >= 0 or G.enemies.size() else Color("#d9691e")
	if G.countdown >= 0:
		s_wave.text = "attaque dans %d s" % ceili(G.countdown)
	elif G.enemies.size():
		s_wave.text = "%d ennemis !" % G.enemies.size()
	elif G.calm > 0:
		s_wave.text = "accalmie : %d min" % ceili(G.calm / 60)
	else:
		s_wave.text = "%d vague%s repoussée%s" % [G.waves_won, "s" if G.waves_won > 1 else "", "s" if G.waves_won > 1 else ""]
	var sig := str([G.tales, G.rare, G.epic, G.first_hero, G.built.hash(), G.research.size(), D.RESEARCH.keys().filter(func(r): return G.can_research(r)), G.stone_total(), G.gold / 25, G.taverne() != null, G.find_b("poste") != null, G.build_mode, cards.keys().filter(func(id): return _card_info(id).why == "")])
	if sig != last_sig:
		last_sig = sig
		render_build()
		render_cave()
	render_book()
	if G.fronde.size() or fronde_p.visible:
		render_fronde()
	_render_crowd()
	render_info()
	render_overview()
	render_tree()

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
		if reward_p.modulate.a <= 0:
			reward_p.visible = false
	_step_new(real)
	_step_volet(real)
	_step_harvest()

## Badge « Nouveau ! » des cartes jamais posées, et onglet qui pulse tant qu'il en cache une.
var new_t := 0.0
func _step_new(real: float) -> void:
	new_t += real
	for id in new_cards.keys():
		if G.built.get(id, 0) > 0 or not cards.has(id):
			new_cards.erase(id)
			if cards.has(id) and cards[id].has("badge"):
				cards[id].badge.queue_free()
				cards[id].erase("badge")
			continue
		var c: Dictionary = cards[id]
		if not c.has("badge"):
			var bd := lbl("Nouveau !", 12, Color.WHITE)
			bd.add_theme_stylebox_override("normal", sb(RED, Color("#fff5df"), 1, 7, 2))
			bd.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bd.position = Vector2(12, 0)
			bd.rotation = 0.12
			c.b.add_child(bd)
			c.badge = bd
		c.badge.scale = Vector2.ONE * (1.0 + 0.08 * sin(new_t * 6))
	for i in CATS.size():
		var hot: bool = new_cards.keys().any(func(x): return CATS[i].ids.has(x)) and i != cat
		tab_btns[i].modulate = Color(1.25, 1.15, 0.8) if hot and fmod(new_t, 1.0) < 0.5 else Color.WHITE

## Curseur en forme d'outil au-dessus d'un gisement récoltable (pioche : fer, hache : bois) ; "" : flèche normale.
var _cur_k := ""
var _cur_img := {}
func _harvest_cursor(k: String) -> void:
	if k == _cur_k:
		return
	_cur_k = k
	if k == "":
		Input.set_custom_mouse_cursor(null)
		return
	if not _cur_img.has(k):
		_cur_img[k] = _tool_image(k)
	Input.set_custom_mouse_cursor(_cur_img[k], Input.CURSOR_ARROW, Vector2(9, 9))

## Distance d'un point au segment [a, b].
static func _seg_d(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	return p.distance_to(a + ab * clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0))

## Pioche (« fer ») ou hache (« bois ») dessinée pixel par pixel, cernée d'encre ; 32×32.
static func _tool_image(k: String) -> Image:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var ink := Color("2a1a0e")
	var wood := Color("a06a34")
	var metal := Color("c9ccd2") if k == "fer" else Color("d8dde2")
	for y in 32:
		for x in 32:
			var p := Vector2(x + 0.5, y + 0.5)
			# manche en diagonale, outil en haut à gauche
			var dh := _seg_d(p, Vector2(27, 27), Vector2(9, 9)) - 1.6
			var dm: float
			if k == "fer":
				# fer de pioche : deux pointes recourbées de part et d'autre du manche
				dm = minf(_seg_d(p, Vector2(9, 9), Vector2(3, 18)), _seg_d(p, Vector2(9, 9), Vector2(18, 3))) - 1.9 + 0.08 * p.distance_to(Vector2(9, 9))
			else:
				# lame de hache : disque coupé, du côté opposé au manche
				dm = maxf(p.distance_to(Vector2(9, 14)) - 6.5, (p.x - p.y) + 1.5)
				dm = minf(dm, _seg_d(p, Vector2(7, 7), Vector2(12, 12)) - 1.5)
			var d := minf(dh, dm)
			if dm <= 0:
				img.set_pixel(x, y, metal.darkened(0.25) if (k == "fer" and p.distance_to(Vector2(9, 9)) < 2.5) else metal)
			elif dh <= 0:
				img.set_pixel(x, y, wood)
			elif d <= 1.4:
				img.set_pixel(x, y, ink)
	return img

## Récolte à la main : barre sous le curseur ; au survol d'un gisement récoltable, l'indication du clic.
func _step_harvest() -> void:
	var m := get_viewport().get_mouse_position()
	var k := G.harvest_k()
	var txt := ""
	var gs_k := ""
	if k >= 0:
		txt = {"fer": "Minage…", "bois": "Coupe…"}.get(G.harvest.k, "Récolte…")
	elif G.started and not G.over and G.build_mode == "" and not tree.visible and G.main != null:
		var p = G.main.ground_at(m)
		if p != null:
			var gs: Dictionary = G.harvest_spot(p)
			if not gs.is_empty() and G.research.has(G.harvest_research(gs.k)):
				txt = {"fer": "Clic maintenu : miner le fer", "bois": "Clic maintenu : couper du bois"}.get(gs.k, "")
				gs_k = gs.k
	harvest_p.visible = txt != ""
	_harvest_cursor(G.harvest.k if k >= 0 else (gs_k if txt != "" else ""))
	if txt == "":
		return
	harvest_l.text = txt
	harvest_fill.get_parent().visible = k >= 0
	harvest_fill.size.x = 108 * maxf(k, 0)
	harvest_p.reset_size()
	harvest_p.position = m + Vector2(18, 22)
