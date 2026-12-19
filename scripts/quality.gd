class_name Quality
## Qualité graphique, au choix du joueur (écran d'accueil, touche G), gardée dans `user://reglages.cfg`.
## 2 « Belle » : le rendu d'origine. 1 « Équilibrée » : anticrénelage FXAA au lieu du MSAA, sans occlusion
## ambiante (SSAO). 0 « Rapide » : en plus, image 3D calculée aux deux tiers puis agrandie (FSR), ombres plus
## légères (2 cascades, atlas 2048, filtre doux simple), sans halo lumineux, un brin d'herbe sur deux, végétation
## sans contour et moitié moins de particules météo.
## Les modes de test restent en « Belle » (mesures comparables), sauf `--qualite=0..2`.

const NAMES := ["Rapide", "Équilibrée", "Belle"]
const HINTS := [
	"Image 3D calculée plus petite puis agrandie, ombres simplifiées, sans occlusion ambiante ni halo lumineux, herbe clairsemée, moins de flocons. Pour les petites cartes graphiques.",
	"Anticrénelage léger (FXAA) et sans occlusion ambiante : un peu moins net dans les coins, nettement plus rapide.",
	"Tout le rendu : anticrénelage MSAA, occlusion ambiante, ombres fines.",
]
const FILE := "user://reglages.cfg"
## part de l'image 3D calculée en « Rapide » (agrandie par FSR)
const SCALE_FAST := 0.67

static var level := 2
## réglages du style (avant toute baisse), relevés par `capture`
static var base := {}
static var host: Node = null

static func load_saved(test: bool) -> void:
	level = 2
	if not test:
		var cf := ConfigFile.new()
		if cf.load(FILE) == OK:
			level = clampi(int(cf.get_value("video", "qualite", 2)), 0, 2)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qualite="):
			level = clampi(int(a.substr(10)), 0, 2)

static func save() -> void:
	var cf := ConfigFile.new()
	cf.load(FILE)
	cf.set_value("video", "qualite", level)
	cf.save(FILE)

## À appeler une fois le style posé (Style.setup) : retient ses réglages, puis applique le niveau.
static func capture(n: Node, env: Environment, sun: DirectionalLight3D) -> void:
	host = n
	base = {"env": env, "sun": sun, "ssao": env.ssao_enabled, "split": sun.directional_shadow_mode, "glow": env.glow_enabled}
	apply()

static func apply() -> void:
	if host == null or not is_instance_valid(host) or base.is_empty():
		return
	var vp := host.get_viewport()
	var env: Environment = base.env
	var sun: DirectionalLight3D = base.sun
	vp.msaa_3d = Viewport.MSAA_2X if level == 2 else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if level == 2 else Viewport.SCREEN_SPACE_AA_FXAA
	env.ssao_enabled = base.ssao and level == 2
	env.glow_enabled = base.glow and level > 0
	# végétation : un brin d'herbe sur deux et pas de contour en « Rapide »
	for mi in host.get_tree().get_nodes_in_group("veg_herbe"):
		var mm: MultiMesh = mi.multimesh
		mm.visible_instance_count = mm.instance_count / 2 if level == 0 else -1
	for mi in host.get_tree().get_nodes_in_group("veg_contour"):
		mi.visible = level > 0
	if level == 0:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
		vp.scaling_3d_scale = SCALE_FAST
		vp.fsr_sharpness = 0.3
	else:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = 1.0
	var split: int = base.split
	if level == 0 and split == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS:
		split = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_mode = split
	# taille d'atlas et filtre d'origine : ceux du projet
	var size: int = ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size", 4096)
	var soft: int = ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality", 2)
	RenderingServer.directional_shadow_atlas_set_size(mini(size, 2048) if level == 0 else size, true)
	RenderingServer.directional_soft_shadow_filter_set_quality((mini(soft, RenderingServer.SHADOW_QUALITY_SOFT_LOW) if level == 0 else soft) as RenderingServer.ShadowQuality)

## Niveau suivant (Belle → Équilibrée → Rapide → Belle), appliqué et gardé.
static func cycle() -> void:
	level = (level + 2) % 3
	apply()
	save()

## Nombre de particules météo selon la qualité.
static func particles(n: int) -> int:
	return n if level > 0 else maxi(1, n / 2)
