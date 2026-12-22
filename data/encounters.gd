class_name Encounters
extends RefCounted
## Pass P2: random encounters, the Undertale way.
## No monster waits in a room. Walking steps a hidden distance counter; when it
## reaches a random threshold a roll decides if a monster of the zone appears.
## The roll uses the zone spawn rate, which drops with the kills in that zone
## (5 readable steps: 100 %, 80 %, 60 %, 40 %, 20 %, then 0 % at the quota).
## Sparing never lowers the rate; only kills do. See docs/ENCOUNTERS.md.

const ZONE_ROOMS := ["ruins", "snowdin", "waterfall", "hotland", "core"]
const ROSTER := {
	"ruins": ["froggit_scared", "whimsun_scared", "moldsmal_scared", "vegetoid_scared", "napstablook_scared"],
	"snowdin": ["snowdrake_scared", "icecap_scared", "lesserdog_scared", "doggo_scared", "dogamy_dogaressa_scared", "greaterdog_scared", "gyftrot_scared"],
	"waterfall": ["aaron_scared", "woshua_scared", "moldbygg_scared", "temmie_scared", "madjick_scared"],
	"hotland": ["vulkin_scared", "tsunderplane_scared", "pyrope_scared", "muffet_scared"],
	"core": ["finalfroggit_scared", "whimsalot_scared", "astigmatism_scared", "knightknight_scared"],
}
## Story rooms, shops, houses and save corridors: no random encounters there.
const NO_ENCOUNTER := [
	"ruins_entrance", "ruins_entry", "ruins_toriel_home", "ruins_toriel_kitchen", "ruins_toriel_room", "ruins_toriel_hall",
	"snowdin_ruins_door", "snowdin_sentry", "snowdin_spaghetti", "snowdin_library_ext", "snowdin_library_int",
	"snowdin_brothers_ext", "snowdin_brothers_int", "snowdin_brothers_kitchen", "snowdin_papyrus_room",
	"snowdin_sans_room", "snowdin_workshop",
	"waterfall_checkpoint", "waterfall_shyren", "waterfall_gerson", "waterfall_music_box", "waterfall_undyne",
	"hotland", "hotland_lab",
	"core", "core_lobby",
]
## The rate has STEPS steps: 100 %, 80 %, 60 %, 40 %, 20 %, then 0 %.
const STEPS := 5
## Walking distance (px) between two rolls; re-rolled after every roll.
const WALK_MIN := 150.0
const WALK_MAX := 300.0
## A monster cannot come back before this many other encounters in the zone.
const RECENT := 3
const NEWHOME_PREFIXES := ["newhome_", "corridor", "throne"]


static func roster(zone: String) -> Array:
	return Array(ROSTER.get(zone, []))


static func quota(zone: String) -> int:
	return roster(zone).size()


## Zone of a room: "" when the room never spawns random encounters.
static func zone_for_room(rid: String) -> String:
	if rid == "" or NO_ENCOUNTER.has(rid):
		return ""
	for p in NEWHOME_PREFIXES:
		if rid.begins_with(p):
			return ""
	if rid.begins_with("ruins_"):
		return "ruins"
	if rid.begins_with("snowdin_"):
		return "snowdin"
	if rid.begins_with("waterfall_"):
		return "waterfall"
	if rid.begins_with("hotland_"):
		return "hotland"
	if rid.begins_with("core"):
		return "core"
	return ""


## Kills needed for a given step in a zone (0 = 100 %, 1 = 80 % ...).
static func kills_for_step(zone: String, step: int) -> int:
	var q := quota(zone)
	if q <= 0:
		return 0
	return int(ceil(float(q) * float(step) / float(STEPS)))


## Step index 0..STEPS (STEPS = 0 %) for a number of kills in the zone.
static func step_of(zone: String, kills: int) -> int:
	var q := quota(zone)
	if q <= 0:
		return STEPS
	if kills >= q:
		return STEPS
	return mini(STEPS, int(floor(float(STEPS) * float(kills) / float(q))))


## Current spawn rate of the zone, 1.0 down to 0.0 by 0.2 steps.
## Reads the global kill counter kept in GameState (persisted in the save).
static func rate(zone: String) -> float:
	if not GameState.encounters_enabled:
		return 0.0
	if roster(zone).is_empty():
		return 0.0
	return 1.0 - float(step_of(zone, GameState.kills_in(zone))) / float(STEPS)


static func rate_percent(zone: String) -> int:
	return int(round(rate(zone) * 100.0))


static func is_cleared(zone: String) -> bool:
	return quota(zone) > 0 and GameState.kills_in(zone) >= quota(zone)


## Pick the monster of the next encounter. `recent` is the list of the last
## monsters met (GameState.enc_recent): a monster does not come back before
## RECENT other encounters.
static func pick(zone: String, rng: RandomNumberGenerator, recent: Array = []) -> String:
	var pool := roster(zone)
	if pool.is_empty():
		return ""
	var kept: Array = []
	for id in pool:
		if not recent.has(id):
			kept.append(id)
	if kept.is_empty():
		kept = pool
	return str(kept[rng.randi() % kept.size()])


static func next_walk(rng: RandomNumberGenerator) -> float:
	return rng.randf_range(WALK_MIN, WALK_MAX)
