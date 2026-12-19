## MOD-451 并列出手父链对照表（只在内存里开战，不注册内容、不写文件）：
##     godot --headless --path . --script res://tools/mod_451_ancestry_check.gd -- --table
## 退出 0 = 每条事件按载荷认的主人与父链上第一个出手一致、parent_chain 与独立走一致、不串链、嵌套后外层续上、
## 缺元数据不猜配、追踪开关不改事件，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const M := preload("res://core/run/mod_451/mod451_ancestry_check.gd")

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(20264510)
	var want := randi()
	seed(20264510)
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
	var ctx := M.fight()
	var rows := M.rows(ctx)
	var lines: Array[String] = ["# MOD-451 并列出手父链对照", "",
		"己方 A=11、B=12 开战出手，C=13、D=14 每 1 秒自主出手；对手 F=21 受伤前同步出手、每 1.5 秒打回来；己方每秒回 2 点生命。主人 −2 = 回复。", "",
		"| 序号 | 时刻 | 事件 | 按载荷认的主人 | 链上出手 | 独立父链 | 根 | 根事件 | parent_chain 一致 | 认主 |", "|---:|---:|---|---:|---|---|---:|---|---|---|"]
	for r in rows:
		all_ok = all_ok and r.own_ok and r.chain_same and not r.cross and r.last == r.root
		lines.append("| %d | %.1f | %s | %d | %s | %s | %d | %s | %s | %s |" % [r.seq, r.at, r.name, r.owner, str(r.fires), str(M.walk(ctx.event_meta, r.seq)),
			r.root, r.root_name if r.root_name != "" else "（无元数据）", "是" if r.chain_same else "否", "对" if r.own_ok else "错"])
	var o := M.outer_after_nested(ctx)
	all_ok = all_ok and o.ok
	var hit: int = o.seqs[0]
	var cut1 := M.without(ctx, [o.a_fire], hit)
	var cut2 := M.without(ctx, [hit], hit)
	all_ok = all_ok and cut1.walk == [hit, o.a_fire] and cut2.walk == [hit] and cut2.root == hit
	var s := M.trace_same()
	all_ok = all_ok and s.seq[0] == s.seq[1] and s.same_log and s.same_meta
	lines.append_array(["", "## 嵌套与缺项", "",
		"- 嵌套后外层：A 两下伤害 %s 之间夹了 %d 次对手出手，两下的父都是 %s。" % [str(o.seqs), o.f_between, str(o.parents)],
		"- 对手受伤前出手的根是「受伤前」那一条自己（父 −1），没有接回正在结算的外层出手。",
		"- 去掉 A 出手（%d）的元数据：第 %d 条走到 %s 就停，parent_chain 名字 %s，root_of 仍是 %d。" % [o.a_fire, hit, str(cut1.walk),
			str(cut1.chain.map(func(x: Dictionary) -> String: return x.name)), cut1.root],
		"- 去掉第 %d 条自己的元数据：父链 %s、根 %d（不按同刻配给别的件）。" % [hit, str(cut2.walk), cut2.root],
		"- 负序号：parent_chain(−1) = %s，root_of(−1) = %d、root_of(−7) = %d。" % [str(ctx.parent_chain(-1)), ctx.root_of(-1), ctx.root_of(-7)],
		"- 追踪明细关 / 开：事件序号 %s、日志 %s 条、日志一致 %s、元数据一致 %s、开的那场明细 %d 条。" % [str(s.seq), str(s.log), s.same_log, s.same_meta, s.traced]])
	return "\n".join(lines)
