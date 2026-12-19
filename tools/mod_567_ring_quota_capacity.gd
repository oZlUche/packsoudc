## MOD-567 环图各类型最低数量能否同时满足（只读：不改配置，变体配额只送检查、不交给分配器，不写文件）：
##     godot --headless --path . --script res://tools/mod_567_ring_quota_capacity.gd -- --table
## 退出 0 = 边界情形结论都对、随机小环与全部列举全对上、三档原配置每环结论与分配器补完的结果一致、
## 重放与单关都不改分配结果、检查前后随机流与图不变，且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const S := preload("res://core/run/mod_567/mod567_quota_survey.gd")
const CAP := preload("res://core/run/mod_567/mod567_quota_capacity.gd")
const SEEDS := 40

static var all_ok := true

const NAMES := {
	"maps": "成图", "replay_bad": "重放与原生成不同", "off_bad": "单关后分配结果不同", "readonly_bad": "检查前后随机流或图变了",
	"rings": "环", "configured": "配了配额的环", "need_rings": "补配额前还缺下限的环", "feasible": "检查：够", "short": "检查：下限不够",
	"fixed_over": "检查：固定点超上限", "met_after": "补配额后守住配额", "met_final": "整个分配结束时守住配额", "agree": "结论与补完结果一致",
	"check_yes_gen_no": "检查说够、分配器没补上", "check_no_gen_yes": "检查说不够、分配器补上了",
	"unresolved_adjacent": "未决：禁邻（点次）", "unresolved_share": "未决：路线保底占比（点次）",
}


func run() -> void:
	var files := _files()
	seed(20265670)
	var want := randi()
	seed(20265670)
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


static func _ring_rows(lines: PackedStringArray, ring: Dictionary, res: Dictionary, after: Dictionary) -> void:
	if not bool(res.configured):
		lines.append("| %d | — | 未配配额，不检查 | | | | | | | |" % int(ring.ring))
		return
	var unres := {}
	for u in (res.unresolved as Array):
		var kind := String(u).get_slice(":", 1)
		unres[kind] = int(unres.get(kind, 0)) + 1
	var verdict := "够" if bool(res.feasible) else ("固定点超上限" if not bool(res.upper_ok) else "下限不够")
	var tail := ""
	if not (res.short as Dictionary).is_empty():
		tail = "不足：%s 要 %d，只能用点 %s，分得出 %d" % [str(res.short.types), int(res.short.need), str(res.short.nodes), int(res.short.room)]
	elif not (res.sample as Dictionary).is_empty():
		tail = "样例：%s" % str(res.sample)
	var first := true
	for t in res.rows:
		var r: Dictionary = res.rows[t]
		lines.append("| %s | %s | %d～%d | %d | %d | %d | %d | %d | %s |" % [str(int(ring.ring)) if first else "", t, int(r.min), int(r.max),
			int(r.have), int(r.need), (r.candidates as Array).size(), int(r.alone), int(after.get(t, 0)) if not after.is_empty() else -1,
			("%s；未决 %s；%s" % [verdict, str(unres), tail]) if first else ""])
		first = false


const RING_HEAD := "| 环 | 类型 | 下限～上限 | 已有 | 还缺 | 静态可改的点 | 单独最多补 | 分配器补完后 | 结论；未决约束（点次）；样例 / 不足 |"
const RING_RULE := "|---:|---|---|---:|---:|---:|---:|---:|---|"


static func table() -> String:
	var lines: PackedStringArray = ["# MOD-567 环图各类型最低数量能否同时满足", ""]
	lines.append("补配额（`_enforce_quota`）开始前冻结每一环：每个点的类型、固定与否、危险、是否被高危区吸收。逐类：已有几个（已经是这一类的只算一次，不能再当别的类）、还缺几个、静态上能改成它的点有几个（不固定、不是必须型、高危里不放喘气处、被吸收的路线点不当必须型）、别的类不抢时单独最多补几个；再用不重复分配（一个点只当一个类型，原类型有下限的最多让出 已有 - 下限 个）判几类一起够不够，够给样例，不够给不足的类型和它们能用的全部点。禁邻、路线保底占比会随分配变，只列为未决约束，不进结论；也不代替覆盖与验图。三档原配置各跑种子 1~%d；变体配额只在同一冻结点上送检查，不交给分配器。" % SEEDS)
	lines.append("")
	var runs: Array = []
	for c in S.configs():
		runs.append([c[0], c[1], S.run(c[1], 1, SEEDS)])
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
			var k: Dictionary = r[2].counts
			var first: Dictionary = r[2].first
			row += " %d%s |" % [int(k[key]), "（%s）" % first[key] if first.has(key) and int(k[key]) > 0 else ""]
		lines.append(row)
	for r in runs:
		var k: Dictionary = r[2].counts
		all_ok = all_ok and int(k.maps) == SEEDS and int(k.replay_bad) == 0 and int(k.off_bad) == 0 and int(k.readonly_bad) == 0 \
			and int(k.agree) == int(k.configured)
	lines.append("")
	lines.append("## 变体配额（每环一样，只送检查）")
	lines.append("")
	lines.append("| 变体 | 配置 | 环 | 够 | 下限不够 | 固定点超上限 | 第一个不够的环 | 第一个超上限的环 |")
	lines.append("|---|---|---:|---:|---:|---:|---|---|")
	for name in S.VARIANTS:
		for r in runs:
			var v: Dictionary = r[2].variants[name]
			var ex: Dictionary = v.example
			var ov: Dictionary = v.over_example
			lines.append("| %s | %s | %d | %d | %d | %d | %s | %s |" % [name, r[0], int(v.rings), int(v.feasible), int(v.short), int(v.fixed_over),
				"种子 %d 第 %d 环：%s 要 %d，只能用点 %s" % [int(ex.seed), int(ex.ring), str(ex.short.types), int(ex.short.need), str(ex.short.nodes)] if not ex.is_empty() else "—",
				"种子 %d 第 %d 环：固定的 %s" % [int(ov.seed), int(ov.ring), str(ov.over)] if not ov.is_empty() else "—"])
	# 逐环：原配置一张图，变体反例一张图
	for pick in [[1, "", "自由模式真实配置 6 环 种子 1（原配置）"], [0, "精英 2、休息 2、商店 1", "小型样例 5 环 种子 1（变体：精英 2、休息 2、商店 1）"]]:
		var cfg: RingMapConfig = runs[int(pick[0])][1]
		lines.append("")
		lines.append("## 逐环：%s" % pick[2])
		lines.append("")
		lines.append(RING_HEAD)
		lines.append(RING_RULE)
		var b := S.build_like_generate(cfg, 1)
		var f = S.replay(cfg, b.cap).freeze
		for rr in f.frozen:
			var ring: Dictionary = f.frozen[rr] if pick[1] == "" else f.frozen_variants[pick[1]][rr]
			_ring_rows(lines, ring, CAP.check(ring), f.after_quota.get(rr, {}) if pick[1] == "" else {})
	lines.append("")
	lines.append("（「分配器补完后」-1 = 变体不交给分配器，没有这一列。）")
	lines.append("")
	lines.append("## 手搭小环")
	lines.append("")
	lines.append("| 情形 | 说明 | 结论 | 期望 | 补上 / 全部列举最多 | 样例 / 不足 |")
	lines.append("|---|---|---|---|---|---|")
	for c in S.cases():
		var res := CAP.check(c[1])
		var ok := bool(res.feasible) == bool(c[2])
		var brute_txt := "—"
		if bool(res.configured):
			var bb := CAP.brute(c[1])
			ok = ok and bb == int(res.filled)
			brute_txt = "%d / %d" % [int(res.filled), bb]
		all_ok = all_ok and ok
		var tail := "—"
		if not (res.short as Dictionary).is_empty():
			tail = "不足：%s 要 %d，只能用点 %s" % [str(res.short.types), int(res.short.need), str(res.short.nodes)]
		elif not (res.sample as Dictionary).is_empty():
			tail = "样例：%s" % str(res.sample)
		elif bool(res.get("configured", false)) and not bool(res.upper_ok):
			tail = "固定点超上限"
		lines.append("| %s | %s | %s | %s | %s | %s |" % [c[0], c[3], "够" if bool(res.feasible) else "不够",
			"够" if bool(c[2]) else "不够", brute_txt, tail])
	var fz := S.fuzz(1000, 20265670)
	all_ok = all_ok and int(fz.agree) == int(fz.total)
	lines.append("")
	lines.append("随机小环（2~7 个点、四类随机配额）%d 个：不重复分配与全部列举对上 %d 个，其中补不齐的 %d 个。" % [int(fz.total), int(fz.agree), int(fz.infeasible)])
	return "\n".join(lines)
