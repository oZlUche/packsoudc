## MOD-537 环图配额调整与禁邻改型对照表（只读：不改正式配置、不写文件；会卡住的那套在子进程里限时跑）：
##     godot --headless --path . --script res://tools/mod_537_type_limits.gd -- --table
## 退出 0 = 正式规模重放与实际成图逐点相同、类型规则判定一致、配额起的改型没造出新禁邻也没顶出配额，
## 构造变体出现卡里列的情形，且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const S := preload("res://core/run/mod_537/mod537_type_survey.gd")

const SEEDS_MAIN := 40
const SEEDS_VARIANT := 4

static var all_ok := true

const NAMES := {
	"maps": "成图", "tries": "尝试（走到填类型）", "rejected": "被拒的尝试", "replay_same": "重放与成图逐点相同",
	"replay_verdict_diff": "重放与实际类型判定不一致", "quota_over_weights": "权重初抽后配额出界（次）",
	"quota_fix": "配额步改型（个）", "quota_left": "配额步后仍出界（次）", "at_limit": "配额步后恰在上下限（次）",
	"coverage_puts": "覆盖补位改型（个）", "adj_before": "禁邻步前违规边", "adj_changed": "改了一端解掉",
	"adj_changed_shared": "改了一端解掉（与前一条违规边共点）", "adj_both_fixed": "两端都固定（留下）",
	"adj_no_replacement": "找不到替换（留下）", "adj_left": "禁邻步后仍有违规（次）",
	"adj_new_put": "配额起改型造出新禁邻（个）", "adj_new_after": "禁邻步之后改型造出新禁邻（个）",
	"quota_bad_put": "配额起改型顶出配额（个）", "no_alt": "找替换落空（次）", "no_alt_share": "落空含路线保底",
	"no_alt_quota": "落空含配额", "order_diff": "边倒序后结果不同（次）", "reject_quota": "拒图：配额",
	"reject_adjacent": "拒图：禁邻", "reject_coverage": "拒图：覆盖", "reject_other": "拒图：其他",
}


func run() -> void:
	var files := _files()
	seed(20265370)
	var want := randi()
	seed(20265370)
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
	var lines: PackedStringArray = ["# MOD-537 环图配额调整与禁邻改型的相互影响", ""]
	lines.append("正式规模各跑种子 1~%d（每种子至多 32 次尝试，同生成器）；构造变体只在本卡里改 5 环样例的配置，各跑种子 1~%d、每种子至多 2 次尝试。每格「次数（第一个种子）」。每次走到填类型的尝试都拿同一张占位图、同一随机流位置重放一遍，另把边倒序再放一遍。" % [SEEDS_MAIN, SEEDS_VARIANT])
	lines.append("")
	var cfgs := S.configs()
	var results: Array = []
	var head := "| 情形 |"
	var rule := "|---|"
	for n in 7:
		var c: Array = cfgs[n]
		var res := S.run(c[1], 1, SEEDS_MAIN if c[2] else SEEDS_VARIANT, MapGenerator.MAX_ATTEMPTS if c[2] else 2)
		results.append(res)
		head += " %s |" % c[0]
		rule += "---:|"
		var k: Dictionary = res.counts
		if c[2]:
			all_ok = all_ok and int(k.replay_same) == int(k.maps) and int(k.replay_verdict_diff) == 0 \
				and int(k.adj_new_put) == 0 and int(k.quota_bad_put) == 0 and int(k.maps) == SEEDS_MAIN
		all_ok = all_ok and int(k.replay_verdict_diff) == 0
	all_ok = all_ok and int(results[3].counts.no_alt_quota) > 0 and int(results[5].counts.adj_both_fixed) > 0 \
		and int(results[5].counts.adj_no_replacement) > 0 and int(results[6].counts.no_alt_share) > 0
	lines.append(head)
	lines.append(rule)
	for key in S.KEYS:
		var row := "| %s |" % NAMES[key]
		for res in results:
			var n := int(res.counts[key])
			row += " %s |" % ("0" if n == 0 else ("%d（%d）" % [n, int(res.seeds[key])] if res.seeds.has(key) else str(n)))
		lines.append(row)
	var other: PackedStringArray = []
	for i in results.size():
		for key in results[i].counts:
			if str(key).begins_with("reject_other:"):
				other.append("%s %s ×%d" % [cfgs[i][0], str(key).substr(13), int(results[i].counts[key])])
	lines.append("")
	lines.append("「拒图：其他」明细：%s（zone_missing 是生成器自己的计数，不在图上，重放看不到）。" % ("；".join(other) if not other.is_empty() else "无"))
	for res in results:
		for note in res.notes:
			lines.append("- " + str(note))
	lines.append("")
	lines.append("## 下限凑不齐（子进程，各限时 15 秒）")
	lines.append("")
	lines.append("每环 elite 配额 [3, 3]。配额那一步的补缺循环从「能改成 elite」的点里随机挑，而本来就是 elite 的点也算能改成；")
	lines.append("环里能改的都改完、只剩本来就是 elite 的点时，每次都「改」成原样，个数不涨，循环不停。")
	lines.append("")
	lines.append("| 种子 | 退出 | 卡在 | 第几环 | 个数 / 配额 | 环里点数 | 候选（点：类型） |")
	lines.append("|---:|---|---|---:|---|---:|---|")
	for s in [1, 2]:
		var r := S.child(7, s, 15)
		var st: Dictionary = r.stall
		all_ok = all_ok and bool(r.timed_out) and not st.is_empty()
		if st.is_empty():
			lines.append("| %d | %d | — | — | — | — | %s |" % [s, int(r.code), r.done])
			continue
		var pool: PackedStringArray = []
		var keys: Array = (st.pool as Dictionary).keys()
		keys.sort()
		for k in keys:
			pool.append("%s：%s" % [k, st.pool[k]])
		lines.append("| %d | %s | %s | %d | %d / %s | %d | %s |" % [s, "限时收掉" if r.timed_out else str(r.code), st.stage,
			int(st.ring), int(st.count), "～".join(PackedStringArray([str(int(st.quota[0])), str(int(st.quota[1]))])), int(st.ring_nodes), "，".join(pool)])
	lines.append("")
	lines.append("## 复跑明细（最后一次尝试）")
	for pick in [[1, 8, false, 32], [2, 1, false, 32], [2, 1, true, 32], [3, 3, false, 2], [4, 1, false, 2], [5, 1, false, 2], [6, 1, false, 2]]:
		lines.append("")
		lines.append("### %s" % cfgs[pick[0]][0])
		lines.append("")
		lines.append("```")
		var got := S.detail(cfgs[pick[0]][1], pick[1], pick[2], pick[3])
		if got.size() > 40:
			got = got.slice(0, 40)
			got.append("  ……（余下略，可复跑）")
		lines.append_array(PackedStringArray(got))
		lines.append("```")
	return "\n".join(lines)
