extends RefCounted

var id := ""
var weapon_name := ""
var semi_auto := false
var unscoped_spread := 0.0
var scope_fov := 0.0
var speed_factor := 1.0
var kill_reward := 300
var spray: Array = []
var spray_reset := 0.35
var shot_index := 0
var magazine_size := 30
var reserve_max := 90
var ammo := 30
var reserve := 90
var fire_interval := 0.1
var reload_time := 2.4
var damage := 30.0
var max_range := 150.0
var spread_base := 0.003
var spread_per_shot := 0.007
var spread_max := 0.07
var spread_recovery := 0.18
var spread_move := 0.04
var recoil_kick := 0.9

var cooldown := 0.0
var reload_left := 0.0
var bloom := 0.0
var since_shot := 0.0
const BLOOM_HOLD := 0.2
const CROUCH_SPRAY := 0.6


func configure(def: Dictionary) -> void:
	id = def.id
	weapon_name = def.name
	semi_auto = def.get("semi_auto", false)
	unscoped_spread = def.get("unscoped_spread", 0.0)
	scope_fov = def.get("scope_fov", 0.0)
	speed_factor = def.get("speed_factor", 1.0)
	kill_reward = def.get("kill_reward", 300)
	spray = def.get("spray", [])
	spray_reset = def.get("spray_reset", 0.35)
	magazine_size = def.magazine
	reserve_max = def.reserve
	fire_interval = def.fire_interval
	reload_time = def.reload_time
	damage = def.damage
	max_range = def.max_range
	spread_base = def.spread_base
	spread_per_shot = def.spread_per_shot
	spread_max = def.spread_max
	spread_recovery = def.spread_recovery
	spread_move = def.spread_move
	recoil_kick = def.recoil_kick
	refill()


func refill() -> void:
	ammo = magazine_size
	reserve = reserve_max
	cooldown = 0.0
	reload_left = 0.0
	bloom = 0.0
	shot_index = 0


func tick(dt: float) -> void:
	cooldown = maxf(0.0, cooldown - dt)
	since_shot += dt
	if since_shot > spray_reset:
		shot_index = 0
	if since_shot > BLOOM_HOLD:
		bloom = maxf(0.0, bloom - spread_recovery * dt)
	if reload_left > 0.0:
		reload_left -= dt
		if reload_left <= 0.0:
			reload_left = 0.0
			var taken := mini(magazine_size - ammo, reserve)
			ammo += taken
			reserve -= taken


func is_reloading() -> bool:
	return reload_left > 0.0


func can_fire() -> bool:
	return cooldown <= 0.0 and ammo > 0 and not is_reloading()


func fire() -> bool:
	if not can_fire():
		return false
	ammo -= 1
	cooldown = fire_interval
	if since_shot > spray_reset:
		shot_index = 0
	shot_index += 1
	since_shot = 0.0
	bloom = minf(spread_max, bloom + spread_per_shot)
	return true


func start_reload() -> bool:
	if is_reloading() or ammo == magazine_size or reserve == 0:
		return false
	reload_left = reload_time
	return true


func has_spray() -> bool:
	return not spray.is_empty()


func spray_at(shots: int, crouching: bool = false) -> Vector2:
	var total := Vector2.ZERO
	for i in mini(shots, spray.size()):
		total += spray[i]
	return total * (CROUCH_SPRAY if crouching else 1.0)


func last_shot_spray(crouching: bool = false) -> Vector2:
	return spray_at(shot_index, crouching)


func has_scope() -> bool:
	return scope_fov > 0.0


func spread(moving: float, crouching: bool, airborne: bool, scoped: bool = false) -> float:
	var s := spread_base + bloom + spread_move * clampf(moving, 0.0, 1.0)
	if has_scope() and not scoped:
		s += unscoped_spread
	if airborne:
		s += spread_move * 2.0
	if crouching:
		s *= 0.6
	return s
