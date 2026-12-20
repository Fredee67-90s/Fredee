class_name Arsenal
extends RefCounted
##
## The weapon table. Everything the player and enemies can carry.
##

static func all() -> Array[WeaponData]:
	return [pistol(), machine_pistol(), shotgun(), carbine()]


static func pistol() -> WeaponData:
	var w := WeaponData.new()
	w.id = "pistol"
	w.display_name = "P-9 Sidearm"
	w.mag_size = 15
	w.reserve = 120
	w.damage = 26.0
	w.rpm = 400.0
	w.automatic = false
	w.spread_deg = 1.2
	w.recoil = 2.0
	w.reload_time = 1.25
	w.dual_capable = true
	w.animation_prefix = "pistol"
	return w


static func machine_pistol() -> WeaponData:
	var w := WeaponData.new()
	w.id = "machine_pistol"
	w.display_name = "VK Machine Pistol"
	w.mag_size = 30
	w.reserve = 180
	w.damage = 14.0
	w.rpm = 900.0
	w.automatic = true
	w.spread_deg = 2.6
	w.spread_moving = 5.0
	w.recoil = 1.2
	w.reload_time = 1.6
	w.dual_capable = true
	w.shake = 0.7
	w.animation_prefix = "smg"
	return w


static func shotgun() -> WeaponData:
	var w := WeaponData.new()
	w.id = "shotgun"
	w.display_name = "Breacher 12"
	w.mag_size = 6
	w.reserve = 36
	w.damage = 13.0
	w.pellets = 8
	w.rpm = 90.0
	w.automatic = false
	w.spread_deg = 7.0
	w.spread_moving = 10.0
	w.recoil = 6.0
	w.reload_time = 2.3
	w.range_px = 620.0
	w.dual_capable = false
	w.shake = 2.6
	w.animation_prefix = "shotgun"
	return w


static func carbine() -> WeaponData:
	var w := WeaponData.new()
	w.id = "carbine"
	w.display_name = "MR Carbine"
	w.mag_size = 24
	w.reserve = 144
	w.damage = 21.0
	w.rpm = 640.0
	w.automatic = true
	w.spread_deg = 1.8
	w.spread_moving = 4.2
	w.recoil = 1.8
	w.reload_time = 1.9
	w.dual_capable = false
	w.shake = 1.3
	w.animation_prefix = "rifle"
	return w
