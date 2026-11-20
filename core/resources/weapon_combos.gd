class_name WeaponCombos
## Default combo of each weapon type (used when a weapon file sets no
## combo_steps). Each entry: one hit's differences from the base swing.
## Animations: art/sprites/player/attack_<weapon>_<n>.png (tools/gen_combo_anims.py).


## [duration, lunge, hitbox scale, hitbox shift, knockback, active start, active end, shots, pierce+, speed]
const TABLE := {
	WeaponData.WeaponType.LONGSWORD: [
		[1.0, 1.0, Vector2(1, 1), Vector2.ZERO, 1.0],                       # diagonal slash
		[0.95, 0.6, Vector2(1.1, 1.2), Vector2.ZERO, 1.0],                  # back-slash
		[1.35, 1.8, Vector2(1.4, 1.3), Vector2(6, 0), 1.6, 0.35, 0.65],     # lunging finisher
	],
	WeaponData.WeaponType.SWORD_SHIELD: [
		[1.0, 1.0, Vector2(1, 1), Vector2.ZERO, 1.0],                       # slash
		[0.9, 1.6, Vector2(0.8, 1.2), Vector2(-4, 0), 2.0],                 # shield bash
		[1.2, 0.8, Vector2(1.2, 1.6), Vector2(2, -6), 1.4],                 # rising slash
	],
	WeaponData.WeaponType.SPEAR: [
		[1.0, 1.0, Vector2(1, 1), Vector2.ZERO, 1.0],                       # thrust
		[0.8, 0.5, Vector2(1.15, 1), Vector2(3, 0), 1.0],                   # quick thrust
		[1.3, 2.2, Vector2(1.35, 1.6), Vector2(8, 0), 1.8],                 # charging thrust
	],
	WeaponData.WeaponType.HAMMER: [
		[1.0, 1.0, Vector2(1, 1), Vector2.ZERO, 1.0],                       # side swing
		[1.05, 0.8, Vector2(1, 1.3), Vector2(2, -4), 1.2],                  # overhead
		[1.3, 0.5, Vector2(1.6, 1.0), Vector2(6, 4), 1.5, 0.55, 0.75],      # ground slam
	],
	WeaponData.WeaponType.BOW: [
		[1.0, 0.0, Vector2(1, 1), Vector2.ZERO, 1.0],                       # shot
		[0.75, 0.0, Vector2(1, 1), Vector2.ZERO, 1.0],                      # quick shot
		[1.4, 0.0, Vector2(1, 1), Vector2.ZERO, 1.0, -1.0, -1.0, 1, 3, 1.35],  # piercing power shot
	],
	WeaponData.WeaponType.STAFF: [
		[1.0, 0.0, Vector2(1, 1), Vector2.ZERO, 1.0],                       # orb
		[0.85, 0.0, Vector2(1, 1), Vector2.ZERO, 1.0],                      # orb
		[1.35, 0.0, Vector2(1, 1), Vector2.ZERO, 1.0, -1.0, -1.0, 3, 0, 1.0],  # triple burst
	],
	WeaponData.WeaponType.GREAT_SHIELD: [
		[1.0, 1.0, Vector2(1, 1), Vector2.ZERO, 1.0],                       # bash
		[0.9, 1.5, Vector2(1.1, 1.1), Vector2.ZERO, 1.3],                   # second bash
		[1.4, 2.0, Vector2(1.8, 1.1), Vector2(6, 0), 2.0],                  # charging slam
	],
	WeaponData.WeaponType.GAUNTLET: [
		[1.0, 1.0, Vector2(1, 1), Vector2.ZERO, 1.0],                       # jab
		[0.9, 1.0, Vector2(1, 1), Vector2.ZERO, 1.0],                       # jab
		[1.1, 1.5, Vector2(1.3, 1.2), Vector2.ZERO, 1.3],                   # hook
		[1.5, 2.5, Vector2(1.2, 1.8), Vector2(2, -6), 2.0],                 # uppercut
	],
}

static var _cache := {}


static func step(type: int, n: int) -> ComboStep:
	var key := type * 10 + n
	if _cache.has(key):
		return _cache[key]
	var rows: Array = TABLE.get(type, [])
	var s := ComboStep.new()
	if n >= 1 and n <= rows.size():
		var r: Array = rows[n - 1]
		s.duration_mult = r[0]
		s.lunge_mult = r[1]
		s.hitbox_scale = r[2]
		s.hitbox_shift = r[3]
		s.knockback_mult = r[4]
		if r.size() > 6:
			s.active_start = r[5]
			s.active_end = r[6]
		if r.size() > 9:
			s.projectile_count = r[7]
			s.projectile_pierce_bonus = r[8]
			s.projectile_speed_mult = r[9]
	_cache[key] = s
	return s
