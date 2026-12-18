## MOD-152：只读导出（不进存档）：每场两项的开启与写入状态
class_name Mod152Run
extends RefCounted

const KEY := "mod152"


static func dump(o: Mod152Output) -> Dictionary:
	if o == null:
		return {KEY: {}}
	var rows: Array = []
	var fights: Array = o.book.keys()
	fights.sort()
	for fight in fights:
		var e: Dictionary = o.book[fight]
		rows.append({"save": e["save"], "run": e["run"], "fight": fight, "stats": o.state_of(fight, Mod152Output.STATS),
			"replay": o.state_of(fight, Mod152Output.REPLAY), "again": int(e.get("again", 0))})
	return {KEY: {"rows": rows}}
