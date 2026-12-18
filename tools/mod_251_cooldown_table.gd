## MOD-251：普通武器出手时间表对照（测试配置武器，原 CooldownCadence + fire_scheduled + BattleSim 推进）。
##
##     godot --headless --path . --script res://tools/mod_251_cooldown_table.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/battle/test_mod_251_cooldown.gd")
const H := preload("res://tests/battle/test_effect_system.gd")


func _sec(v: int) -> String:
	return "%.2f" % StatMath.to_float(v)


func _rows(name: String, rows: Array, chill_pct: float = 0.0) -> Array[String]:
	var out: Array[String] = []
	for r in rows:
		out.append("| %s | %d | %s | %s | %s | %s | %s | ×%s | %s |" % [name, int(r["uid"]), _sec(int(r["due"])), _sec(int(r["at"])), String(r["kind"]),
			_sec(int(r["period"])), _sec(int(r["gap"])), str(StatMath.to_float(int(r["haste"]))),
			"%d → %d" % [int(r["chill_before"]), int(r["chill_after"])] if bool(r["halved"]) else "—"])
		name = ""
	var bad := Mod251Table.check(rows, chill_pct)
	out.append("|  | 对账 | %s |||||||" % ("无差" if bad.is_empty() else ", ".join(bad)))
	return out


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var out: Array[String] = ["# MOD-251 普通武器的冷却快照与再次出手", "",
		"测试武器冷却 1 秒（带 weapon 标签），对手不出手。每行一次尝试：原排定 = 上次 commit 写的就绪；此刻一轮 = 按此刻属性（不含寒冷）；下次间隔 = 这次 commit 实际排的（受寒拉长）。寒冷为真实状态（每层 +10%，武器出手时减半）。", "",
		"| 情形 | 装备 | 原排定 | 尝试 | 结果 | 此刻一轮 | 下次间隔 | 急速 | 寒冷减半 |", "|---|---|---|---|---|---|---|---|---|"]
	var ctx := T._ctx([T._weapon(1, 1.0)])
	out.append_array(_rows("普通", Mod251Table.of_item(Mod251Table.fight(ctx, 3.05)["tap"], 0, 1)))
	ctx = T._ctx([T._weapon(1, 1.0)])
	var tap := Mod251Tap.attach(ctx)
	H._advance_to(ctx, 0.5)
	ctx.sides[0].apply_buff(T._quicken(), 1, ctx.now)
	H._advance_to(ctx, 2.05)
	out.append_array(_rows("0.5 秒 +100% 急速", Mod251Table.of_item(tap, 0, 1)))
	ctx = T._ctx([T._weapon(1, 1.0)])
	tap = Mod251Tap.attach(ctx)
	H._advance_to(ctx, 0.5)
	ApplyStatus.give(RuleContext.create(ctx, ctx.sides[1], null), ctx.sides[0], T._chill(), 3)
	H._advance_to(ctx, 4.5)
	out.append_array(_rows("0.5 秒受寒 3 层", Mod251Table.of_item(tap, 0, 1), T._chill().per_stack_percent))
	var cost := ResourceCost.new()
	cost.amount = 6.0
	ctx = T._ctx([T._weapon(1, 1.0, {}, [cost])], 10.0, 4.0)
	out.append_array(_rows("耐力 10 / 每秒回 4 / 每下 6", Mod251Table.of_item(Mod251Table.fight(ctx, 5.05)["tap"], 0, 1)))
	ctx = T._ctx([T._weapon(1, 1.0), T._weapon(2, 1.0, {}, [], false)])
	tap = Mod251Tap.attach(ctx)
	H._advance_to(ctx, 0.5)
	ctx.sides[0].apply_buff(T._quicken(), 1, ctx.now)
	H._advance_to(ctx, 2.05)
	out.append_array(_rows("两把同名、2 号不吃急速", tap.rows))
	ctx = T._ctx([T._weapon(1, 0.001)])
	out.append_array(_rows("冷却 0.001（下限 0.01）", Mod251Table.of_item(Mod251Table.fight(ctx, 0.035)["tap"], 0, 1)))
	out.append("")
	out.append("快照：0.5 秒加速后，已排在 1 秒的那下不提前；之后每轮按出手那刻的急速算。受寒：出手时这一轮 × (1 + 层数 × 10%)，同时寒冷减半。缺耐：冷却先走，付不起就跳过，照样排到下一秒，恢复后不补打。")
	var text := "\n".join(out) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit()
