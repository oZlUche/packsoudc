## MOD-548 换乘窗口在成图中是否还能走通（只读：不改正式配置、不改道路与元数据、不写文件）：
##     godot --headless --path . --script res://tools/mod_548_pivot_traversal.gd -- --table
## 退出 0 = 正式规模每一对相邻路线每一次有标注的换乘，两个方向在换道完成时与成图都在窗口内走得通、之后工序没改判定、
## 路径步步是 MapNavigator 认的合法移动，且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const S := preload("res://core/run/mod_548/mod548_pivot_survey.gd")

const SEEDS_MAIN := 40
const SEEDS_VARIANT := 10

static var all_ok := true

const NAMES := {
	"portal_edges": "传送边（条）", "maps": "成图", "rows": "换乘 × 方向（行）", "changed": "判定在之后工序里变了",
	"worse": "变差", "better": "变好", "longer": "步数变长", "shorter": "步数变短", "nav_bad": "路径有一步 MapNavigator 不认",
	"link_lost": "直连边成图时没了", "link_existing": "直连边换道前就有", "arc_broken": "弧上有边成图时没了",
	"arc_used": "窗口内最短路用了原保护弧", "lost_edges": "换道时那条路上有边到成图没了", "marked_none": "有标注却不可达",
	"unmarked_none": "无标注且不可达（不直接判不通）",
}
const VERDICT_NAMES := {"window": "窗口内", "outside": "只能绕出窗口", "portal": "只能借传送", "none": "不可达"}
const KIND_NAMES := {"link": "相邻直连", "merge": "合流同点", "exit": "出口弧", "arc": "兜底弧", "no_slot": "缺槽位（无标注）",
	"same_cell": "同槽（无标注）", "fell_through": "两头都断（无标注）"}


func run() -> void:
	var files := _files()
	seed(20265480)
	var want := randi()
	seed(20265480)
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


static func _cell(res: Dictionary, key: String) -> String:
	var n := int(res.counts.get(key, 0))
	if n == 0:
		return "0"
	return "%d（%d）" % [n, int(res.seeds[key])] if res.seeds.has(key) else str(n)


static func table() -> String:
	var lines: PackedStringArray = ["# MOD-548 换乘窗口在成图中是否还能走通", ""]
	lines.append("每一对相邻路线、每一次安排的换乘，从两侧路线上的实际落点出发，按方向（i→j、j→i）分别在换道完成时、之后每道工序、最终成图上判：窗口内可达（只用两端都在安排环 ± 窗口里的路）/ 只能绕出窗口 / 只能借传送 / 不可达。只顺着能从这头走的路。正式规模与变体各跑种子 1~%d / 1~%d；「去保护」是本卡对照：换道完成后把换乘直连与弧的保护键摘掉，看哪道工序最先改动。每格「次数（第一个种子）」。" % [SEEDS_MAIN, SEEDS_VARIANT])
	lines.append("")
	var cfgs := S.configs()
	var runs: Array = []
	for n in cfgs.size():
		var c: Array = cfgs[n]
		var res := S.run(c[1], 1, SEEDS_MAIN if c[2] else SEEDS_VARIANT, MapGenerator.MAX_ATTEMPTS if c[2] else 6)
		runs.append([c[0], res])
		if c[2]:
			var k: Dictionary = res.counts
			all_ok = all_ok and int(k.maps) == SEEDS_MAIN and int(k.changed) == 0 and int(k.nav_bad) == 0 \
				and int(k.marked_none) == 0 and int(k.link_lost) == 0 and int(k.arc_broken) == 0
	for n in [1, 2, 4]:
		var c: Array = cfgs[n]
		runs.append(["去保护：" + str(c[0]), S.run(c[1], 1, SEEDS_MAIN if c[2] else SEEDS_VARIANT, MapGenerator.MAX_ATTEMPTS if c[2] else 6, true)])
	var head := "| 情形 |"
	var rule := "|---|"
	for r in runs:
		head += " %s |" % r[0]
		rule += "---:|"
	lines.append(head)
	lines.append(rule)
	for key in NAMES:
		var row := "| %s |" % NAMES[key]
		for r in runs:
			row += " %s |" % _cell(r[1], key)
		lines.append(row)
	for k in S.KINDS:
		for v in S.VERDICTS:
			var key := "%s/%s" % [k, v]
			var any := false
			for r in runs:
				any = any or int(r[1].counts.get(key, 0)) > 0
			if not any:
				continue
			var row := "| %s：%s |" % [KIND_NAMES[k], VERDICT_NAMES[v]]
			for r in runs:
				row += " %s |" % _cell(r[1], key)
			lines.append(row)
	var st := "| 判定首变的工序 |"
	var st2 := "| 步数首变的工序 |"
	for r in runs:
		st += " %s |" % (str(r[1].stages) if not (r[1].stages as Dictionary).is_empty() else "—")
		st2 += " %s |" % (str(r[1].step_stages) if not (r[1].step_stages as Dictionary).is_empty() else "—")
	lines.append(st)
	lines.append(st2)
	lines.append("")
	lines.append("## 构造破坏（自由模式种子 1 最终图边表的副本，第一个非合流换乘）")
	lines.append("")
	lines.append("| 破坏 | 方向 | 判定 | 步数 |")
	lines.append("|---|---|---|---:|")
	var want := {"B": "outside", "C": "portal", "D": "none"}
	for r in S.damage(cfgs[1][1], 1):
		lines.append("| %s（路线 %s，%s %d-%d） | %s | %s | %d |" % [r.case, r.pair, KIND_NAMES[r.kind], r.a, r.b, r.dir, VERDICT_NAMES[r.verdict], r.steps])
		var tag := str(r.case).substr(0, 1)
		if want.has(tag):
			all_ok = all_ok and r.verdict == want[tag]
	var ow := S.one_way(cfgs[1][1], 1)
	lines.append("")
	lines.append("单向反例（同一张图的副本，把判定路径上的第一条边 %s 改成只能从 %d 走到 %d）：路线 %s %s %d→%d %s %d 步，反方向 %s %d 步。" % [ow.edge, ow.edge[0], ow.edge[1],
		ow.pair, KIND_NAMES[ow.kind], ow.a, ow.b, VERDICT_NAMES[ow.fwd], ow.fwd_steps, VERDICT_NAMES[ow.back], ow.back_steps])
	all_ok = all_ok and int(ow.fwd_steps) != int(ow.back_steps)
	lines.append("")
	lines.append("## 复跑明细")
	for pick in [[1, 1, false, false], [2, 2, false, false], [1, 1, true, true], [4, 3, true, true]]:
		lines.append("")
		lines.append("### %s%s 种子 %d" % ["去保护：" if pick[2] else "", cfgs[pick[0]][0], pick[1]])
		lines.append("")
		lines.append("```")
		lines.append_array(PackedStringArray(S.detail(cfgs[pick[0]][1], pick[1], MapGenerator.MAX_ATTEMPTS if cfgs[pick[0]][2] else 6, pick[2], pick[3])))
		lines.append("```")
	return "\n".join(lines)
