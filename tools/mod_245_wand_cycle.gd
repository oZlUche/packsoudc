## MOD-245：法杖轮读逐下对照（真实魔法杖 + 火 / 冰晶石，两种摆法各两轮以上；空杖、一颗、寒冷、未命中合计）。
##
##     godot --headless --path . --script res://tools/mod_245_wand_cycle.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/battle/test_mod_245_cycle.gd")
const H := preload("res://tests/battle/test_effect_system.gd")


func _sec(v: int) -> String:
	return "%.2f" % StatMath.to_float(v)


func _mark(r: Dictionary) -> String:
	var bits: PackedStringArray = []
	if r["reaction"] != null:
		bits.append("反应 %s（%s→%s %d 层）" % [r["reaction"]["reaction"], r["reaction"]["present"], r["reaction"]["incoming"], int(r["reaction"]["stacks"])])
	if r["mark"] != null:
		bits.append("%s +%d" % [r["mark"]["buff"], int(r["mark"]["delta"])])
	return "；".join(bits) if not bits.is_empty() else "—"


func _shots(title: String, db: ItemDatabase, left: StringName, right: StringName) -> Array[String]:
	var b := T._board(db, left, right)
	var r := T._run(b["board"], b["staff"])
	var p: Dictionary = r["plan"]
	var out: Array[String] = ["## " + title, "",
		"编译表：%s；一轮 %d 下；单次 %s 秒、总 %s 秒；fed %s" % [" → ".join(p["loaded"].map(func(l: Dictionary) -> String: return "%s(%d)" % [l["id"], int(l["uid"])])),
			int(p["steps"]), _sec(int(p["step_cd"])), _sec(int(p["total_cd"])), str(p["fed"])], "",
		"| 轮 | 第几颗 | 时刻 | 晶石 | 这下走的冷却 | 类型 | raw | 打中 | 施印 / 反应 |", "|---|---|---|---|---|---|---|---|---|"]
	for x in r["rows"]:
		var d: Variant = x["damage"]
		out.append("| %d | %d/%d | %s | %s | %s %s | %s | %s | %s | %s |" % [int(x["round"]), int(x["step"]) + 1, int(x["steps"]), _sec(int(x["at"])),
			x["crystal_id"] if String(x["crystal_id"]) != "" else "—", "单次" if x["cd_kind"] == "step" else "总", _sec(int(x["cd"])),
			d["type"] if d != null else "—", str(StatMath.to_float(int(d["raw"]))) if d != null else "—", "是" if Mod245Cycle.landed(x) else "否", _mark(x)])
	out.append("")
	for s in Mod245Cycle.seams(r["rows"]):
		out.append("- 第 %d 轮末下 %s 秒 → 第 %d 轮首下 %s 秒：间隔 %s 秒（%s）；末下施印 %s，首下施印 %s" % [int(s["round"]), _sec(int(s["last_at"])), int(s["round"]) + 1,
			_sec(int(s["first_at"])), _sec(int(s["gap"])), "总冷却" if s["cd_kind"] == "total" else "单次", str(s["last_mark"]["buff"]) if s["last_mark"] != null else "无", str(s["first_mark"]["buff"]) if s["first_mark"] != null else "无"])
	var bad := Mod245Cycle.check(r["rows"], p)
	out.append("- 逐下对账：%s" % ("无差" if bad.is_empty() else ", ".join(bad)))
	out.append("")
	return out


func _sum(name: String, r: Dictionary) -> String:
	var rows: Array = r["rows"]
	var kinds := {}
	for x in rows:
		kinds[x["cd_kind"]] = int(kinds.get(x["cd_kind"], 0)) + 1
	return "| %s | %d | %d | %s | %d | %d | %s |" % [name, rows.size(), int(rows[-1]["round"]) if not rows.is_empty() else 0, str(kinds),
		rows.filter(func(x: Dictionary) -> bool: return Mod245Cycle.landed(x)).size(), rows.filter(func(x: Dictionary) -> bool: return x["mark"] != null).size(),
		"无差" if Mod245Cycle.check(rows, r["plan"]).is_empty() else ", ".join(Mod245Cycle.check(rows, r["plan"]))]


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var db := T._db()
	var out: Array[String] = ["# MOD-245 法杖多轮出手与晶石生效顺序", "",
		"真实魔法杖（3 格，左右各一个装载格）+ 真实晶石，对手 4000 生命、不出手，种子 7，暴击率压 0，6.5 秒。行取原编译 loaded + 原 BattleSim：出手事件的第几颗 / ready_at、这把杖的 DAMAGE（cancelled = 未命中）、同一刻对手身上这颗元素的施加与反应。", ""]
	out.append_array(_shots("摆法 A：左火、右冰", db, &"fire_crystal", &"ice_crystal"))
	out.append_array(_shots("摆法 B：左冰、右火", db, &"ice_crystal", &"fire_crystal"))
	out.append("## 其他情形合计")
	out.append("")
	out.append("| 情形 | 下数 | 轮数 | 冷却种类 | 打中 | 施印 | 对账 |")
	out.append("|---|---|---|---|---|---|---|")
	var e := T._board(db, &"", &"")
	out.append(_sum("空杖（木棍）", T._run(e["board"], e["staff"])))
	var one := T._board(db, &"fire_crystal", &"")
	out.append(_sum("一颗火", T._run(one["board"], one["staff"])))
	var two := T._board(db, &"fire_crystal", &"ice_crystal")
	out.append(_sum("两颗 + 开战前自己寒冷 3", T._run(two["board"], two["staff"], 6.5, 1000.0, [], func(ctx: BattleContext) -> void:
		ApplyStatus.give(RuleContext.create(ctx, ctx.sides[1], null), ctx.sides[0], ContentLibrary.buffs()[&"chill"], 3))))
	var tr_ := OnBeforeDamage.new()
	tr_.direction = DamageTrigger.Direction.TAKEN
	var md := ModifyDamage.new()
	md.cancel = true
	out.append(_sum("两颗、对手每下都取消（未命中）", T._run(two["board"], two["staff"], 6.5, 1000.0, [H._compiled(99, "wall", {}, [H._rule(tr_, Always.new(), [md])])])))
	out.append(_sum("木棍、耐力 13（每下 6，之后跳过）", T._run(e["board"], e["staff"], 6.5, 13.0)))
	out.append("")
	out.append("装着晶石的法杖不耗耐力（原 free_when_loaded），所以跳过只能用木棍看；跳过的那下没有出手事件，不记行、不算命中。fed 每颗一场记一次，与出手几下无关。")
	var text := "\n".join(out) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit()
