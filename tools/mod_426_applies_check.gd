## MOD-426 施加简写与手写规则对照表（只在内存里编译、开战，不注册内容、不写文件）：
##     godot --headless --path . --script res://tools/mod_426_applies_check.gd -- --table
## 退出 0 = 全部样例两份写法的规则形状、条数、施加记录、层数一致且重复编译不叠挂，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const M := preload("res://core/run/mod_426/mod426_applies_check.gd")

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(20264260)
	var want := randi()
	seed(20264260)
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


static func _yn(b: bool) -> String:
	return "同" if b else "异"


static func table() -> String:
	var lines: Array[String] = ["# MOD-426 施加简写与手写规则对照", "",
		"施加记录每行 = [第几次伤害, 伤害方 UID, 施加方 UID, 目标方, 状态, 层增量]；伤害每行 = [道具 UID, 掉血, 护甲吸收, 取消]；编译每件 = [规则条数, 附加条数, 来源]。", "",
		"| 场景 | 形状 | 条数 | 施加 | 层数 | 不叠挂 | 简写编译 | 手写编译 | 伤害 | 施加记录 | 对手层数 |",
		"|---|---|---|---|---|---|---|---|---|---|---|"]
	for c in M.cases():
		var r := M.run_case(c)
		all_ok = all_ok and r.ok
		lines.append("| %s | %s | %s | %s | %s | %s | `%s` | `%s` | `%s` | `%s` | `%s` |" % [c.name, _yn(r.same_shape), _yn(r.same_count),
			_yn(r.same_applied), _yn(r.same_stacks), "是" if r.no_pile else "否", JSON.stringify(r.short.once), JSON.stringify(r.hand.once),
			JSON.stringify(r.short.hits), JSON.stringify(r.short.applied), JSON.stringify(r.short.stacks)])
	var raw := M.run_case({"hits": [3], "applies": [["scorch", 0]], "hand": [["scorch", 0]]})
	lines.append_array(["", "## 手写也照写 0 层", "",
		"简写形状 `%s`，手写形状 `%s`：规则%s，实战施加 `%s` / `%s`（%s）。" % [JSON.stringify(raw.shape_short.effects), JSON.stringify(raw.shape_hand.effects),
			_yn(raw.same_shape), JSON.stringify(raw.short.applied), JSON.stringify(raw.hand.applied), _yn(raw.same_applied)]])
	all_ok = all_ok and raw.same_applied and not raw.same_shape
	lines.append_array(["", "## 导入这一关", "", "| 简写 | 通过 | 留几项 | 层数 | 报告 |", "|---|---|---|---|---|"])
	for rows in [[{"buff": "mod426_none", "stacks": 1}], [null], [{"stacks": 1}], [{"buff": "scorch", "stacks": 0}], [{"buff": "scorch", "stacks": -3}],
			[{"buff": "scorch"}], [{"buff": "scorch", "stacks": 1}, {"buff": "scorch", "stacks": 2}]]:
		var p := M.import_probe(rows)
		var text := String(p.text).split("（已知")[0]
		lines.append("| `%s` | %s | %d | `%s` | %s |" % [JSON.stringify(rows), "是" if p.ok else "否", p.n, JSON.stringify(p.stacks), text])
	return "\n".join(lines)
