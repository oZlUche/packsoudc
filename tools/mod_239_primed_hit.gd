## MOD-239：下一击加成（攒「下一下 +N」）的来源与消耗时点对照（真实小刀 / 阔剑 + 测试探针，原编译 + 原战斗，种子 5，不暴击）。
##
##     godot --headless --path . --script res://tools/mod_239_primed_hit.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/battle/test_mod_239_primed.gd")
const P := preload("res://tests/battle/test_p04_call.gd")


func _rows(name: String, defs: Array, sec: float) -> Array[String]:
	var b := T._board(defs)
	var ctx := T._ctx(b["board"])
	var tap: Mod239Tap = Mod239Primed.fight(ctx, sec)["tap"]
	var out: Array[String] = []
	var sm: Dictionary = Mod239Primed.summary(tap)[0]
	for i in (b["uids"] as Array).size():
		var uid: int = b["uids"][i]
		var s: Dictionary = sm.get(uid, {})
		var raws: PackedStringArray = []
		for r in Mod239Primed.of_item(tap, 0, uid):
			if r["damage"] != null:
				raws.append("%s%d" % ["取" if String(r["kind"]) == "take" else "", StatMath.to_int(int((r["damage"] as Dictionary)["raw"]))])
		out.append("| %s | %d %s | %d | %d | %d | %d | %d | %d | %s | %d |" % [name if i == 0 else "", uid, String((defs[i] as ItemDef).id),
			int(s.get("prime", 0)), int(s.get("repeat", 0)), int(s.get("take", 0)), int(s.get("empty", 0)), int(s.get("other", 0)),
			StatMath.to_int(int(s.get("bonus", 0))), " ".join(raws) if not raws.is_empty() else "—",
			StatMath.to_int(Mod239Primed.peek(ctx.sides[0], uid))])
	return out


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var db := T._db()
	var knife := db.get_def(&"knife")
	var sword := db.get_def(&"broadsword")
	var prime_rule := P._rule(OnItemFired.new(), 0.0, [PrimeNextHit.new()])
	var fixed := DealDamage.new()
	fixed.damage_stat = &""
	fixed.amount = 5.0
	var pure := DealDamage.new()
	pure.pure = true
	var probe_fixed := P._def(&"probe_fixed", [P._rule(OnSchedule.new(), 1.0, [fixed, pure]), prime_rule])
	probe_fixed.combat.base_stats = {"damage": 7.0}
	var twice := P._def(&"probe_twice", [P._rule(OnSchedule.new(), 1.0, [DealDamage.new(), DealDamage.new()]), prime_rule])
	twice.combat.base_stats = {"damage": 7.0}
	var out: Array[String] = ["# MOD-239 下一击加成：来源与消耗时点", "",
		"真实小刀（4 点、0.6 秒）+ 阔剑（13 点、1 秒、其他道具出手时攒「下一下 +2」）；探针各打 7 点。都不暴击，种子 5。行取原编译 + 原 BattleSim.run_context，旁听 item_primed 的变化，按出手那条规则归到件。", "",
		"| 情形 | 件 | 蓄力 | 重复（不叠） | 取用 | 空（没攒着） | 对不上来源 | 取走合计 | 每下 raw（取 = 吃到加成） | 战后攒着 |",
		"|---|---|---|---|---|---|---|---|---|---|"]
	out.append_array(_rows("小刀 + 阔剑 3 秒", [knife, sword], 3.05))
	out.append_array(_rows("两把阔剑 4 秒", [sword, sword], 4.05))
	out.append_array(_rows("固定 + 真实伤害的探针 2 秒", [knife, probe_fixed], 2.05))
	out.append_array(_rows("一下两个从属性取伤害 1 秒", [knife, twice], 1.05))
	out.append("")
	out.append("取用只发生在从属性取伤害、非真实的那一包；同一下的第二包吃不到（原 take_primed 取完清零）。固定伤害 / 真实伤害的探针攒着的一直留到战后。两把阔剑各记各的 uid，互相蓄力不串用。攒着的值不跨场：新开一场从 0 起。")
	var text := "\n".join(out) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit()
