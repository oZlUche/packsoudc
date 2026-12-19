## MOD-542 路线长度预算与实际横走步数对照表（只读：不改正式配置、不写文件）：
##     godot --headless --path . --script res://tools/mod_542_route_walk.gd -- --table
## 退出 0 = 每套配置的预算合计与环范围、每一步横走、随机流用量与本卡推算一致，横走边最终在图上且受保护，
## 正式规模每张都成图，且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const S := preload("res://core/run/mod_542/mod542_walk_survey.gd")

const SEEDS_MAIN := 60
const SEEDS_VARIANT := 15

static var all_ok := true

const NAMES := {
	"maps": "成图", "tries": "尝试", "routes": "路线", "budget_steps": "预算步数", "walked_steps": "实走步数",
	"unspent_steps": "未花步数（作废）", "no_budget": "这一环没预算（行）", "head_off_ring": "路线头不在这一环（行）",
	"one_step": "走 1 步（行）", "consecutive": "同环连走 ≥2 步（行）", "reversed": "先试方向不通、反向走通（行）",
	"full_spent": "预算花完（行）", "partial": "两边都堵、提前停（行）", "stop_no_next": "停因：下一个槽空（跨空上限）",
	"stop_taken": "停因：点已被占", "stop_zone": "停因：高危区", "stop_too_close": "停因：离别的路线太近",
	"stop_dead_end": "停因：挪过去向内没落点", "contended": "被同环先走的路线刚走出的点挡住（行）",
	"inner_ring": "第 1 环横走（不查向内）（行）", "detour": "被迫横挪（次，不算预算）", "detour_steps": "被迫横挪步数",
	"borrow": "连线借道（次）", "zero_budget_route": "预算为 0 的路线", "mismatch": "推算与实际不一致（图）",
	"audit_bad": "横走边没对上最终图（图）",
}


func run() -> void:
	var files := _files()
	seed(20265420)
	var want := randi()
	seed(20265420)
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
	var lines: PackedStringArray = ["# MOD-542 路线长度预算与实际横走步数", ""]
	lines.append("正式规模各跑种子 1~%d（每种子至多 32 次尝试，同生成器），本卡变体各跑 1~%d（至多 4 次）。每格「次数（第一个种子）」，`Mod542WalkSurvey.detail(cfg, 种子)` 可复跑。「行」= 一条路线在一环上的一次横走。" % [SEEDS_MAIN, SEEDS_VARIANT])
	lines.append("")
	var cfgs := S.configs()
	var results: Array = []
	var head := "| 情形 |"
	var rule := "|---|"
	for c in cfgs:
		var res := S.run(c[1], 1, SEEDS_MAIN if c[2] else SEEDS_VARIANT, MapGenerator.MAX_ATTEMPTS if c[2] else 4)
		results.append(res)
		head += " %s |" % c[0]
		rule += "---:|"
		var k: Dictionary = res.counts
		all_ok = all_ok and int(k.mismatch) == 0 and int(k.audit_bad) == 0 \
			and int(k.walked_steps) + int(k.unspent_steps) == int(k.budget_steps)
		if c[2]:
			all_ok = all_ok and int(k.maps) == SEEDS_MAIN
	lines.append(head)
	lines.append(rule)
	for key in S.KEYS:
		var row := "| %s |" % NAMES[key]
		for res in results:
			var n := int(res.counts[key])
			row += " %s |" % ("0" if n == 0 else ("%d（%d）" % [n, int(res.seeds[key])] if res.seeds.has(key) else str(n)))
		lines.append(row)
	for res in results:
		for note in res.notes:
			lines.append("- 不一致：" + str(note))
	lines.append("")
	lines.append("## 复跑明细")
	for pick in [[1, 1, 32], [0, 4, 32], [4, 1, 4], [7, 1, 4]]:
		lines.append("")
		lines.append("### %s" % cfgs[pick[0]][0])
		lines.append("")
		lines.append("```")
		lines.append_array(PackedStringArray(S.detail(cfgs[pick[0]][1], pick[1], pick[2])))
		lines.append("```")
	return "\n".join(lines)
