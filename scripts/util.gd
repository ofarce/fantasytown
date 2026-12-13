class_name U
## Utilitaires : hasard, bruit, distances, hauteur du terrain, constantes du monde.

const TOWN_R := 54.0
const SPAWN := Vector3(-78, 0, 34)
const CAVE_POS := Vector3(38, 0, -38)
const TOWN_C := Vector3(0, 0, 2)
const ROAD_W := Vector3(-55, 0, 3)
const ROAD_E := Vector3(33, 0, 3)
const ROAD_IN := Vector3(-53, 0, 3)
const POND := Vector3(-30, 0, -26)

## Segments de chemin de terre (pour la hauteur et la couleur du terrain).
static var PATHS: Array = []

static func rnd(a: float, b: float) -> float:
	return randf_range(a, b)

static func rndi(a: int, b: int) -> int:
	return randi_range(a, b)

static func pick(a: Array):
	return a[randi() % a.size()]

static func fdist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)

static func cap(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1)

static func col(hex: int) -> Color:
	return Color.hex((hex << 8) | 0xff)

static func hsl(h: float, s: float, l: float) -> Color:
	# conversion HSL -> RVB (comme Color.setHSL de three.js)
	var c := (1.0 - absf(2.0 * l - 1.0)) * s
	var hp := fposmod(h, 1.0) * 6.0
	var x := c * (1.0 - absf(fmod(hp, 2.0) - 1.0))
	var rgb: Array = [[c, x, 0.0], [x, c, 0.0], [0.0, c, x], [0.0, x, c], [x, 0.0, c], [c, 0.0, x]][mini(int(hp), 5)]
	var m := l - c / 2.0
	return Color(rgb[0] + m, rgb[1] + m, rgb[2] + m)

static func hash2(x: float, z: float) -> float:
	var s := sin(x * 127.1 + z * 311.7) * 43758.5453
	return s - floor(s)

static func noise(x: float, z: float) -> float:
	var xi := floorf(x)
	var zi := floorf(z)
	var xf := x - xi
	var zf := z - zi
	var u := xf * xf * (3 - 2 * xf)
	var v := zf * zf * (3 - 2 * zf)
	var a := hash2(xi, zi)
	var b := hash2(xi + 1, zi)
	var c := hash2(xi, zi + 1)
	var d := hash2(xi + 1, zi + 1)
	return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v

static func fbm(x: float, z: float) -> float:
	return noise(x, z) * 0.6 + noise(x * 2.1, z * 2.1) * 0.3 + noise(x * 4.3, z * 4.3) * 0.1

static func sstep(x: float, a: float, b: float) -> float:
	# smoothstep façon three.js (x, min, max)
	if x <= a: return 0.0
	if x >= b: return 1.0
	var t := (x - a) / (b - a)
	return t * t * (3 - 2 * t)

static func seg_dist(px: float, pz: float, a: Vector3, b: Vector3) -> float:
	var abx := b.x - a.x
	var abz := b.z - a.z
	var t := clampf(((px - a.x) * abx + (pz - a.z) * abz) / (abx * abx + abz * abz), 0, 1)
	return Vector2(px - a.x - abx * t, pz - a.z - abz * t).length()

static func on_path(x: float, z: float) -> float:
	var d := 99.0
	for s in PATHS:
		d = minf(d, seg_dist(x, z, s[0], s[1]))
	return d

static func height_at(x: float, z: float) -> float:
	var r := Vector2(x - 2, z).length()
	var k := sstep(r, 64, 118)
	if k <= 0.0:
		return (fbm(x * 0.2, z * 0.2) - 0.5) * 0.12
	var pk := sstep(on_path(x, z), 2.5, 8) if PATHS.size() else 1.0
	return pk * k * (fbm(x * 0.06, z * 0.06) * 14 - 1) + (1 - k) * (fbm(x * 0.2, z * 0.2) - 0.5) * 0.12

static func blocked(x: float, z: float, r: float = 0.0) -> bool:
	return on_path(x, z) < 2.4 + r or Vector2(x - POND.x, z - POND.z).length() < 6.2 + r or Vector2(x - CAVE_POS.x, z - CAVE_POS.z).length() < 9 + r

static func ease_back(k: float) -> float:
	var c := 1.9
	return 1 + (c + 1) * pow(k - 1, 3) + c * pow(k - 1, 2)

static func face(obj: Node3D, p: Vector3) -> void:
	obj.rotation.y = atan2(p.x - obj.position.x, p.z - obj.position.z)
