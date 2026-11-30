## 423: turns a finished battle log into the list of lines the opponent says, and when.
## Pure function of (log, lines, memory, seed): the same battle always reads the same, a replay or a seek needs no state.
class_name BarkScript
extends RefCounted

const OPEN := &"open"
## the speaker beat the player last time / lost last time (`open_lost:<by>` narrows it to what beat it)
const OPEN_WON := &"open_won"
const OPEN_LOST := &"open_lost"
## first debuff landing on the speaker (`status:<buff id>` narrows)
const STATUS := &"status"
## a reaction went off on the speaker (`reaction:<reaction id>` narrows)
const REACTION := &"reaction"
const ARMOR_BREAK := &"armor_break"
const HP_HALF := &"hp_half"
const HP_LOW := &"hp_low"
## the player is nearly down
const FOE_LOW := &"foe_low"
const WIN := &"win"
const LOSE := &"lose"
const KEYS: Array[StringName] = [OPEN, OPEN_WON, OPEN_LOST, STATUS, REACTION, ARMOR_BREAK, HP_HALF, HP_LOW, FOE_LOW, WIN, LOSE]

## battle seconds between two lines (opening and ending lines ignore it)
const GAP := 4.0
## lines in the middle of one battle, at most (hunters and bosses; [method BarkDef.mid_lines] gives smaller fights fewer)
const MAX_MID := 5
const LOW := 0.25
const FOE_LOW_AT := 0.3

const SPEAKER := 1
const PLAYER := 0


## base key of a narrowed key (`status:poison` -> `status`)
static func base_of(key: StringName) -> StringName:
	var s := String(key)
	var i := s.find(":")
	return StringName(s.substr(0, i)) if i >= 0 else key


static func valid_key(key: StringName) -> bool:
	var base := base_of(key)
	if not KEYS.has(base):
		return false
	return base == key or base in [STATUS, REACTION, OPEN_LOST]


## [param memory]: what the speaker remembers of the last fight ([method remember]); empty = first meeting.
## [param debuffs]: buff id -> [BuffDef] (only debuffs make it talk). Returns [{time: float seconds, key, line: BarkLine}] in order.
static func plan(events: Array[BattleEvent], def: BarkDef, debuffs: Dictionary = {}, memory: Dictionary = {}, p_seed: int = 0, max_mid: int = MAX_MID) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if def == null:
		return out
	var said := {}
	var last := -INF
	var mid := 0
	var hp := [1.0, 1.0]
	for e in events:
		if e == null:
			continue
		var t := StatMath.to_float(e.time)
		var key := &""
		var narrow := &""
		var ending := false
		match e.name:
			BattleEvent.BATTLE_START:
				key = OPEN
				if not memory.is_empty():
					key = OPEN_WON if bool(memory.get("won", false)) else OPEN_LOST
					if key == OPEN_LOST and String(memory.get("by", "")) != "":
						narrow = StringName("%s:%s" % [OPEN_LOST, memory["by"]])
			BattleEvent.RESOURCE_CHANGED:
				var res := String(e.get_name(&"key"))
				var mx := e.get_int(&"max")
				var cur := e.get_int(&"current")
				if res == String(BattleStats.RES_HP) and mx > 0 and e.side in [PLAYER, SPEAKER]:
					var before: float = hp[e.side]
					var now := float(cur) / float(mx)
					hp[e.side] = now
					if e.side == SPEAKER:
						if now <= LOW and before > LOW and now > 0.0:
							key = HP_LOW
						elif now <= 0.5 and before > 0.5 and now > 0.0:
							key = HP_HALF
					elif now <= FOE_LOW_AT and before > FOE_LOW_AT and now > 0.0:
						key = FOE_LOW
				elif res == "armor" and e.side == SPEAKER and mx > 0 and cur <= 0 and e.get_int(&"delta") < 0:
					key = ARMOR_BREAK
			BattleEvent.STATUS_STACKED:
				var buff := e.get_name(&"buff")
				var bd: BuffDef = debuffs.get(buff, null)
				if e.side == SPEAKER and e.get_int(&"delta") > 0 and bd != null and bd.is_debuff:
					key = STATUS
					narrow = StringName("%s:%s" % [STATUS, buff])
			BattleEvent.EFFECT_RESOLVED:
				if e.side == SPEAKER and String(e.payload.get("effect", "")) == ReactionResolver.EFFECT:
					key = REACTION
					narrow = StringName("%s:%s" % [REACTION, e.get_name(&"reaction")])
			BattleEvent.DIED:
				if e.side == SPEAKER:
					key = LOSE
				elif e.side == PLAYER:
					key = WIN
				ending = true
		if key == &"":
			continue
		var opening := e.name == BattleEvent.BATTLE_START
		var slot := narrow if narrow != &"" else key
		if said.has(slot) or (said.has(key) and narrow == &""):
			continue
		if not opening and not ending and (t - last < GAP or mid >= max_mid):
			continue
		var state := BarkLine.WEAK if float(hp[SPEAKER]) <= 0.5 else BarkLine.STRONG
		var pool: Array[BarkLine] = def.lines_for(narrow, state) if narrow != &"" else ([] as Array[BarkLine])
		if pool.is_empty():
			if narrow != &"" and said.has(key):
				continue     # the general line for this moment was already used
			pool = def.lines_for(key, state)
			slot = key
		if pool.is_empty() and key in [OPEN_WON, OPEN_LOST]:
			pool = def.lines_for(OPEN, state)
		if pool.is_empty():
			continue
		var line := pool[absi(hash("%d|%s" % [p_seed, slot])) % pool.size()]
		said[slot] = true
		if narrow != &"":
			said[narrow] = true
		if not opening and not ending:
			mid += 1
		last = t
		out.append({"time": t, "key": slot, "line": line})
	return out


## What the speaker remembers of this fight: who won, and what the player did most of the hurting with
## (a reaction id, else the debuff the player stacked most, else the damage type that dealt most). Goes into [member MetaState.bark_memory].
static func remember(events: Array[BattleEvent], player_won: bool, debuffs: Dictionary = {}) -> Dictionary:
	var reactions := {}
	var stacks := {}
	var dmg := {}
	for e in events:
		if e == null or e.side != SPEAKER:
			continue
		match e.name:
			BattleEvent.EFFECT_RESOLVED:
				if String(e.payload.get("effect", "")) == ReactionResolver.EFFECT:
					var r := String(e.get_name(&"reaction"))
					reactions[r] = int(reactions.get(r, 0)) + 1
			BattleEvent.STATUS_STACKED:
				var b := e.get_name(&"buff")
				var bd: BuffDef = debuffs.get(b, null)
				if bd != null and bd.is_debuff and e.get_int(&"delta") > 0:
					stacks[String(b)] = int(stacks.get(String(b), 0)) + e.get_int(&"delta")
			BattleEvent.DAMAGE:
				var ty := String(e.get_name(&"type"))
				dmg[ty] = int(dmg.get(ty, 0)) + absi(e.get_int(&"amount"))
	var by := _top(reactions)
	if by == "":
		by = _top(stacks)
	if by == "":
		by = _top(dmg)
	return {"won": not player_won, "by": by if player_won else ""}


static func _top(table: Dictionary) -> String:
	var best := ""
	var keys := table.keys()
	keys.sort()
	for k in keys:
		if best == "" or int(table[k]) > int(table[best]):
			best = String(k)
	return best
