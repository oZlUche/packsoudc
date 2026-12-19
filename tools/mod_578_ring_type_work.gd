## MOD-578 环图类型分配的重复遍历与耗时来源（只读：不改配置与分配器，不加缓存，不写文件）：
##     godot --headless --path . --script res://tools/mod_578_ring_type_work.gd -- --table
## 退出 0 = 每次重放的类型与生成时一样、三种重放的图与随机流一样，且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const S := preload("res://core/run/mod_578/mod578_survey.gd")
const SEED := 20265780

static var all_ok := true

const STAGE_NAMES := {"": "开头（出生点）", "index_routes": "路线索引", "zone_content": "高危区凑数", "route_ends": "路线尽头",
	"exit_shops": "出口商店", "route_havens": "路线喘气处", "route_mix": "路线初排", "by_weights": "按权重抽",
	"quota": "配额", "coverage": "覆盖", "adjacency": "禁邻", "extracts": "撤离点", "materials": "材料",
	"calibrate": "路线校准", "route_scores": "打分"}
const GROUP_NAMES := {"first": "首次成功", "coverage": "有覆盖重试", "other": "其他拒因重试", "none": "32 次都没成"}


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


static func _ms(us: int) -> String:
	return "%.1f" % (us / 1000.0)


static func table() -> String:
	var lines: PackedStringArray = ["# MOD-578 环图类型分配的重复遍历与耗时来源", ""]
	lines.append("自由模式 medium / large 原配置（章节资产复制一份再套规模），种子 %d～%d。照生成器的重试法逐次 build（不经 generate），每一次走到填类型的尝试都在同一张占位图、同一个随机流位置上重放 `RingTypeAssigner.assign`：原版、只计阶段（每个阶段包一层计时）、计阶段加记账（再给会遍历节点或路线的小工具记参数、图状态与结果）。预热那一遍核对三种重放的图与随机流一样、且和生成时那次的类型一样，然后计时两轮。图状态 = 改类型次数 + 固定点个数：同一参数在同一状态上再问一次记「同一状态重复」；改过图再问记「改图后重算」，按结果有没有变分开。静态函数（MapNavigator 的距离与几步内、route_scores / node_score、MapRng）挂不上，只在「不可计量」里（阶段互斥耗时减去记账小工具的耗时，含记账本身的开销）。不跑已知会卡住的构造配置。" % [S.SEED0, S.SEED1])
	for c in S.configs():
		var r := S.run(c[1])
		lines.append("")
		lines.append("## %s" % c[0])
		lines.append("")
		var ok := int(r.orig_match) == int(r.tries) and (r.diffs as Array).is_empty()
		if not ok:
			all_ok = false
		lines.append("种子 %d 个，走到填类型的尝试 %d 次；重放的类型与生成时一样 %d / %d；三种重放的首个差异：%s。拒因计数（每次失败尝试的校验规则）：%s。" % [int(r.seeds),
			int(r.tries), int(r.orig_match), int(r.tries), "无" if (r.diffs as Array).is_empty() else "；".join(PackedStringArray(r.diffs)), str(r.rules) if not (r.rules as Dictionary).is_empty() else "无"])
		lines.append("")
		lines.append("| 分组 | 种子 | 填类型的尝试 | 原版 assign 两轮合计 ms |")
		lines.append("|---|---:|---:|---:|")
		for g in S.GROUPS:
			var gr: Dictionary = r.groups[g]
			lines.append("| %s | %d | %d | %s |" % [GROUP_NAMES[g], int(gr.seeds), int(gr.tries), _ms(int(gr.plain_usec))])
		lines.append("")
		var r1: Dictionary = r.rounds[0]
		var r2: Dictionary = r.rounds[1]
		lines.append("| 阶段 | 只计阶段 第 1 轮 ms | 第 2 轮 ms | 计阶段加记账 第 1 轮 ms | 第 2 轮 ms | 改类型次数 | 预热：记账小工具 ms | 预热：不可计量 ms |")
		lines.append("|---|---:|---:|---:|---:|---:|---:|---:|")
		var keys: Array = [""] + S.TIMER.STAGES
		for st in keys:
			var helpers := 0
			for h in (r.by_stage.get(st, {}) as Dictionary):
				helpers += int(r.by_stage[st][h].usec)
			var warm := int(r.stages_warm.get(st, 0))
			lines.append("| %s | %s | %s | %s | %s | %d | %s | %s |" % [STAGE_NAMES[st], _ms(int(r1.stages.get(st, 0))), _ms(int(r2.stages.get(st, 0))),
				_ms(int(r1.stages_counter.get(st, 0))), _ms(int(r2.stages_counter.get(st, 0))), int(r.puts.get(st, 0)), _ms(helpers),
				_ms(maxi(0, warm - helpers)) if st != "" else "—"])
		lines.append("| 整次 assign（原版 / 只计阶段 / 加记账） | %s / %s | %s / %s | %s | %s | | | |" % [_ms(int(r1.plain)), _ms(int(r1.timer)), _ms(int(r2.plain)), _ms(int(r2.timer)), _ms(int(r1.counter)), _ms(int(r2.counter))])
		lines.append("")
		lines.append("| 小工具 | 调用 | 同一状态重复 | 占调用 | 改图后重算·结果没变 | 改图后重算·结果变了 | 耗时 ms | 其中同一状态重复 ms | 遍历节点（只记全图 / 整条路线的） |")
		lines.append("|---|---:|---:|---:|---:|---:|---:|---:|---:|")
		var hs: Array = (r.work as Dictionary).keys()
		hs.sort_custom(func(a, b): return int(r.work[a].usec) > int(r.work[b].usec))
		for h in hs:
			var w: Dictionary = r.work[h]
			lines.append("| %s | %d | %d | %.0f%% | %d | %d | %s | %s | %s |" % [h, int(w.calls), int(w.same), 100.0 * int(w.same) / maxf(1, int(w.calls)),
				int(w.changed_same), int(w.changed_diff), _ms(int(w.usec)), _ms(int(w.same_usec)), str(int(w.walked)) if int(w.walked) > 0 else "—"])
		lines.append("")
		lines.append("同一状态重复出在哪些阶段：")
		lines.append("")
		lines.append("| 阶段 | 小工具 | 调用 | 同一状态重复 | 耗时 ms |")
		lines.append("|---|---|---:|---:|---:|")
		for st in keys:
			for h in (r.by_stage.get(st, {}) as Dictionary):
				var b: Dictionary = r.by_stage[st][h]
				if int(b.same) > 0:
					lines.append("| %s | %s | %d | %d | %s |" % [STAGE_NAMES[st], h, int(b.calls), int(b.same), _ms(int(b.usec))])
	return "\n".join(lines)
