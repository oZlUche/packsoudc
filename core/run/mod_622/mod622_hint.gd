## MOD-622 隔离副本：店屏这一次推的首访提示「只撤这一条」，回地图按日晷边界重排还挂着的卷。
## 认条不认字：进店推句前后比告示层里每一卷（卷对象）与每条排队（那一份字典）是不是同一个，新冒出来的那一份就是这一次的首访提示（记成凭据）；
## 排队那一份上卷时（宿主按排队顺序把字典换成新卷），认「这份字典刚离开排队、同时新出的那一卷」。撤只撤凭据指着的那一卷 / 那一条，
## 同字的别的卷、紧急告警、排队、最近记录都不碰。重排只挪卷顶、按地图的卷数再排一次队，挂着的卷剩余时间、挂了多久、要紧与否原样；不清全局队列。
## 告示层按属性名 / 方法名读写（core 里不点界面类名）。
class_name Mod622Hint
extends RefCounted


## 告示层此刻所有卷对象与排队字典（比「是不是同一个」用）
static func ids(layer: Object) -> Dictionary:
	var out := {"lines": [], "pending": []}
	if layer == null or not is_instance_valid(layer):
		return out
	for l: Dictionary in layer.get("_lines"):
		(out["lines"] as Array).append(l.get("scroll"))
	for p: Dictionary in layer.get("_pending"):
		(out["pending"] as Array).append(p)
	return out


static func _has_same(arr: Array, x: Variant) -> bool:
	for y in arr:
		if is_same(y, x):
			return true
	return false


## 推句之后：比推之前的 [param before]，新冒出来的那一份记成凭据 {where: line | pending | none, ref, text, urgent, left}；
## 宿主「同一句还挂着只重置时间」时没有新的一份 → where = refreshed（指着原来那一份，不算这一次推的）
static func bind(layer: Object, before: Dictionary) -> Dictionary:
	var now := ids(layer)
	for p: Dictionary in layer.get("_pending"):
		if not _has_same(before["pending"], p):
			return {"where": "pending", "ref": p, "text": String(p["text"]), "urgent": bool(p["urgent"]), "left": float(p["left"]), "moves": 0}
	for l: Dictionary in layer.get("_lines"):
		var s: Object = l.get("scroll")
		if not _has_same(before["lines"], s):
			return {"where": "line", "ref": s, "text": String(s.get("text")), "urgent": bool(l["urgent"]), "left": float(l["left"]), "moves": 0}
	return {"where": "none", "ref": null, "text": "", "urgent": false, "left": 0.0, "moves": 0, "lines": (now["lines"] as Array).size()}


## 凭据跟着宿主走：排队那一份上了卷就改指那一卷；卷收了 / 那一份被挤掉 → gone。[param before] 是上一帧的 [method ids]
static func follow(layer: Object, token: Dictionary, before: Dictionary) -> Dictionary:
	if layer == null or not is_instance_valid(layer):
		token["where"] = "gone"
		return token
	match String(token["where"]):
		"pending":
			if _has_same(layer.get("_pending"), token["ref"]):
				return token
			# 离开了排队：同一帧新出的卷里字一样的那一卷（宿主 _show 照排队字典新造一卷）
			for l: Dictionary in layer.get("_lines"):
				var s: Object = l.get("scroll")
				if not _has_same(before["lines"], s) and String(s.get("text")) == String(token["text"]):
					token["where"] = "line"
					token["ref"] = s
					token["moves"] = int(token["moves"]) + 1
					return token
			token["where"] = "gone"     # 排队满了被挤掉（宿主 PENDING_MAX）或别处收掉
		"line":
			var live := false
			for l: Dictionary in layer.get("_lines"):
				if is_same(l.get("scroll"), token["ref"]):
					live = true
			if not live:
				token["where"] = "gone"
	return token


## 只撤凭据指着的那一份；返回撤的是哪一处（line / pending / gone = 本来就不在了）
static func drop(layer: Object, token: Dictionary) -> String:
	var where := String(token["where"])
	if layer == null or not is_instance_valid(layer):
		return "gone"
	if where == "pending":
		var pend: Array = layer.get("_pending")
		for i in pend.size():
			if is_same(pend[i], token["ref"]):
				pend.remove_at(i)
				token["where"] = "dropped"
				return "pending"
	elif where == "line":
		var lines: Array = layer.get("_lines")
		for i in lines.size():
			if is_same((lines[i] as Dictionary).get("scroll"), token["ref"]):
				layer.call("_drop", i)
				layer.call("_pump")     # 腾出一卷：排着队的顶上来
				token["where"] = "dropped"
				return "line"
	token["where"] = "gone"
	return "gone"


## 回到地图：卷顶挪到 [param top]、卷数按 [param cap]、横向按 [param beside]，再按宿主的排队规则排一次（多出来的老卷按宿主 _pump 收）。
## 返回前后每一卷的 {text, left, age, urgent} 与排队、卷顶，便于比「剩余时间、要紧、历史」没动
static func reflow(layer: Object, top: float, cap: int, beside: float = 0.0) -> Dictionary:
	var b := state(layer)
	layer.call("_place", beside, top)
	layer.set("_cap", maxi(1, cap))
	layer.call("_pump")
	return {"before": b, "after": state(layer)}


static func state(layer: Object) -> Dictionary:
	var out := {"lines": [], "pending": [], "top": 0.0, "cap": 0}
	if layer == null or not is_instance_valid(layer):
		return out
	for l: Dictionary in layer.get("_lines"):
		var s: Object = l.get("scroll")
		(out["lines"] as Array).append({"text": String(s.get("text")), "left": float(l["left"]), "age": float(l["age"]), "urgent": bool(l["urgent"])})
	for p: Dictionary in layer.get("_pending"):
		(out["pending"] as Array).append({"text": String(p["text"]), "left": float(p["left"]), "urgent": bool(p["urgent"])})
	var col: Variant = layer.get("_col")
	out["top"] = (col as Control).offset_top if col is Control else 0.0
	out["cap"] = int(layer.get("_cap"))
	return out


## 「有效店内操作」：这一下之后店里有东西变了（屏、秤上 / 背包 / 地上、钱、成交次数、背包窗开合）。只换了焦点不算（点到灰掉的【成交】也会抢焦点）。
## [param a] / [param b] 是驱动按下前后的店内签名（[method Mod622Run.sig]）；返回 {valid, changed: [哪几项变了]}
static func classify(a: Dictionary, b: Dictionary) -> Dictionary:
	var changed: Array[String] = []
	for k in a:
		if k in ["t"]:
			continue
		if str(a[k]) != str(b.get(k)):
			changed.append(String(k))
	var real := changed.filter(func(k: String) -> bool: return k != "focus")
	return {"valid": not real.is_empty(), "changed": changed}
