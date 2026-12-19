## MOD-574：把各种「真实移动跨过撤离关闭时刻」的走法排成一组情形，每个情形开一局新的、实走，记下关键那一下。
## 开局由调用方给（start: Callable(difficulty) -> RunState，事件表要像正式流程一样装好），这里不读测试代码。
## 原配置能走到的放「原配置」；原配置里没有来源的（熟门熟路的免费步、走一步花 2 点、倒计时多扣 30%）
## 在同一局上只改走路参数或难度单列为「通用副本」，不改时钟、不调回调。
class_name Mod574Survey
extends RefCounted

const W := preload("res://core/run/mod_574/mod574_closing_walk.gd")

## 情形：id、名字、副本说明（空 = 原配置）、期望的关键行判定
const CASES := [
	["exact", "走一步正好踩到关门线", "", "提示到了"],
	["after", "关门后继续走三步", "", "—"],
	["wait_exact", "休息点整休（2 点）正好落到线上", "", "提示到了"],
	["wait_cross", "休息点整休（2 点）从线上一点跨过去", "", "提示缺失"],
	["timeout", "一直走到倒计时归零", "", "提示到了"],
	["paused", "倒计时停用时跨过线，恢复后再走", "", "真正未关（倒计时停用）"],
	["a7", "进阶七（倒计时多扣 10%）在出生点来回走", "", "—"],
	["free_step", "停在线上后走一步免费步（零耗）", "熟门熟路每 1 步免费一步（free_step_every = 1）", "重复提示"],
	["double_step", "从线上一点走一步花 2 点", "走一步花 2 点（action_cost_mult = 2）", "提示缺失"],
	["pct30", "倒计时多扣 30% 时走一步跳过线", "难度只设倒计时多扣 30%（不带别的进阶规则）", "提示缺失"],
]


## 跑全部情形；返回每个情形一条：{id, name, copy, expect, key(关键行), rows, notices, closed, phase, left, line, limit, note}
static func run_all(start: Callable) -> Array:
	var out: Array = []
	for c in CASES:
		out.append(run_case(start, c))
	return out


static func run_case(start: Callable, c: Array) -> Dictionary:
	var id: String = c[0]
	var diff: DifficultyDef = null
	if id == "a7":
		diff = load("res://data/difficulties/ascension_7.tres")
	elif id == "pct30":
		diff = DifficultyDef.new()
		diff.countdown_percent = 30
	var run: RunState = start.call(diff)
	var w := W.new(run)
	var note := ""
	var key: Dictionary = {}
	var pair := [run.travel.current_id, w.safe_neighbor()]
	match id:
		"exact", "after", "timeout":
			w.shuttle(pair[0], pair[1], w.line)
			key = _crossing(w)
			if id == "after":
				w.shuttle(pair[0], pair[1], w.line - 3)
				key = w.rows[-1]
			elif id == "timeout":
				w.shuttle(pair[0], pair[1], 0)
				note = "最后一步：%s" % _brief(w.rows[-1])
		"wait_exact", "wait_cross":
			var p := w.path_to_rest()
			var skip: Array = []
			if id == "wait_cross":
				# 先在最近的休息点小歇 1 点，把奇偶翻过来，再去下一个休息点
				_walk(w, p, "去休息点")
				w.rest(1, "小歇（翻奇偶）")
				skip = [run.travel.current_id]
				p = w.path_to_rest(skip)
			_walk(w, p.slice(0, p.size() - 1), "去休息点")
			var a := run.travel.current_id
			var b: int = int(p[-3]) if p.size() >= 3 else (int(skip[0]) if not skip.is_empty() else pair[0])
			var want := w.line + 2 if id == "wait_cross" else w.line + 3
			if not w.park(a, b, want):
				note = "没停到剩 %d 的位置" % want
			w.step(int(p[-1]), "进休息点")
			key = w.rest(2, "整休")
		"paused":
			w.shuttle(pair[0], pair[1], w.line + 1)
			w.switch(false)
			var to := func() -> int: return pair[1] if run.travel.current_id == pair[0] else pair[0]
			w.step(to.call(), "停用时走")
			key = w.step(to.call(), "停用时走")
			w.switch(true)
			var back := w.step(to.call(), "恢复后走")
			note = "停用时走两步剩余 %d → %d；恢复后走一步：%s" % [int(w.rows[-4].left0), int(key.left1), _brief(back)]
		"a7":
			w.shuttle(pair[0], pair[1], 0)
			key = w.rows[-1]
			note = "倒计时剩 %d 就以「%s」结束，没走到线（线 %d）" % [int(key.left1), key.phase, w.line]
		"free_step":
			w.shuttle(pair[0], pair[1], w.line)
			run.travel.free_step_every = 1
			key = w.step(pair[1] if run.travel.current_id == pair[0] else pair[0], "免费步")
		"double_step":
			w.shuttle(pair[0], pair[1], w.line + 1)
			run.travel.action_cost_mult = 2
			key = w.step(pair[1] if run.travel.current_id == pair[0] else pair[0], "两点步")
		"pct30":
			w.shuttle(pair[0], pair[1], w.line - 3)
			key = _crossing(w)
	return {"id": id, "name": c[1], "copy": c[2], "expect": c[3], "key": key, "rows": w.rows, "notices": w.total_notices(),
		"closed": w.cd.extract_closed(run.map.get_node(w.closing)), "phase": w._phase(), "left": w.cd.left(), "line": w.line,
		"limit": w.cd.limit(), "note": note, "ok": String(key.get("kind", "")) == c[3]}


## 跨过（或踩到）线的那一行；没有返回最后一行
static func _crossing(w: W) -> Dictionary:
	for r in w.rows:
		if bool(r.crossed) or bool(r.landed):
			return r
	return w.rows[-1] if not w.rows.is_empty() else {}


static func _walk(w: W, path: Array, label: String) -> void:
	for id in path:
		w.step(int(id), label)


static func _brief(r: Dictionary) -> String:
	return "剩 %d → %d，提示 %d 次，%s" % [int(r.left0), int(r.left1), int(r.notices), r.phase]


## 原配置里所有章节 / 规模档的倒计时 × 进阶里出现过的多扣比例：关门线会不会被一步跳过（独立按累计取整算）
static func limits_table() -> Array:
	var limits := {}
	var dir := "res://data/chapters/"
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".tres"):
			continue
		var ch := load(dir + f) as ChapterDef
		if ch == null or not ch.closing_extract:
			continue
		var cfg: Resource = ch.map_source.generator_config if ch.map_source != null else null
		var found := false
		if cfg != null and "scales" in cfg:
			for s in cfg.get("scales"):
				if s != null and "step_limit" in s and int(s.get("step_limit")) > 0:
					_add(limits, int(s.get("step_limit")), "%s/%s" % [ch.id, String(s.get("id")) if "id" in s else "?"])
					found = true
		if not found and ch.step_limit > 0:
			_add(limits, ch.step_limit, String(ch.id))
	var pcts := [0]
	for f in DirAccess.get_files_at("res://data/difficulties/"):
		if f.ends_with(".tres"):
			var d := load("res://data/difficulties/" + f) as DifficultyDef
			if d != null and d.countdown_percent > 0 and not pcts.has(d.countdown_percent):
				pcts.append(d.countdown_percent)
	pcts.sort()
	var keys := limits.keys()
	keys.sort()
	var out: Array = []
	for lim in keys:
		for pct in pcts:
			out.append({"limit": lim, "pct": pct, "where": limits[lim], "result": W.skips_line(lim, pct)})
	return out


static func _add(limits: Dictionary, lim: int, where: String) -> void:
	if not limits.has(lim):
		limits[lim] = []
	(limits[lim] as Array).append(where)
