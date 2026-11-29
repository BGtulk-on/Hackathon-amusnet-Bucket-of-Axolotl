class_name Blessings
extends RefCounted
## Vesper's blessings: after each level the player picks one of two (BlessingMenu).
## They last for the whole run; a new run (Room 1 starting from full hearts) clears
## them. Level effects are read by the player and the heart HUD; the boss-fight
## effects by the arena (combat/arena/arena.gd _apply_consequences and BlessingPowers).

enum Id {
	VITALITY,        ## +2 hearts.
	REACH,           ## Attack range 125%.
	STILLNESS,       ## Boss fight: every 10 s the world slows for 3 s; -20% damage meanwhile.
	REACH_II,        ## Attack range +30%, -15% damage.
	GOD_MODE,        ## Boss fight, once (V): 10 s of double damage and +2 hearts; then double damage taken.
	ECHO,            ## Boss fight (V): 1-5 falling stones, 20 damage each; costs a heart per use.
	IMMORTAL_FLASH,  ## Invulnerable while dashing.
	BOSS_WEAPON,     ## Steal boss blade: hits deal 75 instead of 50, boss attacks deal half damage; -1 heart and no down attack (C).
}

## The two choices offered after each level (1-4), with their card texts.
const CHOICES: Dictionary[int, Array] = {
	1: [
		[Id.VITALITY, "Vitality", "Two more hearts for the rest of the journey."],
		[Id.REACH, "Long Reach", "Your strikes reach 25% further."],
	],
	2: [
		[Id.STILLNESS, "Stillness", "In the final fight the world slows for 3 s every 10 s. You stay swift, but deal 20% less damage while it lasts."],
		[Id.REACH_II, "Long Reach II", "Your strikes reach 30% further, but deal 15% less damage."],
	],
	3: [
		[Id.GOD_MODE, "God Mode", "Once in the final fight (V): 10 s of double damage and two extra hearts. Afterwards you take double damage."],
		[Id.ECHO, "Echo", "In the final fight (V): the cave shakes and 1 to 5 stones fall on the boss for 20 damage each. Costs a heart every use."],
	],
	4: [
		[Id.IMMORTAL_FLASH, "Immortal Flash", "Nothing can hurt you while you dash."],
		[Id.BOSS_WEAPON, "Boss Weapon", "Steal the boss's blade: your hits deal 75 instead of 50 and boss attacks deal half damage. Lose a heart and down attack (C)."],
	],
}

const BASE_HEARTS: int = 3
## The final boss's health and the damage of one ordinary hit, in the same units.
const BOSS_HEALTH: int = 1000
const BASE_HIT: float = 50.0
const ECHO_STONE_DAMAGE: int = 20

static var _chosen: Array[int] = []
## Speed of the boss-fight world (Stillness lowers it); the player ignores it.
static var world_time_scale: float = 1.0


static func reset() -> void:
	_chosen.clear()
	world_time_scale = 1.0


static func choose(id: Id) -> void:
	if not _chosen.has(id):
		_chosen.append(id)
	if id == Id.VITALITY:
		HeartHud.change_carried_hearts(2)
	elif id == Id.BOSS_WEAPON:
		HeartHud.change_carried_hearts(-1)


static func has(id: Id) -> bool:
	return _chosen.has(id)


static func max_hearts() -> int:
	var hearts: int = BASE_HEARTS
	if has(Id.VITALITY):
		hearts += 2
	if has(Id.BOSS_WEAPON):
		hearts -= 1
	return hearts


## How far strikes reach, relative to normal (Long Reach and Long Reach II stack).
static func reach_scale() -> float:
	var reach: float = 1.0
	if has(Id.REACH):
		reach *= 1.25
	if has(Id.REACH_II):
		reach *= 1.3
	return reach


## Damage of one ordinary hit on the final boss, before timed effects.
static func boss_hit() -> float:
	var hit: float = 75.0 if has(Id.BOSS_WEAPON) else BASE_HIT
	if has(Id.REACH_II):
		hit *= 0.85
	return hit


## The power on V in the final fight, if a level-3 blessing gives one.
static func power() -> int:
	if has(Id.GOD_MODE):
		return Id.GOD_MODE
	if has(Id.ECHO):
		return Id.ECHO
	return -1
