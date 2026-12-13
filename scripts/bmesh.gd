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

static func make(id: String) -> Node3D:
	var n := Node3D.new()
	var beam := 0x5a3720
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
	var door := func(z: float, y: float = 0.4):
		P.call(n, box.call(0.95, 1.45, 0.08), beam, 0, y + 0.7, z)
		P.call(n, box.call(0.8, 1.32, 0.1), 0x6b3f20, 0, y + 0.66, z + 0.01)
		P.call(n, sph.call(0.05, 6), 0xffd447, 0.26, y + 0.66, z + 0.07, {"outline": false})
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
			# bâtiment au fond, terrasse avec 3 tables (6 places) devant
			var Z := -1.2
			P.call(n, box.call(3.8, 0.4, 3.6), 0x9a948a, 0, 0.2, Z)
			P.call(n, box.call(3.4, 2.1, 3.2), 0xf1dfb8, 0, 1.45, Z)
			for x in [-1.7, 1.7]:
				for z in [Z - 1.6, Z + 1.6]:
					P.call(n, box.call(0.18, 2.1, 0.18), beam, x, 1.45, z)
			P.call(n, box.call(3.5, 0.16, 0.18), beam, 0, 2.45, Z + 1.6)
			for x in [-0.95, 0.95]:
				P.call(n, box.call(0.16, 2.1, 0.16), beam, x * 1.15, 1.45, Z + 1.61)
			Gfx.roof(n, 4.3, 1.9, 3.9, 0xc8442f, 0, 2.45, Z)
			P.call(n, box.call(0.6, 1.6, 0.6), 0x8f877c, 1.1, 3.6, Z - 0.7)
			door.call(Z + 1.62)
			win.call(-1.05, 1.6, Z + 1.62)
			win.call(1.05, 1.6, Z + 1.62)
			Gfx.sign_board(n, "Le Gobelet Fêlé", 2.1, 0.55, 0, 2.95, Z + 1.98)
			for xz in [[2.45, Z - 0.5], [2.5, Z + 0.3], [2.6, Z - 1.3]]:
				P.call(n, cyl.call(0.3, 0.3, 0.72, 12), 0x8a5428, xz[0], 0.36, xz[1])
				P.call(n, cyl.call(0.31, 0.31, 0.07, 12), 0x3a2a1a, xz[0], 0.55, xz[1], {"outline": false})
				P.call(n, cyl.call(0.31, 0.31, 0.07, 12), 0x3a2a1a, xz[0], 0.17, xz[1], {"outline": false})
			# terrasse
			P.call(n, box.call(5.6, 0.12, 2.5), 0xa8743e, 0, 0.06, 1.65, {"cast": false})
			for i in 8:
				P.call(n, box.call(0.04, 0.02, 2.5), 0x7a4a26, -2.45 + i * 0.7, 0.13, 1.65, {"outline": false, "cast": false})
			var seats := []
			for tx in [-1.9, 0.0, 1.9]:
				P.call(n, box.call(1.0, 0.08, 0.8), 0x8a5428, tx, 0.74, 1.75)
				P.call(n, cyl.call(0.07, 0.09, 0.62, 6), 0x5a3720, tx, 0.42, 1.75)
				P.call(n, cyl.call(0.08, 0.07, 0.2, 8), 0xf5c242, tx - 0.2, 0.88, 1.65, {"outline": false})
				P.call(n, sph.call(0.08, 6), 0xffffff, tx - 0.2, 0.98, 1.65, {"outline": false})
				P.call(n, cyl.call(0.08, 0.07, 0.2, 8), 0xf5c242, tx + 0.22, 0.88, 1.85, {"outline": false})
				for sx in [-1, 1]:
					P.call(n, cyl.call(0.2, 0.2, 0.36, 10), 0x7a4a26, tx + sx * 0.78, 0.3, 1.75)
					seats.append([tx + sx * 0.78, 1.75, tx, 1.75])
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
			var ws := ["epee", "hache", "lance", "arc", "baton"]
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
		"maison":
			P.call(n, box.call(3.3, 0.25, 3.1), 0x9a948a, 0, 0.12, 0)
			P.call(n, box.call(2.9, 1.7, 2.6), 0xf0e0c0, 0, 1.1, -0.1)
			for x in [-1.45, 1.45]:
				P.call(n, box.call(0.16, 1.7, 0.16), beam, x, 1.1, 1.2)
			P.call(n, box.call(3.0, 0.14, 0.16), beam, 0, 1.9, 1.2)
			var top := Node3D.new()
			n.add_child(top)
			n.set_meta("top", top)
			Gfx.roof(top, 3.6, 1.6, 3.2, 0xd9b25a, 0, 1.95, -0.1)
			Gfx.roof(top, 3.75, 0.22, 3.35, 0xb8903a, 0, 1.88, -0.1)
			P.call(top, box.call(0.5, 1.0, 0.5), 0x8f877c, -0.9, 2.9, -0.6)
			door.call(1.22, 0.25)
			win.call(-0.95, 1.2, 1.22, 0.45, 0.42)
			win.call(0.95, 1.2, 1.22, 0.45, 0.42)
			for x in [-0.95, 0.95]:
				P.call(n, box.call(0.6, 0.14, 0.22), 0x7a4a26, x, 0.88, 1.36)
				for k in [-1, 0, 1]:
					P.call(n, sph.call(0.07, 6), U.pick([0xff5a6a, 0xffd447, 0xb48cff]), x + k * 0.18, 0.99, 1.36, {"outline": false})
			for i in range(-3, 4):
				if i != 0:
					P.call(n, box.call(0.1, 0.55, 0.1), 0xe8d8b8, i * 0.45, 0.28, 2.1)
			P.call(n, box.call(2.9, 0.07, 0.06), 0xe8d8b8, 0, 0.42, 2.1, {"outline": false})
			fx.append({"smoke": Vector3(-0.9, 3.5, -0.6), "home": true})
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
			fx.append({"sparks": Vector3(-0.2, 0.7, 0.8), "rare": true})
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
			P.call(n, box.call(3.7, 0.25, 3.5), 0x9a948a, 0, 0.12, 0)
			P.call(n, box.call(3.4, 2.2, 1.4), 0xa65a34, 0, 1.35, -0.95)
			for i in 6:
				P.call(n, box.call(3.42, 0.04, 1.42), 0x8a4a2a, 0, 0.5 + i * 0.32, -0.95, {"outline": false, "cast": false})
			Gfx.roof(n, 4.0, 1.4, 3.6, 0x8a3a22, 0, 2.45, -0.1)
			for x in [-1.6, -0.8, 0, 0.8, 1.6]:
				P.call(n, box.call(0.14, 2.2, 0.14), 0x5a3720, x, 1.3, 1.45)
			for x in [-0.8, 0, 0.8]:
				P.call(n, box.call(0.08, 1.0, 1.5), 0x6b4424, x, 0.75, 0.6)
			P.call(n, box.call(3.3, 0.1, 0.08), 0x6b4424, 0, 0.9, 1.45, {"outline": false})
			for xz in [[-2.1, 1.9], [-1.55, 2.2], [-1.85, 2.0]]:
				P.call(n, box.call(0.5, 0.4, 0.7), 0xe0c060, xz[0], 0.3, xz[1]).rotation.y = U.rnd(-0.3, 0.3)
			P.call(n, box.call(1.1, 0.35, 0.35), 0x6b4424, 1.5, 0.3, 2.1)
			P.call(n, box.call(1.0, 0.04, 0.26), 0x5ab0e0, 1.5, 0.47, 2.1, {"outline": false})
			P.call(n, Gfx.arc_mesh(0.22, 0.05, PI * 1.4, 14), 0xc8ccd6, 0, 3.3, 1.42, {"em": 0x8aa0ff, "emi": 0.3}).rotation.z = -PI * 0.2
			n.set_meta("stalls", [[-1.2, 0.6], [-0.4, 0.6], [0.4, 0.6], [1.2, 0.6]])
			Gfx.sign_board(n, "Écurie", 1.3, 0.38, 0, 2.6, 1.55, 0, "#5a2a12")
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
			P.call(n, cone.call(0.9, 2.6, 7), 0x3f7a3a, 2.1, 1.6, -1.4)
			_pile(n, Vector3(-1.7, 0, 1.6))
			Gfx.sign_board(n, "Bûcheron", 1.4, 0.38, -0.2, 2.3, 1.05, 0, "#4a3a1a")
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
			P.call(n, cyl.call(0.05, 0.05, 0.5, 6), 0x2a2a2a, 1.15, 2.3, 0.9)
			P.call(n, sph.call(0.12, 8), 0xffc36a, 1.15, 2.1, 1.0, {"em": 0xffa53a, "emi": 2, "outline": false})
			Gfx.sign_board(n, "Mine de fer", 1.5, 0.38, 0, 2.55, 1.05, 0, "#5a4a3a")
			fx.append({"sparks": Vector3(0, 0.6, 0.8), "rare": true})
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
			P.call(n, box.call(2.6, 2.0, 2.2), 0xb8402a, -0.5, 1.0, -0.7)
			P.call(n, box.call(2.7, 0.14, 2.3), 0xf0e0c0, -0.5, 2.0, -0.7, {"outline": false})
			Gfx.roof(n, 3.0, 1.3, 2.7, 0x6a5040, -0.5, 2.05, -0.7)
			P.call(n, box.call(1.0, 1.3, 0.08), 0xf0e0c0, -0.5, 0.65, 0.42)
			for d in [-1, 1]:
				P.call(n, box.call(0.08, 1.3, 0.1), 0xb8402a, -0.5 + d * 0.25, 0.65, 0.47, {"outline": false})
			# potager
			P.call(n, box.call(1.5, 0.1, 3.4), 0x6a4a2a, 1.2, 0.05, 0.1, {"cast": false})
			for i in 4:
				for j in 3:
					P.call(n, sph.call(0.17, 8), U.pick([0x5aa83a, 0x6fbe3e, 0x4a9a30]), 0.8 + j * 0.4, 0.17, -1.2 + i * 0.85).scale = Vector3(1, 0.7, 1)
					if (i + j) % 2 == 0:
						P.call(n, sph.call(0.08, 6), U.pick([0xff7a2a, 0xe83a3a, 0xffd447]), 0.8 + j * 0.4, 0.3, -1.15 + i * 0.85, {"outline": false})
			# meule de foin
			P.call(n, cyl.call(0.55, 0.65, 0.9, 10), 0xe8c45a, -1.4, 0.45, 1.25)
			P.call(n, cone.call(0.58, 0.5, 10), 0xf0d06a, -1.4, 1.15, 1.25)
			# épouvantail
			P.call(n, box.call(0.07, 1.5, 0.07), 0x7a5030, 1.2, 0.75, 1.5)
			P.call(n, box.call(0.9, 0.07, 0.07), 0x7a5030, 1.2, 1.15, 1.5)
			P.call(n, sph.call(0.17, 8), 0xe8c45a, 1.2, 1.6, 1.5)
			P.call(n, cone.call(0.25, 0.3, 8), 0x8a5a2a, 1.2, 1.82, 1.5)
			P.call(n, box.call(0.42, 0.45, 0.2), 0x3f7fd6, 1.2, 1.0, 1.5)
			Gfx.sign_board(n, "Ferme", 1.2, 0.36, -0.5, 1.75, 0.5, 0, "#6a3020")
		"champ":
			P.call(n, box.call(3.8, 0.1, 3.8), 0x7a5430, 0, 0.05, 0, {"cast": false})
			for i in 5:
				P.call(n, box.call(0.12, 0.05, 3.5), 0x5a3a20, -1.5 + i * 0.75, 0.11, 0, {"outline": false, "cast": false})
				for j in 6:
					var tuft := P.call(n, cone.call(0.16, 0.75, 6), U.pick([0xe8c040, 0xf0cc50, 0xdcb43a]), -1.5 + i * 0.75 + U.rnd(-0.08, 0.08), 0.45, -1.55 + j * 0.62, {"outline": false})
					tuft.rotation.z = U.rnd(-0.15, 0.15)
			for x in [-1.95, 1.95]:
				P.call(n, box.call(0.08, 0.5, 3.9), 0xe8d8b8, x, 0.25, 0, {"outline": false})
			_pile(n, Vector3(1.6, 0.1, 2.3))
			Gfx.sign_board(n, "Orge", 0.9, 0.32, -1.5, 0.75, 2.05, 0, "#8a6a20")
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
	n.set_meta("fx", fx)
	return n

## Étages supplémentaires d'une maison agrandie (niveau 2 et plus).
static func house_level(n: Node3D, lvl: int) -> void:
	var top: Node3D = n.get_meta("top")
	var st: Node3D
	if n.has_meta("storeys"):
		st = n.get_meta("storeys")
		Gfx.clear_children(st)
	else:
		st = Node3D.new()
		n.add_child(st)
		n.set_meta("storeys", st)
	for i in lvl - 1:
		var y := 1.95 + i * 1.1
		Gfx.part(st, Gfx.box(2.9, 1.1, 2.6), 0xf0e0c0 if i % 2 == 0 else 0xe8d4b0, 0, y + 0.55, -0.1)
		Gfx.part(st, Gfx.box(3.0, 0.12, 2.7), 0x5a3720, 0, y + 0.02, -0.1)
		for x in [-0.8, 0.8]:
			Gfx.part(st, Gfx.box(0.5, 0.45, 0.06), 0x5a3720, x, y + 0.6, 1.22)
			Gfx.part(st, Gfx.box(0.4, 0.36, 0.08), 0xffd37a, x, y + 0.6, 1.23, {"em": 0xffa53a, "emi": 1.6, "outline": false})
	top.position.y = (lvl - 1) * 1.1

static func _pile(n: Node3D, p: Vector3) -> void:
	var pile := Node3D.new()
	pile.position = p
	n.add_child(pile)
	n.set_meta("pile", pile)

## Icône SVG du bouton de construction.
static func icon_svg(id: String) -> String:
	var r: String = D.B[id]["roof"] if D.B.has(id) else "#b9a27c"
	match id:
		"bucheron": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="8" y="18" width="32" height="22" fill="#9a6434" stroke="#3a2314" stroke-width="2"/><path d="M8 24h32M8 30h32M8 36h32" stroke="#6b4424" stroke-width="2"/><path d="M4 20 L24 5 L44 20z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M46 40 L46 22" stroke="#7a5030" stroke-width="3"/><path d="M46 22 l-6 -3 v8z" fill="#b8bcc4" stroke="#3a2314" stroke-width="1.5"/></svg>' % r
		"archerie": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="6" y="18" width="26" height="22" fill="#d2b07a" stroke="#3a2314" stroke-width="2"/><path d="M3 20 L19 6 L35 20z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><circle cx="43" cy="27" r="9" fill="#f3ead6" stroke="#3a2314" stroke-width="2"/><circle cx="43" cy="27" r="6" fill="#d4432c"/><circle cx="43" cy="27" r="2.5" fill="#f3ead6"/></svg>' % r
		"ecurie": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="8" y="18" width="36" height="22" fill="#a65a34" stroke="#3a2314" stroke-width="2"/><path d="M4 20 L26 4 L48 20z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M18 40 V26 h16 V40" fill="#5a3720" stroke="#3a2314" stroke-width="1.5"/><path d="M20 14 a6 6 0 1 1 12 0" fill="none" stroke="#c8ccd6" stroke-width="3" stroke-linecap="round"/></svg>' % r
		"echoppe": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="10" y="18" width="30" height="22" fill="#7a5aa0" stroke="#3a2314" stroke-width="2"/><path d="M6 20 L26 3 L44 20z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M26 3 l-3 -2 l6 0z" fill="#b48cff"/><circle cx="18" cy="31" r="4" fill="#5aff9a" stroke="#3a2314" stroke-width="1.5"/><circle cx="30" cy="31" r="4" fill="#ff6ad8" stroke="#3a2314" stroke-width="1.5"/><circle cx="46" cy="36" r="5" fill="#2a2a30" stroke="#3a2314" stroke-width="1.5"/></svg>' % r
		"carriere": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M4 40 L14 14 L30 10 L44 22 L50 40z" fill="#9a968c" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><rect x="10" y="30" width="10" height="8" fill="#d0ccc0" stroke="#3a2314" stroke-width="1.5"/><rect x="22" y="30" width="10" height="8" fill="#d0ccc0" stroke="#3a2314" stroke-width="1.5"/><rect x="16" y="22" width="10" height="8" fill="#c4c0b4" stroke="#3a2314" stroke-width="1.5"/></svg>'
		"muraille": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M6 40 V14 h7 v5 h7 v-5 h7 v5 h7 v-5 h7 v5 h7 v-5 h0 V40z" fill="#a39d91" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M6 26 h42 M6 33 h42 M18 19 v7 M34 19 v7 M26 26 v7 M12 33 v7 M40 33 v7" stroke="#7d786d" stroke-width="1.5"/></svg>'
		"porte": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M8 40 V8 h38 V40 h-11 V24 a8 8 0 0 0 -16 0 V40z" fill="#a39d91" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M19 40 V24 a8 8 0 0 1 16 0 V40" fill="#7a4a26" opacity=".35"/><rect x="23" y="10" width="8" height="7" fill="#d4432c" stroke="#3a2314" stroke-width="1.5"/></svg>'
		"demolir": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M14 36 L34 12" stroke="#7a5030" stroke-width="4" stroke-linecap="round"/><path d="M26 6 L42 16 L38 22 L22 12z" fill="#9aa0a8" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M36 28 l10 10 M46 28 l-10 10" stroke="#d4432c" stroke-width="4" stroke-linecap="round"/></svg>'
		"route": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M6 36 L20 8 H34 L48 36z" fill="#b9a27c" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><circle cx="20" cy="28" r="3" fill="#d8c8a0" stroke="#6b5434"/><circle cx="30" cy="20" r="3" fill="#d8c8a0" stroke="#6b5434"/><circle cx="34" cy="30" r="3" fill="#d8c8a0" stroke="#6b5434"/><circle cx="25" cy="13" r="2.5" fill="#d8c8a0" stroke="#6b5434"/></svg>'
		"mine": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><path d="M4 40 L16 12 L27 18 L36 6 L50 40z" fill="#8a7e72" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M20 40 v-10 a7 7 0 0 1 14 0 v10z" fill="#120a06" stroke="#6b4424" stroke-width="3"/><circle cx="42" cy="36" r="3" fill="#5a5a62"/><circle cx="46" cy="37" r="2.5" fill="#5a5a62"/></svg>'
		"fonderie": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="36" y="4" width="8" height="24" fill="#8a4230" stroke="#3a2314" stroke-width="2"/><rect x="8" y="18" width="34" height="22" fill="#a0523a" stroke="#3a2314" stroke-width="2"/><rect x="14" y="27" width="12" height="9" fill="#ff8a2a" stroke="#3a2314" stroke-width="1.5"/><path d="M30 34h9l-2 4h-5z" fill="#c8ccd6" stroke="#3a2314" stroke-width="1.2"/></svg>'
		"tour": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="19" y="14" width="16" height="26" rx="2" fill="#a39b8f" stroke="#3a2314" stroke-width="2"/><path d="M15 16 L27 2 L39 16z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><rect x="25" y="22" width="4" height="7" fill="#3a2314"/></svg>' % r
		"temple": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="10" y="20" width="34" height="20" fill="#fbf8f0" stroke="#3a2314" stroke-width="2"/><path d="M14 20 a13 13 0 0 1 26 0z" fill="%s" stroke="#3a2314" stroke-width="2"/><path d="M16 22v16M24 22v16M30 22v16M38 22v16" stroke="#c9c2b0" stroke-width="2"/></svg>' % r
		"ferme": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="6" y="18" width="24" height="22" fill="#b8402a" stroke="#3a2314" stroke-width="2"/><path d="M3 20 L18 6 L33 20z" fill="#6a5040" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M14 40 V28 h8 V40" fill="#f0e0c0" stroke="#3a2314" stroke-width="1.5"/><circle cx="40" cy="30" r="5" fill="#5aa83a" stroke="#3a2314" stroke-width="1.5"/><circle cx="46" cy="36" r="4" fill="#ff7a2a" stroke="#3a2314" stroke-width="1.5"/><circle cx="37" cy="37" r="3" fill="#e83a3a" stroke="#3a2314" stroke-width="1.2"/></svg>'
		"champ": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="4" y="30" width="46" height="10" fill="#7a5430" stroke="#3a2314" stroke-width="2"/><path d="M10 30 L12 8 M20 30 L19 6 M30 30 L31 9 M40 30 L39 7" stroke="#c8a030" stroke-width="3"/><path d="M12 8 l-3 6 l5 -1z M19 6 l-3 6 l5 -1z M31 9 l-3 6 l5 -1z M39 7 l-3 6 l5 -1z" fill="#f0cc50" stroke="#3a2314" stroke-width="1.2"/></svg>'
		"brasserie": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="22" y="16" width="26" height="24" fill="#d8b890" stroke="#3a2314" stroke-width="2"/><path d="M19 18 L35 4 L51 18z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M4 40 V22 a9 9 0 0 1 18 0 V40z" fill="#c87a3a" stroke="#3a2314" stroke-width="2"/><rect x="28" y="26" width="12" height="14" rx="2" fill="#f5b82e" stroke="#3a2314" stroke-width="1.5"/><path d="M28 27 h12" stroke="#ffffff" stroke-width="3"/></svg>' % r
		"guilde": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="10" y="14" width="34" height="26" fill="#e8dcc0" stroke="#3a2314" stroke-width="2"/><path d="M6 16 L27 2 L48 16z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><path d="M14 18 h8 v12 l-4 -3 l-4 3z" fill="#2a5a9a" stroke="#3a2314" stroke-width="1.2"/><path d="M32 18 h8 v12 l-4 -3 l-4 3z" fill="#2a5a9a" stroke="#3a2314" stroke-width="1.2"/><rect x="23" y="28" width="8" height="12" fill="#6b3f20"/></svg>' % r
		"arene": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><ellipse cx="27" cy="27" rx="24" ry="12" fill="#e0c890" stroke="#3a2314" stroke-width="2"/><ellipse cx="27" cy="27" rx="12" ry="6" fill="none" stroke="#b08a50" stroke-width="2"/><path d="M8 24v-8 M46 24v-8" stroke="#5a3720" stroke-width="2.5"/><path d="M8 16 l7 2 l-7 2z M46 16 l7 2 l-7 2z" fill="#e8463a"/><path d="M22 18 l10 12 M32 18 l-10 12" stroke="#9aa0a8" stroke-width="3" stroke-linecap="round"/></svg>'
		"garde": return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><circle cx="27" cy="15" r="8" fill="#ffcfa8" stroke="#3a2314" stroke-width="2"/><path d="M18 12 L27 1 L36 12z" fill="#c8ccd6" stroke="#3a2314" stroke-width="2"/><path d="M14 41c0-10 6-15 13-15s13 5 13 15z" fill="#3466b4" stroke="#3a2314" stroke-width="2"/><path d="M44 4v36" stroke="#7a5030" stroke-width="3"/></svg>'
	return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 54 42"><rect x="10" y="18" width="34" height="22" rx="2" fill="#f1dfb8" stroke="#3a2314" stroke-width="2"/><path d="M5 20 L27 4 L49 20z" fill="%s" stroke="#3a2314" stroke-width="2" stroke-linejoin="round"/><rect x="23" y="27" width="8" height="13" fill="#6b3f20" stroke="#3a2314" stroke-width="1.5"/><rect x="14" y="24" width="6" height="6" fill="#ffd37a" stroke="#3a2314" stroke-width="1.5"/><rect x="34" y="24" width="6" height="6" fill="#ffd37a" stroke="#3a2314" stroke-width="1.5"/></svg>' % r
