## MOD-621 环图补位时复用超距点的可达范围（只读：不改生成器，不碰正式入口，不写预设与存档）：
##     godot --headless --path . --script res://tools/mod_621_coverage_reuse.gd -- [--first 5301] [--count 80] [--rounds 2]
##         [--scales medium,large] [--sections equiv,new,timing]
## 原补位照抄（plain）与复用可达范围（reuse）逐根比：尝试次数、每次失败明细与随机状态、每次补位逐轮的超距点 / 得分 / 入选、
## 最终拒因、补位后随机状态、累计、成图；reuse 再与原生成器原入口比成图、次数、累计。
## 新样本：另一段根、开补位前改单向、补位中删边、补位中就地翻转方向（版本号不变，只能靠签名发现）。
## 计时：预热后两轮交错（第二轮倒序，三条路按根轮流先跑），补位与整次各报中位与 P95，复用的建表、核对、作废成本单列。
## 退出 0 = 全部等价，且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const S := preload("res://core/run/mod_621/mod621_survey.gd")
const SEED := 20266210
const PATHS := ["原入口", "原补位照抄", "复用可达"]
const NEW_FIRST := 9101

var _files0: Array = []
var _want := 0
var _uid0 := 0
var _lines: PackedStringArray = []
var _ok := true
var _retry := 0
var _none := 0


func run() -> void:
	_files0 = _files()
	seed(SEED)
	_want = randi()
	_uid0 = ItemInstance._next_uid
	var first := int(S.ROOTS[0])
	var count := int(S.ROOTS[1]) - first + 1
	var rounds := 2
	var scales: Array = S.SCALES.duplicate()
	var sections: Array = ["equiv", "new", "timing"]
	var args := OS.get_cmdline_user_args()
	for k in args.size() - 1:
		match args[k]:
			"--first": first = int(args[k + 1])
			"--count": count = int(args[k + 1])
			"--rounds": rounds = int(args[k + 1])
			"--scales": scales = Array(args[k + 1].split(","))
			"--sections": sections = Array(args[k + 1].split(","))
	_lines.append("# MOD-621 环图补位时复用超距点的可达范围")
	_lines.append("")
	_lines.append("自由模式原配置副本，根 %d～%d，原重试上限 %d。**原补位照抄**：每轮对每个超距点重新走 within_steps；**复用可达**：同一次补位里同一出发点、同一步限、顺着走的查询只走一次，每轮补位前核对拓扑签名（图、版本号、边数、每条边两端与单向），变了整表作废；每次补位从空表开始。" % [first, first + count - 1, MapGenerator.MAX_ATTEMPTS])
	if sections.has("equiv"):
		for sc in scales:
			_equiv(String(sc), first, count)
		_lines.append("")
		_lines.append("重试（整次用了不止一次尝试）%d 根；补位以「无候选」结束 %d 次。" % [_retry, _none])
	if sections.has("new"):
		_new()
	if sections.has("timing"):
		for sc in scales:
			_timing(String(sc), first, count, rounds)
	_end()


func _equiv(sc: String, first: int, count: int) -> void:
	var cfg := S.config(sc)
	_lines.append("")
	_lines.append("## %s · 逐根对照" % sc)
	_lines.append("")
	_lines.append("| 根 | 次数 | 补位轮 | 最终拒因 | 命中 / 未命中 | 表内最多条目 | 照抄 vs 复用 | 原入口 vs 复用 |")
	_lines.append("|---:|---:|---:|---|---|---:|---|---|")
	for s in range(first, first + count):
		var a := S.run(cfg, s, false, true)
		var b := S.run(cfg, s, true, true)
		var o := S.original(cfg, s)
		var d1 := S.first_diff(a, b)
		var d2 := S.diff_original(o, b)
		if d1 != "" or d2 != "":
			_ok = false
		_count(b)
		_lines.append("| %d | %d | %d | %s | %d / %d | %d | %s | %s |" % [s, b.attempts_used, b.stats.rounds, _finals(b),
			b.stats.hits, b.stats.misses, b.stats.peak, "等价" if d1 == "" else d1, "一致" if d2 == "" else d2])


func _count(res: Dictionary) -> void:
	if int(res.attempts_used) > 1:
		_retry += 1
	for key in S.finals_of(res):
		if String(key).ends_with("无候选"):
			_none += int(S.finals_of(res)[key])


func _finals(res: Dictionary) -> String:
	var f := S.finals_of(res)
	var keys: Array = f.keys()
	keys.sort()
	var parts := PackedStringArray()
	for k in keys:
		parts.append("%s×%d" % [k, f[k]])
	return " ".join(parts)


## 独立新样本：另一段根；开补位前每 5 条边改 1 条单向；补位每满 1 轮删一条边；补位每满 1 轮就地翻转一条边
func _new() -> void:
	_lines.append("")
	_lines.append("## 独立新样本（根 %d～%d）" % [NEW_FIRST, NEW_FIRST + 9])
	_lines.append("")
	_lines.append("| 样本 | 规模 | 根 | 次数 | 补位轮 | 最终拒因 | 命中 / 未命中 | 作废 | 照抄 vs 复用 |")
	_lines.append("|---|---|---:|---:|---:|---|---|---:|---|")
	var kinds := [["新根", {}], ["单向（每 5 条 1 条）", S.one_way_hooks(5)], ["补位中删边", S.topology_hooks(1, false)],
		["补位中就地翻转方向", S.topology_hooks(1, true)]]
	for kd in kinds:
		for sc in S.SCALES:
			var cfg := S.config(String(sc))
			var inv := 0
			for s in range(NEW_FIRST, NEW_FIRST + 10):
				var a := S.run(cfg, s, false, true, kd[1])
				var b := S.run(cfg, s, true, true, kd[1])
				var d := S.first_diff(a, b)
				if d != "":
					_ok = false
				_count(b)
				inv += int(b.stats.invalidations)
				_lines.append("| %s | %s | %d | %d | %d | %s | %d / %d | %d | %s |" % [kd[0], sc, s, b.attempts_used, b.stats.rounds,
					_finals(b), b.stats.hits, b.stats.misses, b.stats.invalidations, "等价" if d == "" else d])
			# 拓扑变动样本必须真的触发过作废，否则这条样本没测到
			if String(kd[0]).begins_with("补位中") and inv == 0:
				_ok = false
	_lines.append("")
	_lines.append("累计（含新样本）：重试 %d 根，无候选 %d 次。" % [_retry, _none])


## 预热 3 根；两轮，第二轮倒序；三条路按根轮流先跑
func _timing(sc: String, first: int, count: int, rounds: int) -> void:
	var cfg := S.config(sc)
	var roots: Array = range(first, first + count)
	for s in roots.slice(0, 3):
		S.run(cfg, int(s), true, false)
		S.run(cfg, int(s), false, false)
		S.original(cfg, int(s))
	_lines.append("")
	_lines.append("## %s · 计时（毫秒，%d 根；补位 = 整次生成里各次补位之和）" % [sc, roots.size()])
	_lines.append("")
	_lines.append("| 轮 | 整次：原入口 中位 / P95 | 整次：照抄 | 整次：复用 | 补位：照抄 中位 / P95 | 补位：复用 | 复用里建表 / 核对 中位 | 表内最多条目 | 命中 / 未命中 合计 | 作废 |")
	_lines.append("|---|---|---|---|---|---|---|---:|---|---:|")
	for rd in rounds:
		var order := roots.duplicate()
		if rd % 2 == 1:
			order.reverse()
		var whole := {"原入口": [], "原补位照抄": [], "复用可达": []}
		var cov := {"原补位照抄": [], "复用可达": []}
		var build: Array = []
		var sig: Array = []
		var peak := 0
		var hits := 0
		var misses := 0
		var inv := 0
		for k in order.size():
			var s := int(order[k])
			for j in PATHS.size():
				var p: String = PATHS[(j + k) % PATHS.size()]
				if p == "原入口":
					(whole[p] as Array).append(float(S.original(cfg, s).us) / 1000.0)
					continue
				var r := S.run(cfg, s, p == "复用可达", false)
				(whole[p] as Array).append(float(r.us) / 1000.0)
				(cov[p] as Array).append(float(r.stats.cover_us) / 1000.0)
				if p == "复用可达":
					build.append(float(r.stats.build_us) / 1000.0)
					sig.append(float(r.stats.sig_us) / 1000.0)
					peak = maxi(peak, int(r.stats.peak))
					hits += int(r.stats.hits)
					misses += int(r.stats.misses)
					inv += int(r.stats.invalidations)
		_lines.append("| %d | %s | %s | %s | %s | %s | %.2f / %.2f | %d | %d / %d | %d |" % [rd + 1, _mp(whole["原入口"]), _mp(whole["原补位照抄"]),
			_mp(whole["复用可达"]), _mp(cov["原补位照抄"]), _mp(cov["复用可达"]), S.median(build), S.median(sig), peak, hits, misses, inv])


static func _mp(xs: Array) -> String:
	return "%.1f / %.1f" % [S.median(xs), S.percentile(xs, 0.95)]


func _end() -> void:
	print("\n".join(_lines))
	seed(SEED)
	var same_rand := randi() == _want
	var same_uid := ItemInstance._next_uid == _uid0
	var same_files := _files() == _files0
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 对照 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "一致" if _ok else "不一致"])
	finish(0 if same_rand and same_uid and same_files and _ok else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.sort()
	return out
