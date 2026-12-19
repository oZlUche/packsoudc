## MOD-586 环图补下限时有效候选耗尽与循环退出（只读：正式分配器不动，章节资产复制一份再用，不写文件）：
##     godot --headless --path . --script res://tools/mod_586_quota_progress.gd -- --table
## 退出 0 = 原流程能结束的每一份，有界副本的类型与随机流都和它一样；卡住配置只进副本、退出原因合法；
## 小图对照与预期一致；且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const S := preload("res://core/run/mod_586/mod586_survey.gd")
const B := preload("res://core/run/mod_586/mod586_bounded.gd")
const SEED := 20265860

static var all_ok := true
## [名字, 毫秒]：超过 S.TOOL_LIMIT_MS 的单列
static var slow: Array = []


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


static func _time(name: String, ms: int) -> void:
	if ms > S.TOOL_LIMIT_MS:
		slow.append([name, ms])


static func _ids(a: Array) -> String:
	return ", ".join(PackedStringArray(a.map(func(x): return str(x)))) if not a.is_empty() else "—"


static func _dict(d: Dictionary) -> String:
	if d.is_empty():
		return "—"
	var keys: Array = d.keys()
	keys.sort()
	return "、".join(PackedStringArray(keys.map(func(k): return "%s %s" % [k, str(d[k])])))


static func table() -> String:
	var lines: PackedStringArray = []
	lines.append("# MOD-586 环图补下限时有效候选耗尽与循环退出")
	lines.append("")
	lines.append("原循环：缺多少就从「本环里 _can_become 为真的点」里随机挑一个改型；本来就是该类型的点也算在里面，")
	lines.append("挑中它时个数不涨。有界副本照原样抽（同一个候选池、同一次随机数），另算排除同型点后的有效候选：")
	lines.append("有效候选空了而原候选不空 = 原循环从此只会抽到原类型、个数不再变，副本在这里合法退出。副本单个循环另有 %d 次上限，只管副本。" % Mod586Bounded.new().cap)
	lines.append("")
	lines.append("## 原配置与原流程（类型和随机流）")
	lines.append("")
	lines.append("| 配置 | 种子 | 补缺循环 | 其中没补够 | 原流程 | 类型 | 随机流 | 毫秒 |")
	lines.append("|---|---:|---:|---:|---|---|---|---:|")
	for c in S.configs():
		var seeds: Array = S.REAL_SEEDS if c[2] else S.TIGHT_SEEDS
		for s in seeds:
			var r := S.compare(c[1], S.capture(c[1], s, not c[2]))
			_time("%s 种子 %d" % [c[0], s], int(r.ms))
			var short := 0
			for row in r.loops:
				if row.exit != B.DONE:
					short += 1
			var ran := bool(r.ran_original)
			if c[2] and not ran:
				all_ok = false
			if ran and not (bool(r.same_types) and bool(r.same_state)):
				all_ok = false
			lines.append("| %s | %d | %d | %d | %s | %s | %s | %d |" % [c[0], s, (r.loops as Array).size(), short,
				"照跑" if ran else "会原地打转，不跑", ("一致" if bool(r.same_types) else "不同 %d 处" % int(r.diff)) if ran else "—",
				("一致" if bool(r.same_state) else "不同") if ran else "—", int(r.ms)])
	lines.append("")
	lines.append("原配置每环下限都是 0，补缺那一半从不进循环；「三类各 1」每环 elite、rest、shop 都恰好 1 个，补缺真的在跑。")
	lines.append("")
	lines.append("## 五环精英下限 3（种子 1、2，只进有界副本）")
	lines.append("")
	lines.append("每环 elite [3, 3]、rest [0, 1]、shop [0, 1]；种子 s 取第 0 次尝试在填类型之前的图与随机流位置。")
	for s in S.STALL_SEEDS:
		var r := S.stall_case(s)
		_time("精英下限 3 种子 %d" % s, int(r.ms))
		if bool(r.original_ends):
			all_ok = false
		lines.append("")
		lines.append("### 种子 %d" % s)
		lines.append("")
		lines.append("| 环 | 起 | 终 / 下限 | 抽了几次 | 没进展 | 结束原因 | 情形 | 抢用的点 |")
		lines.append("|---:|---:|---|---:|---:|---|---|---|")
		var first_stall := -1
		for row in r.loops:
			if not ["补够", "候选为空", "只有原类型", "达到有界上限"].has(row.exit) or row.exit == B.CAPPED:
				all_ok = false
			if row.exit == B.ONLY_SAME and first_stall < 0:
				first_stall = int(row.ring)
			lines.append("| %d | %d | %d / %d | %d | %d | %s | %s | %s |" % [int(row.ring), int(row.start), int(row.got), int(row.need),
				int(row.steps), int(row.noop), row.exit, "、".join(PackedStringArray(row.tags)) if not (row.tags as Array).is_empty() else "—",
				_ids(row.contended)])
		lines.append("")
		lines.append("逐次（补缺数 = 这次抽之前还缺几个；候选里带 * 的是本来就是精英的点）：")
		lines.append("")
		lines.append("| 环 | 次 | 补缺数 | 候选 | 有效候选 | 抽中 | 改型生效 | 下一次有效候选 | 掉出去的点（原因） |")
		lines.append("|---:|---:|---:|---|---|---:|---|---|---|")
		for row in r.trace:
			var eff: Array = row.eff
			var pool_s: Array = (row.pool as Array).map(func(x): return str(x) if eff.has(x) else "%d*" % int(x))
			lines.append("| %d | %d | %d | %s | %s | %d | %s | %s | %s |" % [int(row.ring), int(row.step), int(row.deficit),
				_ids(pool_s), _ids(eff), int(row.pick), "是" if bool(row.took) else "否（没进展）", _ids(row.next_eff),
				_ids((row.dropped as Array).map(func(x): return "%d（%s）" % [int(x[0]), x[1]]))])
		lines.append("")
		lines.append("原流程：第 %d 环起只剩原类型可抽，个数不再变，循环不停、也不换种子。" % first_stall if first_stall > 0 else "原流程：能结束。")
		lines.append("副本后续校验：%s。配额那一步副本共抽 %d 次随机数，其中没进展 %d 次；原流程停在第 %d 环会一直抽下去，此后的随机流无从对照。" % [
			_dict(r.rules), int(r.draws), (r.noop_trace as Array).size(), first_stall])
		lines.append("与下限 0（样例原配置）同一快照的原流程相比：类型不同 %d 处，结束时随机流%s。" % [int(r.diff_vs_plain),
			"相同" if bool(r.state_same_as_plain) else "不同"])
	lines.append("")
	lines.append("## 遍历小图对照（每图种子 1～%d，遍历预算 %d 个状态）" % [S.TINY_SEEDS, S.BRUTE_BUDGET])
	lines.append("")
	lines.append("遍历只用原循环允许的改法（环从外往里、类型按名字、每步 _can_become），按局面去重；有一种走法补够即「有解」，全走完都不行即「无解」，超预算即「未决」。")
	lines.append("")
	lines.append("| 小图 | 想看的情形 | 遍历 | 状态数 | 副本结局 | 结束原因 | 情形标记 | 原流程照跑 / 一致 |")
	lines.append("|---|---|---|---:|---|---|---|---|")
	var t0 := Time.get_ticks_msec()
	var tiny := S.tiny_survey()
	_time("遍历小图", Time.get_ticks_msec() - t0)
	var want := {"只有原类型": ["无解"], "动态禁邻": ["补够", "有解却提前退出"], "多个类型抢最后一处": ["补够", "有解却提前退出"],
		"尚有可改点但本次没进展": ["补够"], "判定未决": ["判定未决"]}
	for r in tiny:
		if int(r.same) != int(r.ran):
			all_ok = false
		for v in (r.verdicts as Dictionary).keys():
			if not (want[r.kind] as Array).has(v):
				all_ok = false
		if not (r.tags as Dictionary).has(r.kind) and r.kind != "判定未决":
			all_ok = false
		lines.append("| %s | %s | %s | %d | %s | %s | %s | %d / %d |" % [r.name, r.kind, r.brute.result, int(r.brute.states),
			_dict(r.verdicts), _dict(r.exits), _dict(r.tags), int(r.ran), int(r.same)])
	lines.append("")
	lines.append("## 工具超时（单列，不算结论；单项限时 %d 毫秒）" % S.TOOL_LIMIT_MS)
	lines.append("")
	if slow.is_empty():
		lines.append("无。遍历超预算的记在上表「未决」，不当超时。")
	else:
		for x in slow:
			lines.append("- %s：%d 毫秒" % [x[0], int(x[1])])
	return "\n".join(lines)
