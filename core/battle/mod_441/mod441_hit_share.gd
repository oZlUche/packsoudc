## MOD-441：按实伤比例返还与扣减资源 —— 沿 [method ChangeResource.apply] 分项独立复算：
## 固定值或属性值（属性缺 → 退回固定值；符号跟 amount）→ 按层乘 → 加上「这一包伤害实际扣血量 × 百分比」（符号跟 amount，比例夹到 0..100，只在伤害事件里有）；
## 再按目标逐个算请求（定点）与实得（封顶到 0..上限）。用 [Mod441ProbeChange] 记下的每次施加对照。以耐力、法力为主；扣血走伤害管线，只记不算。
class_name Mod441HitShare
extends RefCounted


## 一次施加的请求拆分：{fixed, from_stat（用了属性值）, stacked, hit（这一包实际扣血，≥ 0）, pct（夹过的比例）, part（比例项，带符号）, request}
static func request(fx: ChangeResource, rec: Dictionary) -> Dictionary:
	var fixed := StatMath.from_float(fx.amount)
	var value := fixed
	var from_stat := false
	if fx.amount_stat != &"" and int(rec["stat"]) >= 0:
		value = int(rec["stat"]) if fx.amount >= 0.0 else -int(rec["stat"])
		from_stat = true
	if fx.per_stack:
		value *= int(rec["stacks"])
	var stacked := value
	var hit := 0
	var pct := 0
	var part := 0
	if fx.percent_of_damage > 0 and rec["event"] == String(BattleEvent.DAMAGE):
		hit = maxi(0, int(rec["event_amount"]))
		pct = mini(fx.percent_of_damage, 100)
		var q := hit * pct     # 定点 × 整数百分比；÷ 100 四舍五入（正数半进）
		@warning_ignore("integer_division")
		part = (q + 50) / 100
		if fx.amount < 0.0:
			part = -part
	return {"fixed": fixed, "from_stat": from_stat, "stacked": stacked, "hit": hit, "pct": pct, "part": part, "request": stacked + part}


## 一次施加逐目标对照：{split（request 的拆分）, rows: [{side, key, before, max, after, want_after, got, want, capped, route（res / hp_loss / heal / dead / zero）, ok}]}
static func check(fx: ChangeResource, rec: Dictionary) -> Dictionary:
	var split := request(fx, rec)
	var req: int = split["request"]
	var rows: Array = []
	for tg in rec["targets"]:
		var before := int(tg["before"])
		var mx := int(tg["max"])
		var after := int(tg["after"])
		var row := {"side": tg["side"], "key": tg["key"], "before": before, "max": mx, "after": after, "got": after - before}
		if req == 0:
			row.merge({"route": "zero", "want_after": before, "want": 0, "capped": false})
		elif bool(tg["dead"]):
			row.merge({"route": "dead", "want_after": before, "want": 0, "capped": false})
		elif tg["key"] == String(BattleStats.RES_HP) and req < 0:
			row.merge({"route": "hp_loss", "want_after": after, "want": after - before, "capped": false})     # 走伤害管线：减伤另算，这里只记
		elif tg["key"] == String(BattleStats.RES_HP):
			row.merge({"route": "heal", "want_after": mini(mx, before + req), "want": mini(mx, before + req) - before, "capped": before + req > mx})
		else:
			var want_after := clampi(before + req, 0, mx) if mx > 0 or before > 0 else before
			row.merge({"route": "res", "want_after": want_after, "want": want_after - before, "capped": want_after != before + req})
		row["ok"] = int(row["want_after"]) == after
		rows.append(row)
	return {"split": split, "rows": rows}


## 探针记下的全部施加逐条对照：{rows: [{i, event, split, targets}], bad（对不上的目标行数）, calls}
static func check_all(fx: Mod441ProbeChange) -> Dictionary:
	var out: Array = []
	var bad := 0
	for i in fx.records.size():
		var c := check(fx, fx.records[i])
		for r in c["rows"]:
			if not bool(r["ok"]):
				bad += 1
		out.append({"i": i, "event": fx.records[i]["event"], "event_amount": fx.records[i]["event_amount"], "event_absorbed": fx.records[i]["event_absorbed"],
			"split": c["split"], "targets": c["rows"]})
	return {"rows": out, "bad": bad, "calls": fx.records.size()}
