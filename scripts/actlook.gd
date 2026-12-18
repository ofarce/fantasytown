class_name ActLook
extends Node
## Planche « bâtiment en activité / à l'arrêt » : chaque bâtiment producteur deux fois côte à côte.
## À gauche il travaille : sa pièce géante (BLook.dress) s'anime, fenêtres et foyers allumés, fumée, étincelles,
## « +1 » à chaque objet. À droite il est arrêté : tout est éteint et immobile, une vignette dit pourquoi
## (encre : en attente ; rouge : bloqué). Même code que le jeu (Activite).
## --shot=img.png --nohud --seed=0 --activite=1 --cam=-115,-115,26 --shotat=19
## (page 2 : --activite=2 ; images pour un GIF : --frames, enregistrées en img_000.png…)

const AT := Vector3(-115, 0, -115)
const PAGES := {
	"1": [["champ", "plein"], ["brasserie", "vide", "Plus d'orge"], ["ferme", "employe"],
		["mine", "plein"], ["fonderie", "vide", "Plus de minerai"], ["forgeron", "vide", "Plus de lingots"],
		["bucheron", "greve"], ["scierie", "vide", "Plus de bois"], ["archerie", "route"]],
	"2": [["mandragore", "plein"], ["alambic", "vide", "Plus de mandragores"], ["echoppe", "vide", "Plus d'élixir"],
		["rucher", "employe"], ["ciergerie", "vide", "Plus de cire"], ["temple", "vide", "Plus de cierges"],
		["carriere", "plein"], ["taverne", "vide", "Cave vide"], ["auberge", "greve"]],
}
## ce qui sort du bâtiment, en texte flottant
const MADE := {"champ": "+1 orge", "brasserie": "+1 tonneau", "ferme": "+50 vivres", "mine": "+1 minerai",
	"fonderie": "+1 lingot", "forgeron": "+1 épée", "bucheron": "+1 bois", "scierie": "+1 planche", "archerie": "+1 arc",
	"mandragore": "+1 mandragore", "alambic": "+1 élixir", "echoppe": "+1 baguette", "rucher": "+1 miel",
	"ciergerie": "+1 cierge", "temple": "+1 bâton", "carriere": "+1 pierre", "taverne": "+3", "auberge": "+5"}
const WHY := {"plein": "Stock plein", "employe": "Sans employé", "greve": "En grève", "route": "Pas de route"}

var on: Array = []
var t := 0.0
var frames := false
var shot := ""
var nf := 0
var tick := 0

static func planche(spec: String) -> void:
	for c in G.world.get_children():
		if c is Node3D and not (c is Light3D):
			c.visible = false
	# l'interface est masquée (--nohud) : les vignettes passent sur un calque à part
	var cl := CanvasLayer.new()
	G.get_tree().root.add_child(cl)
	Lbl.layer.reparent(cl)
	var right := Vector3(1, 0, -1).normalized()
	var near := Vector3(1, 0, 1).normalized()
	Gfx.part(G.world, Gfx.box(160, 0.1, 160), Color("#5f8a34"), AT.x, -0.05, AT.z, {"tex": "grass"})
	var me := ActLook.new()
	for a in OS.get_cmdline_user_args():
		if a == "--frames":
			me.frames = true
		if a.begins_with("--shot="):
			me.shot = a.substr(7)
	G.get_tree().root.add_child(me)
	var list: Array = PAGES.get(spec, PAGES["1"])
	BLook.tag_anim = true
	for i in list.size():
		var q: Array = list[i]
		var c := AT + right * (float(i % 3) - 1.0) * 15.0 + near * (float(i / 3) - 1.0) * 14.5
		var a := _put(q[0], c - right * 3.0)
		var b := _put(q[0], c + right * 3.0)
		var st := Activite.state(a)
		st.id = q[0]
		st.n = a
		st.next = 1.0 + i * 0.45
		me.on.append(st)
		Activite.light(b, false)
		Lbl._attach(b, Activite.top(b) + 0.4, Activite.Panne.new(q[1], q[2] if q.size() > 2 else WHY[q[1]]), "panne")
		_name(D.B[q[0]].name, c + near * 4.2 + right * 0.0, 72)
	var lg := Label.new()
	lg.text = "À gauche, le bâtiment travaille. À droite, il est à l'arrêt."
	lg.add_theme_font_override("font", Registre.tit)
	lg.add_theme_font_size_override("font_size", 26)
	lg.add_theme_color_override("font_color", Color("#fff6e0"))
	lg.add_theme_color_override("font_outline_color", Color("#33241c"))
	lg.add_theme_constant_override("outline_size", 8)
	lg.position = Vector2(24, 14)
	cl.add_child(lg)
	BLook.tag_anim = false
	print("[planche] activité, page %s : %d bâtiments" % [spec, list.size()])

static func _put(id: String, p: Vector3) -> Node3D:
	var n := BMesh.make(id)
	n.position = p
	n.rotation.y = PI / 4
	G.world.add_child(n)
	return n

static func _name(text: String, p: Vector3, size := 56) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = Registre.tit
	l.font_size = size
	l.pixel_size = 0.009
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.outline_size = 16
	l.modulate = Color("#fff6e0")
	l.outline_modulate = Color("#33241c")
	l.position = p + Vector3(0, 0.3, 0)
	G.world.add_child(l)

func _process(dt: float) -> void:
	t += dt
	for s in on:
		var n: Node3D = s.n
		Activite.smoke(n, dt)
		s.t += dt
		Activite.play(n, s.id, s, dt)
		for L in s.lights:
			L.light_energy = L.get_meta("e0") * (0.85 + sin(t * 11.0 + L.position.x) * 0.1 + randf() * 0.1)
		if t > s.next:
			s.next = t + 3.2 + randf() * 1.5
			Lbl.float_text(n.global_position + Vector3(0, 4.6, 0), MADE.get(s.id, "+1"), "g" if s.id in ["taverne", "auberge"] else "")
	if frames and t > 2.0 and nf < 72 and shot != "":
		tick += 1
		if tick % 2 == 0:
			get_viewport().get_texture().get_image().save_png(shot.replace(".png", "_%03d.png" % nf))
			nf += 1

