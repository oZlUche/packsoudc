## MOD-524 环图换道窗口与受保护弧段对照表（只读：不改配置、不写文件）：
##     godot --headless --path . --script res://tools/mod_524_pivot_windows.gd -- --table
## 退出 0 = 每套配置自算的合流 / 直连 / 兜底弧与实际一致、最终图逐环对上、探针与原生成器出图相同，
## 且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const S := preload("res://core/run/mod_524/mod524_pivot_survey.gd")

const SEEDS_MAIN := 100
const SEEDS_VARIANT := 40

static var all_ok := true

const NAMES := {
	"maps": "成图", "failed": "没成图", "pairs": "换乘（对×次）",
	"merge": "合流", "merge_core": "核心处合流", "link": "相邻直连", "link_existing": "直连边原来就有", "link_wrap": "直连跨 0 号槽",
	"link_offset_lo": "直连在窗口内侧端", "link_offset_0": "直连正在安排环", "link_offset_hi": "直连在窗口外侧端",
	"apart": "窗口里不相邻（行）", "shared": "一点被几对共用（行）", "dup_cands": "同一对同环有多个候选（行）",
	"exit": "出口弧代办（撤离点，不计）", "arc": "兜底短弧", "long_arc": "兜底改走长弧", "arc_wrap": "兜底弧跨 0 号槽",
	"arc_existing": "兜底弧边原来都有", "same_cell": "同槽跳过", "no_slot": "缺目标槽位（没换乘）", "fell_through": "两头都断（没换乘）",
	"untried": "窗口里有从不试的环（图）", "mismatch": "自算与实际不一致（图）", "audit_bad": "最终图没对上（图）",
}


func run() -> void:
	var files := _files()
	seed(20265240)
	var want := randi()
	seed(20265240)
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
	var lines: PackedStringArray = ["# MOD-524 环图路线换道窗口和受保护弧段", ""]
	lines.append("正式规模各跑种子 1~%d，只在本卡里改的变体各跑 1~%d。每格「次数（第一个种子）」，种子可用 `Mod524PivotSurvey.detail(cfg, 种子)` 复跑。" % [SEEDS_MAIN, SEEDS_VARIANT])
	lines.append("")
	var cfgs := S.configs()
	var results: Array = []
	var head := "| 情形 |"
	var rule := "|---|"
	for c in cfgs:
		var res := S.run(c[1], 1, SEEDS_MAIN if c[2] else SEEDS_VARIANT)
		results.append(res)
		head += " %s |" % c[0]
		rule += "---:|"
		var counts: Dictionary = res.counts
		all_ok = all_ok and int(counts.mismatch) == 0 and int(counts.audit_bad) == 0 and int(counts.failed) == 0
		var diff := S.differs_from_plain(c[1], 1, 10)
		all_ok = all_ok and diff.is_empty()
		if not diff.is_empty():
			lines.append("探针与原生成器出图不同：%s 种子 %s" % [c[0], diff])
	lines.append(head)
	lines.append(rule)
	for key in S.KEYS:
		var row := "| %s |" % NAMES[key]
		for res in results:
			var n := int(res.counts[key])
			row += " %s |" % ("0" if n == 0 else ("%d（%d）" % [n, int(res.seeds[key])] if res.seeds.has(key) else str(n)))
		lines.append(row)
	lines.append("")
	lines.append("探针与原生成器同种子出图（点类型、边、pivot_links、pivot_arcs）：每套种子 1~10 %s。" % ["全同" if all_ok else "见上"])
	for res in results:
		for note in res.notes:
			lines.append("- 不一致：" + str(note))
	lines.append("")
	lines.append("## 复跑明细")
	for pick in [[1, 1], [1, 28], [3, 1], [5, 1], [5, 37]]:
		lines.append("")
		lines.append("### %s" % cfgs[pick[0]][0])
		lines.append("")
		lines.append("```")
		lines.append_array(PackedStringArray(S.detail(cfgs[pick[0]][1], pick[1])))
		lines.append("```")
	return "\n".join(lines)
