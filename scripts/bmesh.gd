class_name BMesh
## Modèles des bâtiments (géométrie générée par code).

static func _light(n: Node3D, col: int, inten: float, rng: float, p: Vector3) -> OmniLight3D:
	var L := OmniLight3D.new()
	L.light_color = U.col(col)
	L.light_energy = inten / 6.0
	L.omni_range = rng
	L.position = p
	n.add_child(L)
	return L

## Pont en dos d'âne, tablier le long de x sur trois cases (de -3 à 3), 1,7 au sommet (`G.bridge_lift`) :
## planches, garde-corps, culées de pierre ; la route d'en bas passe dessous, le long de z.
static func bridge() -> Node3D:
	var n := Node3D.new()
	var P := Gfx.part
	var box := Gfx.box
	var cyl := Gfx.cyl
	var h := func(x: float) -> float: return 1.7 * (1.0 - (x / 3.0) * (x / 3.0))
	var segs := 10
	for i in segs:
		var x0 := -3.0 + 6.0 * i / segs
		var x1 := -3.0 + 6.0 * (i + 1) / segs
		var y0: float = h.call(x0)
		var y1: float = h.call(x1)
		var sl := Vector2(x1 - x0, y1 - y0).length()
		var a := atan2(y1 - y0, x1 - x0)
		var pl: MeshInstance3D = P.call(n, box.call(sl + 0.04, 0.16, 1.7), 0xb08450 if i % 2 == 0 else 0xa27846, (x0 + x1) / 2, (y0 + y1) / 2 - 0.02, 0)
		pl.rotation.z = a
		# longerons sous le tablier
		for z in [-0.75, 0.75]:
			var lg: MeshInstance3D = P.call(n, box.call(sl + 0.04, 0.18, 0.14), 0x5a3720, (x0 + x1) / 2, (y0 + y1) / 2 - 0.16, z, {"outline": false})
			lg.rotation.z = a
		# garde-corps : main courante
		for z in [-0.82, 0.82]:
			var rl: MeshInstance3D = P.call(n, box.call(sl + 0.02, 0.08, 0.08), 0x6b4424, (x0 + x1) / 2, (y0 + y1) / 2 + 0.62, z)
			rl.rotation.z = a
	# poteaux du garde-corps
	for i in range(0, segs + 1, 2):
		var x := -3.0 + 6.0 * i / segs
		for z in [-0.82, 0.82]:
			P.call(n, box.call(0.1, 0.66, 0.1), 0x5a3720, x, h.call(x) + 0.3, z)
	# culées de pierre aux deux bouts, piles de part et d'autre de la route du dessous
	for x in [-2.6, 2.6]:
		P.call(n, box.call(0.9, 0.5, 1.9), 0x9a948a, x, 0.2, 0)
	for x in [-1.25, 1.25]:
		for z in [-0.7, 0.7]:
			P.call(n, cyl.call(0.13, 0.15, h.call(x) - 0.1, 8), 0x7a6a5a, x, (h.call(x) - 0.1) / 2, z)
	return n

## ----------------------------------------------------------- porte de service (entrée des employés)
## Porte arrière des bâtiments de D.STAFF_IN, sur le mur du fond (-z) du corps de bâtiment : cadre, battant
## peint en bleu (couleur des employés), auvent, lanterne à feu follet, seuil ou marches jusqu'au sol.
## Rend un support fixe (pièce du chantier) ; la porte elle-même (`place_service_door`) glisse le long du mur
## pour rester en face de la case d'entrée.
static func service_door(g: Node3D) -> Node3D:
	# corps de bâtiment : la plus grosse boîte de murs parmi les enfants directs (comme Site._grow_base)
	var main := AABB()
	var best := 0.0
	for c in g.get_children():
		var mi := c as MeshInstance3D
		if mi == null or not (mi.mesh is BoxMesh) or not mi.visible:
			continue
		var bb: AABB = mi.transform * mi.get_aabb()
		if bb.size.y < 0.9 or bb.size.x < 1.2:
			continue
		var v := bb.size.x * bb.size.y * bb.size.z
		if v > best:
			best = v
			main = bb
	if best == 0.0:
		main = AABB(Vector3(-1.4, 0, -1.4), Vector3(2.8, 2, 2.8))
	var x0 := main.position.x
	var x1 := main.end.x
	var zb := main.position.z
	var yb := maxf(main.position.y, 0.0)
	# ce qui dépasse du mur au droit de la porte (appentis, soubassement) : la porte s'y adosse
	for c in g.get_children():
		var mi := c as MeshInstance3D
		if mi == null or not (mi.mesh is BoxMesh) or not mi.visible:
			continue
		var bb: AABB = mi.transform * mi.get_aabb()
		if bb.size.y >= 1.2 and bb.position.y < yb + 0.3 and bb.position.z < zb and bb.end.z > zb - 0.6 and bb.position.x < (x0 + x1) / 2 + 0.6 and bb.end.x > (x0 + x1) / 2 - 0.6:
			zb = bb.position.z
	var holder := Node3D.new()
	holder.name = "porte_service"
	g.add_child(holder)
	var sd := Node3D.new()
	holder.add_child(sd)
	sd.set_meta("wall", [x0, x1, zb])
	sd.rotation.y = PI
	var P := Gfx.part
	var beam := 0x5a3720
	var o := {"outline": false, "cast": false}
	# marches de pierre jusqu'au sol, ou simple seuil
	var n := ceili(yb / 0.2 - 0.25)
	for i in n:
		var h := yb * float(n - i) / n
		P.call(sd, Gfx.box(1.05, h, 0.32), 0xb9b2a4 if i % 2 == 0 else 0xa9a294, 0, h / 2, 0.14 + 0.3 * i)
	P.call(sd, Gfx.box(1.1, 0.08, 0.36), 0xc3bcae, 0, yb + 0.03, 0.17)
	# cadre et battant bleu à planches, barre en Z, poignée
	P.call(sd, Gfx.box(0.94, 1.38, 0.08), beam, 0, yb + 0.69, 0.02)
	P.call(sd, Gfx.box(0.76, 1.24, 0.1), 0x3f6c96, 0, yb + 0.64, 0.05)
	for px in [-0.19, 0.0, 0.19]:
		P.call(sd, Gfx.box(0.025, 1.18, 0.02), 0x24405e, px, yb + 0.64, 0.105, o)
	for py in [0.28, 1.0]:
		P.call(sd, Gfx.box(0.66, 0.08, 0.03), 0x2c4e72, 0, yb + py, 0.11, o)
	var zz: MeshInstance3D = P.call(sd, Gfx.box(0.07, 0.84, 0.03), 0x2c4e72, 0, yb + 0.64, 0.11, o)
	zz.rotation.z = -0.72
	P.call(sd, Gfx.sph(0.045, 6), 0xffd447, 0.27, yb + 0.62, 0.13, {"outline": false})
	# petit auvent de planches
	var aw: MeshInstance3D = P.call(sd, Gfx.box(1.16, 0.06, 0.5), 0x7a5030, 0, yb + 1.5, 0.24)
	aw.rotation.x = 0.38
	for sx in [-0.5, 0.5]:
		var st: MeshInstance3D = P.call(sd, Gfx.box(0.06, 0.06, 0.42), beam, sx, yb + 1.33, 0.2, o)
		st.rotation.x = -0.75
	# lanterne à feu follet bleu (les employés sont des feux follets)
	P.call(sd, Gfx.box(0.04, 0.04, 0.26), 0x2e2e34, -0.64, yb + 1.22, 0.13, o)
	P.call(sd, Gfx.sph(0.085, 8), 0, -0.64, yb + 1.08, 0.25, {"mat": Gfx.glow(Color(0.7, 1.5, 2.8)), "cast": false})
	P.call(sd, Gfx.cone(0.11, 0.1, 6), 0x2e2e34, -0.64, yb + 1.2, 0.25, o)
	# caisse de livraison au pied de la porte (de plain-pied seulement)
	if n == 0:
		P.call(sd, Gfx.box(0.4, 0.36, 0.4), 0x9a6a3a, 0.78, 0.18, 0.3)
		P.call(sd, Gfx.box(0.42, 0.05, 0.42), 0x6e4a26, 0.78, 0.37, 0.3, o)
	return holder

## Fait glisser la porte de service le long du mur du fond, en face de la case d'entrée (abscisse locale x).
static func place_service_door(holder: Node3D, x: float) -> void:
	if holder == null or holder.get_child_count() == 0:
		return
	var sd: Node3D = holder.get_child(0)
	var w: Array = sd.get_meta("wall")
	var lo: float = w[0] + 0.75
	var hi: float = w[1] - 0.75
	sd.position = Vector3(clampf(x, lo, hi) if lo < hi else (w[0] + w[1]) / 2, 0, w[2] - 0.01)
	# petits accessoires (buissons, caisses, bûches) posés devant la porte ou sur les marches : on les cache
	var g: Node3D = holder.get_parent()
	var keep := AABB(Vector3(sd.position.x - 0.65, -0.1, w[2] - 1.1), Vector3(1.3, 1.6, 1.15))
	for c in holder.get_meta("hid", []):
		if is_instance_valid(c):
			c.visible = true
	var hid := []
	for c in g.get_children():
		var mi := c as MeshInstance3D
		if mi == null or not mi.visible or mi == holder:
			continue
		var bb: AABB = mi.transform * mi.get_aabb()
		if bb.get_longest_axis_size() < 0.9 and bb.intersects(keep):
			mi.visible = false
			hid.append(mi)
	holder.set_meta("hid", hid)

static func make(id: String) -> Node3D:
	var n := Node3D.new()
	var beam := 0x5a3720
	Style.bid = id
	if D.ACCESS.has(id):
		# accès au donjon : modèles de scripts/entrees.gd
		n.set_meta("fx", Entrees.into(n, id))
		BLook.dress(n, id)
		Style.bid = ""
		return n
	if id == "magetour":
		MageLook.build(n)
		Style.bid = ""
		return n
	if DistLook.IDEA.has(id):
		# modèles propres (scripts/distlook.gd) : ateliers de légende et hybrides, maison, entrepôt, buvette
		DistLook.build(n, id)
		Style.bid = ""
		return n
	var P := Gfx.part
	var box := Gfx.box
	var cyl := Gfx.cyl
	var sph := Gfx.sph
	var cone := Gfx.cone
	var beams := func(w: float, h: float, d: float, y0: float):
		for x in [-w / 2, w / 2]:
			for z in [-d / 2, d / 2]:
				P.call(n, box.call(0.18, h, 0.18), beam, x, y0 + h / 2, z)
		for z in [-d / 2, d / 2]:
			P.call(n, box.call(w + 0.1, 0.16, 0.18), beam, 0, y0 + h - 0.05, z)
		P.call(n, box.call(0.16, h, 0.16), beam, -w / 4 - 0.3, y0 + h / 2, d / 2 + 0.01)
		P.call(n, box.call(0.16, h, 0.16), beam, w / 4 + 0.3, y0 + h / 2, d / 2 + 0.01)
	var win := func(x: float, y: float, z: float, w: float = 0.55, h: float = 0.5):
		P.call(n, box.call(w + 0.14, h + 0.14, 0.08), beam, x, y, z)
		P.call(n, box.call(w, h, 0.1), 0xffd37a, x, y, z + 0.01, {"em": 0xffa53a, "emi": 1.6, "outline": false})
		if Style.detail():
			BDetail.window(n, x, y, z, w, h)
	var door := func(z: float, y: float = 0.4):
		P.call(n, box.call(0.95, 1.45, 0.08), beam, 0, y + 0.7, z)
		P.call(n, box.call(0.8, 1.32, 0.1), 0x6b3f20, 0, y + 0.66, z + 0.01)
		P.call(n, sph.call(0.05, 6), 0xffd447, 0.26, y + 0.66, z + 0.07, {"outline": false})
		if Style.detail():
			BDetail.door(n, z, y)
	var rk := func(r: float, x: float, y: float, z: float, sx: float, sy: float, sz: float, c: int):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2
		m.radial_segments = 10
		m.rings = 5
		P.call(n, m, c, x, y, z).scale = Vector3(sx, sy, sz)
	var fx := []
	match id:
		"taverne":
			# bâtiment au fond, terrasse avec 5 tables de 4 (20 places) devant
			var Z := -1.5
			P.call(n, box.call(3.8, 0.4, 3.0), 0x9a948a, 0, 0.2, Z)
			P.call(n, box.call(3.4, 2.1, 2.7), 0xf1dfb8, 0, 1.45, Z)
			for x in [-1.7, 1.7]:
				for z in [Z - 1.35, Z + 1.35]:
					P.call(n, box.call(0.18, 2.1, 0.18), beam, x, 1.45, z)
			P.call(n, box.call(3.5, 0.16, 0.18), beam, 0, 2.45, Z + 1.35)
			for x in [-0.95, 0.95]:
				P.call(n, box.call(0.16, 2.1, 0.16), beam, x * 1.15, 1.45, Z + 1.36)
			Gfx.roof(n, 4.3, 1.9, 3.4, 0xc8442f, 0, 2.45, Z)
			P.call(n, box.call(0.6, 1.6, 0.6), 0x8f877c, 1.1, 3.6, Z - 0.6)
			door.call(Z + 1.37)
			win.call(-1.05, 1.6, Z + 1.37)
			win.call(1.05, 1.6, Z + 1.37)
			Gfx.sign_board(n, "Le Gobelet Fêlé", 2.1, 0.55, 0, 2.95, Z + 1.73)
			for xz in [[2.45, Z - 0.3], [2.5, Z + 0.5], [2.6, Z - 1.1]]:
				P.call(n, cyl.call(0.3, 0.3, 0.72, 12), 0x8a5428, xz[0], 0.36, xz[1])
				P.call(n, cyl.call(0.31, 0.31, 0.07, 12), 0x3a2a1a, xz[0], 0.55, xz[1], {"outline": false})
				P.call(n, cyl.call(0.31, 0.31, 0.07, 12), 0x3a2a1a, xz[0], 0.17, xz[1], {"outline": false})
			# terrasse : 2 tables au fond (allée centrale vers la porte), 3 devant
			P.call(n, box.call(5.6, 0.12, 2.9), 0xa8743e, 0, 0.06, 1.5, {"cast": false})
			for i in 8:
				P.call(n, box.call(0.04, 0.02, 2.9), 0x7a4a26, -2.45 + i * 0.7, 0.13, 1.5, {"outline": false, "cast": false})
			var seats := []
			for t in [[-1.2, 0.85], [1.2, 0.85], [-1.85, 2.3], [0.0, 2.3], [1.85, 2.3]]:
				var tx: float = t[0]
				var tz: float = t[1]
				P.call(n, box.call(0.62, 0.08, 0.9), 0x8a5428, tx, 0.74, tz)
				P.call(n, cyl.call(0.07, 0.09, 0.62, 6), 0x5a3720, tx, 0.42, tz)
				P.call(n, cyl.call(0.08, 0.07, 0.2, 8), 0xf5c242, tx - 0.1, 0.88, tz - 0.2, {"outline": false})
				P.call(n, sph.call(0.08, 6), 0xffffff, tx - 0.1, 0.98, tz - 0.2, {"outline": false})
				P.call(n, cyl.call(0.08, 0.07, 0.2, 8), 0xf5c242, tx + 0.12, 0.88, tz + 0.22, {"outline": false})
				for sx in [-1, 1]:
					for sz in [-1, 1]:
						P.call(n, cyl.call(0.17, 0.17, 0.36, 10), 0x7a4a26, tx + sx * 0.56, 0.3, tz + sz * 0.27)
						seats.append([tx + sx * 0.56, tz + sz * 0.27, tx, tz + sz * 0.27])
			n.set_meta("seats", seats)
			for x in [-2.75, 2.75]:
				for z in [0.6, 1.6, 2.6]:
					P.call(n, box.call(0.1, 0.6, 0.1), 0xe8d8b8, x, 0.4, z)
				P.call(n, box.call(0.06, 0.06, 2.2), 0xe8d8b8, x, 0.62, 1.6, {"outline": false})
			# guirlande de lanternes
			for i in 5:
				P.call(n, sph.call(0.11, 8), 0, -2.2 + i * 1.1, 2.0 - absf(i - 2) * 0.08, 2.85, {"mat": Gfx.glow(Color(2.4, 1.5, 0.5)), "cast": false})
			P.call(n, box.call(0.08, 2.1, 0.08), beam, -2.75, 1.05, 2.85)
			P.call(n, box.call(0.08, 2.1, 0.08), beam, 2.75, 1.05, 2.85)
			_light(n, 0xffb15a, 10, 9, Vector3(0, 2.2, 2.3))
			fx.append({"smoke": Vector3(1.1, 4.5, Z - 0.7)})
		"auberge":
			P.call(n, box.call(3.8, 0.35, 3.6), 0x9a948a, 0, 0.17, 0)
			P.call(n, box.call(3.5, 2.9, 3.3), 0xe9e2d0, 0, 1.8, 0)
			beams.call(3.5, 2.9, 3.3, 0.35)
			P.call(n, box.call(3.6, 0.15, 3.4), beam, 0, 1.75, 0)
			Gfx.roof(n, 4.3, 1.8, 4.0, 0x3f6fb5, 0, 3.25, 0)
			P.call(n, box.call(0.55, 1.1, 0.55), 0x8f877c, -1.1, 4.0, 0.5)
			door.call(1.67, 0.35)
			win.call(-1.1, 1.35, 1.67)
			win.call(1.1, 1.35, 1.67)
			win.call(-0.7, 2.55, 1.67, 0.5, 0.45)
			win.call(0.7, 2.55, 1.67, 0.5, 0.45)
			for x in [-0.7, 0.7]:
				P.call(n, box.call(0.7, 0.18, 0.25), 0x7a4a26, x, 2.25, 1.85)
				for k in [-1, 0, 1]:
					P.call(n, sph.call(0.08, 6), U.pick([0xff5a6a, 0xffd447, 0xff9ad5]), x + k * 0.2, 2.38, 1.85, {"outline": false})
			Gfx.sign_board(n, "Le Lit qui Grince", 2.2, 0.5, 0, 3.55, 1.95, 0, "#3a5a8a")
			fx.append({"smoke": Vector3(-1.1, 4.7, 0.5)})
		"forgeron":
			P.call(n, box.call(3.6, 1.9, 3.2), 0x8d8880, 0, 0.95, -0.2)
			for i in 9:
				P.call(n, box.call(snappedf(U.rnd(0.4, 0.7), 0.05), 0.3, 0.06), 0x77736c, U.rnd(-1.4, 1.4), U.rnd(0.3, 1.7), 1.42, {"outline": false})
			Gfx.roof(n, 4.1, 1.3, 3.7, 0x55545e, 0, 1.9, -0.2)
			P.call(n, box.call(0.9, 2.6, 0.9), 0x7a6e66, 1.2, 2.2, -0.9)
			P.call(n, box.call(0.5, 0.5, 0.1), 0xff7a1a, 1.2, 1.0, -0.43, {"mat": Gfx.glow(Color(3.2, 1.2, 0.1)), "cast": false})
			P.call(n, box.call(1.5, 0.12, 0.8), 0x5a3720, -0.2, 2.0, 2.0)
			P.call(n, box.call(0.12, 2.0, 0.12), 0x5a3720, -0.9, 1.0, 2.3)
			P.call(n, box.call(0.12, 2.0, 0.12), 0x5a3720, 0.5, 1.0, 2.3)
			P.call(n, box.call(0.6, 0.35, 0.35), 0x2e2e34, 0.3, 0.55, 1.9)
			P.call(n, box.call(0.35, 0.4, 0.3), 0x3a3a40, 0.3, 0.2, 1.9)
			P.call(n, box.call(0.7, 0.6, 0.6), 0x4a4a50, -1.2, 0.3, 1.8)
			P.call(n, box.call(0.55, 0.12, 0.45), 0xff8a2a, -1.2, 0.65, 1.8, {"mat": Gfx.glow(Color(3, 1.3, 0.2)), "cast": false})
			var ws := ["epee", "epee", "hache", "lance", "masse"]
			for i in ws.size():
				var m := Chars.build_weapon(ws[i], i % 2)
				m.position = Vector3(1.75, 0, 0.35 + i * 0.4)
				m.rotation.x = 0.12
				m.scale = Vector3.ONE * 0.8
				n.add_child(m)
			P.call(n, box.call(0.12, 1.1, 2.3), 0x5a3720, 1.95, 0.55, 1.15)
			for sx in [["bois", -0.9], ["fer", 0.25]]:
				var sh := Chars.build_shield(sx[0])
				sh.rotation.y = -PI / 2
				sh.position = Vector3(sx[1], 1.25, 1.45)
				n.add_child(sh)
			Gfx.sign_board(n, "Ça Coupe Presque", 2.0, 0.45, -0.4, 2.45, 2.42)
			_light(n, 0xff7a2a, 18, 8, Vector3(-1.2, 1.2, 2.2))
			fx.append({"smoke": Vector3(1.2, 3.7, -0.9), "dark": true})
			fx.append({"sparks": Vector3(-1.2, 0.8, 1.8)})
		"temple":
			P.call(n, box.call(3.8, 0.25, 3.8), 0xd9d4c8, 0, 0.12, 0)
			P.call(n, box.call(3.4, 0.25, 3.4), 0xe8e3d6, 0, 0.37, 0)
			P.call(n, box.call(2.6, 2.1, 2.4), 0xfbf8f0, 0, 1.55, -0.35)
			for x in [-1.35, -0.45, 0.45, 1.35]:
				P.call(n, cyl.call(0.16, 0.18, 2.1, 12), 0xfbf8f0, x, 1.55, 1.3)
				P.call(n, box.call(0.42, 0.14, 0.42), 0xe8e3d6, x, 2.65, 1.3)
			P.call(n, box.call(3.3, 0.25, 0.7), 0xfbf8f0, 0, 2.8, 1.25)
			Gfx.roof(n, 3.4, 0.7, 0.75, 0xf0ebe0, 0, 2.92, 1.25)
			P.call(n, Gfx.hemi(1.2, 20), 0xf2c230, 0, 2.6 + 0.6, -0.35, {"em": 0xb07a00, "emi": 0.35})
			P.call(n, cyl.call(0.04, 0.04, 0.7, 6), 0xf2c230, 0, 4.1, -0.35)
			P.call(n, box.call(0.5, 0.12, 0.12), 0xffffff, 0, 4.25, -0.35, {"em": 0xffffff, "emi": 1.4})
			P.call(n, box.call(0.12, 0.5, 0.12), 0xffffff, 0, 4.2, -0.35, {"em": 0xffffff, "emi": 1.4})
			P.call(n, box.call(0.85, 1.4, 0.1), 0xb07a30, 0, 1.2, 0.86)
			Gfx.sign_board(n, "Sainte Compresse", 1.9, 0.42, 0, 3.4, 1.28, 0, "#8a6a3a")
		"tour":
			P.call(n, cyl.call(0.85, 1.0, 0.5, 14), 0x8f877c, 0, 0.25, 0)
			P.call(n, cyl.call(0.72, 0.85, 3.8, 14), 0xa39b8f, 0, 2.4, 0)
			P.call(n, cyl.call(0.95, 0.95, 0.35, 14), 0x8f877c, 0, 4.4, 0)
			for i in 8:
				var a := float(i) / 8 * TAU
				P.call(n, box.call(0.3, 0.35, 0.3), 0x8f877c, cos(a) * 0.82, 4.75, sin(a) * 0.82).rotation.y = -a
			P.call(n, cone.call(1.1, 1.4, 14), 0xb83a2a, 0, 5.7, 0)
			P.call(n, cyl.call(0.03, 0.03, 0.9, 6), 0x5a3720, 0, 6.8, 0)
			P.call(n, box.call(0.55, 0.32, 0.04), 0xffd447, 0.29, 7.05, 0, {"outline": false})
			P.call(n, box.call(0.28, 0.5, 0.08), 0x221510, 0, 2.8, 0.76, {"outline": false})
			P.call(n, box.call(0.55, 1.0, 0.08), 0x5a3720, 0, 0.75, 0.9)
		"poste":
			P.call(n, box.call(3.5, 0.3, 3.3), 0x9a948a, 0, 0.15, 0)
			P.call(n, box.call(3.2, 1.9, 3.0), 0xc9a578, 0, 1.25, 0)
			for i in range(-5, 6):
				P.call(n, cyl.call(0.12, 0.13, 2.0, 7), 0x8a5a32, i * 0.3, 1.25, 1.52, {"outline": false})
			Gfx.roof(n, 3.8, 1.4, 3.5, 0x3d7a46, 0, 2.2, 0)
			door.call(1.6, 0.3)
			P.call(n, cyl.call(0.05, 0.05, 3.4, 6), 0x5a3720, 1.6, 1.7, 1.75)
			var flag := Node3D.new()
			flag.position = Vector3(1.6, 3.05, 1.75)
			n.add_child(flag)
			P.call(flag, box.call(1.0, 0.6, 0.04), 0xd4432c, 0.52, 0, 0)
			n.set_meta("flag", flag)
			for i in 3:
				P.call(n, cyl.call(0.03, 0.03, 1.6, 6), 0x7a5030, -1.9, 0.8, 0.6 + i * 0.3).rotation.z = 0.15
				P.call(n, cone.call(0.06, 0.2, 6), 0xdfe6f0, -1.78, 1.65, 0.6 + i * 0.3, {"outline": false})
			Gfx.sign_board(n, "Poste de garde", 1.8, 0.42, 0, 2.55, 1.7, 0, "#3d5a3a")
		"prison":
			# geôle de pierre : corps trapu à fenêtres grillagées, tour ronde au coin, porte cloutée, préau grillagé
			var stone := 0x8a8780
			P.call(n, box.call(5.6, 0.3, 5.4), 0x9a948a, 0, 0.15, 0)
			P.call(n, box.call(4.2, 2.5, 3.2), stone, 0.2, 1.55, -0.7)
			Gfx.roof(n, 4.8, 1.2, 3.8, 0x4a4a5a, 0.2, 2.8, -0.7)
			# soubassement et chaînages d'angle plus sombres
			P.call(n, box.call(4.35, 0.35, 3.35), 0x6e6b66, 0.2, 0.47, -0.7)
			for q in [[-1.9, 0.9], [2.3, 0.9], [2.3, -2.3]]:
				P.call(n, box.call(0.3, 2.5, 0.3), 0x6e6b66, q[0], 1.55, q[1])
			# fenêtres à barreaux : en façade, de part et d'autre de la porte, et sur les côtés
			for q in [[-1.1, 0.92, 0.0], [1.5, 0.92, 0.0], [2.32, -0.7, PI / 2], [-1.92, -0.7, -PI / 2]]:
				var wn := Node3D.new()
				wn.position = Vector3(q[0], 1.85, q[1])
				wn.rotation.y = q[2]
				n.add_child(wn)
				P.call(wn, box.call(0.7, 0.6, 0.08), 0x5a5650, 0, 0, 0)
				P.call(wn, box.call(0.55, 0.46, 0.1), 0x1c1614, 0, 0, 0.01, {"outline": false})
				for i in 4:
					P.call(wn, cyl.call(0.025, 0.025, 0.5, 5), 0x3a3a40, -0.2 + i * 0.133, 0, 0.07, {"outline": false})
			# porte cloutée sous un linteau de pierre
			P.call(n, box.call(1.15, 0.22, 0.2), 0x6e6b66, 0.2, 1.95, 0.95)
			P.call(n, box.call(0.95, 1.55, 0.1), 0x4a3020, 0.2, 1.08, 0.92)
			for i in 3:
				for j in 3:
					P.call(n, sph.call(0.04, 5), 0x2a2a30, -0.1 + i * 0.3, 0.6 + j * 0.45, 0.98, {"outline": false})
			P.call(n, box.call(0.95, 0.07, 0.04), 0x2a2a30, 0.2, 1.45, 0.99, {"outline": false})
			P.call(n, box.call(0.95, 0.07, 0.04), 0x2a2a30, 0.2, 0.75, 0.99, {"outline": false})
			# tour ronde du guet, au coin arrière gauche, coiffée d'ardoise
			P.call(n, cyl.call(0.95, 1.05, 3.6, 14), stone, -1.75, 2.1, -1.95)
			P.call(n, cyl.call(1.1, 1.1, 0.3, 14), 0x6e6b66, -1.75, 3.95, -1.95)
			P.call(n, cone.call(1.2, 1.5, 14), 0x4a4a5a, -1.75, 4.85, -1.95)
			P.call(n, box.call(0.22, 0.5, 0.08), 0x1c1614, -1.75, 3.1, -0.93, {"outline": false})
			win.call(-2.55, 2.9, -1.95, 0.25, 0.4)
			# préau des détenus devant, à droite : grille de fer, banc, boulet et chaîne
			for i in 6:
				P.call(n, cyl.call(0.03, 0.03, 1.2, 5), 0x3a3a40, 1.0 + i * 0.32, 0.9, 2.5, {"outline": false})
			for i in 4:
				P.call(n, cyl.call(0.03, 0.03, 1.2, 5), 0x3a3a40, 2.6, 0.9, 1.1 + i * 0.35, {"outline": false})
			P.call(n, box.call(1.7, 0.06, 0.06), 0x3a3a40, 1.8, 1.48, 2.5)
			P.call(n, box.call(0.06, 0.06, 1.45), 0x3a3a40, 2.6, 1.48, 1.78)
			P.call(n, box.call(1.1, 0.12, 0.35), 0x7a5030, 1.75, 0.55, 1.35)
			P.call(n, sph.call(0.2, 10), 0x2a2a30, 1.2, 0.5, 2.05)
			for i in 4:
				P.call(n, Gfx.arc_mesh(0.06, 0.02, TAU, 8, 4), 0x4a4a52, 1.35 + i * 0.1, 0.32, 1.95 - i * 0.08, {"outline": false}).rotation.x = PI / 2 * (i % 2)
			# lanterne de faction près de la porte
			P.call(n, cyl.call(0.03, 0.03, 0.5, 6), 0x3a2a1a, 0.95, 2.05, 1.05)
			P.call(n, box.call(0.2, 0.26, 0.2), 0xffd37a, 0.95, 1.75, 1.08, {"em": 0xffa53a, "emi": 1.4})
			Gfx.sign_board(n, "Prison", 1.3, 0.38, 0.2, 2.35, 1.07, 0, "#3a3a4a")
		"carriere":
			rk.call(1.7, -0.5, 0.5, -1.0, 1.2, 0.95, 0.8, 0x9a968c)
			rk.call(1.1, 1.3, 0.4, -1.1, 1, 1.1, 0.9, 0x8a867c)
			P.call(n, box.call(2.6, 0.45, 1.1), 0xd0ccc0, -0.2, 0.22, 0.4)
			P.call(n, box.call(2.0, 0.45, 0.9), 0xc4c0b4, -0.3, 0.67, -0.1)
			P.call(n, box.call(1.3, 0.45, 0.7), 0xb8b4a8, -0.4, 1.12, -0.5)
			var cr := Node3D.new()
			cr.position = Vector3(1.4, 0, 1.0)
			n.add_child(cr)
			for a in [0.0, 2.1, 4.2]:
				P.call(cr, cyl.call(0.04, 0.05, 2.6, 6), 0x7a5030, cos(a) * 0.4, 1.2, sin(a) * 0.4).rotation = Vector3(sin(a) * 0.3, 0, -cos(a) * 0.3)
			P.call(cr, cyl.call(0.012, 0.012, 1.0, 4), 0x3a2a1a, 0, 1.9, 0, {"outline": false})
			P.call(cr, box.call(0.4, 0.35, 0.4), 0xc8c4b8, 0, 1.25, 0)
			_pile(n, Vector3(-1.6, 0, 1.6))
			Gfx.sign_board(n, "Carrière", 1.4, 0.38, 0, 2.2, 0.9, 0, "#5a5a52")
		"muraille":
			P.call(n, box.call(2.0, 1.9, 2.0), 0xa39d91, 0, 0.95, 0)
			for y in [0.5, 1.0, 1.5]:
				P.call(n, box.call(2.03, 0.05, 2.03), 0x7d786d, 0, y, 0, {"outline": false, "cast": false})
			for xz in [[-0.6, -0.6], [0.6, 0.6], [-0.6, 0.6], [0.6, -0.6]]:
				P.call(n, box.call(0.6, 0.45, 0.6), 0x969085, xz[0], 2.12, xz[1])
		"porte":
			for x in [-0.78, 0.78]:
				P.call(n, box.call(0.45, 2.5, 2.0), 0xa39d91, x, 1.25, 0)
			P.call(n, box.call(2.0, 0.5, 2.0), 0xa39d91, 0, 2.6, 0)
			for xz in [[-0.6, -0.6], [0.6, 0.6], [-0.6, 0.6], [0.6, -0.6]]:
				P.call(n, box.call(0.5, 0.4, 0.5), 0x969085, xz[0], 3.05, xz[1])
			for sd in [-1, 1]:
				var d := Node3D.new()
				d.position = Vector3(sd * 0.55, 0, 0.9)
				d.rotation.y = sd * 1.3
				n.add_child(d)
				P.call(d, box.call(0.55, 2.0, 0.1), 0x7a4a26, -sd * 0.27, 1.0, 0)
				P.call(d, box.call(0.5, 0.08, 0.13), 0x3a3a40, -sd * 0.27, 1.5, 0, {"outline": false})
				P.call(d, box.call(0.5, 0.08, 0.13), 0x3a3a40, -sd * 0.27, 0.5, 0, {"outline": false})
			P.call(n, box.call(0.5, 0.6, 0.04), 0xd4432c, 0, 2.6, 1.03, {"outline": false})
		"ecurie":
			# parking à chevaux : 2 rangées de 10 places autour d'un râtelier d'arceaux, sous un auvent
			P.call(n, box.call(5.9, 0.2, 5.9), 0x9a948a, 0, 0.1, 0)
			P.call(n, box.call(5.7, 0.03, 4.0), 0xc8a860, 0, 0.215, 0, {"outline": false, "cast": false})
			var stalls := []
			for i in 10:
				var x := -2.55 + i * 0.567
				stalls.append([x, 1.15, PI])
				stalls.append([x, -1.15, 0.0])
			for i in 11:
				var x := -2.835 + i * 0.567
				for sz in [-1, 1]:
					P.call(n, box.call(0.05, 0.02, 1.55), 0xf4f0e4, x, 0.24, sz * 1.08, {"outline": false, "cast": false})
			# mangeoire centrale garnie de foin, arceaux verts comme pour les vélos
			P.call(n, box.call(5.8, 0.32, 0.36), 0x6b4424, 0, 0.36, 0)
			P.call(n, box.call(5.6, 0.1, 0.26), 0xe0c060, 0, 0.55, 0, {"outline": false})
			var hoop := Gfx.arc_mesh(0.24, 0.035, PI, 10, 5)
			for i in 10:
				var x := -2.55 + i * 0.567
				P.call(n, hoop, 0x3d7a46, x, 0.95, 0).rotation.y = PI / 2
				for sz in [-1, 1]:
					P.call(n, box.call(0.06, 0.95, 0.06), 0x3d7a46, x, 0.48, sz * 0.24, {"outline": false})
			# auvent étroit au-dessus du râtelier : les têtes à l'abri, les croupes au soleil
			for x in [-2.835, 0.0, 2.835]:
				P.call(n, box.call(0.16, 2.3, 0.16), 0x5a3720, x, 1.3, 0)
			P.call(n, box.call(5.9, 0.16, 0.2), 0x5a3720, 0, 2.4, 0)
			for sz in [-1, 1]:
				P.call(n, box.call(6.3, 0.1, 1.25), 0x8a3a22, 0, 2.62, sz * 0.58, {"tex": "wood"}).rotation.x = sz * 0.36
			P.call(n, box.call(6.35, 0.14, 0.18), 0x5a2a16, 0, 2.86, 0)
			# mur du fond, selles accrochées, foin en réserve
			P.call(n, box.call(5.8, 1.0, 0.14), 0xa65a34, 0, 0.7, -2.75)
			for x in [-2.0, -0.7, 0.7, 2.0]:
				P.call(n, box.call(0.4, 0.22, 0.3), 0x6a4426, x, 1.05, -2.6)
			for xz in [[-2.45, -2.3], [2.45, -2.3]]:
				P.call(n, box.call(0.5, 0.4, 0.7), 0xe0c060, xz[0], 0.4, xz[1] - 0.15).rotation.y = PI / 2
			# guichet du gardien, panneaux « P » et « Écurie »
			P.call(n, box.call(1.0, 1.5, 0.8), 0xa65a34, 2.35, 0.95, 2.45)
			P.call(n, box.call(1.2, 0.12, 1.0), 0x5a3720, 2.35, 1.76, 2.45)
			P.call(n, box.call(0.55, 0.4, 0.1), 0xffd37a, 2.35, 1.1, 2.86, {"em": 0xffa53a, "emi": 1.2, "outline": false})
			P.call(n, box.call(0.1, 2.2, 0.1), 0x8a8a90, -2.55, 1.2, 2.55)
			Gfx.sign_board(n, "P", 0.5, 0.5, -2.55, 2.15, 2.62, 0, "#2a5aa8")
			for x in [-0.75, 0.75]:
				P.call(n, box.call(0.1, 1.2, 0.1), 0x5a3720, x, 0.8, 2.55)
			Gfx.sign_board(n, "Écurie", 1.6, 0.4, 0, 1.25, 2.62, 0, "#5a2a12")
			P.call(n, Gfx.arc_mesh(0.2, 0.05, PI * 1.4, 14), 0xc8ccd6, 0, 1.75, 2.6, {"em": 0x8aa0ff, "emi": 0.3}).rotation.z = -PI * 0.2
			n.set_meta("stalls", stalls)
		"echoppe":
			P.call(n, box.call(3.3, 0.25, 3.1), 0x8a848e, 0, 0.12, 0)
			P.call(n, box.call(2.8, 2.0, 2.4), 0x7a5aa0, 0, 1.25, -0.3)
			beams.call(2.8, 2.0, 2.4, 0.25)
			Gfx.roof(n, 3.4, 1.9, 3.0, 0x4a2a7a, 0, 2.25, -0.3).rotation.z = 0.06
			P.call(n, cone.call(0.35, 0.9, 6), 0, 0.2, 4.4, -0.3, {"mat": Gfx.glow(Color(1.6, 0.9, 3.2)), "cast": false})
			door.call(0.92, 0.25)
			P.call(n, box.call(2.6, 0.1, 0.6), 0x5a3720, 0, 0.95, 1.35)
			P.call(n, box.call(2.6, 0.08, 0.7), 0xc8442f, 0, 2.05, 1.3).rotation.x = -0.25
			for cx in [[0x5aff9a, -0.9], [0xff6ad8, -0.4], [0x6ac8ff, 0.4], [0xffd84a, 0.9]]:
				P.call(n, cyl.call(0.11, 0.13, 0.3, 10), 0xdfe8f0, cx[1], 1.15, 1.35)
				var cc := U.col(cx[0])
				P.call(n, sph.call(0.1, 8), 0, cx[1], 1.15, 1.35, {"mat": Gfx.glow(Color(cc.r * 2.2, cc.g * 2.2, cc.b * 2.2)), "cast": false})
			P.call(n, cyl.call(0.45, 0.35, 0.5, 14), 0x2a2a30, -1.6, 0.4, 1.7)
			P.call(n, cyl.call(0.42, 0.42, 0.04, 14), 0, -1.6, 0.66, 1.7, {"mat": Gfx.glow(Color(0.6, 2.6, 0.8)), "cast": false})
			Gfx.sign_board(n, "Composants magiques", 2.0, 0.42, 0, 2.45, 0.98, 0, "#3a1a5a")
			fx.append({"sparks": Vector3(-1.6, 0.8, 1.7), "magic": true})
		"bains":
			# thermes : maison de bains au fond, bassin fumant devant, colonnes, serviettes et seaux
			P.call(n, box.call(5.9, 0.22, 5.9), 0xb8b0a2, 0, 0.11, 0)
			P.call(n, box.call(4.6, 2.0, 2.2), 0xe8dcc0, 0, 1.2, -1.6)
			beams.call(4.6, 2.0, 2.2, 0.2)
			Gfx.roof(n, 5.2, 1.3, 2.8, 0x3a9aa8, 0, 2.2, -1.6)
			door.call(-0.48, 0.2)
			win.call(-1.45, 1.35, -0.48)
			win.call(1.45, 1.35, -0.48)
			# bassin : margelle de pierre, eau, marches
			P.call(n, box.call(4.4, 0.45, 2.7), 0x9a948a, 0, 0.42, 1.35)
			P.call(n, box.call(3.9, 0.06, 2.2), 0x4ab8d0, 0, 0.62, 1.35, {"outline": false, "em": 0x3aa0c0, "emi": 0.25})
			for q in [[-1.6, 0.5], [1.6, 0.5]]:
				P.call(n, box.call(0.5, 0.12, 0.35), 0xc8c0b0, q[0], 0.7, 2.75)
			# colonnes aux coins du bassin
			for x in [-2.35, 2.35]:
				for z in [0.15, 2.6]:
					P.call(n, cyl.call(0.16, 0.18, 1.6, 10), 0xf0e8d8, x, 1.0, z)
					P.call(n, box.call(0.44, 0.14, 0.44), 0xd8d0c0, x, 1.85, z)
			# serviettes pendues, seaux, savon géant
			for q in [[-0.9, 0xffffff], [-0.4, 0xe07a8a], [0.1, 0x7ab0e0]]:
				P.call(n, box.call(0.38, 0.55, 0.04), q[1], q[0] + 0.9, 1.25, -0.47)
			for x in [-2.6, 2.6]:
				P.call(n, cyl.call(0.2, 0.16, 0.35, 10), 0x8a5a2a, x, 0.4, -0.2)
			P.call(n, box.call(0.45, 0.22, 0.3), 0xf6e0f0, 1.4, 0.78, 1.0).rotation.y = 0.4
			# canards en bois sur l'eau
			for q in [[-0.8, 1.0], [0.6, 1.8]]:
				P.call(n, sph.call(0.16, 8), 0xf5c82e, q[0], 0.72, q[1])
				P.call(n, sph.call(0.09, 8), 0xf5c82e, q[0] + 0.12, 0.86, q[1])
			Gfx.sign_board(n, "Bains", 1.4, 0.42, 0, 2.45, -0.4, 0, "#1f5a64")
			fx.append({"smoke": Vector3(-0.8, 0.8, 1.3)})
			fx.append({"smoke": Vector3(0.9, 0.8, 1.5)})
		"boutique":
			# halle du marché : quatre tréteaux en arc devant la halle, garnis selon les étals (Building._draw_shelves)
			n.set_meta("etals", BoutLook.halle(n))
		"comptoir":
			# halle ouverte : comptoir, balance, tonneaux de bière et caisses de vivres
			P.call(n, box.call(3.4, 0.25, 3.2), 0x9a948a, 0, 0.12, 0)
			for x in [-1.5, 1.5]:
				for z in [-1.3, 1.3]:
					P.call(n, box.call(0.2, 2.1, 0.2), beam, x, 1.3, z)
			Gfx.roof(n, 3.8, 1.3, 3.4, 0x2f8a6a, 0, 2.35, 0)
			P.call(n, box.call(2.9, 0.12, 0.2), beam, 0, 2.3, 1.3)
			P.call(n, box.call(2.6, 0.9, 0.6), 0xa0703a, 0, 0.7, 0.8)
			P.call(n, box.call(2.8, 0.1, 0.75), 0x6b4424, 0, 1.2, 0.8)
			# balance
			P.call(n, cyl.call(0.04, 0.04, 0.6, 6), 0xd4a838, 0.5, 1.55, 0.8)
			P.call(n, box.call(0.7, 0.04, 0.04), 0xd4a838, 0.5, 1.85, 0.8, {"outline": false})
			for sx in [-0.32, 0.32]:
				P.call(n, cyl.call(0.13, 0.1, 0.05, 10), 0xd4a838, 0.5 + sx, 1.6, 0.8, {"outline": false})
			P.call(n, cyl.call(0.1, 0.1, 0.08, 10), 0xffd447, 0.18, 1.67, 0.8, {"em": 0xffa53a, "emi": 0.4, "outline": false})
			# pile de pièces et registre
			P.call(n, box.call(0.4, 0.05, 0.3), 0xf3ead6, -0.6, 1.28, 0.8, {"outline": false})
			# tonneaux de bière
			for i in 3:
				P.call(n, cyl.call(0.28, 0.28, 0.6, 12), 0x8a5a2a, -1.05 + i * 0.6, 0.55, -0.7)
				P.call(n, cyl.call(0.29, 0.29, 0.05, 12), 0x55545e, -1.05 + i * 0.6, 0.7, -0.7, {"outline": false})
			P.call(n, cyl.call(0.28, 0.28, 0.6, 12), 0x8a5a2a, -0.75, 1.05, -0.7).rotation.x = PI / 2
			# caisses de vivres
			P.call(n, box.call(0.55, 0.45, 0.55), 0xc8a060, 1.0, 0.48, -0.6)
			P.call(n, box.call(0.45, 0.38, 0.45), 0xc8a060, 1.05, 0.9, -0.55).rotation.y = 0.4
			for ap in [[0.9, -0.5, 0xe83a3a], [1.1, -0.65, 0x5aa83a], [1.0, -0.75, 0xff7a2a]]:
				P.call(n, sph.call(0.09, 8), ap[2], ap[0], 0.76, ap[1], {"outline": false})
			Gfx.sign_board(n, "Comptoir", 1.4, 0.38, 0, 2.55, 1.42, 0, "#1f5a44")
		"fripier":
			# boutique à colombages, corde à linge chargée de pantalons, malle débordante
			P.call(n, box.call(3.3, 0.25, 3.1), 0x9a948a, 0, 0.12, 0)
			P.call(n, box.call(2.8, 1.9, 2.4), 0xe8d6b8, 0, 1.2, -0.4)
			beams.call(2.8, 1.9, 2.4, 0.25)
			Gfx.roof(n, 3.4, 1.5, 3.0, 0xc0608a, 0, 2.15, -0.4)
			door.call(0.82, 0.25)
			# auvent rayé
			for i in 5:
				P.call(n, box.call(0.56, 0.06, 0.7), 0xd4432c if i % 2 == 0 else 0xf3ead6, -1.12 + i * 0.56, 2.0, 1.15).rotation.x = -0.3
			# corde à linge entre deux perches
			for x in [-1.5, 1.5]:
				P.call(n, cyl.call(0.05, 0.05, 1.7, 6), 0x5a3720, x, 0.95, 1.85)
			P.call(n, box.call(3.0, 0.02, 0.02), 0xe8e0d0, 0, 1.72, 1.85, {"outline": false, "cast": false})
			var pants := [0x4a6aa8, 0x8a5a2a, 0x5f8a34, 0xa83a4a, 0x6a5a8a]
			for i in 5:
				var px := -1.15 + i * 0.58
				var pc: int = pants[i]
				P.call(n, box.call(0.36, 0.12, 0.05), pc, px, 1.62, 1.85)
				for s in [-0.09, 0.09]:
					P.call(n, box.call(0.15, 0.5, 0.05), pc, px + s, 1.33, 1.85).rotation.z = s * 0.6
				P.call(n, box.call(0.04, 0.08, 0.04), 0xd8c8a0, px, 1.7, 1.85, {"outline": false})
			# malle de fripes
			P.call(n, box.call(0.8, 0.45, 0.5), 0x7a4a26, -1.85, 0.45, 0.9)
			P.call(n, box.call(0.7, 0.12, 0.42), 0x5ab0e0, -1.85, 0.72, 0.9, {"outline": false}).rotation.z = 0.15
			P.call(n, box.call(0.3, 0.1, 0.3), 0xe0c060, -1.7, 0.8, 0.95, {"outline": false}).rotation.y = 0.6
			Gfx.sign_board(n, "Fripier", 1.3, 0.38, 0, 2.45, 0.86, 0, "#6a2a4a")
		"bucheron":
			P.call(n, box.call(3.2, 0.25, 2.9), 0x9a948a, -0.2, 0.12, -0.3)
			P.call(n, box.call(2.7, 1.8, 2.4), 0x7a4e24, -0.2, 1.15, -0.4)
			for i in 7:
				var y := 0.4 + i * 0.26
				P.call(n, cyl.call(0.14, 0.14, 3.0, 8), 0x8a5a2a if i % 2 else 0x9a6434, -0.2, y, 0.82).rotation.z = PI / 2
				P.call(n, cyl.call(0.14, 0.14, 2.7, 8), 0x9a6434 if i % 2 else 0x8a5a2a, 1.17, y, -0.4).rotation.x = PI / 2
			Gfx.roof(n, 3.5, 1.4, 3.1, 0x5f8a34, -0.2, 2.15, -0.4)
			P.call(n, box.call(0.75, 1.25, 0.1), 0x4a2e18, -0.2, 0.92, 0.98)
			P.call(n, cyl.call(0.38, 0.45, 0.5, 12), 0x8a5a2a, 1.6, 0.25, 1.6)
			P.call(n, cyl.call(0.37, 0.37, 0.02, 12), 0xe8c890, 1.6, 0.51, 1.6, {"outline": false})
			var ax := Node3D.new()
			ax.position = Vector3(1.6, 0.5, 1.6)
			ax.rotation.z = 0.4
			n.add_child(ax)
			P.call(ax, cyl.call(0.03, 0.03, 0.8, 6), 0x7a5030, 0, 0.35, 0)
			P.call(ax, box.call(0.06, 0.26, 0.24), 0xb8bcc4, 0, 0.72, 0.1)
			n.set_meta("tool", ax)
			P.call(n, cone.call(0.9, 2.6, 7), 0x3f7a3a, 2.1, 1.6, -1.4)
			_pile(n, Vector3(-1.7, 0, 1.6))
			Gfx.sign_board(n, "Bûcheron", 1.4, 0.38, -0.2, 2.3, 1.05, 0, "#4a3a1a")
		"scierie":
			# hangar ouvert, lame circulaire et grume engagée sur le banc
			P.call(n, box.call(3.6, 0.25, 3.3), 0x9a948a, 0, 0.12, 0)
			P.call(n, box.call(3.2, 1.9, 1.3), 0xb0804a, 0, 1.2, -0.9)
			for x in [-1.6, 1.6]:
				P.call(n, box.call(0.2, 2.0, 0.2), beam, x, 1.25, 1.2)
			Gfx.roof(n, 3.9, 1.3, 3.5, 0xb07a3a, 0, 2.2, 0)
			P.call(n, box.call(2.6, 0.16, 0.8), 0x7a4a26, 0, 0.85, 0.75)
			for x in [-1.1, 1.1]:
				P.call(n, box.call(0.14, 0.6, 0.6), beam, x, 0.5, 0.75)
			P.call(n, cyl.call(0.55, 0.55, 0.05, 20), 0xc8ccd6, 0.3, 1.0, 0.75, {"em": 0x8aa0ff, "emi": 0.2}).rotation.x = PI / 2
			for i in 10:
				var a := i * TAU / 10
				P.call(n, box.call(0.12, 0.12, 0.05), 0xa8acb6, 0.3 + cos(a) * 0.55, 1.0 + sin(a) * 0.55, 0.75, {"outline": false}).rotation.z = a
			P.call(n, cyl.call(0.2, 0.2, 1.3, 10), 0x8a5a2a, -0.75, 1.12, 0.75).rotation.z = PI / 2
			P.call(n, cone.call(0.5, 0.35, 10), 0xe8c890, 0.5, 0.35, 1.9, {"outline": false})
			_pile(n, Vector3(-1.2, 0, 1.95))
			Gfx.sign_board(n, "Scierie", 1.3, 0.38, 0, 2.45, 1.75, 0, "#6a4a1a")
			fx.append({"sparks": Vector3(0.3, 1.1, 0.9), "work": true})
		"mandragore":
			# planches de culture : racines grimaçantes, cloche de verre et cabanon
			P.call(n, box.call(3.8, 0.1, 3.8), 0x4a3424, 0, 0.05, 0, {"cast": false})
			P.call(n, box.call(1.3, 1.3, 1.1), 0x8a6a8a, -1.15, 0.75, -1.25)
			Gfx.roof(n, 1.7, 0.7, 1.5, 0x7a4a8a, -1.15, 1.4, -1.25)
			P.call(n, box.call(0.5, 0.85, 0.06), 0x4a2e18, -1.15, 0.5, -0.68)
			for i in 3:
				P.call(n, box.call(3.3 if i else 1.7, 0.16, 0.6), 0x6a4a2a, 0.0 if i else 0.85, 0.14, -1.0 + i * 1.05, {"cast": false})
				for j in (5 if i else 3):
					var mx := (-1.35 + j * 0.68) if i else (0.2 + j * 0.65)
					var mz := -1.0 + i * 1.05
					P.call(n, sph.call(0.17, 8), 0xc89a6a, mx, 0.3, mz).scale = Vector3(1, 1.2, 0.9)
					for ex in [-0.06, 0.06]:
						P.call(n, sph.call(0.03, 6), 0x1a1008, mx + ex, 0.36, mz + 0.15, {"outline": false, "cast": false})
					P.call(n, box.call(0.07, 0.05, 0.02), 0x6a1a1a, mx, 0.26, mz + 0.16, {"outline": false, "cast": false})
					for k in 3:
						P.call(n, cone.call(0.06, 0.36, 5), U.pick([0x4f9a3a, 0x5ab04a, 0x3f8a3a]), mx + (k - 1) * 0.08, 0.6, mz, {"outline": false}).rotation.z = -(k - 1) * 0.5
			for x in [-1.95, 1.95]:
				P.call(n, box.call(0.08, 0.45, 3.9), 0xb8a0c0, x, 0.22, 0, {"outline": false})
			_pile(n, Vector3(1.3, 0.05, 1.75))
			Gfx.sign_board(n, "Chut !", 1.0, 0.34, -1.15, 1.5, -0.4, 0, "#4a2a5a")
		"alambic":
			# atelier, grande cuve de verre lumineuse, serpentin et fioles
			P.call(n, box.call(3.5, 0.25, 3.3), 0x8a848e, 0, 0.12, 0)
			P.call(n, box.call(2.8, 2.0, 2.0), 0xd8d0c4, 0.2, 1.25, -0.6)
			beams.call(2.8, 2.0, 2.0, 0.25)
			Gfx.roof(n, 3.4, 1.6, 2.6, 0x3a6a9a, 0.2, 2.25, -0.6)
			door.call(0.42, 0.25)
			P.call(n, box.call(0.5, 1.3, 0.5), 0x8f877c, 1.0, 3.2, -1.0)
			P.call(n, cyl.call(0.5, 0.6, 0.45, 14), 0x7a4230, -1.15, 0.45, 1.1)
			P.call(n, sph.call(0.58, 16), 0, -1.15, 1.15, 1.1, {"mat": Gfx.glow(Color(0.9, 0.45, 1.9)), "cast": false})
			P.call(n, cyl.call(0.13, 0.2, 0.7, 10), 0xc87a3a, -1.15, 1.95, 1.1)
			P.call(n, cyl.call(0.07, 0.07, 1.9, 8), 0xc87a3a, -0.25, 2.1, 1.1).rotation.z = 1.25
			for i in 4:
				P.call(n, Gfx.arc_mesh(0.24, 0.05, TAU, 14), 0xd88a4a, 0.75, 1.0 + i * 0.22, 1.1, {"outline": false}).rotation.x = PI / 2
			P.call(n, cyl.call(0.3, 0.34, 0.6, 12), 0x8a5428, 0.75, 0.55, 1.1)
			P.call(n, cyl.call(0.27, 0.27, 0.04, 12), 0, 0.75, 0.87, 1.1, {"mat": Gfx.glow(Color(1.1, 0.6, 2.2)), "cast": false})
			_pile(n, Vector3(1.4, 0.25, 1.5))
			Gfx.sign_board(n, "Alambic", 1.3, 0.38, 0.3, 2.4, 0.5, 0, "#2a3a6a")
			fx.append({"smoke": Vector3(1.0, 4.0, -1.0), "work": true})
			fx.append({"sparks": Vector3(-1.15, 1.8, 1.1), "magic": true, "work": true})
		"rucher":
			# prairie fleurie, ruches de paille coiffées, petite chapelle à abeilles
			P.call(n, box.call(3.8, 0.1, 3.8), 0x6a9a3e, 0, 0.05, 0, {"cast": false})
			for xz in [[-1.2, -1.2], [0.0, -1.3], [1.2, -1.2], [-1.2, 0.2], [1.2, 0.2]]:
				P.call(n, box.call(0.8, 0.1, 0.7), 0x7a4a26, xz[0], 0.4, xz[1])
				for lx in [-0.28, 0.28]:
					P.call(n, box.call(0.09, 0.35, 0.5), beam, xz[0] + lx, 0.2, xz[1])
				for k in 4:
					P.call(n, cyl.call(0.36 - k * 0.075, 0.39 - k * 0.06, 0.2, 12), 0xe8c050 if k % 2 == 0 else 0xd8a838, xz[0], 0.55 + k * 0.19, xz[1])
				P.call(n, sph.call(0.08, 8), 0x2a1a10, xz[0], 0.55, xz[1] + 0.36, {"outline": false})
			P.call(n, box.call(0.1, 0.5, 0.1), 0xf2c230, 0.0, 1.45, -1.3, {"em": 0xffa000, "emi": 0.5, "outline": false})
			P.call(n, box.call(0.32, 0.1, 0.1), 0xf2c230, 0.0, 1.5, -1.3, {"em": 0xffa000, "emi": 0.5, "outline": false})
			for i in 16:
				P.call(n, sph.call(0.07, 6), U.pick([0xff6a8a, 0xffffff, 0xb48cff, 0xffd447]), U.rnd(-1.7, 1.7), 0.18, U.rnd(0.8, 1.8), {"outline": false, "cast": false})
			for i in 9:
				P.call(n, sph.call(0.045, 6), 0xffc800, U.rnd(-1.5, 1.5), U.rnd(1.1, 2.1), U.rnd(-1.4, 1.0), {"em": 0xffa000, "emi": 0.6, "outline": false, "cast": false})
			_pile(n, Vector3(0, 0.1, 0.45))
			Gfx.sign_board(n, "Ruches bénies", 1.6, 0.36, 0, 0.75, 1.95, 0, "#8a6a1a")
		"ciergerie":
			# atelier clair, chaudron de cire dorée et cierges suspendus à sécher
			P.call(n, box.call(3.5, 0.25, 3.3), 0x9a948a, 0, 0.12, 0)
			P.call(n, box.call(2.9, 2.0, 2.1), 0xf0e4c4, 0, 1.25, -0.6)
			beams.call(2.9, 2.0, 2.1, 0.25)
			Gfx.roof(n, 3.5, 1.5, 2.7, 0xc8a04a, 0, 2.25, -0.6)
			door.call(0.47, 0.25)
			P.call(n, box.call(0.5, 1.2, 0.5), 0x8f877c, -0.9, 3.2, -1.0)
			P.call(n, cyl.call(0.5, 0.38, 0.55, 14), 0x3a3a40, -1.2, 0.6, 1.2)
			P.call(n, cyl.call(0.45, 0.45, 0.05, 14), 0xffd060, -1.2, 0.88, 1.2, {"em": 0xffa000, "emi": 0.7, "outline": false})
			P.call(n, box.call(0.6, 0.12, 0.6), 0xff8a2a, -1.2, 0.3, 1.2, {"mat": Gfx.glow(Color(2.6, 1.1, 0.2)), "cast": false})
			for x in [0.25, 1.65]:
				P.call(n, box.call(0.09, 1.7, 0.09), beam, x, 1.0, 1.4)
			P.call(n, box.call(1.5, 0.07, 0.07), beam, 0.95, 1.8, 1.4)
			for i in 5:
				P.call(n, cyl.call(0.055, 0.065, 0.6, 8), 0xf6ecd0, 0.45 + i * 0.25, 1.4, 1.4)
			# trois grands cierges allumés
			for i in 3:
				var h := 0.6 + i * 0.25
				P.call(n, cyl.call(0.11, 0.13, h, 10), 0xfaf2dc, -0.2 + i * 0.28 - 1.5, 0.25 + h / 2, 0.45)
				P.call(n, sph.call(0.08, 8), 0, -0.2 + i * 0.28 - 1.5, 0.35 + h, 0.45, {"mat": Gfx.glow(Color(3, 1.8, 0.5)), "cast": false, "outline": false}).scale.y = 1.7
			_pile(n, Vector3(0.95, 0.25, 1.55))
			Gfx.sign_board(n, "Ciergerie", 1.4, 0.38, 0, 2.4, 0.55, 0, "#7a5a1a")
			fx.append({"smoke": Vector3(-0.9, 3.9, -1.0), "work": true})
		"archerie":
			P.call(n, box.call(3.4, 0.25, 3.2), 0x9a948a, 0, 0.12, 0)
			P.call(n, box.call(3.0, 1.9, 2.6), 0xd2b07a, 0, 1.2, -0.3)
			beams.call(3.0, 1.9, 2.6, 0.25)
			Gfx.roof(n, 3.6, 1.4, 3.1, 0x2f7a6a, 0, 2.15, -0.3)
			door.call(1.02, 0.25)
			win.call(0.95, 1.3, 1.02, 0.5, 0.45)
			var tg := Node3D.new()
			tg.position = Vector3(1.6, 0, 1.9)
			tg.rotation.y = -0.4
			n.add_child(tg)
			for x in [-0.3, 0.3]:
				P.call(tg, box.call(0.08, 1.2, 0.08), 0x7a5030, x, 0.6, -0.1).rotation.x = 0.15
			var rings := [[0.55, 0xf3ead6], [0.42, 0xd4432c], [0.29, 0xf3ead6], [0.15, 0xd4432c]]
			for i in rings.size():
				P.call(tg, cyl.call(rings[i][0], rings[i][0], 0.06, 20), rings[i][1], 0, 1.15, 0.02 + i * 0.012, {"outline": i == 0}).rotation.x = PI / 2
			P.call(tg, cyl.call(0.015, 0.015, 0.6, 5), 0x7a5030, 0.08, 1.2, 0.3, {"outline": false}).rotation.x = PI / 2
			var bw := Chars.build_weapon("arc", 1)
			bw.position = Vector3(-1.65, 0, 1.25)
			bw.rotation.z = 0.15
			n.add_child(bw)
			var bw2 := Chars.build_weapon("arc", 0)
			bw2.position = Vector3(-1.25, 0, 1.25)
			bw2.rotation.z = 0.1
			n.add_child(bw2)
			Gfx.sign_board(n, "Archerie", 1.4, 0.38, -0.5, 2.35, 1.1, 0, "#1f4a42")
		"mine":
			rk.call(1.9, 0, 0.6, -0.6, 1.0, 0.9, 0.85, 0x8a7e72)
			rk.call(1.2, 1.3, 0.4, -0.9, 1, 1, 1, 0x7a6e64)
			rk.call(1.0, -1.4, 0.3, -1.0, 1, 0.9, 1, 0x948878)
			P.call(n, sph.call(0.9, 16), 0x080506, 0, 0.75, 0.5, {"outline": false}).scale = Vector3(0.85, 1.0, 0.4)
			P.call(n, box.call(0.26, 2.0, 0.26), 0x6b4424, -1.0, 1.0, 0.9)
			P.call(n, box.call(0.26, 2.0, 0.26), 0x6b4424, 1.0, 1.0, 0.9)
			P.call(n, box.call(2.6, 0.3, 0.32), 0x6b4424, 0, 2.05, 0.9)
			for x in [-0.3, 0.3]:
				P.call(n, box.call(0.06, 0.06, 2.4), 0x8a8a92, x, 0.06, 1.9, {"outline": false})
			P.call(n, box.call(0.8, 0.45, 0.9), 0x6e5a48, 0, 0.4, 2.2)
			_pile(n, Vector3(1.4, 0, 1.6))
			var pk := Node3D.new()
			pk.position = Vector3(-1.5, 0, 1.6)
			pk.rotation.z = 0.3
			n.add_child(pk)
			P.call(pk, cyl.call(0.035, 0.035, 1.1, 6), 0x7a5030, 0, 0.55, 0)
			P.call(pk, box.call(0.7, 0.08, 0.08), 0x9aa0a8, 0, 1.08, 0).rotation.z = 0.25
			n.set_meta("tool", pk)
			P.call(n, cyl.call(0.05, 0.05, 0.5, 6), 0x2a2a2a, 1.15, 2.3, 0.9)
			P.call(n, sph.call(0.12, 8), 0xffc36a, 1.15, 2.1, 1.0, {"em": 0xffa53a, "emi": 2, "outline": false})
			Gfx.sign_board(n, "Mine de fer", 1.5, 0.38, 0, 2.55, 1.05, 0, "#5a4a3a")
		"fonderie":
			P.call(n, box.call(3.6, 0.3, 3.4), 0x8a847a, 0, 0.15, 0)
			P.call(n, box.call(3.2, 2.0, 2.8), 0xa0523a, 0, 1.3, -0.2)
			for i in 10:
				P.call(n, box.call(snappedf(U.rnd(0.35, 0.6), 0.05), 0.16, 0.05), 0x8a4230, U.rnd(-1.4, 1.4), U.rnd(0.5, 2.1), 1.22, {"outline": false})
			Gfx.roof(n, 3.6, 1.1, 3.2, 0x5a4a44, 0, 2.3, -0.2)
			P.call(n, cyl.call(0.45, 0.6, 3.8, 12), 0x8a4230, 1.05, 2.4, -0.9)
			P.call(n, cyl.call(0.55, 0.55, 0.25, 12), 0x5a3a30, 1.05, 4.35, -0.9)
			P.call(n, box.call(1.1, 0.9, 0.1), 0x2a1a14, -0.5, 0.85, 1.22, {"outline": false})
			var gm := StandardMaterial3D.new()
			gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			gm.albedo_color = Color(1, 0.4, 0.07)
			gm.emission_enabled = true
			gm.emission = Color(1, 0.4, 0.07)
			gm.emission_energy_multiplier = 3
			var glow := P.call(n, box.call(0.9, 0.7, 0.12), 0, -0.5, 0.8, 1.24, {"mat": gm, "cast": false})
			n.set_meta("glow", glow)
			P.call(n, cyl.call(0.35, 0.28, 0.45, 12), 0x3a3a40, 0.9, 0.52, 1.7)
			P.call(n, cyl.call(0.3, 0.3, 0.05, 12), 0xff8a2a, 0.9, 0.76, 1.7, {"mat": Gfx.glow(Color(3, 1.4, 0.3))})
			_pile(n, Vector3(-1.5, 0.3, 1.9))
			n.set_meta("light", _light(n, 0xff7a2a, 12, 7, Vector3(-0.5, 1.0, 1.8)))
			Gfx.sign_board(n, "Fonderie", 1.4, 0.38, 0.4, 2.15, 1.3, 0, "#6a3020")
			fx.append({"smoke": Vector3(1.05, 4.6, -0.9), "dark": true, "work": true})
			fx.append({"sparks": Vector3(0.9, 0.85, 1.7), "work": true})
		"ferme":
			# le potager d'abord : grand carré de légumes devant, petite cabane au fond
			P.call(n, box.call(3.8, 0.1, 2.7), 0x6a4a2a, 0.0, 0.05, 0.5, {"cast": false})
			for i in 6:
				P.call(n, box.call(0.12, 0.05, 2.5), 0x4e341c, -1.55 + i * 0.62, 0.11, 0.5, {"outline": false, "cast": false})
				for j in 4:
					var x := -1.55 + i * 0.62
					var z := -0.5 + j * 0.62
					match i % 3:
						0:  # choux
							P.call(n, sph.call(0.24, 8), U.pick([0x5aa83a, 0x6fbe3e, 0x7ccf4a]), x, 0.2, z).scale = Vector3(1, 0.75, 1)
						1:  # carottes
							P.call(n, cone.call(0.14, 0.42, 6), U.pick([0x4a9a30, 0x5aa83a]), x, 0.3, z, {"outline": false})
							P.call(n, sph.call(0.09, 6), 0xff7a2a, x, 0.12, z, {"outline": false})
						2:  # tomates
							P.call(n, cyl.call(0.03, 0.03, 0.6, 4), 0x7a5030, x, 0.4, z, {"outline": false})
							P.call(n, sph.call(0.2, 8), 0x4a9a30, x, 0.4, z).scale = Vector3(1, 1.3, 1)
							P.call(n, sph.call(0.08, 6), U.pick([0xe83a3a, 0xffd447]), x + 0.12, 0.45, z + 0.12, {"outline": false})
			# carré de blé au fond à droite
			P.call(n, box.call(2.0, 0.1, 1.1), 0x7a5430, 0.85, 0.05, -1.35, {"cast": false})
			for i in 4:
				for j in 2:
					P.call(n, cone.call(0.15, 0.7, 6), U.pick([0xe8c040, 0xf0cc50, 0xdcb43a]), 0.15 + i * 0.47, 0.4, -1.6 + j * 0.5, {"outline": false})
			# petite clôture basse sur le devant et les côtés
			for x in [-1.95, 1.95]:
				P.call(n, box.call(0.08, 0.45, 2.75), 0xe8d8b8, x, 0.22, 0.5, {"outline": false})
			for x in [-1.3, 1.3]:
				P.call(n, box.call(1.3, 0.45, 0.08), 0xe8d8b8, x, 0.22, 1.85, {"outline": false})
			# cabane du fermier, petite, au fond à gauche
			P.call(n, box.call(1.5, 1.3, 1.2), 0xb8402a, -1.15, 0.65, -1.3)
			Gfx.roof(n, 1.8, 0.8, 1.6, 0x6a5040, -1.15, 1.3, -1.3)
			P.call(n, box.call(0.55, 0.85, 0.08), 0xf0e0c0, -1.15, 0.43, -0.68)
			# meule de foin
			P.call(n, cyl.call(0.35, 0.42, 0.6, 10), 0xe8c45a, -0.15, 0.3, -1.45)
			P.call(n, Gfx.cone(0.38, 0.35, 10), 0xf0d06a, -0.15, 0.78, -1.45)
			# épouvantail au milieu des légumes
			P.call(n, box.call(0.07, 1.5, 0.07), 0x7a5030, 0.3, 0.75, 0.5)
			P.call(n, box.call(0.9, 0.07, 0.07), 0x7a5030, 0.3, 1.15, 0.5)
			P.call(n, sph.call(0.17, 8), 0xe8c45a, 0.3, 1.6, 0.5)
			P.call(n, cone.call(0.25, 0.3, 8), 0x8a5a2a, 0.3, 1.82, 0.5)
			P.call(n, box.call(0.42, 0.45, 0.2), 0x3f7fd6, 0.3, 1.0, 0.5)
			Gfx.sign_board(n, "Ferme", 1.0, 0.32, 0.0, 0.62, 1.9, 0, "#6a3020")
		"champ":
			# 3×3 : grand carré d'orge, sillons, clôture sur les côtés
			var S := 5.7
			P.call(n, box.call(S, 0.1, S), 0x7a5430, 0, 0.05, 0, {"cast": false})
			for i in 7:
				var x := -2.4 + i * 0.8
				P.call(n, box.call(0.12, 0.05, S - 0.3), 0x5a3a20, x, 0.11, 0, {"outline": false, "cast": false})
				for j in 9:
					var tuft := P.call(n, cone.call(0.16, 0.75, 6), U.pick([0xe8c040, 0xf0cc50, 0xdcb43a]), x + U.rnd(-0.08, 0.08), 0.45, -2.4 + j * 0.6, {"outline": false})
					tuft.rotation.z = U.rnd(-0.15, 0.15)
			for x in [-S / 2, S / 2]:
				P.call(n, box.call(0.08, 0.5, S + 0.1), 0xe8d8b8, x, 0.25, 0, {"outline": false})
			_pile(n, Vector3(2.4, 0.1, 3.3))
			Gfx.sign_board(n, "Orge", 0.9, 0.32, -2.3, 0.75, 3.05, 0, "#8a6a20")
		"brasserie":
			P.call(n, box.call(3.6, 0.3, 3.4), 0x9a948a, 0, 0.15, -0.2)
			P.call(n, box.call(3.2, 2.2, 2.6), 0xd8b890, 0, 1.4, -0.5)
			beams.call(3.2, 2.2, 2.6, 0.3)
			Gfx.roof(n, 3.9, 1.5, 3.2, 0x7a4a2a, 0, 2.5, -0.5)
			P.call(n, box.call(0.6, 1.4, 0.6), 0x8f877c, -1.0, 3.6, -1.0)
			door.call(0.82, 0.3)
			win.call(1.0, 1.6, 0.82, 0.5, 0.45)
			# cuve de cuivre
			P.call(n, cyl.call(0.75, 0.8, 1.4, 16), 0xc87a3a, -1.0, 1.0, 1.1, {"em": 0xff7a2a, "emi": 0.12})
			P.call(n, Gfx.hemi(0.76, 16), 0xd88a4a, -1.0, 1.7, 1.1)
			P.call(n, cyl.call(0.06, 0.06, 1.0, 6), 0xa86a2a, -1.0, 2.5, 1.1)
			for xz in [[1.3, 1.2], [1.7, 0.7], [1.75, 1.55]]:
				P.call(n, cyl.call(0.27, 0.27, 0.62, 12), 0x8a5428, xz[0], 0.31, xz[1])
				P.call(n, cyl.call(0.28, 0.28, 0.06, 12), 0x3a2a1a, xz[0], 0.5, xz[1], {"outline": false})
			Gfx.sign_board(n, "Bière Locale", 1.7, 0.42, 0.2, 2.5, 0.9, 0, "#7a4a1a")
			fx.append({"smoke": Vector3(-1.0, 4.4, -1.0), "work": true})
			fx.append({"smoke": Vector3(-1.0, 3.0, 1.1), "work": true})
		"guilde":
			P.call(n, box.call(3.8, 0.35, 3.6), 0x9a948a, 0, 0.17, 0)
			P.call(n, box.call(3.3, 3.2, 3.0), 0xe8dcc0, 0, 1.95, -0.2)
			beams.call(3.3, 3.2, 3.0, 0.35)
			P.call(n, box.call(3.4, 0.15, 3.1), beam, 0, 1.9, -0.2)
			Gfx.roof(n, 4.1, 2.0, 3.7, 0x2a5a9a, 0, 3.55, -0.2)
			door.call(1.31, 0.35)
			win.call(-1.0, 1.35, 1.31)
			win.call(1.0, 1.35, 1.31)
			win.call(0, 2.7, 1.31, 0.6, 0.5)
			# bannières
			for x in [-1.2, 1.2]:
				P.call(n, box.call(0.55, 1.1, 0.04), 0x2a5a9a, x, 2.6, 1.36)
				P.call(n, Gfx.sph(0.12, 8), 0xffd447, x, 2.6, 1.4, {"outline": false})
			# tableau d'annonces
			P.call(n, box.call(0.1, 1.4, 0.1), beam, 1.45, 0.7, 1.75)
			P.call(n, box.call(0.1, 1.4, 0.1), beam, 2.15, 0.7, 1.75)
			P.call(n, box.call(0.9, 0.7, 0.08), 0x8a5a2a, 1.8, 1.15, 1.75)
			for i in 4:
				P.call(n, box.call(0.22, 0.26, 0.02), 0xf6ebcd, 1.55 + (i % 2) * 0.45, 1.0 + (i / 2) * 0.3, 1.8, {"outline": false})
			Gfx.sign_board(n, "Guilde des Aventuriers", 2.6, 0.45, 0, 3.4, 1.4, 0, "#2a4a7a")
		"arene":
			P.call(n, box.call(9.8, 0.1, 9.8), 0xe0c890, 0, 0.05, 0, {"cast": false})
			P.call(n, cyl.call(3.0, 3.0, 0.02, 32), 0xc8a870, 0, 0.11, 0, {"outline": false, "cast": false})
			P.call(n, cyl.call(2.85, 2.85, 0.03, 32), 0xe0c890, 0, 0.12, 0, {"outline": false, "cast": false})
			# palissade avec ouvertures au milieu de chaque côté
			for side in 4:
				var rot := side * PI / 2
				for i in range(-4, 5):
					if absi(i) <= 1:
						continue
					var lp := Vector3(i * 1.05, 0, 4.75).rotated(Vector3.UP, rot)
					P.call(n, box.call(0.16, 0.9, 0.16), 0x8a5a32, lp.x, 0.45, lp.z)
				for sgn in [-1, 1]:
					var rp := Vector3(sgn * 3.15, 0, 4.75).rotated(Vector3.UP, rot)
					var rail := P.call(n, box.call(3.3, 0.1, 0.08), 0x7a4a26, rp.x, 0.75, rp.z)
					rail.rotation.y = rot
			# mâts à fanions aux coins
			for cx in [-1, 1]:
				for cz in [-1, 1]:
					P.call(n, cyl.call(0.08, 0.1, 3.4, 6), 0x5a3720, cx * 4.75, 1.7, cz * 4.75)
					var fl := P.call(n, box.call(0.8, 0.5, 0.04), U.pick([0xe8463a, 0x3a8ae8, 0xf2c230, 0x9a4ad8]), cx * 4.75 + 0.42, 3.1, cz * 4.75)
					fl.rotation.y = U.rnd(-0.3, 0.3)
			# gradins pour les badauds
			for sgn in [-1, 1]:
				P.call(n, box.call(0.5, 0.35, 2.4), 0x9a6434, sgn * 4.2, 0.28, -2.6)
			Gfx.sign_board(n, "Place des Bagarres", 2.6, 0.5, 0, 1.4, 4.85, 0, "#8a2a1a")
		"camp":
			# terrain de terre battue, palissade basse ouverte sur la route (+z)
			P.call(n, box.call(9.8, 0.1, 9.8), 0xc8a878, 0, 0.05, 0, {"cast": false, "tex": "dirt"})
			for side in 4:
				var rot := side * PI / 2
				for i in range(-4, 5):
					if side == 0 and absi(i) <= 1:
						continue
					var lp := Vector3(i * 1.05, 0, 4.75).rotated(Vector3.UP, rot)
					P.call(n, cyl.call(0.08, 0.1, 0.8, 6), 0x7a4a26, lp.x, 0.4, lp.z)
				for sgn in [-1, 1]:
					if side != 0:
						continue
					var rp := Vector3(sgn * 3.15, 0, 4.75)
					P.call(n, box.call(3.3, 0.09, 0.08), 0x6a3e20, rp.x, 0.62, rp.z)
				if side != 0:
					var rp2 := Vector3(0, 0, 4.75).rotated(Vector3.UP, rot)
					P.call(n, box.call(8.6, 0.09, 0.08), 0x6a3e20, rp2.x, 0.62, rp2.z).rotation.y = rot
			# six postes : un mannequin de paille (pivot au pied, il vacille sous les coups) et une marque au sol
			var seats := []
			var dummies := []
			for row in [[-1.6, -0.3], [1.6, 2.9]]:
				for dx in [-3.0, 0.0, 3.0]:
					var dm := Node3D.new()
					dm.position = Vector3(dx, 0.1, row[0])
					n.add_child(dm)
					P.call(dm, cyl.call(0.07, 0.08, 1.7, 6), 0x6a4426, 0, 0.85, 0)
					P.call(dm, cyl.call(0.3, 0.26, 0.8, 10), 0xe0c060, 0, 1.15, 0)
					P.call(dm, cyl.call(0.31, 0.31, 0.08, 10), 0x8a5a2a, 0, 1.1, 0, {"outline": false})
					P.call(dm, sph.call(0.24, 10), 0xd8b458, 0, 1.75, 0)
					P.call(dm, box.call(1.1, 0.1, 0.1), 0x6a4426, 0, 1.4, 0)
					P.call(dm, box.call(0.22, 0.2, 0.08), 0xc83a2a, 0, 1.2, 0.27, {"outline": false})
					P.call(n, cyl.call(0.5, 0.5, 0.02, 14), 0xb09068, dx, 0.11, row[1], {"outline": false, "cast": false})
					seats.append([dx, row[1], dx, row[0]])
					dummies.append(dm)
			n.set_meta("seats", seats)
			n.set_meta("dummies", dummies)
			# cabane du maître d'armes au fond à gauche
			P.call(n, box.call(2.8, 0.2, 2.0), 0x9a948a, -2.9, 0.2, -3.6)
			P.call(n, box.call(2.5, 1.5, 1.7), 0xd8c8a0, -2.9, 1.05, -3.6)
			Gfx.roof(n, 3.0, 1.0, 2.2, 0xa8452a, -2.9, 1.8, -3.6)
			P.call(n, box.call(0.7, 1.1, 0.08), 0x6b3f20, -2.9, 0.85, -2.72)
			# râtelier d'armes en bois et cible d'archerie au fond à droite
			P.call(n, box.call(2.2, 0.1, 0.1), 0x6a3e20, 2.6, 1.15, -4.1)
			P.call(n, box.call(2.2, 0.1, 0.1), 0x6a3e20, 2.6, 0.35, -4.1)
			for i in 5:
				var wp := P.call(n, box.call(0.08, 1.4, 0.04), [0xc4c9d2, 0x8a5a2a, 0xc4c9d2, 0x8a5a2a, 0x9aa0a8][i], 1.7 + i * 0.45, 0.85, -4.0)
				wp.rotation.z = (i % 2 - 0.5) * 0.12
			for sx in [1.45, 3.75]:
				P.call(n, box.call(0.12, 1.4, 0.12), 0x5a3720, sx, 0.75, -4.1)
			var tg := P.call(n, cyl.call(0.6, 0.6, 0.12, 18), 0xf3ead6, 0.4, 1.0, -4.2)
			tg.rotation.x = PI / 2
			P.call(n, cyl.call(0.4, 0.4, 0.13, 16), 0xd4432c, 0.4, 1.0, -4.2, {"outline": false}).rotation.x = PI / 2
			P.call(n, cyl.call(0.18, 0.18, 0.14, 12), 0xf3ead6, 0.4, 1.0, -4.2, {"outline": false}).rotation.x = PI / 2
			P.call(n, box.call(0.1, 1.0, 0.1), 0x5a3720, 0.4, 0.4, -4.35).rotation.x = -0.25
			Gfx.sign_board(n, "Camp d'entraînement", 2.6, 0.5, 0, 1.25, 4.85, 0, "#8a3a1a")
		"balayeur":
			P.call(n, box.call(3.0, 0.25, 2.8), 0x9a948a, 0, 0.12, -0.3)
			P.call(n, box.call(2.6, 1.7, 2.0), 0xd8c8a0, 0, 1.1, -0.6)
			beams.call(2.6, 1.7, 2.0, 0.25)
			Gfx.roof(n, 3.1, 1.1, 2.6, 0x6a8a4a, 0, 1.95, -0.6)
			door.call(0.42, 0.25)
			win.call(0.95, 1.2, 0.42, 0.4, 0.4)
			# râtelier à balais, seau et tas de détritus (trié, il y tient)
			P.call(n, box.call(1.3, 0.08, 0.08), beam, -1.1, 1.0, 1.0)
			for i in 3:
				P.call(n, cyl.call(0.03, 0.03, 1.4, 6), 0x8a5a2a, -1.55 + i * 0.42, 0.95, 1.08)
				P.call(n, cyl.call(0.07, 0.2, 0.36, 8), 0xe0c070, -1.55 + i * 0.42, 0.2, 1.08)
			P.call(n, cyl.call(0.3, 0.24, 0.42, 12), 0x9aa0a8, 0.9, 0.21, 1.1)
			for q in [[1.5, 0.15, 1.3, 0.22], [1.3, 0.12, 1.6, 0.17], [1.65, 0.12, 1.65, 0.16], [1.48, 0.33, 1.45, 0.14]]:
				P.call(n, sph.call(q[3], 8), 0x6b4a22, q[0], q[1], q[2])
			Gfx.sign_board(n, "Propreté", 1.3, 0.36, 0, 2.15, 0.6, 0, "#4a6a2a")
		"fleurs":
			P.call(n, box.call(1.8, 0.22, 1.8), 0x8a5a32, 0, 0.11, 0)
			P.call(n, box.call(1.6, 0.06, 1.6), 0x5a3a20, 0, 0.23, 0, {"outline": false, "cast": false})
			for i in 4:
				for j in 4:
					var fx0 := -0.6 + i * 0.4 + U.rnd(-0.06, 0.06)
					var fz0 := -0.6 + j * 0.4 + U.rnd(-0.06, 0.06)
					var fh := U.rnd(0.25, 0.5)
					P.call(n, cone.call(0.13, snappedf(fh, 0.05), 5), 0x4f9a3a, fx0, 0.25 + fh / 2, fz0, {"outline": false, "cast": false})
					P.call(n, sph.call(0.12, 8), U.pick([0xe0508a, 0xffd447, 0xf4f0ff, 0x9a5ad8, 0xe8463a]), fx0, 0.3 + fh, fz0)
					P.call(n, sph.call(0.05, 6), 0xffe9a0, fx0, 0.4 + fh, fz0 + 0.02, {"outline": false, "cast": false})
		"lampion":
			P.call(n, cyl.call(0.3, 0.4, 0.3, 8), 0x8a847a, 0, 0.15, 0)
			P.call(n, cyl.call(0.07, 0.1, 2.6, 8), 0x2e2e34, 0, 1.5, 0)
			P.call(n, box.call(0.9, 0.08, 0.08), 0x2e2e34, 0, 2.6, 0)
			for x in [-0.4, 0.4]:
				P.call(n, cyl.call(0.16, 0.12, 0.34, 6), 0, x, 2.32, 0, {"mat": Gfx.glow(Color(2.4, 1.7, 0.5)), "cast": false})
				P.call(n, cone.call(0.22, 0.18, 6), 0x2e2e34, x, 2.56, 0)
			P.call(n, sph.call(0.1, 8), 0xffd447, 0, 2.86, 0, {"outline": false})
		"fontaine":
			P.call(n, cyl.call(1.75, 1.85, 0.5, 12), 0xb4b0a4, 0, 0.25, 0)
			P.call(n, cyl.call(1.5, 1.5, 0.06, 20), 0x5ab4e8, 0, 0.5, 0, {"outline": false, "cast": false, "em": 0x2a80c0, "emi": 0.25})
			P.call(n, cyl.call(0.22, 0.34, 1.2, 10), 0xc8c4b8, 0, 1.0, 0)
			P.call(n, cyl.call(0.85, 0.35, 0.3, 14), 0xc8c4b8, 0, 1.65, 0)
			P.call(n, cyl.call(0.72, 0.72, 0.04, 16), 0x6ac4f4, 0, 1.81, 0, {"outline": false, "cast": false, "em": 0x2a80c0, "emi": 0.25})
			for i in 6:
				var wa := i * TAU / 6
				P.call(n, cyl.call(0.035, 0.07, 1.15, 6), 0xa8e0ff, cos(wa) * 0.95, 1.1, sin(wa) * 0.95, {"outline": false, "cast": false, "em": 0x4aa0e0, "emi": 0.3})
			# un slime de pierre crache l'eau
			P.call(n, Gfx.hemi(0.34, 14), 0x9ab88a, 0, 1.95, 0)
			for x in [-0.12, 0.12]:
				P.call(n, sph.call(0.05, 6), 0x1a1008, x, 2.05, 0.29, {"outline": false, "cast": false})
		"statue":
			var sr: Dictionary = D.RACES[G.city.renown.race]
			P.call(n, box.call(1.7, 0.25, 1.7), 0x8a867c, 0, 0.12, 0)
			P.call(n, box.call(1.2, 0.9, 1.2), 0xa8a498, 0, 0.7, 0)
			P.call(n, box.call(1.35, 0.12, 1.35), 0x8a867c, 0, 1.2, 0)
			P.call(n, box.call(0.8, 0.4, 0.04), 0xd9a632, 0, 0.7, 0.62, {"outline": false})
			var sc := Chars.make_char(0xc4c0b4, 0xd0ccc0, sr.sc * 1.15)
			Adventurer.race_parts(sc.b, G.city.renown.race, 0xd0ccc0)
			sc.g.position.y = 1.26
			n.add_child(sc.g)
			_petrify(sc.g)
			# l'épée brandie, pour la gloire
			P.call(n, box.call(0.1, 1.2, 0.05), 0xd9a632, 0.5, 2.9, 0.1).rotation.z = -0.2
			P.call(n, box.call(0.36, 0.08, 0.1), 0xd9a632, 0.4, 2.35, 0.1).rotation.z = -0.2
		"kiosque":
			P.call(n, cyl.call(1.8, 1.9, 0.4, 8), 0x9a6434, 0, 0.2, 0)
			P.call(n, cyl.call(1.7, 1.7, 0.04, 8), 0xc89858, 0, 0.42, 0, {"outline": false})
			# dais reculé : le barde reste visible depuis la caméra
			for q in [[-1.35, 0.15], [-1.1, -1.1], [0.15, -1.35]]:
				P.call(n, cyl.call(0.07, 0.09, 2.7, 8), beam, q[0], 1.7, q[1])
			P.call(n, cone.call(1.25, 0.9, 8), 0x9a4ad8, -0.75, 3.4, -0.75)
			P.call(n, sph.call(0.14, 8), 0xffd447, -0.75, 3.9, -0.75, {"outline": false})
			var bd := Chars.make_char(0x2f8a6a, 0xffcfa8, 1.15)
			bd.g.position = Vector3(0.45, 0.44, 0.45)
			bd.g.rotation.y = PI / 4
			n.add_child(bd.g)
			P.call(bd.b, cyl.call(0.3, 0.36, 0.14, 12), 0xc83a5a, 0, 1.42, 0)
			P.call(bd.b, cone.call(0.06, 0.5, 5), 0xfff3d6, 0.28, 1.65, -0.05).rotation.z = -0.5
			# luth
			P.call(bd.b, sph.call(0.24, 10), 0xc87a3a, 0.08, 0.6, 0.38).scale = Vector3(1, 1.2, 0.5)
			P.call(bd.b, box.call(0.07, 0.6, 0.05), 0x6b3f20, 0.3, 0.98, 0.4).rotation.z = -0.5
			n.set_meta("bard", bd)
	n.set_meta("fx", fx)
	if Style.detail():
		BDetail.walls(n, id)
	BLook.dress(n, id)
	if ENLARGE.has(id):
		_enlarge(n, 1.5)
	Style.bid = ""
	return n

## Modèles dessinés pour 2×2, posés en 3×3 : agrandis pièce par pièce (les métas qui sont des nœuds suivent),
## points de fumée et d'étincelles compris.
const ENLARGE := ["ferme", "bucheron", "mine", "mandragore", "rucher", "carriere"]

static func _enlarge(n: Node3D, k: float) -> void:
	var t := Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3.ZERO)
	for c in n.get_children():
		if c is Node3D:
			c.transform = t * c.transform
	for f in n.get_meta("fx", []):
		for key in ["smoke", "sparks"]:
			if f.has(key):
				f[key] = f[key] * k

## Change un personnage en pierre : toutes ses pièces prennent la même teinte.
static func _petrify(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			c.material_override = Gfx.mat(0xc4c0b4)
		_petrify(c)

static func _pile(n: Node3D, p: Vector3) -> void:
	var pile := Node3D.new()
	pile.position = p
	n.add_child(pile)
	n.set_meta("pile", pile)

## Icône SVG du bouton de construction.
static func icon_svg(id: String) -> String:
	var r: String = BLook.ROOF.get(id, D.B[id]["roof"] if D.B.has(id) else "#b9a27c")
	match id:
		"taverne": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="10" y="22" width="34" height="18" fill="#f1dfb8" stroke="#3a2314" stroke-width="2"/><path d="M5 24 L27 10 L49 24z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M34 12 h6 v9 h-6" fill="none" stroke="#8a5428" stroke-width="3"/><rect x="19" y="8" width="16" height="18" fill="#e89a2a" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M17 10 a5 5 0 0 1 6 -6 a6 6 0 0 1 10 0 a4 4 0 0 1 4 6z" fill="#fff8e8" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/></svg>' % r
		"auberge": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="10" y="22" width="34" height="18" fill="#e9e2d0" stroke="#3a2314" stroke-width="2"/><path d="M5 24 L27 10 L49 24z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M30 2 a12 12 0 1 0 8 19 a10 10 0 0 1 -8 -19z" fill="#f6cf5a" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M39 4 h8 l-8 8 h8" fill="none" stroke="#eaf2ff" stroke-width="3" stroke-linejoin="round"/></svg>' % r
		"forgeron": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="10" y="22" width="34" height="18" fill="#8d8880" stroke="#3a2314" stroke-width="2"/><path d="M5 24 L27 10 L49 24z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M10 8 h30 v5 l-9 3 v4 l5 4 H18 l5 -4 v-4 C16 16 12 12 10 8z" fill="#b4bac8" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/></svg>' % r
		"poste": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="10" y="22" width="34" height="18" fill="#b08a5a" stroke="#3a2314" stroke-width="2"/><path d="M5 24 L27 10 L49 24z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M14 2 L42 30 M40 2 L12 30" stroke="#7a5030" stroke-width="3"/><path d="M16 5 L27 3 L38 5 V15 C38 23 32 27 27 30 C22 27 16 23 16 15z" fill="#2e7a3e" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M27 6 V26 M19 14 H35" stroke="#f4e8cc" stroke-width="4"/></svg>' % r
		"bucheron": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="8" y="18" width="32" height="22" fill="#9a6434" stroke="#3a2314" stroke-width="2"/><path d="M8 24h32M8 30h32M8 36h32" stroke="#6b4424" stroke-width="2"/><path d="M4 20 L24 5 L44 20z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M46 40 L46 22" stroke="#7a5030" stroke-width="3"/><path d="M46 22 l-6 -3 v8z" fill="#b8bcc4" stroke="#3a2314" stroke-width="1.5"/></svg>' % r
		"scierie": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="8" y="18" width="30" height="22" fill="#b0804a" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M4 20 L23 5 L42 20z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><circle cx="36" cy="29" r="10" fill="#c8ccd6" stroke="#3a2314" stroke-width="2.5" stroke-dasharray="4 2"/><circle cx="36" cy="29" r="2.5" fill="#3a2314"/><rect x="4" y="33" width="46" height="7" fill="#e8c890" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/></svg>' % r
		"mandragore": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M27 20 C20 4 12 6 13 12 C16 18 22 18 27 20 C26 4 30 1 33 4 C35 10 30 16 27 20 C34 8 43 9 41 15 C38 20 32 19 27 20z" fill="#4f9a3a" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M18 24 C20 18 34 18 36 24 C38 32 33 36 31 41 L27 37 L22 41 C21 36 16 32 18 24z" fill="#c89a6a" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><circle cx="23.500" cy="26" r="1.8" fill="#1a1008"/><circle cx="30.500" cy="26" r="1.8" fill="#1a1008"/><ellipse cx="27" cy="31" rx="2.500" ry="3" fill="#6a1a1a"/></svg>'
		"alambic": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M14 6 h8 v8 a11 11 0 1 1 -8 0z" fill="#b48cff" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M8 26 a10 9 0 0 0 20 0z" fill="#7a3ad0"/><path d="M22 8 C36 6 40 14 40 24" fill="none" stroke="#c87a3a" stroke-width="4"/><path d="M36 24 h8 l3 14 h-14z" fill="#d8c8ff" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M35 33 h10 l1.500 5 h-13z" fill="#7a3ad0"/></svg>'
		"rucher": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M12 36 C8 22 16 8 27 8 C38 8 46 22 42 36z" fill="#e8c050" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M15 17 H39 M12 24 H42 M11.500 30 H42.500" stroke="#b07a20" stroke-width="2"/><circle cx="27" cy="31" r="4" fill="#2a1a10"/><rect x="8" y="36" width="38" height="4" fill="#7a4a26" stroke="#3a2314" stroke-width="1.500"/><ellipse cx="46" cy="12" rx="4" ry="3" fill="#ffd447" stroke="#3a2314" stroke-width="1.500"/><ellipse cx="45" cy="8" rx="2.500" ry="2" fill="#ffffff" stroke="#3a2314"/></svg>'
		"ciergerie": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="9" y="22" width="9" height="18" fill="#faf2dc" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><rect x="22" y="14" width="10" height="26" fill="#faf2dc" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><rect x="36" y="26" width="9" height="14" fill="#faf2dc" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M13.500 12 c4 5 3 9 0 9 s-4 -4 0 -9z M27 2 c5 6 4 11 0 11 s-5 -5 0 -11z M40.500 16 c4 5 3 9 0 9 s-4 -4 0 -9z" fill="#f5a623" stroke="#3a2314" stroke-width="1.500"/></svg>'
		"balayeur": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M36 3 L22 24" stroke="#8a5a2a" stroke-width="4" stroke-linecap="round"/><path d="M17 20 L28 27 L22 40 L6 32z" fill="#e0c070" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M14 34 L20 24 M18 37 L24 27" stroke="#8a6a20" stroke-width="1.5"/><circle cx="40" cy="34" r="5" fill="#6b4a22" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/></svg>'
		"fleurs": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="5" y="29" width="44" height="11" rx="2" fill="#8a5a32" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M14 29 V17 M27 29 V11 M40 29 V17" stroke="#4f9a3a" stroke-width="3"/><circle cx="14" cy="15" r="6" fill="#e0508a" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><circle cx="27" cy="9" r="6" fill="#ffd447" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><circle cx="40" cy="15" r="6" fill="#9a5ad8" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/></svg>'
		"lampion": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M27 40 V8 M15 9 H39" stroke="#2e2e34" stroke-width="4" stroke-linecap="round"/><rect x="11" y="11" width="9" height="13" rx="3" fill="#ffd447" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><rect x="34" y="11" width="9" height="13" rx="3" fill="#ffd447" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M20 40 H34" stroke="#2e2e34" stroke-width="4" stroke-linecap="round"/></svg>'
		"fontaine": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M27 8 C20 4 14 10 15 22 M27 8 C34 4 40 10 39 22" fill="none" stroke="#5ab4e8" stroke-width="3"/><rect x="24" y="8" width="6" height="20" fill="#c8c4b8" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M5 26 H49 L45 40 H9z" fill="#b4b0a4" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M9 28 H45" stroke="#5ab4e8" stroke-width="3"/></svg>'
		"statue": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="14" y="28" width="26" height="12" fill="#a8a498" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M20 28 L22 15 H32 L34 28z" fill="#c4c0b4" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><circle cx="27" cy="10" r="6" fill="#c4c0b4" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M34 18 L42 3" stroke="#d9a632" stroke-width="4" stroke-linecap="round"/></svg>'
		"kiosque": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M6 16 L27 2 L48 16z" fill="#9a4ad8" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M11 16 V34 M43 16 V34" stroke="#5a3720" stroke-width="3"/><rect x="5" y="33" width="44" height="7" fill="#9a6434" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M23 29 V19 L33 17 V27" fill="none" stroke="#3a2314" stroke-width="2.500"/><circle cx="21" cy="29" r="3" fill="#3a2314"/><circle cx="31" cy="27" r="3" fill="#3a2314"/></svg>'
		"recherche": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M6 8 C14 4 22 5 27 9 C32 5 40 4 48 8 V36 C40 32 32 33 27 37 C22 33 14 32 6 36z" fill="#f6ebcd" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M27 9 V37" stroke="#3a2314" stroke-width="2"/><path d="M11 14 h11 M11 20 h11 M11 26 h8" stroke="#8a6a3a" stroke-width="2"/><path d="M37 29 V20 M37 22 L32 17 M37 20 L42 14" stroke="#5c9e3c" stroke-width="2.500" fill="none"/><circle cx="32" cy="16" r="2.500" fill="#d4432c"/><circle cx="42" cy="13" r="2.500" fill="#f5b82e"/><circle cx="37" cy="30" r="2.500" fill="#3f6fb5"/></svg>'
		"archerie": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="6" y="18" width="26" height="22" fill="#d2b07a" stroke="#3a2314" stroke-width="2"/><path d="M3 20 L19 6 L35 20z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><circle cx="43" cy="27" r="9" fill="#f3ead6" stroke="#3a2314" stroke-width="2"/><circle cx="43" cy="27" r="6" fill="#d4432c"/><circle cx="43" cy="27" r="2.5" fill="#f3ead6"/></svg>' % r
		"arbaleterie": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="6" y="18" width="26" height="22" fill="#c0a070" stroke="#3a2314" stroke-width="2"/><path d="M3 20 L19 6 L35 20z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M44 40 V14" stroke="#6b4424" stroke-width="5" stroke-linecap="round"/><path d="M34 20 Q44 10 54 20" fill="none" stroke="#9aa0aa" stroke-width="3.5"/><path d="M34 20 L44 26 L54 20" fill="none" stroke="#f3ead6" stroke-width="1.2"/><path d="M44 8 V22" stroke="#c8a060" stroke-width="2"/><path d="M41 9 L44 3 L47 9z" fill="#d8dce6" stroke="#3a2314" stroke-width="1"/></svg>' % r
		"fourbisseur": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="6" y="18" width="26" height="22" fill="#a8b0c4" stroke="#3a2314" stroke-width="2"/><path d="M3 20 L19 6 L35 20z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M44 6 L48 10 L48 32 L40 32 L40 10z" fill="#b8c4e8" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M36 33 H52" stroke="#3a2314" stroke-width="3"/><path d="M44 34 V41" stroke="#3a2a4a" stroke-width="3"/><path d="M42 14 l4 4 M46 20 l-4 4" stroke="#4a7aff" stroke-width="2"/></svg>' % r
		"serre": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="6" y="20" width="30" height="20" fill="#c8f0e0" stroke="#3a2314" stroke-width="2"/><path d="M16 20 V40 M26 20 V40" stroke="#4a6a3a" stroke-width="1.5"/><path d="M3 22 L21 8 L39 22z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M45 41 Q42 30 46 22 Q49 15 45 9" fill="none" stroke="#5a3a1e" stroke-width="3"/><circle cx="45" cy="8" r="4" fill="#d84a6a" stroke="#3a2314" stroke-width="1.5"/><path d="M46 20 l5 -3 M44 28 l-5 -2" stroke="#5ab03a" stroke-width="3" stroke-linecap="round"/></svg>' % r
		"tonnelier": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="6" y="18" width="26" height="22" fill="#6a4a3a" stroke="#3a2314" stroke-width="2"/><path d="M3 20 L19 6 L35 20z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M40 41 V16 M46 41 V12 M52 41 V16" stroke="#c89a5a" stroke-width="4"/><path d="M38 17 L40 10 L42 17z M44 13 L46 5 L48 13z M50 17 L52 10 L54 17z" fill="#e0c08a" stroke="#3a2314" stroke-width="1"/><path d="M37 30 H54" stroke="#e8e0c8" stroke-width="2"/></svg>' % r
		"funebre": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="6" y="18" width="26" height="22" fill="#6a6474" stroke="#3a2314" stroke-width="2"/><path d="M3 20 L19 4 L35 20z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M15 40 V30 a4 4 0 0 1 8 0 V40" fill="#2a1a3a"/><path d="M44 41 V8 M44 9 H50" stroke="#2a2030" stroke-width="2.5"/><rect x="45" y="12" width="8" height="10" fill="#7ae0a0" stroke="#2a2030" stroke-width="2"/></svg>' % r
		"lg_lame", "lg_arba", "lg_druide", "lg_traqueur", "lg_paladin", "lg_necro": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="10" y="16" width="20" height="24" fill="#d8d0c0" stroke="#3a2314" stroke-width="2"/><path d="M6 18 L20 2 L34 18z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M16 40 V30 a4 4 0 0 1 8 0 V40" fill="#5a3720"/><ellipse cx="44" cy="38" rx="9" ry="3" fill="#b8b0a0" stroke="#3a2314" stroke-width="1.5"/><path d="M44 6 L47 18 L44 32 L41 18z" fill="#fff4c0" stroke="#3a2314" stroke-width="1.5"/><circle cx="44" cy="18" r="9" fill="none" stroke="#ffd24a" stroke-width="2"/></svg>' % r
		"forge_benie": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="8" y="20" width="30" height="20" fill="#f0e8d4" stroke="#3a2314" stroke-width="2"/><path d="M4 22 L23 7 L42 22z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M23 1 V8 M20 3.5 H26" stroke="#e8b030" stroke-width="2.5"/><path d="M44 40 V24" stroke="#f0ece0" stroke-width="3.5" stroke-linecap="round"/><circle cx="44" cy="20" r="7" fill="#f2c640" stroke="#3a2314" stroke-width="2"/><path d="M44 14 V26 M39 20 H49" stroke="#fff4c0" stroke-width="2"/></svg>' % r
		"ecurie": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M3 18 L27 5 L51 18z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M7 18 V40 M20 18 V40 M34 18 V40 M47 18 V40" stroke="#5a3720" stroke-width="2.5"/><path d="M4 40 H50" stroke="#3a2314" stroke-width="2"/><path d="M10 40 V31 a3 3 0 0 1 6 0 V40 M18 40 V31 a3 3 0 0 1 6 0 V40 M26 40 V31 a3 3 0 0 1 6 0 V40 M34 40 V31 a3 3 0 0 1 6 0 V40" fill="none" stroke="#3d9a56" stroke-width="2"/><rect x="38" y="21" width="10" height="10" rx="1.5" fill="#2a5aa8" stroke="#fff" stroke-width="1.2"/><path d="M41 29.5 V22.5 h3 a2 2 0 0 1 0 4.2 h-3" fill="none" stroke="#fff" stroke-width="1.8" stroke-linejoin="round"/></svg>' % r
		"echoppe": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="10" y="18" width="30" height="22" fill="#7a5aa0" stroke="#3a2314" stroke-width="2"/><path d="M6 20 L26 3 L44 20z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M26 3 l-3 -2 l6 0z" fill="#b48cff"/><circle cx="18" cy="31" r="4" fill="#5aff9a" stroke="#3a2314" stroke-width="1.5"/><circle cx="30" cy="31" r="4" fill="#ff6ad8" stroke="#3a2314" stroke-width="1.5"/><circle cx="46" cy="36" r="5" fill="#2a2a30" stroke="#3a2314" stroke-width="1.5"/></svg>' % r
		"boutique": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M10 16 L27 5 L44 16z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M14 16v14M40 16v14" stroke="#5a3720" stroke-width="3"/><rect x="2" y="30" width="15" height="5" fill="#f0602a" stroke="#3a2314" stroke-width="1.5"/><rect x="20" y="31" width="14" height="5" fill="#5cc05a" stroke="#3a2314" stroke-width="1.5"/><rect x="37" y="30" width="15" height="5" fill="#a66cf0" stroke="#3a2314" stroke-width="1.5"/><path d="M5 32 h9 M23 33 h8 M40 32 h9" stroke="#e8eef8" stroke-width="1.5"/><path d="M5 36v5M14 36v5M23 37v4M31 37v4M40 36v5M49 36v5" stroke="#5a3720" stroke-width="2"/><circle cx="27" cy="22" r="4" fill="#ffd447" stroke="#3a2314" stroke-width="1.5"/></svg>' % r
		"comptoir": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M4 18 L27 6 L50 18z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M8 18v22M46 18v22" stroke="#5a3720" stroke-width="3"/><rect x="6" y="28" width="42" height="12" fill="#a0703a" stroke="#3a2314" stroke-width="2"/><rect x="12" y="20" width="9" height="8" fill="#c88a3a" stroke="#3a2314" stroke-width="1.5"/><circle cx="36" cy="24" r="5" fill="#ffd447" stroke="#3a2314" stroke-width="1.5"/><text x="36" y="27" font-size="7" text-anchor="middle" fill="#8a5a00" font-weight="bold">or</text></svg>' % r
		"fripier": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="6" y="18" width="28" height="22" fill="#e8d6b8" stroke="#3a2314" stroke-width="2"/><path d="M2 20 L20 5 L38 20z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><rect x="15" y="27" width="10" height="13" fill="#6b3f20" stroke="#3a2314" stroke-width="1.5"/><path d="M38 12 h12 l1 26 h-5 l-2 -16 l-2 16 h-5z" fill="#4a6aa8" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M38 16 h13" stroke="#3a2314" stroke-width="1.5"/></svg>' % r
		"carriere": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M4 40 L14 14 L30 10 L44 22 L50 40z" fill="#9a968c" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><rect x="10" y="30" width="10" height="8" fill="#d0ccc0" stroke="#3a2314" stroke-width="1.5"/><rect x="22" y="30" width="10" height="8" fill="#d0ccc0" stroke="#3a2314" stroke-width="1.5"/><rect x="16" y="22" width="10" height="8" fill="#c4c0b4" stroke="#3a2314" stroke-width="1.5"/></svg>'
		"muraille": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M6 40 V14 h7 v5 h7 v-5 h7 v5 h7 v-5 h7 v5 h7 v-5 h0 V40z" fill="#a39d91" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M6 26 h42 M6 33 h42 M18 19 v7 M34 19 v7 M26 26 v7 M12 33 v7 M40 33 v7" stroke="#7d786d" stroke-width="1.5"/></svg>'
		"porte": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M8 40 V8 h38 V40 h-11 V24 a8 8 0 0 0 -16 0 V40z" fill="#a39d91" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M19 40 V24 a8 8 0 0 1 16 0 V40" fill="#7a4a26" opacity=".35"/><rect x="23" y="10" width="8" height="7" fill="#d4432c" stroke="#3a2314" stroke-width="1.5"/></svg>'
		"demolir": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M14 36 L34 12" stroke="#7a5030" stroke-width="4" stroke-linecap="round"/><path d="M26 6 L42 16 L38 22 L22 12z" fill="#9aa0a8" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M36 28 l10 10 M46 28 l-10 10" stroke="#d4432c" stroke-width="4" stroke-linecap="round"/></svg>'
		"route_emp": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M6 36 L20 8 H34 L48 36z" fill="#cfc6b0" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M13 30 H41 M17 22 H37 M20 15 H34 M22 30 V22 M32 30 V22 M27 22 V15" stroke="#8f8676" stroke-width="1.6"/><path d="M27 38 V22 M21 27 L27 20 L33 27" fill="none" stroke="#2f7fc8" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/></svg>'
		"route": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M6 36 L20 8 H34 L48 36z" fill="#9b7a4e" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M20 34 L25 10 M34 34 L29 10" stroke="#7a5c38" stroke-width="2.5" stroke-linecap="round"/><circle cx="16" cy="30" r="1.8" fill="#c9b28c"/><circle cx="38" cy="24" r="1.6" fill="#c9b28c"/><circle cx="27" cy="20" r="1.4" fill="#c9b28c"/></svg>'
		"mine": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M4 40 L16 12 L27 18 L36 6 L50 40z" fill="#8a7e72" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M20 40 v-10 a7 7 0 0 1 14 0 v10z" fill="#120a06" stroke="#6b4424" stroke-width="3"/><circle cx="42" cy="36" r="3" fill="#5a5a62"/><circle cx="46" cy="37" r="2.5" fill="#5a5a62"/></svg>'
		"fonderie": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="36" y="4" width="8" height="24" fill="#8a4230" stroke="#3a2314" stroke-width="2"/><rect x="8" y="18" width="34" height="22" fill="#a0523a" stroke="#3a2314" stroke-width="2"/><rect x="14" y="27" width="12" height="9" fill="#ff8a2a" stroke="#3a2314" stroke-width="1.5"/><path d="M30 34h9l-2 4h-5z" fill="#c8ccd6" stroke="#3a2314" stroke-width="1.2"/></svg>'
		"tour": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="19" y="14" width="16" height="26" rx="2" fill="#a39b8f" stroke="#3a2314" stroke-width="2"/><path d="M15 16 L27 2 L39 16z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><rect x="25" y="22" width="4" height="7" fill="#3a2314"/></svg>' % r
		"temple": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="10" y="20" width="34" height="20" fill="#fbf8f0" stroke="#3a2314" stroke-width="2"/><path d="M14 20 a13 13 0 0 1 26 0z" fill="%s" stroke="#3a2314" stroke-width="2"/><path d="M16 22v16M24 22v16M30 22v16M38 22v16" stroke="#c9c2b0" stroke-width="2"/></svg>' % r
		"ferme": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="6" y="18" width="24" height="22" fill="#b8402a" stroke="#3a2314" stroke-width="2"/><path d="M3 20 L18 6 L33 20z" fill="#6a5040" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M14 40 V28 h8 V40" fill="#f0e0c0" stroke="#3a2314" stroke-width="1.5"/><circle cx="40" cy="30" r="5" fill="#5aa83a" stroke="#3a2314" stroke-width="1.5"/><circle cx="46" cy="36" r="4" fill="#ff7a2a" stroke="#3a2314" stroke-width="1.5"/><circle cx="37" cy="37" r="3" fill="#e83a3a" stroke="#3a2314" stroke-width="1.2"/></svg>'
		"champ": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="4" y="30" width="46" height="10" fill="#7a5430" stroke="#3a2314" stroke-width="2"/><path d="M10 30 L12 8 M20 30 L19 6 M30 30 L31 9 M40 30 L39 7" stroke="#c8a030" stroke-width="3"/><path d="M12 8 l-3 6 l5 -1z M19 6 l-3 6 l5 -1z M31 9 l-3 6 l5 -1z M39 7 l-3 6 l5 -1z" fill="#f0cc50" stroke="#3a2314" stroke-width="1.2"/></svg>'
		"brasserie": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="22" y="16" width="26" height="24" fill="#d8b890" stroke="#3a2314" stroke-width="2"/><path d="M19 18 L35 4 L51 18z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M4 40 V22 a9 9 0 0 1 18 0 V40z" fill="#c87a3a" stroke="#3a2314" stroke-width="2"/><rect x="28" y="26" width="12" height="14" rx="2" fill="#f5b82e" stroke="#3a2314" stroke-width="1.5"/><path d="M28 27 h12" stroke="#ffffff" stroke-width="3"/></svg>' % r
		"guilde": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="10" y="14" width="34" height="26" fill="#e8dcc0" stroke="#3a2314" stroke-width="2"/><path d="M6 16 L27 2 L48 16z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M14 18 h8 v12 l-4 -3 l-4 3z" fill="#c83a2a" stroke="#3a2314" stroke-width="1.2"/><path d="M32 18 h8 v12 l-4 -3 l-4 3z" fill="#c83a2a" stroke="#3a2314" stroke-width="1.2"/><rect x="23" y="28" width="8" height="12" fill="#6b3f20"/></svg>' % r
		"rats": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M4 40 C6 18 20 8 29 8 C40 8 49 20 50 40z" fill="#7a9a4a" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M17 40 V26 a10 10 0 0 1 20 0 V40z" fill="#120a06" stroke="#6b4424" stroke-width="3"/><circle cx="24" cy="30" r="2" fill="#ff7a3a"/><circle cx="31" cy="30" r="2" fill="#ff7a3a"/><path d="M36 14 L50 6 L50 16z" fill="#ffc531" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/></svg>'
		"crypte": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M5 18 L27 3 L49 18z" fill="#5a6a7a" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><rect x="10" y="18" width="34" height="19" fill="#9a9ea6" stroke="#3a2314" stroke-width="2"/><rect x="5" y="36" width="44" height="4" fill="#8a8e96" stroke="#3a2314" stroke-width="2"/><path d="M20 36 V27 a7 7 0 0 1 14 0 V36z" fill="#0a2a1c" stroke="#3a2314" stroke-width="2"/><circle cx="27" cy="12" r="3.500" fill="#f0e8d4" stroke="#3a2314" stroke-width="1.500"/><circle cx="27" cy="30" r="3" fill="#5affb0"/></svg>'
		"puits": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M8 15 L27 3 L46 15z" fill="#6a4a8a" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M13 15 V28 M41 15 V28" stroke="#5a3720" stroke-width="3"/><path d="M27 15 V24" stroke="#3a2314" stroke-width="1.500"/><rect x="9" y="27" width="36" height="13" rx="3" fill="#9a948a" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><ellipse cx="27" cy="28" rx="14" ry="3.500" fill="#120a16" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M27 21 l-8 -4 l2 6z M27 21 l8 -4 l-2 6z" fill="#5a4468" stroke="#3a2314" stroke-width="1.200"/></svg>'
		"ogres": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M4 40 C5 20 14 6 27 5 C40 6 49 20 50 40z" fill="#8a7a68" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><rect x="15" y="12" width="24" height="28" fill="#7a4a26" stroke="#3a2314" stroke-width="3"/><path d="M15 20 H39 M15 33 H39" stroke="#3a3a42" stroke-width="3"/><path d="M12 13 L7 2 L17 8z M42 13 L47 2 L37 8z" fill="#fff3d6" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><circle cx="20" cy="27" r="2" fill="#ffd447"/></svg>'
		"faille": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M3 38 L9 22 L16 28 L20 16 L27 24 L34 14 L39 27 L46 20 L51 38z" fill="#4a3a3e" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><ellipse cx="27" cy="35" rx="18" ry="5" fill="#ff7a1a" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M27 34 C20 28 24 22 27 16 C29 22 35 27 27 34z" fill="#ffc531" stroke="#c83a1a" stroke-width="1.500"/></svg>'
		"arene": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><ellipse cx="27" cy="27" rx="24" ry="12" fill="#e0c890" stroke="#3a2314" stroke-width="2"/><ellipse cx="27" cy="27" rx="12" ry="6" fill="none" stroke="#b08a50" stroke-width="2"/><path d="M8 24v-8 M46 24v-8" stroke="#5a3720" stroke-width="2.5"/><path d="M8 16 l7 2 l-7 2z M46 16 l7 2 l-7 2z" fill="#e8463a"/><path d="M22 18 l10 12 M32 18 l-10 12" stroke="#9aa0a8" stroke-width="3" stroke-linecap="round"/></svg>'
		"camp": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M3 36 L27 26 L51 36 L27 41z" fill="#c8a878" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M27 34 V8" stroke="#6a4426" stroke-width="3"/><path d="M17 14 H37" stroke="#6a4426" stroke-width="3" stroke-linecap="round"/><rect x="20" y="16" width="14" height="14" rx="4" fill="#e0c060" stroke="#3a2314" stroke-width="2"/><circle cx="27" cy="9" r="5" fill="#d8b458" stroke="#3a2314" stroke-width="2"/><rect x="24" y="20" width="6" height="5" fill="#c83a2a"/><path d="M6 6 L18 22 M18 6 L6 22" stroke="#c4c9d2" stroke-width="3" stroke-linecap="round"/><path d="M4 8 l4 -4 M20 8 l-4 -4" stroke="#3a2314" stroke-width="2"/></svg>'
		"maison": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="12" y="20" width="30" height="20" fill="#e6dcc4" stroke="#3a2314" stroke-width="2"/><path d="M6 22 L27 7 L48 22z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><rect x="34" y="6" width="5" height="10" fill="#8a7a6a" stroke="#3a2314" stroke-width="1.5"/><circle cx="36.5" cy="4.5" r="3.5" fill="#9fdcff" stroke="#3a2314" stroke-width="1.2"/><rect x="23" y="28" width="8" height="12" fill="#6b3f20" stroke="#3a2314" stroke-width="1.5"/><rect x="15" y="26" width="6" height="6" fill="#9fdcff" stroke="#3a2314" stroke-width="1.5"/><rect x="33" y="26" width="6" height="6" fill="#9fdcff" stroke="#3a2314" stroke-width="1.5"/></svg>' % r
		"prison": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="12" y="18" width="34" height="22" fill="#9a968e" stroke="#3a2314" stroke-width="2"/><path d="M8 20 L29 8 L50 20z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><rect x="3" y="10" width="11" height="30" fill="#8a8780" stroke="#3a2314" stroke-width="2"/><path d="M1 12 L8.5 2 L16 12z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><rect x="21" y="23" width="16" height="11" fill="#1c1614" stroke="#3a2314" stroke-width="1.5"/><path d="M25 23 V34 M29 23 V34 M33 23 V34" stroke="#b8bcc4" stroke-width="2"/><circle cx="44" cy="37" r="4" fill="#2a2a30" stroke="#3a2314" stroke-width="1.5"/></svg>' % [r, r]
		"entrepot": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="6" y="18" width="42" height="22" fill="#d2b88c" stroke="#3a2314" stroke-width="2"/><path d="M2 20 L27 5 L52 20z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><rect x="19" y="24" width="16" height="16" fill="#2a2018" stroke="#3a2314" stroke-width="1.5"/><path d="M27 24 V40" stroke="#7a4a26" stroke-width="1.5"/><rect x="8" y="30" width="9" height="9" fill="#b08048" stroke="#3a2314" stroke-width="1.5"/><path d="M8 30 L17 39 M17 30 L8 39" stroke="#6a4424" stroke-width="1"/><rect x="38" y="28" width="8" height="11" rx="2" fill="#8a5428" stroke="#3a2314" stroke-width="1.5"/></svg>' % r
		"bains": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M6 14 L27 3 L48 14z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><rect x="9" y="14" width="36" height="12" fill="#efe4c8" stroke="#3a2314" stroke-width="2"/><rect x="4" y="27" width="46" height="12" rx="3" fill="#a8a294" stroke="#3a2314" stroke-width="2"/><rect x="8" y="29" width="38" height="6" rx="2" fill="#5ac0d8"/><path d="M17 24 c-3 -4 3 -6 0 -10 M27 24 c-3 -4 3 -6 0 -10 M37 24 c-3 -4 3 -6 0 -10" fill="none" stroke="#ffffff" stroke-width="2" stroke-linecap="round"/><circle cx="33" cy="31" r="2.5" fill="#f5c82e" stroke="#3a2314" stroke-width="1"/></svg>' % r
		"canal": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M2 12 H52 V32 H2z" fill="#d6b48a" stroke="#3a2314" stroke-width="2"/><path d="M2 17 H52 V27 H2z" fill="#2f9a8e" stroke="#3a2314" stroke-width="1.5"/><ellipse cx="16" cy="22" rx="6" ry="3.2" fill="#4f8a3a" stroke="#3a2314" stroke-width="1.5"/><rect x="13" y="17" width="6" height="4" fill="#d98a3a" stroke="#3a2314" stroke-width="1"/><path d="M33 19 L38 22 L33 25 M41 19 L46 22 L41 25" fill="none" stroke="#fff6e0" stroke-width="2"/></svg>'
		"tourniquet": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M2 26 H52 V38 H2z" fill="#2f9a8e" stroke="#3a2314" stroke-width="1.5"/><path d="M27 8 V36" stroke="#a8a39a" stroke-width="5"/><path d="M15 30 L39 34 M15 34 L39 30" stroke="#b8903a" stroke-width="5" stroke-linecap="round"/><path d="M19 10 a8 7 0 0 1 16 0z" fill="#5aa090" stroke="#3a2314" stroke-width="2"/><circle cx="36" cy="16" r="3" fill="#ffd27a" stroke="#3a2314" stroke-width="1.5"/></svg>'
		"ru_pont": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M2 32 H52 V40 H2z" fill="#2f9a8e" stroke="#3a2314" stroke-width="1.5"/><rect x="6" y="8" width="8" height="32" fill="#c09a72" stroke="#3a2314" stroke-width="2"/><rect x="40" y="8" width="8" height="32" fill="#c09a72" stroke="#3a2314" stroke-width="2"/><rect x="23" y="14" width="8" height="18" fill="#c09a72" stroke="#3a2314" stroke-width="2"/><rect x="4" y="6" width="46" height="8" fill="#d6b48a" stroke="#3a2314" stroke-width="2"/><path d="M6 9 H48" stroke="#2f9a8e" stroke-width="2.5"/><path d="M18 36 L22 34 L18 32 M30 36 L34 34 L30 32" fill="none" stroke="#fff6e0" stroke-width="1.5"/></svg>'
		"ru_tunnel": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M2 20 H52" stroke="#5a8a3a" stroke-width="3"/><path d="M14 40 H40" stroke="#2f9a8e" stroke-width="5" stroke-dasharray="4 3" opacity="0.6"/><rect x="2" y="22" width="14" height="18" fill="#c09a72" stroke="#3a2314" stroke-width="2"/><rect x="38" y="22" width="14" height="18" fill="#c09a72" stroke="#3a2314" stroke-width="2"/><path d="M5 40 V32 a4 4 0 0 1 8 0 V40z M41 40 V32 a4 4 0 0 1 8 0 V40z" fill="#14121a"/><rect x="7.5" y="24" width="3" height="3" fill="#6ff0e0"/><rect x="43.5" y="24" width="3" height="3" fill="#6ff0e0"/><path d="M18 16 H36" stroke="#d6b48a" stroke-width="5"/></svg>'
		"pont": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M2 36 H52" stroke="#cfc6b0" stroke-width="7"/><path d="M27 41 V30" stroke="#2f7fc8" stroke-width="3" stroke-dasharray="3 2"/><path d="M4 30 C14 10 40 10 50 30" fill="none" stroke="#6b4424" stroke-width="7" stroke-linecap="round"/><path d="M4 30 C14 10 40 10 50 30" fill="none" stroke="#c89a5a" stroke-width="3.5" stroke-linecap="round"/><path d="M12 20 V27 M20 15 V23 M27 13 V21 M34 15 V23 M42 20 V27" stroke="#3a2314" stroke-width="2"/></svg>'
		"buvette": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="10" y="20" width="34" height="20" fill="#d8c49a" stroke="#3a2314" stroke-width="2"/><path d="M5 22 L27 8 L49 22z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M14 26 h11 v14 h-11z" fill="#f3ead6" stroke="#3a2314" stroke-width="1.5"/><path d="M16 26 c0 -3 7 -3 7 0" fill="none" stroke="#3a2314" stroke-width="1.5"/><rect x="30" y="24" width="10" height="13" rx="2" fill="#f5b82e" stroke="#3a2314" stroke-width="1.5"/><path d="M40 27 h3 v6 h-3" fill="none" stroke="#3a2314" stroke-width="2"/><path d="M30 25 h10" stroke="#ffffff" stroke-width="3"/></svg>' % r
		"garde": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><circle cx="27" cy="15" r="8" fill="#ffcfa8" stroke="#3a2314" stroke-width="2"/><path d="M18 12 L27 1 L36 12z" fill="#c8ccd6" stroke="#3a2314" stroke-width="2"/><path d="M14 41c0-10 6-15 13-15s13 5 13 15z" fill="#3466b4" stroke="#3a2314" stroke-width="2"/><path d="M44 4v36" stroke="#7a5030" stroke-width="3"/></svg>'
	return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="10" y="18" width="34" height="22" rx="2" fill="#f1dfb8" stroke="#3a2314" stroke-width="2"/><path d="M5 20 L27 4 L49 20z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><rect x="23" y="27" width="8" height="13" fill="#6b3f20" stroke="#3a2314" stroke-width="1.5"/><rect x="14" y="24" width="6" height="6" fill="#ffd37a" stroke="#3a2314" stroke-width="1.5"/><rect x="34" y="24" width="6" height="6" fill="#ffd37a" stroke="#3a2314" stroke-width="1.5"/></svg>' % r
