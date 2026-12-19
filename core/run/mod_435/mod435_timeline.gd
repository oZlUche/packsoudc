## MOD-435：战斗对白的选句时机与间隔。独立从完整事件记录重建每个候选时刻：
## 候选键（含细分键）、出现时刻、说了哪句，或略过原因（已说 / 间隔内 / 局中条数用尽 / 通用句已用 / 无句）。
## 血量档位用整数交叉相乘判定（不经浮点）；间隔用定点时间比较。与 BarkScript.plan 逐条对照，记首个差异。
## 纯读：不写战后记忆、不碰战斗随机。
class_name Mod435Timeline
extends RefCounted

const K := preload("res://core/run/mod_435/mod435_keys.gd")
const B := preload("res://core/battle/barks/bark_script.gd")


## 一条事件的候选：{key, narrow, ending}；没有候选 key 为空。[param hp] 两侧 [cur, max] 会被就地更新
static func candidate(e: BattleEvent, hp: Array, debuffs: Dictionary, memory: Dictionary) -> Dictionary:
	var out := {"key": "", "narrow": "", "ending": false}
	var p := e.payload
	match e.name:
		BattleEvent.BATTLE_START:
			out["key"] = String(B.OPEN)
			if not memory.is_empty():
				var won := bool(memory.get("won", false))
				out["key"] = String(B.OPEN_WON if won else B.OPEN_LOST)
				if not won and String(memory.get("by", "")) != "":
					out["narrow"] = "%s:%s" % [B.OPEN_LOST, memory["by"]]
		BattleEvent.RESOURCE_CHANGED:
			var res := String(p.get("key", ""))
			var mx := int(p.get("max", 0))
			var cur := int(p.get("current", 0))
			if res == String(BattleStats.RES_HP) and mx > 0 and (e.side == B.PLAYER or e.side == B.SPEAKER):
				var was: Array = hp[e.side]
				hp[e.side] = [cur, mx]
				if cur > 0:
					if e.side == B.SPEAKER:
						if _at_or_below(cur, mx, 1, 4) and not _at_or_below(int(was[0]), int(was[1]), 1, 4):
							out["key"] = String(B.HP_LOW)
						elif _at_or_below(cur, mx, 1, 2) and not _at_or_below(int(was[0]), int(was[1]), 1, 2):
							out["key"] = String(B.HP_HALF)
					elif _at_or_below(cur, mx, 3, 10) and not _at_or_below(int(was[0]), int(was[1]), 3, 10):
						out["key"] = String(B.FOE_LOW)
			elif res == String(BattleStats.RES_ARMOR) and e.side == B.SPEAKER and mx > 0 and cur <= 0 and int(p.get("delta", 0)) < 0:
				out["key"] = String(B.ARMOR_BREAK)
		BattleEvent.STATUS_STACKED:
			var bd: BuffDef = debuffs.get(StringName(String(p.get("buff", ""))), null)
			if e.side == B.SPEAKER and int(p.get("delta", 0)) > 0 and bd != null and bd.is_debuff:
				out["key"] = String(B.STATUS)
				out["narrow"] = "%s:%s" % [B.STATUS, p["buff"]]
		BattleEvent.EFFECT_RESOLVED:
			if e.side == B.SPEAKER and String(p.get("effect", "")) == ReactionResolver.EFFECT:
				out["key"] = String(B.REACTION)
				out["narrow"] = "%s:%s" % [B.REACTION, p.get("reaction", "")]
		BattleEvent.DIED:
			if e.side == B.SPEAKER:
				out["key"] = String(B.LOSE)
			elif e.side == B.PLAYER:
				out["key"] = String(B.WIN)
			out["ending"] = true
	return out


## cur / mx <= a / b（整数交叉相乘）
static func _at_or_below(cur: int, mx: int, a: int, b: int) -> bool:
	return cur * b <= mx * a


static func _weak(hp: Array) -> bool:
	var s: Array = hp[B.SPEAKER]
	return _at_or_below(int(s[0]), int(s[1]), 1, 2)


## 重建：{said: [{idx, time（定点）, key, text}], rows: [{idx, time, key, narrow, why, text}]}
static func walk(events: Array, def: BarkDef, debuffs: Dictionary = {}, memory: Dictionary = {}, p_seed: int = 0, max_mid: int = B.MAX_MID) -> Dictionary:
	var said: Array = []
	var rows: Array = []
	if def == null:
		return {"said": said, "rows": rows}
	var used := {}
	var last: Variant = null
	var mid := 0
	var hp := [[1, 1], [1, 1]]
	var gap := StatMath.from_float(B.GAP)
	for i in events.size():
		var e: BattleEvent = events[i]
		if e == null:
			continue
		var c := candidate(e, hp, debuffs, memory)
		var key := String(c["key"])
		if key == "":
			continue
		var narrow := String(c["narrow"])
		var opening := e.name == BattleEvent.BATTLE_START
		var free := opening or bool(c["ending"])
		var row := {"idx": i, "time": e.time, "key": key, "narrow": narrow, "why": "", "text": ""}
		rows.append(row)
		var slot := narrow if narrow != "" else key
		if used.has(slot) or (narrow == "" and used.has(key)):
			row["why"] = "dup"
			continue
		if not free and last != null and e.time - int(last) < gap:
			row["why"] = "gap"
			continue
		if not free and mid >= max_mid:
			row["why"] = "budget"
			continue
		var state := BarkLine.WEAK if _weak(hp) else BarkLine.STRONG
		var pool: Array[BarkLine] = []
		if narrow != "":
			pool = def.lines_for(StringName(narrow), state)
		if pool.is_empty():
			if narrow != "" and used.has(key):
				row["why"] = "general_used"
				continue
			slot = key
			pool = def.lines_for(StringName(key), state)
		if pool.is_empty() and (key == String(B.OPEN_WON) or key == String(B.OPEN_LOST)):
			pool = def.lines_for(B.OPEN, state)
		if pool.is_empty():
			row["why"] = "no_line"
			continue
		var line := pool[absi(hash("%d|%s" % [p_seed, slot])) % pool.size()]
		used[slot] = true
		if narrow != "":
			used[narrow] = true
		if not free:
			mid += 1
		last = e.time
		row["why"] = "said"
		row["key"] = slot
		row["text"] = line.text
		said.append({"idx": i, "time": e.time, "key": slot, "text": line.text})
	return {"said": said, "rows": rows}


## 宿主的计划化成可比的行 [time（定点）, key, text]
static func host_rows(plan: Array[Dictionary]) -> Array:
	return plan.map(func(p: Dictionary) -> Array: return [StatMath.from_float(float(p["time"])), String(p["key"]), (p["line"] as BarkLine).text])


## 首个差异：{at（-1 = 一致）, host, mine}
static func first_diff(plan: Array[Dictionary], mine: Dictionary) -> Dictionary:
	var h := host_rows(plan)
	var m: Array = (mine["said"] as Array).map(func(s: Dictionary) -> Array: return [int(s["time"]), String(s["key"]), String(s["text"])])
	for i in maxi(h.size(), m.size()):
		var a: Variant = h[i] if i < h.size() else null
		var b: Variant = m[i] if i < m.size() else null
		if a != b:
			return {"at": i, "host": a, "mine": b}
	return {"at": -1, "host": null, "mine": null}


## 明细：开关关了只给开关结果
static func detail(events: Array, def: BarkDef, debuffs: Dictionary = {}, memory: Dictionary = {}, p_seed: int = 0, max_mid: int = B.MAX_MID, raw: Variant = {}) -> Dictionary:
	var k := K.resolve(raw)
	if not bool(k["on"]):
		return k
	var out := walk(events, def, debuffs, memory, p_seed, max_mid)
	var typed: Array[BattleEvent] = []
	typed.assign(events)
	out["diff"] = first_diff(B.plan(typed, def, debuffs, memory, p_seed, max_mid), out)
	out.merge(k)
	return out
