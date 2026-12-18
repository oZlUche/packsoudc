## MOD-82：07P1 类别偏好与返程发现分开（套在 L2-08 原演练 + MOD-69 上）。
##
## [method eff]（只读，不动任何随机流）：本次有效偏好 = 持 07P1 且选了合法类别、本键开 → 选定类别，否则 ""；已选值另列。
## [method look]：按有效偏好给原 class_weights（合法类 ×2，空类不列）与 quality_weights（不随偏好）。
## [method step] / [method again]：命中仍走原演练的真实路径（MOD-69 的 step / 原 again → _judge → _hit → draw_batch）。
## 本键开 = 原样调用。本键关：原 _hit 直接读持牌里的 prefer，没有入口；本层在这一次调用期间把 07P1 那一行的 prefer
## 暂置为空、调用一结束原样放回（持牌数量、槽位、已选值都不变），判定流、掷骰流都是原演练自己的（[constant BLOCKED]）。
## 每次回执核对：这一步新出的每一批「发现」件 = 原 draw_batch(原池, 原批次流, 有效偏好) 的结果。
class_name Mod82Pref
extends RefCounted

const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")

const BLOCKED := [
	{"at": "P07ScavengerReturnPractice._hit calls draw_batch(pool, stream, prefer()) with the held 07P1 class (core/run/faith/p07_scavenger_return_practice.gd)",
		"need": "a prefer gate: _hit takes prefer from Mod82Pref.eff(p, cfg).prefer; until then Mod82Pref blanks the 07P1 row's prefer for the one call and puts it back"},
]


## 有效偏好：{held, chosen（已选值）, on, why（"" = 生效；not_held / no_class / 本键原因）, prefer（交 draw_batch 的值）}
static func eff(p: P07ScavengerReturnPractice, cfg: Mod82Config) -> Dictionary:
	var held := p.holds(K.P1)
	var chosen := p.prefer()
	var why := ""
	if not held:
		why = "not_held"
	elif not R.CLASSES.has(chosen):
		why = "no_class"
	elif not cfg.on(Mod82Keys.PREFER):
		why = cfg.why_off(Mod82Keys.PREFER)
	return {"held": held, "chosen": chosen, "on": cfg.on(Mod82Keys.PREFER), "why": why, "prefer": chosen if why == "" else ""}


## 背包确认用的只读视图：{eff, class_weights（按有效偏好）, base（不偏好）, quality {类: 权重}}；[param pool] 缺省 = 演练的池
static func look(p: P07ScavengerReturnPractice, cfg: Mod82Config, pool: Variant = null) -> Dictionary:
	var pl: Dictionary = pool if pool is Dictionary else p.pool
	var e := eff(p, cfg)
	var q := {}
	for c in R.CLASSES:
		q[c] = R.quality_weights(pl, c)
	return {"eff": e, "class_weights": R.class_weights(pl, String(e["prefer"])), "base": R.class_weights(pl, ""), "quality": q}


## 某批应有的「发现」件（原 draw_batch，同池、同批次流）
static func expect(p: P07ScavengerReturnPractice, node: int, chapter: int, prefer: String) -> Array:
	var out: Array = []
	for d in R.draw_batch(p.pool, R.stream(p.seed_base, chapter, node, "batch"), prefer):
		out.append(String(d["id"]))
	return out


## 一批实际的「发现」件
static func found(p: P07ScavengerReturnPractice, n: int) -> Array:
	var out: Array = []
	for u in p.batch(n).get("uids", []):
		var row: Dictionary = (p.record["trace"] as Dictionary)[str(int(u))]
		if String(row.get("how", "")) == "found":
			out.append(String(row["id"]))
	return out


static func _with(p: P07ScavengerReturnPractice, cfg: Mod82Config, call: Callable) -> Dictionary:
	var e := eff(p, cfg)
	var n0 := (p.record["batches"] as Array).size()
	var row: Dictionary = {}
	var keep := ""
	var blank := bool(e["held"]) and String(e["prefer"]) == "" and String(e["chosen"]) != ""
	if blank:
		for r in p.picks:
			if String((r as Dictionary).get("card", "")) == K.P1:
				row = r
				keep = String(row.get("prefer", ""))
				row["prefer"] = ""
	var out: Dictionary = call.call()
	if blank:
		row["prefer"] = keep
	var drawn: Array = []
	var ok := true
	for i in range(n0, (p.record["batches"] as Array).size()):
		var b := p.batch(i)
		var want := expect(p, int(b["node"]), int(b["chapter"]), String(e["prefer"]))
		var got := found(p, i)
		drawn.append({"n": i, "node": int(b["node"]), "found": got, "want": want})
		ok = ok and got == want
	out["eff"] = e
	out["drawn"] = drawn
	out["drawn_ok"] = ok
	return out


## 一步（MOD-69 的 step，命中时的抽取按有效偏好）
static func step(p: P07ScavengerReturnPractice, cfg: Mod82Config, id: int, opts: Dictionary = {}) -> Dictionary:
	return _with(p, cfg, func() -> Dictionary: return Mod69Gate.step(p, cfg.c19, id, opts))


## 07S2 再找一遍（原 again，命中时的抽取按有效偏好）
static func again(p: P07ScavengerReturnPractice, cfg: Mod82Config) -> Dictionary:
	return _with(p, cfg, func() -> Dictionary: return p.again())
