## MOD-574 真实移动跨过撤离关闭时刻的通知（只读：每个情形开一局新的实走，不写文件、不改配置）：
##     godot --headless --path . --script res://tools/mod_574_closing_step.gd -- --table
## 退出 0 = 每个情形的关键行判定与期望一致，且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const S := preload("res://core/run/mod_574/mod574_survey.gd")
const TS := preload("res://tests/run/test_mod_574_closing_step.gd")

const SEED := 20265740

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


static func table() -> String:
	var uid := ItemInstance._next_uid
	var cases := S.run_all(TS.start)
	ItemInstance._next_uid = uid
	seed(SEED)     # 开局要抽全局随机流，跑完恢复到进表前的种子
	var lines: PackedStringArray = ["# MOD-574 真实移动跨过撤离关闭时刻的通知", ""]
	lines.append("自由模式、马库斯，每个情形开一局新的实走：走一步用 RunState.step_to，原地耗时用休息点事件里真实的选项（小歇 1 点、整休 2 点），倒计时停用 / 恢复用局内模块开关；不调回调、不拨时钟；开局会抽全局随机流，表跑完把它恢复到进表前的种子。关门线 = 开局倒计时的一半。判定按动作前后的剩余独立算：前 > 线 ≥ 后 = 越线；本步有提示且动作前已在线上或线下 = 重复提示。")
	lines.append("")
	lines.append("| 情形 | 来源 | 关键动作 | 行动原因 | 剩余 前 → 后 | 时钟笔数 | stepped | 本步提示 | 窗口文字 | 撤离点 | 阶段 | 判定 | 期望 | 全局提示 | 备注 |")
	lines.append("|---|---|---|---|---|---|---:|---:|---|---|---|---|---|---:|---|")
	for c in cases:
		var k: Dictionary = c.key
		if not bool(c.ok):
			all_ok = false
		lines.append("| %s | %s | %s | %s | %d → %d | %s | %d | %d | %s | %s | %s | %s | %s | %d | %s |" % [c.name,
			("通用副本：" + String(c.copy)) if String(c.copy) != "" else "原配置", k.get("label", ""), k.get("reason", ""),
			int(k.get("left0", -1)), int(k.get("left1", -1)), str(k.get("advanced", [])), int(k.get("stepped", 0)),
			int(k.get("notices", 0)), k.get("text", "") if String(k.get("text", "")) != "" else "—",
			"已关" if bool(k.get("closed", false)) else "未关", k.get("phase", ""), k.get("kind", ""), c.expect,
			int(c.notices), c.note if String(c.note) != "" else "—"])
	lines.append("")
	lines.append("## 原配置倒计时 × 进阶多扣比例：关门线会不会被一步跳过")
	lines.append("")
	lines.append("按累计行动点 t 扣 floor(t ×(100 + 多扣)/100)，每步 1 点，独立算剩余会不会从线上直接跳到线下（跳过就收不到提示）。")
	lines.append("")
	lines.append("| 倒计时 | 线 | 多扣 | 会跳过 | 在第几步 | 剩余 前 → 后 | 用到它的章节 / 规模 |")
	lines.append("|---:|---:|---:|---|---:|---|---|")
	for r in S.limits_table():
		var res: Dictionary = r.result
		lines.append("| %d | %d | %d%% | %s | %d | %s | %s |" % [int(r.limit), int(res.line), int(r.pct), "是" if bool(res.skips) else "否",
			int(res.get("t", -1)), ("%d → %d" % [int(res.from), int(res.to)]) if bool(res.skips) else "—", ", ".join(PackedStringArray(r.where))])
	return "\n".join(lines)
