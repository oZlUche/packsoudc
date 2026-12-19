## MOD-600 大型环图提前结束失败尝试时保留完整诊断（只读：不改生成器，不碰正式入口，不写预设与存档）：
##     godot --headless --path . --script res://tools/mod_600_retry_diagnostics.gd -- [--first 5301] [--count 40] [--rounds 2] [--scales small,medium,large]
##         [--sections equiv,exhaust,counter,counter2,timing]
## 三条走法（完整流程 / 按需重放 / 只补可证不变的校验）逐根与完整流程比首个差异，完整流程再与原 generate 比成图、次数、累计；
## 耗尽例把上限压到原本成图的前一次；反例把 rest 移出必须型；最后两轮配对计时（第二轮倒序，五条路轮流先跑）。
## 退出 0 = 完整流程与原 generate 全部一致、按需重放全部等价，且本进程的随机流、物品编号、user:// 顶层文件不变。
## 只补校验那条不等价时只记首个差异，不算工具失败（那正是要交出去的发现）。
extends CliTool

const S := preload("res://core/run/mod_600/mod600_survey.gd")
const R := preload("res://core/run/mod_600/mod600_retry.gd")
const SEED := 20266000
const PATHS := ["原 generate", "副本完整", "按需重放（不看诊断）", "按需重放 + 补诊断", "只补可证不变的校验"]

var _files0: Array = []
var _want := 0
var _uid0 := 0
var _lines: PackedStringArray = []
var _ok := true


func run() -> void:
	_files0 = _files()
	seed(SEED)
	_want = randi()
	_uid0 = ItemInstance._next_uid
	var first := 5301
	var count := 40
	var rounds := 2
	var scales: Array = S.SCALES.duplicate()
	var sections: Array = ["equiv", "exhaust", "counter", "counter2", "timing"]
	var args := OS.get_cmdline_user_args()
	for k in args.size() - 1:
		match args[k]:
			"--first": first = int(args[k + 1])
			"--count": count = int(args[k + 1])
			"--rounds": rounds = int(args[k + 1])
			"--scales": scales = Array(args[k + 1].split(","))
			"--sections": sections = Array(args[k + 1].split(","))
	_lines.append("# MOD-600 大型环图提前结束失败尝试时保留完整诊断")
	_lines.append("")
	_lines.append("自由模式原配置副本，各规模根 %d～%d，原重试上限 %d。三条走法：**完整流程**（副本，不早停）；**按需重放**（补位后覆盖不达标且前提都确认就结束这次尝试，要看诊断时用同一派生种子把这次完整重放补上）；**只补可证不变的校验**（早停当场跑通用、道路、高危区、覆盖、喘气处、出生点、点数、缺区、出生间隔；配额、相邻、高危区内容、撤离间距、撤离环间要等后续步骤，不补）。前提（必须型、覆盖规则、相邻那步不碰喘气处、此刻无传送、全部定型）确认不了的那次照走完整流程。" % [first, first + count - 1, MapGenerator.MAX_ATTEMPTS])
	var timing_roots := {}
	for sc in scales:
		if sections.has("equiv"):
			timing_roots[sc] = _equiv(String(sc), first, count)
		else:
			timing_roots[sc] = range(first, first + count)
	if sections.has("exhaust"):
		_exhaust(first, count)
	if sections.has("counter"):
		_counter(first)
	if sections.has("counter2"):
		_counter2(first)
	if sections.has("timing"):
		_timing(timing_roots, rounds)
	_end()


## 反例二：撤离点两两至少隔 99 步（medium 的撤离环间每次都放不够），撤离环间那条与覆盖同次失败。
## 只补校验补不到要等后续步骤的规矩：列首个差异，这种配置只能回退到按需重放或完整流程
func _counter2(first: int) -> void:
	_lines.append("")
	_lines.append("## 反例二：撤离间距 99（medium，根 %d～%d，上限 6）" % [first, first + 9])
	_lines.append("")
	_lines.append("| 根 | 早停 | 按需重放 | 只补校验 |")
	_lines.append("|---:|---:|---|---|")
	var cfg := S.wide_extract_gap("medium")
	for s in range(first, first + 10):
		var c := S.case_of(cfg, s, 6, false)
		if not (c.d_replay as Dictionary).is_empty():
			_ok = false
		_lines.append("| %d | %d | %s | %s |" % [s, int(c.replay.stops), _diff_text(c.d_replay), _diff_text(c.d_roads)])


func _diff_text(d: Dictionary) -> String:
	if d.is_empty():
		return "等价"
	return "第 %s 次 · %s：完整「%s」/ 这条「%s」" % [str(d.at) if int(d.at) > 0 else "整次", d.what, String(d.a).replace("\n", "<br>").replace("|", "／"), String(d.b).replace("\n", "<br>").replace("|", "／")]


## 整次对照；返回这一规模用来计时的根
func _equiv(sc: String, first: int, count: int) -> Array:
	var cfg := S.config(sc)
	var kinds := {}
	var stops := 0
	var fbs := 0
	var eq_rep := 0
	var eq_roads := 0
	var eq_orig := 0
	var fb_why := {}
	var diffs: PackedStringArray = []
	var roots: Array = []
	for s in range(first, first + count):
		var c := S.case_of(cfg, s, MapGenerator.MAX_ATTEMPTS, true)
		roots.append(s)
		var k := S.kind_of(c.full)
		kinds[k] = int(kinds.get(k, 0)) + 1
		stops += int(c.replay.stops)
		fbs += int(c.replay.fallbacks)
		for row in c.replay.rows:
			for w in row.fallback:
				var key := String(w).split("：")[0]
				fb_why[key] = int(fb_why.get(key, 0)) + 1
		if (c.d_replay as Dictionary).is_empty():
			eq_rep += 1
		else:
			_ok = false
			diffs.append("| %d | 按需重放 | %s |" % [s, _diff_text(c.d_replay)])
		if (c.d_roads as Dictionary).is_empty():
			eq_roads += 1
		else:
			diffs.append("| %d | 只补校验 | %s |" % [s, _diff_text(c.d_roads)])
		if String(c.d_orig) == "":
			eq_orig += 1
		else:
			_ok = false
			diffs.append("| %d | 完整 vs 原 generate | %s |" % [s, c.d_orig])
	_lines.append("")
	_lines.append("## %s · 整次对照（%d 根）" % [sc, count])
	_lines.append("")
	_lines.append("| 首轮成功 / 只有覆盖拒绝 / 混合拒因 / 耗尽 | 早停的尝试 | 前提确认不了照走完整 | 完整 = 原 generate | 按需重放 = 完整 | 只补校验 = 完整 |")
	_lines.append("|---|---:|---:|---|---|---|")
	_lines.append("| %d / %d / %d / %d | %d | %d%s | %d / %d | %d / %d | %d / %d |" % [int(kinds.get("首轮成功", 0)), int(kinds.get("只有覆盖拒绝", 0)), int(kinds.get("混合拒因", 0)), int(kinds.get("耗尽", 0)),
		stops, fbs, "（%s）" % _kv(fb_why) if not fb_why.is_empty() else "", eq_orig, count, eq_rep, count, eq_roads, count])
	if not diffs.is_empty():
		_lines.append("")
		_lines.append("| 根 | 走法 | 首个差异 |")
		_lines.append("|---:|---|---|")
		_lines.append_array(diffs)
	return roots


func _kv(d: Dictionary) -> String:
	var ks: Array = d.keys()
	ks.sort()
	var out: PackedStringArray = []
	for k in ks:
		out.append("%s %d" % [k, int(d[k])])
	return "、".join(out)


## 耗尽：卡上点名的三根 + large 里原本要试两次以上的（上限压到成图的前一次）
func _exhaust(first: int, count: int) -> void:
	var cfg := S.config("large")
	_lines.append("")
	_lines.append("## 耗尽（large，上限 = 原本成图的次数 − 1）")
	_lines.append("")
	_lines.append("| 根 | 上限 | 早停 | 按需重放 | 只补校验 | 末次诊断（完整流程） | 早停 / 完整 / 重放补齐 / 只补 的末次诊断相同 |")
	_lines.append("|---:|---:|---:|---|---|---|---|")
	for s in S.EXHAUST:
		var n := S.attempts_to_success(cfg, s)
		var c := S.case_of(cfg, s, n - 1, false)
		var same: bool = String(c.full.last_text) == String(c.replay.last_text) and String(c.full.last_text) == String(c.roads.last_text)
		if not (c.d_replay as Dictionary).is_empty():
			_ok = false
		_lines.append("| %d | %d | %d | %s | %s | %s | %s |" % [s, n - 1, int(c.replay.stops), _diff_text(c.d_replay), _diff_text(c.d_roads),
			String(c.full.last_text).replace("\n", "<br>"), "相同" if same else "**不同**"])
	# 整组：large 根里原本要试两次以上的，全部压到成图前一次
	var total := 0
	var rep_eq := 0
	var roads_eq := 0
	var last_eq := 0
	var diffs: PackedStringArray = []
	for s in range(first, first + count):
		var n := S.attempts_to_success(cfg, s)
		if n < 2:
			continue
		total += 1
		var c := S.case_of(cfg, s, n - 1, false)
		if (c.d_replay as Dictionary).is_empty():
			rep_eq += 1
		else:
			_ok = false
		if (c.d_roads as Dictionary).is_empty():
			roads_eq += 1
		elif diffs.size() < 12:
			diffs.append("| %d | %s |" % [s, _diff_text(c.d_roads)])
		if String(c.full.last_text) == String(c.roads.last_text):
			last_eq += 1
	_lines.append("")
	_lines.append("large 根 %d～%d 里原本要试两次以上的 %d 根，全部压到成图前一次：按需重放等价 %d / %d；只补校验等价 %d / %d，末次诊断相同 %d / %d。" % [first, first + count - 1, total, rep_eq, total, roads_eq, total, last_eq, total])
	if not diffs.is_empty():
		_lines.append("")
		_lines.append("| 根 | 只补校验的首个差异 |")
		_lines.append("|---:|---|")
		_lines.append_array(diffs)


## 反例：rest 移出必须型 —— 覆盖不达标时前提确认不了，必须照走完整流程
func _counter(first: int) -> void:
	_lines.append("")
	_lines.append("## 反例：rest 移出必须型（large，根 %d～%d）" % [first, first + 9])
	_lines.append("")
	_lines.append("| 根 | 尝试 | 覆盖不达标但照走完整 | 早停 | 按需重放 = 完整 | 只补校验 = 完整 | 完整 = 原 generate |")
	_lines.append("|---:|---:|---:|---:|---|---|---|")
	var cfg := S.no_rest_mandatory("large")
	for s in range(first, first + 10):
		var c := S.case_of(cfg, s, MapGenerator.MAX_ATTEMPTS, true)
		if int(c.replay.stops) != 0 or int(c.roads.stops) != 0 or not (c.d_replay as Dictionary).is_empty() or not (c.d_roads as Dictionary).is_empty():
			_ok = false
		_lines.append("| %d | %d | %d | %d | %s | %s | %s |" % [s, int(c.full.attempts_used), int(c.replay.fallbacks), int(c.replay.stops), _diff_text(c.d_replay), _diff_text(c.d_roads),
			"—" if (c.orig as Dictionary).is_empty() else ("一致" if String(c.d_orig) == "" else c.d_orig)])


## 两轮配对计时：预热 3 根；每根五条路轮流先跑；第二轮根倒序
func _timing(roots: Dictionary, rounds: int) -> void:
	_lines.append("")
	_lines.append("## 整次耗时（毫秒；两轮配对，第二轮倒序，五条路按根轮流先跑；「按需重放 + 补诊断」= 早停那几次全部重放补齐）")
	for sc in roots:
		var cfg := S.config(String(sc))
		var list: Array = roots[sc]
		for s in list.slice(0, 3):
			R.run(cfg, int(s), MapGenerator.MAX_ATTEMPTS, "full")
		_lines.append("")
		_lines.append("### %s（%d 根）" % [sc, list.size()])
		_lines.append("")
		_lines.append("| 轮 | " + " | ".join(PackedStringArray(PATHS.map(func(p): return p + " 中位 / P95"))) + " | 重放补齐 / 原（配对比值中位） | 只补 / 原 | 不看诊断 / 原 |")
		_lines.append("|---|" + "---|".repeat(PATHS.size() + 3))
		for rd in rounds:
			var order: Array = list.duplicate()
			if rd % 2 == 1:
				order.reverse()
			var ms := {}
			for p in PATHS:
				ms[p] = []
			for k in order.size():
				var s := int(order[k])
				var t := {}
				for j in PATHS.size():
					var p: String = PATHS[(j + k) % PATHS.size()]
					t[p] = _time(cfg, s, p)
				for p in PATHS:
					(ms[p] as Array).append(t[p])
			var cells: PackedStringArray = []
			for p in PATHS:
				cells.append("%.1f / %.1f" % [_q(ms[p], 0.5), _q(ms[p], 0.95)])
			_lines.append("| %d | %s | %.3f | %.3f | %.3f |" % [rd + 1, " | ".join(cells), _ratio(ms["按需重放 + 补诊断"], ms["原 generate"]),
				_ratio(ms["只补可证不变的校验"], ms["原 generate"]), _ratio(ms["按需重放（不看诊断）"], ms["原 generate"])])


func _time(cfg: RingMapConfig, s: int, p: String) -> float:
	match p:
		"原 generate":
			return float(R.original(cfg, s, MapGenerator.MAX_ATTEMPTS).us) / 1000.0
		"副本完整":
			return float(R.run(cfg, s, MapGenerator.MAX_ATTEMPTS, "full").us) / 1000.0
		"按需重放（不看诊断）":
			return float(R.run(cfg, s, MapGenerator.MAX_ATTEMPTS, "replay").us) / 1000.0
		"按需重放 + 补诊断":
			var r := R.run(cfg, s, MapGenerator.MAX_ATTEMPTS, "replay")
			return float(int(r.us) + R.diagnose(r)) / 1000.0
		_:
			return float(R.run(cfg, s, MapGenerator.MAX_ATTEMPTS, "roads").us) / 1000.0


static func _q(a: Array, f: float) -> float:
	var b := a.duplicate()
	b.sort()
	if b.is_empty():
		return 0.0
	return float(b[clampi(int(ceil(f * b.size())) - 1, 0, b.size() - 1)])


static func _ratio(a: Array, b: Array) -> float:
	var r: Array = []
	for i in a.size():
		if float(b[i]) > 0.0:
			r.append(float(a[i]) / float(b[i]))
	return _q(r, 0.5)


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
