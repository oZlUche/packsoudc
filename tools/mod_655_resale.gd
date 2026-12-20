extends SceneTree
## 转卖/侵蚀对账独立运行器：每套跑两遍，uid 按首见序号映射后比对语义行，只打印一次 JSON；不存档、不建 UI

const ResaleSuite := preload("res://tests/run/test_mod_655_resale.gd")
const ErosionSuite := preload("res://tests/run/test_mod_655_erosion.gd")

var _finished: bool = false

func _initialize() -> void:
	var report: Dictionary = {"ok": true, "seed": 655, "first": "", "suites": {}}
	# 来源标注：转卖套件=构造的库存/货架/侵蚀层 对 真实 ShopSession 交易；侵蚀套件=注入深度 + 真实 A9 结算
	var specs: Array = [
		["resale", "constructed stock/board/layers vs actual ShopSession deals"],
		["erosion", "injected depth with real A9 settle"],
	]
	for s: Variant in specs:
		var spec: Array = s as Array
		var a: Dictionary = _run(String(spec[0]))
		var b: Dictionary = _run(String(spec[0]))
		var first: String = _first_error(a)
		if first == "":
			first = _first_error(b)
		var mismatch: String = _first_diff(a["sem"] as Array, b["sem"] as Array)
		if first == "" and mismatch != "":
			first = "replay mismatch @ " + mismatch
		var ok: bool = first == ""
		(report["suites"] as Dictionary)[String(spec[0])] = {
			"ok": ok, "provenance": String(spec[1]), "first": first, "replay_match": mismatch == "",
			"errors": a["errors"], "replay_errors": b["errors"],
			"checks": a.get("checks", {}), "replay_checks": b.get("checks", {}), "rows": a["rows"], "rows_replay": b["rows"],
		}
		if not ok and bool(report["ok"]):
			report["ok"] = false
			report["first"] = "%s: %s" % [String(spec[0]), first]
	print(JSON.stringify(report))
	_finished = true
	quit(0 if bool(report["ok"]) else 1)

func _process(_delta: float) -> bool:
	# _initialize 被中断（未走到结尾）时兜底退出
	if not _finished:
		_finished = true
		quit(2)
	return true

func _run(suite: String) -> Dictionary:
	var out: Variant = ResaleSuite.collect() if suite == "resale" else ErosionSuite.collect()
	var res: Dictionary = {"ok": false, "errors": [], "rows": [], "sem": []}
	if not (out is Dictionary):
		res["errors"] = ["collect 未返回 Dictionary"]
		return res
	var d: Dictionary = out as Dictionary
	var ok_v: Variant = d.get("ok", null)
	var err_v: Variant = d.get("errors", null)
	var rows_v: Variant = d.get("rows", null)
	var seed_v: Variant = d.get("seed", null)
	if not (ok_v is bool) or not (err_v is Array) or not (rows_v is Array) or int(seed_v) != 655:
		res["errors"] = ["collect 返回格式不对（ok/errors/rows/seed）"]
		return res
	res["checks"] = {}
	for key in ["rng_unchanged", "destroyed_uid", "destroyed_count"]:
		if d.has(key):
			res["checks"][key] = d[key]
	res["ok"] = bool(ok_v)
	res["errors"] = err_v as Array
	res["rows"] = rows_v as Array  # 原始行原样保留
	res["sem"] = _semantic(rows_v as Array)
	return res

func _first_error(r: Dictionary) -> String:
	var errs: Array = r["errors"] as Array
	if not errs.is_empty():
		return str(errs[0])
	if not bool(r["ok"]):
		return "collect ok=false"
	if (r["rows"] as Array).is_empty():
		return "rows 为空"
	return ""

## 每套每轮独立映射：真实 uid → 首见序号；只映射 items 的 uid 与 candidates
func _semantic(rows: Array) -> Array:
	var map: Dictionary = {}
	var out: Array = []
	for v: Variant in rows:
		var row: Dictionary = (v as Dictionary).duplicate(true) if v is Dictionary else {}
		var items: Array = []
		for it: Variant in row.get("items", []) as Array:
			var item: Dictionary = (it as Dictionary).duplicate() if it is Dictionary else {}
			item["uid"] = _ord(map, int(item.get("uid", -1)))
			items.append(item)
		row["items"] = items
		var cands: Array = []
		for c: Variant in row.get("candidates", []) as Array:
			cands.append(_ord(map, int(c)))
		row["candidates"] = cands
		out.append(row)
	return out

func _ord(map: Dictionary, uid: int) -> int:
	if not map.has(uid):
		map[uid] = map.size()
	return int(map[uid])

## 返回第一处不同行的 label；全同返回空串
func _first_diff(a: Array, b: Array) -> String:
	for i: int in range(maxi(a.size(), b.size())):
		if i >= a.size() or i >= b.size() or a[i] != b[i]:
			var r: Dictionary = (a[i] if i < a.size() else b[i]) as Dictionary
			return String(r.get("label", "#%d" % i))
	return ""
