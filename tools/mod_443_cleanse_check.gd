## MOD-443 批量净化对照表（只在内存里开战，不注册内容、不写文件）：
##     godot --headless --path . --script res://tools/mod_443_cleanse_check.gd -- --table
## 退出 0 = 全部样例的移除事件、剩余状态与独立集合一致，未选的原样，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const M := preload("res://core/run/mod_443/mod443_cleanse_check.gd")

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(20264430)
	var want := randi()
	seed(20264430)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 对照 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "一致" if all_ok else "不一致"])
	finish(0 if same_rand and same_uid and same_files and all_ok else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _cast(e: RemoveStatus) -> String:
	var who := {CombatEffect.Target.OPPONENT: "对手", CombatEffect.Target.SELF: "己方", CombatEffect.Target.BOTH: "双方"}[e.target] as String
	var what: Array[String] = []
	if e.all_buffs:
		what.append("全部增益")
	if e.all_debuffs:
		what.append("全部减益")
	if e.buff_id != &"":
		what.append("%s × %s" % [e.buff_id, "全部" if e.stacks <= 0 else str(e.stacks)])
	return "%s：%s" % [who, " + ".join(what)]


static func _line(name: String, casts: Array, r: Dictionary) -> String:
	return "| %s | %s | `%s` | `%s` | `%s` | `%s` | %s |" % [name, "；".join(PackedStringArray(casts.map(func(c: RemoveStatus) -> String: return _cast(c)))),
		JSON.stringify(r.before), JSON.stringify(r.want.removed), JSON.stringify(r.events), JSON.stringify(r.after),
		"一致" if r.ok else "移除 %s 剩余 %s 未选原样 %s" % [r.same_removed, r.same_left, r.kept_ok]]


static func table() -> String:
	var lines: Array[String] = ["# MOD-443 批量净化对照", "",
		"生效前清单每项 = [id, 层, 保底, 减益, 系统]（[己方, 对手]）；独立集合每项 = [边, id, 层]；实际事件每项 = [边, id, 移除层, 剩余层, 原因]。", "",
		"| 样例 | 净化 | 生效前 | 独立应移除 | 实际移除事件 | 剩余 | 对照 |", "|---|---|---|---|---|---|---|"]
	for c in M.cases():
		var r := M.run(c[1], c[2])
		all_ok = all_ok and r.ok
		lines.append(_line(c[0], c[2], r))
	var setup := M.real_setup()
	var casts := [M.cleanse(CombatEffect.Target.SELF, true, true)]
	var real := M.run(setup, casts)
	all_ok = all_ok and real.ok and setup[0].size() == 4
	lines.append(_line("实数据（衰竭 + 中毒 + 血怒 + 流血）", casts, real))
	var c0: Array = []
	for c in M.cases():
		if c[0] == "只清减益":
			c0 = c
	var rel := M.run(c0[1], c0[2], [M.relapse("poison_x", M.buff("chill_x", true))])
	all_ok = all_ok and rel.same_removed and rel.kept_ok and not rel.same_left and int((rel.after[0] as Dictionary).get("chill_x", 0)) == 1
	lines.append_array(["", "## 清除中被触发新加的状态", "",
		"只清减益 + 「中毒掉光时给自己加 1 层寒冷」：移除 `%s`（与独立集合%s），剩余 `%s` —— 寒冷在这一次的集合之外，留下。" % [JSON.stringify(rel.events),
			"一致" if rel.same_removed else "不一致", JSON.stringify(rel.after)]])
	return "\n".join(lines)
