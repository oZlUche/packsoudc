## MOD-275 宿主接点。存开关与两本账（"mod275" = {cfg, holds, drops}）；持有结果本身仍在对手内容的 red_hold 里（原样）。
class_name Mod275Run
extends RefCounted

const KEY := "mod275"

const HOST_POINTS := [
	{"at": "core/run/red_sources.gd arm / roll_drop / hold_chance / drop_chance / class_of / lesser_classes", "use": "只读照用：持有与掉落本身一行不改"},
	{"at": "core/run/run_state.gd hooks red_hold（node_events._battle_at 只在 core 调）", "use": "接线时换成 Mod275Lesser.arm(content, run, rng, &\"core\", fight)"},
	{"at": "core/run/hunters/hunter_system.gd fight 里的 RedSources.arm", "use": "接线时换成 Mod275Lesser.arm(content, run, rng, &\"hunter\", fight)"},
	{"at": "core/run/run_state.gd hooks red_drop（node_events._settle_won 在普通池 DropResolver.roll 之后）", "use": "接线时换成 Mod275Lesser.drop(content, run, rng, rolled, fight)"},
	{"at": "save / load", "use": "Mod275Run.save / restore（开关 + 两本账）"},
]


static func save(l: Mod275Lesser) -> Dictionary:
	return {KEY: {"cfg": l.cfg.to_dict(), "holds": l.holds.duplicate(true), "drops": l.drops.duplicate(true)}}


static func restore(d: Dictionary) -> Mod275Lesser:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod275Lesser.new(Mod275Config.from({}))
	var l := Mod275Lesser.new(Mod275Config.from(m["cfg"]))
	var h: Variant = (m as Dictionary).get("holds")
	if h is Dictionary:
		for k in h:
			var row: Variant = h[k]
			if row is Dictionary:
				l.holds[String(k)] = {"kind": String(row.get("kind", "")), "held": String(row.get("held", "")), "why": String(row.get("why", "")),
					"swapped": String(row.get("swapped", "")), "removed": (row.get("removed", []) as Array).duplicate() if row.get("removed", []) is Array else [],
					"rearranged": bool(row.get("rearranged", false))}
	var dr: Variant = (m as Dictionary).get("drops")
	if dr is Dictionary:
		for k in dr:
			var row: Variant = dr[k]
			if row is Dictionary:
				l.drops[String(k)] = {"held": String(row.get("held", "")), "dropped": bool(row.get("dropped", false)), "why": String(row.get("why", ""))}
	return l
