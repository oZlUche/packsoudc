## MOD-368 估值对照表（只读估值，不写文件、不改系数）：
##     godot --headless --path . --script res://tools/mod_368_carrier_value.gd -- --table
## 默认 PowerWeights；主人 20 伤害/秒、2 下/秒。退出 0 = 关键手算值合上，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const M := preload("res://core/run/mod_368/mod368_carrier_value.gd")
const SEED := 20263680

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 手算 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "合上" if all_ok else "不合"])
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


static func _f(x: float) -> String:
	if absf(x) < 0.00005:
		return "0"
	return ("%.4f" % x).rstrip("0").rstrip(".")


static func _want(got: float, hand: float) -> void:
	if absf(got - hand) > 0.0001:
		all_ok = false


static func table() -> String:
	var w := PowerWeights.new()
	var own := M.make(w, 20.0, 2.0, true)
	var foe := own.for_carrier(false)
	var lines: Array[String] = ["## 两个视角", "", "| 视角 | dps | 出手/秒 | 对面 dps | 每下 | 挨的每下 | 挨打/秒 | 每下退回 | 0.01 下限 |", "|---|---:|---:|---:|---:|---:|---:|---|---|"]
	var views := [["主人（20/2）", own], ["对手 for_carrier(false)", foe], ["主人 0 下/秒", M.make(w, 20.0, 0.0, true)],
		["对手（主人 5/0）", M.make(w, 5.0, 0.0, true).for_carrier(false)]]
	for v in views:
		var r: Dictionary = M.view(v[1])
		lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [v[0], _f(r.dps), _f(r.hz), _f(r.other_dps), _f(r.hit_size),
			_f(r.incoming_hit), _f(r.hits_taken), "是" if r.fallback else "否", "是" if r.floored else "否"])
	_want(M.view(own).hit_size, 10.0)
	_want(M.view(foe).incoming_hit, 10.0)
	var fl: Dictionary = M.flip(own)
	lines.append("")
	lines.append("换边带过去：%s；重置：%s；深度 +%d" % ["，".join(fl.kept), "，".join(fl.reset), fl.depth])
	lines.append_array(["", "## 属性修饰（每秒原估值）", "", "| 属性 | 模式 | 量 | 主人 | 对手 | 单位 | 依据 | 模式被用到 | 上下文符号 |", "|---|---|---:|---:|---:|---|---|---|---:|"])
	var add := StatModifier.Mode.ADD
	var mul := StatModifier.Mode.MULT
	var stats := [[BattleStats.DAMAGE, add, 3.0], [BattleStats.DAMAGE, mul, 10.0], [BattleStats.HASTE, add, 0.1], [BattleStats.HASTE, mul, 10.0],
		[BattleStats.COOLDOWN, add, 0.5], [BattleStats.COOLDOWN, mul, 10.0], [BattleStats.BLOCK, add, 2.0], [BattleStats.BLOCK, mul, 10.0],
		[BattleStats.MAX_HP, add, 30.0], [BattleStats.MAX_HP, mul, 10.0], [BattleStats.REGEN_HP, add, 2.0], [BattleStats.REGEN_STAMINA, add, 4.0],
		[BattleStats.CRIT_CHANCE, add, 0.1], [BattleStats.CRIT_CHANCE, mul, 10.0], [BattleStats.CRIT_DAMAGE, add, 0.5],
		[BattleStats.STAMINA_COST, add, 2.0], [BattleStats.STAMINA_COST, mul, 10.0], [&"no_such_stat", add, 5.0]]
	for s in stats:
		var a: Dictionary = M.stat_row(own, s[0], s[1], s[2])
		var b: Dictionary = M.stat_row(foe, s[0], s[1], s[2])
		lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %d |" % [a.stat, a.mode, _f(a.amount), _f(a.value), _f(b.value), a.unit, a.basis,
			"是" if a.mode_used else "否", a.sign])
	_want(M.stat_row(own, BattleStats.COOLDOWN, add, 0.5).value, -10.0)
	_want(M.stat_row(own, BattleStats.CRIT_CHANCE, mul, 10.0).value, 200.0)
	lines.append_array(["", "## 一层轴（正层），与调用方给 2 层时", "", "| 轴 | 步长 | 主人一层 | 对手一层 | 给自己 +2 层 | 给对手 2 层（调用方 −） |", "|---|---:|---:|---:|---:|---:|"])
	for ax in StatAxes.ORDER + [&"no_such_axis"]:
		var o: Dictionary = M.axis_row(own, ax)
		var t: Dictionary = M.axis_row(foe, ax)
		var cs: Dictionary = M.caller_axis(own, ax, 2, true)
		var cf: Dictionary = M.caller_axis(own, ax, 2, false)
		lines.append("| %s | %s | %s | %s | %s | %s |" % [o.axis, _f(o.step), _f(o.one), _f(t.one), _f(cs.value), _f(cf.value)])
	_want(M.caller_axis(own, StatAxes.DAMAGE_TAKEN, 2, false).value, 2.0)
	lines.append_array(["", "## 反伤 50% + 1", "", "| 视角 | 每下 | 挨打/秒 | 每秒 |", "|---|---:|---:|---:|"])
	for v in views:
		var r: Dictionary = M.reflect_row(v[1], 50, 1.0)
		lines.append("| %s | %s | %s | %s |" % [v[0], _f(r.per_hit), _f(r.hits_taken), _f(r.per_sec)])
	_want(M.reflect_row(foe, 50, 1.0).per_sec, 12.0)
	return "\n".join(lines)
