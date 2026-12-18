extends RefCounted

const RIFLE := {
	"id": "rifle",
	"name": "Fuzil",
	"slot": "primary",
	"price": 2900,
	"kill_reward": 300,
	"magazine": 30,
	"reserve": 90,
	"fire_interval": 0.1,
	"reload_time": 2.4,
	"damage": 30.0,
	"max_range": 150.0,
	"spread_base": 0.003,
	"spread_per_shot": 0.0035,
	"spread_max": 0.035,
	"spread_recovery": 0.18,
	"spread_move": 0.04,
	"recoil_kick": 0.0,
	"spray_reset": 0.35,
	"spray": [
		Vector2(0, 0), Vector2(0.35, 0), Vector2(0.5, 0.05), Vector2(0.6, -0.05), Vector2(0.7, 0.05),
		Vector2(0.75, 0), Vector2(0.7, -0.1), Vector2(0.6, -0.15), Vector2(0.5, -0.2), Vector2(0.35, -0.35),
		Vector2(0.2, -0.45), Vector2(0.1, -0.5), Vector2(0.05, -0.45), Vector2(0.05, -0.3), Vector2(0, 0.2),
		Vector2(0.05, 0.5), Vector2(0, 0.6), Vector2(0.05, 0.65), Vector2(0, 0.55), Vector2(0.05, 0.4),
		Vector2(0, 0.1), Vector2(0.05, -0.3), Vector2(0, -0.5), Vector2(0.05, -0.5), Vector2(0, -0.4),
		Vector2(0.05, -0.2), Vector2(0, 0.2), Vector2(0.05, 0.35), Vector2(0, 0.3), Vector2(0, 0.2),
	],
}

const SNIPER := {
	"id": "sniper",
	"name": "Fuzil de precisão",
	"slot": "primary",
	"price": 4600,
	"kill_reward": 100,
	"magazine": 5,
	"reserve": 20,
	"fire_interval": 1.4,
	"reload_time": 3.4,
	"damage": 115.0,
	"max_range": 250.0,
	"spread_base": 0.0006,
	"spread_per_shot": 0.0,
	"spread_max": 0.0,
	"spread_recovery": 1.0,
	"spread_move": 0.09,
	"recoil_kick": 3.5,
	"semi_auto": true,
	"unscoped_spread": 0.08,
	"scope_fov": 22.0,
	"speed_factor": 0.85,
}

const PISTOL := {
	"id": "pistol",
	"name": "Pistola",
	"slot": "secondary",
	"price": 0,
	"kill_reward": 300,
	"magazine": 12,
	"reserve": 36,
	"fire_interval": 0.15,
	"reload_time": 2.0,
	"damage": 26.0,
	"max_range": 120.0,
	"spread_base": 0.004,
	"spread_per_shot": 0.012,
	"spread_max": 0.05,
	"spread_recovery": 0.25,
	"spread_move": 0.025,
	"recoil_kick": 0.0,
	"semi_auto": true,
	"spray_reset": 0.4,
	"spray": [
		Vector2(0, 0), Vector2(0.9, 0.15), Vector2(1.0, -0.2), Vector2(1.0, 0.25), Vector2(0.9, -0.25), Vector2(0.8, 0.3),
		Vector2(0.7, -0.3), Vector2(0.6, 0.3), Vector2(0.5, -0.3), Vector2(0.5, 0.3), Vector2(0.4, -0.3), Vector2(0.4, 0.3),
	],
}

const HE := {
	"id": "he",
	"name": "Granada explosiva",
	"slot": "grenade",
	"price": 300,
	"kill_reward": 300,
	"max_carry": 1,
	"fuse": 1.6,
	"radius": 8.0,
	"damage": 98.0,
}

const FLASH := {
	"id": "flash",
	"name": "Granada de luz",
	"slot": "grenade",
	"price": 200,
	"kill_reward": 300,
	"max_carry": 2,
	"fuse": 1.4,
	"radius": 24.0,
	"blind_max": 3.5,
}

const ALL := {"rifle": RIFLE, "sniper": SNIPER, "pistol": PISTOL, "he": HE, "flash": FLASH}
const SHOP := ["rifle", "sniper", "he", "flash"]
const GRENADES := ["he", "flash"]
