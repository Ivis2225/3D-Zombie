extends RefCounted

const KIT = "res://3d-project-assets/zombie_kit/weapons/"

const GUNS = "res://3d-project-assets/guns/"
const YAW = {"base": 90.0, "tier1": -90.0, "tier2": 90.0, "final": 0.0}
const TIER_DAMAGE = [1.0, 2.0, 4.0, 8.0]
const TIER_AMMO = [1.0, 1.5, 1.75, 2.0]
const TIER_FIRE_RATE = [1.0, 0.9, 0.82, 0.75]
const UPGRADE_COSTS = [5000, 10000, 20000]
const MAX_TIER = 3
const HOLD_REAR = 0.1
const HOLD_TOP = 0.06

const DATA = {
	"pistol": {
		"tiers": [["Pistol", "base/Pistol_1"], ["Heavy Pistol", "tier1/Pistol"], ["Pulse Pistol", "tier2/Pistol_2"], ["Star Blaster", "final/Pistol"]],
		"length": 0.3,
		"damage": 50.0, "fire_rate": 0.2, "automatic": false, "pellets": 1,
		"hip_spread": 3.0, "aim_spread": 0.0,
		"mag_size": 8, "max_reserve": 80, "reload_time": 1.4, "recoil": Vector2(1.8, 0.4), "drift": 0.0, "kick": 0.06,
	},
	"revolver": {
		"tiers": [["Revolver", "base/Revolver_2"], ["Magnum", "tier1/Revolver"], ["Cyclone", "tier2/Pistol_1"], ["Hand Cannon X", "final/LongPistol_small"]],
		"length": 0.36,
		"damage": 160.0, "fire_rate": 0.45, "automatic": false, "pellets": 1,
		"hip_spread": 3.5, "aim_spread": 0.0,
		"mag_size": 6, "max_reserve": 48, "reload_time": 2.2, "recoil": Vector2(4.0, 0.8), "drift": 0.0, "kick": 0.12,
	},
	"smg": {
		"tiers": [["SMG", "base/SubmachineGun_1"], ["Ripper", "tier1/SMG"], ["Volt SMG", "tier2/SMG_1"], ["Lightning Gun", "final/Lightning_Gun"]],
		"length": 0.48,
		"damage": 40.0, "fire_rate": 0.075, "automatic": true, "pellets": 1,
		"hip_spread": 5.0, "aim_spread": 1.0,
		"mag_size": 30, "max_reserve": 180, "reload_time": 2.0, "recoil": Vector2(0.55, 0.7), "drift": 0.0, "kick": 0.03,
	},
	"shotgun": {
		"tiers": [["Shotgun", "base/Shotgun_1"], ["Trench Gun", "tier1/Shotgun"], ["Breacher", "tier2/AR_5"], ["Dragon's Roar", "final/LongPistol"]],
		"length": 0.75,
		"damage": 55.0, "fire_rate": 0.7, "automatic": false, "pellets": 9,
		"hip_spread": 6.0, "aim_spread": 3.5,
		"mag_size": 6, "max_reserve": 36, "reload_time": 2.5, "recoil": Vector2(6.0, 1.2), "drift": 0.0, "kick": 0.16,
	},
	"rifle": {
		"tiers": [["Assault Rifle", "base/AssaultRifle_1"], ["AK", "tier1/AK"], ["Pulse Rifle", "tier2/AR_1"], ["Annihilator", "final/Rifle"]],
		"length": 0.75,
		"damage": 90.0, "fire_rate": 0.11, "automatic": true, "pellets": 1,
		"hip_spread": 3.0, "aim_spread": 0.0,
		"mag_size": 30, "max_reserve": 150, "reload_time": 2.3, "recoil": Vector2(0.9, 0.3), "drift": 0.25, "kick": 0.045,
	},
	"sniper": {
		"tiers": [["Sniper", "base/SniperRifle_1"], ["Marksman", "tier1/Sniper"], ["Rail Sniper", "tier2/Sniper_1"], ["Void Lance", "final/Sniper_rifle"]],
		"length": 0.95,
		"damage": 450.0, "fire_rate": 1.1, "automatic": false, "pellets": 1,
		"hip_spread": 8.0, "aim_spread": 0.0, "aim_fov": 25.0,
		"mag_size": 5, "max_reserve": 30, "reload_time": 2.8, "recoil": Vector2(7.0, 1.0), "drift": 0.0, "kick": 0.2,
	},
	"blue_blaster": {
		"tiers": [["Blue Blaster", ""], ["Blue Blaster II", ""], ["Blue Blaster III", ""], ["Blue Blaster MAX", ""]],
		"length": 0.4,
		"damage": 1000.0, "fire_rate": 0.06, "automatic": true, "pellets": 3,
		"hip_spread": 2.0, "aim_spread": 0.5,
		"mag_size": 99, "max_reserve": 999, "reload_time": 0.6, "recoil": Vector2.ZERO, "drift": 0.0, "kick": 0.05,
	},
}

const LEGACY_BLUE = "res://3d-project-assets/player/simple_gun/gun_model.glb"

const MELEE = {
	"knife": {"name": "Knife", "model": KIT + "Knife.gltf", "scale": 0.5, "damage": 150.0, "time": 0.45, "range": 2.2, "hits": 1, "arc": 0.4, "stagger": 0.4, "sound": "knife", "style": "slash"},
	"bat": {"name": "Barbed Bat", "model": KIT + "WoodenBat_Barbed.gltf", "scale": 0.45, "damage": 350.0, "time": 0.65, "range": 2.5, "hits": 2, "arc": 0.3, "stagger": 0.8, "sound": "knife", "style": "swing"},
	"saw_bat": {"name": "Saw Bat", "model": KIT + "WoodenBat_Saw.gltf", "scale": 0.45, "damage": 550.0, "time": 0.7, "range": 2.5, "hits": 2, "arc": 0.3, "stagger": 0.8, "sound": "knife", "style": "swing"},
	"axe": {"name": "Axe", "model": KIT + "Axe.gltf", "scale": 0.45, "damage": 900.0, "time": 0.85, "range": 2.4, "hits": 1, "arc": 0.4, "stagger": 1.0, "sound": "knife", "style": "chop"},
	"spear": {"name": "Spear", "model": KIT + "Spear.gltf", "scale": 0.4, "damage": 420.0, "time": 0.6, "range": 3.6, "hits": 3, "arc": 0.85, "stagger": 0.5, "sound": "knife", "style": "stab"},
	"guitar": {"name": "Guitar", "model": KIT + "Guitar.gltf", "scale": 0.4, "damage": 300.0, "time": 0.8, "range": 2.7, "hits": 5, "arc": -0.1, "stagger": 1.5, "sound": "guitar_smash", "style": "swing"},
}

const BOX_POOL = {
	"pistol": 2,
	"revolver": 3,
	"smg": 3,
	"shotgun": 3,
	"rifle": 3,
	"sniper": 2,
	"blue_blaster": 1,
}


static func make_melee_model(id):
	var data = MELEE[id]
	var model = load(data["model"]).instantiate()
	model.scale = Vector3.ONE * data["scale"]
	return model


static func tier_name(id, tier):
	return DATA[id]["tiers"][tier][0]


static func make_model(id, tier = 0):
	var data = DATA[id]
	var root = Node3D.new()
	var path = data["tiers"][tier][1]
	if path == "":
		var legacy = load(LEGACY_BLUE).instantiate()
		legacy.rotation_degrees.y = 180.0
		legacy.scale = Vector3.ONE * 0.5
		root.add_child(legacy)
		root.set_meta("muzzle", Vector3(0.075, 0.05, -0.25))
		if tier > 0:
			var glow = StandardMaterial3D.new()
			glow.albedo_color = Color(0.3, 0.6, 1.0, 0.15 + 0.12 * tier)
			glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glow.emission_enabled = true
			glow.emission = Color(0.3, 0.6, 1.0)
			glow.emission_energy_multiplier = 0.8 * tier
			for part in legacy.find_children("*", "MeshInstance3D", true, false):
				part.material_overlay = glow
		return root
	var mesh = load(GUNS + path + ".obj")
	var body = MeshInstance3D.new()
	body.mesh = mesh
	var turn = Basis(Vector3.UP, deg_to_rad(YAW[path.get_slice("/", 0)]))
	var box = Transform3D(turn, Vector3.ZERO) * mesh.get_aabb()
	var size = data["length"] / max(box.size.z, 0.001)
	var center = box.get_center()
	body.transform = Transform3D(turn.scaled(Vector3.ONE * size), Vector3(-center.x * size, HOLD_TOP - box.end.y * size, HOLD_REAR - box.end.z * size))
	root.add_child(body)
	root.set_meta("muzzle", Vector3(0.0, HOLD_TOP - box.size.y * size * 0.25, HOLD_REAR - box.size.z * size))
	return root


static func make_display_model(id, tier = 0):
	var root = make_model(id, tier)
	if DATA[id]["tiers"][tier][1] != "":
		var body = root.get_child(0)
		body.position.z -= HOLD_REAR - DATA[id]["length"] / 2.0
	return root


static func roll_box():
	var total = 0
	for id in BOX_POOL:
		total += BOX_POOL[id]
	var pick = randi() % total
	for id in BOX_POOL:
		pick -= BOX_POOL[id]
		if pick < 0:
			return id
	return "pistol"
