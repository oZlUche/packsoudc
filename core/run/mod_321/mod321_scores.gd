## MOD-321：路线风险收益评分与最终节点构成（只读明细）。对最终图逐条路线、逐个节点照 RingTypeAssigner.node_score 记风险与收益
## （类型分、搜索点按基准次数、danger 倍率），再按 route_scores 求和、按 bands_of 算相对全图均值、比值与离散度，
## 并分开列出：几条路线共用的点（每条都整份计入）、路线里找不到的节点、零风险路线、空路线、被 1e-6 托底的分母。
## 只解释原校准的结果：不调权重，不把偏出风格档位当作拒绝出图的条件；不改图。
class_name Mod321Scores
extends RefCounted

const K := preload("res://core/run/mod_321/mod321_keys.gd")
const FLOOR := 1e-6


static func explain(g: MapGraph, cfg: RingMapConfig, raw: Variant = {}) -> Dictionary:
	var sw := K.resolve(raw)
	if not sw["on"]:
		return sw
	if g == null or cfg == null:
		return {"on": true, "why": "no_graph"}
	var count := {}
	for route in g.routes:
		for id in (route.get("node_ids", []) as Array):
			count[int(id)] = int(count.get(int(id), 0)) + 1
	var rows: Array = []
	var sums: Array = []
	for i in g.routes.size():
		var route: Dictionary = g.routes[i]
		var nodes: Array = []
		var risk := 0.0
		var reward := 0.0
		var missing: Array = []
		var shared: Array = []
		for raw_id in (route.get("node_ids", []) as Array):
			var id := int(raw_id)
			var n := g.get_node(id)
			if n == null:
				missing.append(id)
				continue
			var s := RingTypeAssigner.node_score(cfg, n)
			risk += float(s["risk"])
			reward += float(s["reward"])
			if int(count[id]) > 1:
				shared.append(id)
			nodes.append({"id": id, "type": String(n.type), "danger": n.danger, "risk": s["risk"], "reward": s["reward"], "routes": count[id]})
		sums.append({"risk": risk, "reward": reward})
		var style := cfg.style_by_id(StringName(String(route.get("style", ""))))
		rows.append({"i": i, "style": String(route.get("style", "")), "has_style": style != null, "nodes": nodes, "risk": risk, "reward": reward,
			"missing": missing, "shared": shared, "empty": nodes.is_empty(), "zero_risk": risk <= 0.0,
			"risk_floored": risk < FLOOR, "stored_risk_x100": int(route.get("risk_x100", -1)), "stored_reward_x100": int(route.get("reward_x100", -1)),
			"stored_same": route.has("risk_x100") and int(route["risk_x100"]) == roundi(risk * 100.0) and int(route.get("reward_x100", -1)) == roundi(reward * 100.0),
			"risk_band": style.risk_band if style != null else Vector2.ZERO, "reward_band": style.reward_band if style != null else Vector2.ZERO})
	var n_routes := sums.size()
	var raw_mean_risk := 0.0
	var raw_mean_reward := 0.0
	for s in sums:
		raw_mean_risk += float(s["risk"])
		raw_mean_reward += float(s["reward"])
	raw_mean_risk /= maxi(1, n_routes)
	raw_mean_reward /= maxi(1, n_routes)
	var mean_risk := maxf(raw_mean_risk, FLOOR)
	var mean_reward := maxf(raw_mean_reward, FLOOR)
	var ratios: Array = []
	for i in rows.size():
		var r: Dictionary = rows[i]
		var ratio := float(r["reward"]) / maxf(float(r["risk"]), FLOOR)
		ratios.append(ratio)
		r["rel_risk"] = float(r["risk"]) / mean_risk
		r["rel_reward"] = float(r["reward"]) / mean_reward
		r["ratio"] = ratio
		if r["has_style"]:
			var rb: Vector2 = r["risk_band"]
			var wb: Vector2 = r["reward_band"]
			r["risk_inside"] = float(r["rel_risk"]) >= rb.x and float(r["rel_risk"]) <= rb.y
			r["reward_inside"] = float(r["rel_reward"]) >= wb.x and float(r["rel_reward"]) <= wb.y
	var lo: float = ratios.min() if not ratios.is_empty() else 0.0
	var hi: float = ratios.max() if not ratios.is_empty() else 0.0
	var mean_ratio := 0.0
	for x in ratios:
		mean_ratio += float(x)
	var raw_mean_ratio := mean_ratio / maxi(1, ratios.size())
	mean_ratio = maxf(raw_mean_ratio, FLOOR)
	var spread := (hi - lo) / mean_ratio
	var orig_scores := RingTypeAssigner.route_scores(g, cfg)
	var orig := RingTypeAssigner.bands_of(orig_scores)
	var same := orig_scores.size() == sums.size()
	for i in mini(orig_scores.size(), sums.size()):
		same = same and is_equal_approx(float(orig_scores[i]["risk"]), float(sums[i]["risk"])) and is_equal_approx(float(orig_scores[i]["reward"]), float(sums[i]["reward"]))
		same = same and is_equal_approx(float(orig["rel"][i]["risk"]), float(rows[i]["rel_risk"])) and is_equal_approx(float(orig["rel"][i]["reward"]), float(rows[i]["rel_reward"])) \
			and is_equal_approx(float(orig["rel"][i]["ratio"]), float(rows[i]["ratio"]))
	same = same and is_equal_approx(float(orig["ev_spread"]), spread)
	return {"on": true, "why": "ok", "routes": rows, "mean_risk": mean_risk, "mean_reward": mean_reward, "mean_ratio": mean_ratio,
		"raw_mean_risk": raw_mean_risk, "raw_mean_reward": raw_mean_reward, "raw_mean_ratio": raw_mean_ratio,
		"floored": {"mean_risk": raw_mean_risk < FLOOR, "mean_reward": raw_mean_reward < FLOOR, "mean_ratio": raw_mean_ratio < FLOOR},
		"lo": lo, "hi": hi, "ev_spread": spread, "ev_tolerance": cfg.ev_tolerance, "spread_inside": spread <= cfg.ev_tolerance,
		"same": same}
