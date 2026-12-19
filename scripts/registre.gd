class_name Registre
extends RefCounted
## Habillage « registre relié » de l'interface : pages de papier bordées de cuir cousu, signets,
## encre et chiffres à la plume. Utilisé par hud.gd. Polices libres dans fonts/ (licences OFL à côté).

const CUIR := Color("#6a2019")
const FIL := Color("#e0a860")
const PAPIER := Color("#f5eacf")
const ENCRE := Color("#33241c")
const ROUGE := Color("#b3261a")
const BLEU := Color("#2c4a7c")
## épaisseur de la bordure de cuir
const BORD := 7

## texte, texte courant, titres, chiffres à la plume
static var txt: Font
static var reg: Font
static var tit: Font
static var num: Font

static func init_fonts() -> void:
	if txt != null:
		return
	txt = _alegreya(700)
	reg = _alegreya(500)
	tit = _alegreya(800)
	var k := FontVariation.new()
	k.base_font = load("res://fonts/Kalam-Bold.ttf")
	k.fallbacks = [G.ui_font]
	# Kalam réserve beaucoup de place aux accents : lignes resserrées
	k.spacing_top = -4
	k.spacing_bottom = -5
	num = k

static func _alegreya(weight: int) -> Font:
	var ts := TextServerManager.get_primary_interface()
	var f := FontVariation.new()
	f.base_font = load("res://fonts/Alegreya.ttf")
	f.variation_opentype = {ts.name_to_tag("weight"): weight}
	# chiffres alignés plutôt qu'elzéviriens : plus lisibles dans une interface
	f.opentype_features = {ts.name_to_tag("lining_figures"): 1}
	# ★ ☆ ✓ : police du jeu, qui a déjà son repli
	f.fallbacks = [G.ui_font]
	return f

## Alegreya est petite pour son corps : les petites tailles sont relevées.
static func fs(size: int) -> int:
	return size + 2 if size <= 18 else size

## Plus grande taille (entre lo et size) à laquelle le texte tient dans la largeur.
static func fit(font: Font, text: String, w: float, size: int, lo: int = 12) -> int:
	while size > lo and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w:
		size -= 1
	return size

## Habille un panneau en page reliée. pad : marge entre le cuir et le contenu.
static func page(p: PanelContainer, pad: Vector2 = Vector2(12, 8)) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = PAPIER
	s.border_color = CUIR
	s.set_border_width_all(BORD)
	s.set_corner_radius_all(9)
	s.content_margin_left = BORD + pad.x
	s.content_margin_right = BORD + pad.x
	s.content_margin_top = BORD + pad.y
	s.content_margin_bottom = BORD + pad.y
	s.shadow_color = Color(0.08, 0.03, 0.01, 0.45)
	s.shadow_size = 7
	s.shadow_offset = Vector2(0, 4)
	p.add_theme_stylebox_override("panel", s)
	p.draw.connect(_draw_page.bind(p))

static func _draw_page(c: Control) -> void:
	var r := Rect2(Vector2.ZERO, c.size)
	var i := r.grow(-BORD)
	if i.size.x < 8 or i.size.y < 8:
		return
	# papier qui jaunit vers le bord droit et le bas
	c.draw_polygon([i.position, Vector2(i.end.x, i.position.y), i.end, Vector2(i.position.x, i.end.y)],
		[Color("#f9f1db"), Color("#f2e5c6"), Color("#e6d5ad"), Color("#f3e7c9")])
	c.draw_rect(i, Color("#3d100c"), false, 1.0)
	c.draw_rect(i.grow(-1.5), Color(0.5, 0.36, 0.18, 0.22), false, 2.0)
	# couture
	_couture(c, r.grow(-2.8), 7.0)

## Feuillet volant, tenu par un dos de cuir à gauche.
static func feuillet(bg: Color = PAPIER) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = CUIR
	s.border_width_left = BORD
	s.set_corner_radius_all(5)
	s.content_margin_left = BORD + 9
	s.content_margin_right = 14
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	s.shadow_color = Color(0.08, 0.03, 0.01, 0.4)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 3)
	return s

## Bandeau de cuir cousu, pour les annonces pressantes.
static func bandeau(p: PanelContainer) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = CUIR
	s.border_color = Color("#3d100c")
	s.set_border_width_all(2)
	s.set_corner_radius_all(8)
	s.content_margin_left = 26
	s.content_margin_right = 26
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	s.shadow_color = Color(0.08, 0.03, 0.01, 0.45)
	s.shadow_size = 7
	s.shadow_offset = Vector2(0, 4)
	p.add_theme_stylebox_override("panel", s)
	p.draw.connect(func(): _couture(p, Rect2(Vector2.ZERO, p.size).grow(-6.0), 4.0))

## Points de couture le long d'un cadre, sans passer par les coins arrondis (k).
static func _couture(c: Control, o: Rect2, k: float) -> void:
	for seg in [[Vector2(o.position.x + k, o.position.y), Vector2(o.end.x - k, o.position.y)], [Vector2(o.position.x + k, o.end.y), Vector2(o.end.x - k, o.end.y)],
			[Vector2(o.position.x, o.position.y + k), Vector2(o.position.x, o.end.y - k)], [Vector2(o.end.x, o.position.y + k), Vector2(o.end.x, o.end.y - k)]]:
		c.draw_dashed_line(seg[0], seg[1], FIL, 1.5, 5.0)

## Barres de défilement à l'encre sur papier.
static func scroll_theme() -> Theme:
	var th := Theme.new()
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color(ENCRE, 0.12)
	rail.set_corner_radius_all(4)
	rail.content_margin_left = 4
	rail.content_margin_right = 4
	th.set_stylebox("scroll", "VScrollBar", rail)
	for k in [["grabber", 0.55], ["grabber_highlight", 0.75], ["grabber_pressed", 0.9]]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(CUIR, k[1])
		s.set_corner_radius_all(4)
		th.set_stylebox(k[0], "VScrollBar", s)
	return th

## Signet de couleur : onglet d'une page.
static func signet(col: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.corner_radius_top_left = 6
	s.corner_radius_top_right = 6
	s.content_margin_left = 11
	s.content_margin_right = 13
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	s.shadow_color = Color(0.08, 0.03, 0.01, 0.35)
	s.shadow_size = 3
	return s

## Signet vertical, sur la tranche gauche de l'écran : arrondi côté ville.
static func tranche(col: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.corner_radius_top_right = 6
	s.corner_radius_bottom_right = 6
	s.content_margin_left = 6
	s.content_margin_right = 8
	s.content_margin_top = 3
	s.content_margin_bottom = 3
	s.shadow_color = Color(0.08, 0.03, 0.01, 0.35)
	s.shadow_size = 3
	return s

## Ruban de soie qui dépasse sous une page (à brancher sur `draw`).
static func ruban(c: Control) -> void:
	var x := c.size.x - 54.0
	var y := c.size.y
	c.draw_colored_polygon([Vector2(x, y), Vector2(x + 20, y), Vector2(x + 20, y + 52), Vector2(x + 10, y + 42), Vector2(x, y + 52)], Color("#a5231a"))
	c.draw_colored_polygon([Vector2(x + 7, y), Vector2(x + 13, y), Vector2(x + 13, y + 45), Vector2(x + 10, y + 42), Vector2(x + 7, y + 45)], Color("#c8402f"))
