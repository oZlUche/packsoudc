## MOD-36：06S1 新熬汤 / 06P2 新留籽两个开关，套在 L2-11 [P07GardenerSeedPractice] 上（soup_look / eat / fight 原样调用）。
##
## 两项都开 = 与原服务逐字一致（直接调原 soup_look、eat、fight）。熬汤关着：带汤的开战请求在原服务之前拒（soup_off），
## 不扣料、不开战、不记用牌；不带汤的普通开战与生吃照常。留籽关着：本章此前合法的留籽照留照算；之后的生吃、熬汤
## 不再新记（原服务把种类记进 p2 之后，本层按动作前的快照还原本章这一格），不替玩家换料。
## 带汤 + 留籽关：原 fight 在扣料与算开场之间没有「不记新留籽」的入口，本层用同一组原件（soup_why、_soup_into、
## pouch、play_plan）把这一场照原顺序走一遍，只在扣料后把本章留籽还原（[constant BLOCKED]）。
## 确认带确认号：同号再来只回第一次的结果，不再开战；带着预览确认而开关或演练已变 = 拒（stale），附新预览。
## 汤按本场开场快照（plan.soup）自动结算：战斗里何时喝、喝不喝全是原战斗的事，开关事后再变不改已打完的一场。
class_name Mod36Soup
extends RefCounted

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const F := preload("res://core/run/faith/p07_gardener_seed_fight.gd")
const E := preload("res://core/run/faith/p07_gardener_seed_effect.gd")

const X_SOUP_OFF := "soup_off"   # 06S1 新熬汤关着
const X_STALE := "stale"         # 预览之后开关或演练变了
const GOAL := 9

const BLOCKED := [
	{"at": "P07GardenerSeedPractice.fight: _soup_into notes 06P2 kinds before the opening pouch (core/run/faith/p07_gardener_seed_practice.gd)",
		"need": "fight(opts) takes keep: false → the soup's pieces still leave, note_kept is skipped; eat(uid, keep = true) the same"},
	{"at": "P07GardenerSeedPractice.fight / soup_look have no switch for 06S1",
		"need": "the host refuses a soup request before fight while soup.new is off (Mod36Soup.X_SOUP_OFF)"},
]


static func fresh_rec() -> Dictionary:
	return {"confirms": {}, "dropped": []}


static func _kept_now(p: P07GardenerSeedPractice) -> Variant:
	var d: Dictionary = p.record.get("p2", {})
	var v: Variant = d.get(str(p.chapter()))
	if v is Array:
		return (v as Array).duplicate()
	return null


static func _put_back(rec: Dictionary, key: String, had: Variant) -> Array:
	var d: Dictionary = rec["p2"]
	var now: Array = d.get(key, [])
	var was: Array = had if had is Array else []
	var gone: Array = []
	for id in now:
		if not was.has(id):
			gone.append(id)
	if had == null:
		d.erase(key)
	else:
		d[key] = (had as Array).duplicate()
	return gone


## 本层的版本戳：关着的键 + 演练日志条数（任何一步都会加一条）
static func stamp(p: P07GardenerSeedPractice, cfg: Mod36Config) -> String:
	return "%s|%d" % [",".join(cfg.off_keys()), (p.record["log"] as Array).size()]


## 熬汤预览（什么都不变）：原 soup_look 的形状 + stamp + seed（留籽开着）；熬汤关着 why = soup_off
static func look(p: P07GardenerSeedPractice, cfg: Mod36Config, a: int, b: int) -> Dictionary:
	var out: Dictionary
	if not cfg.on(Mod36Keys.SOUP):
		var now := p.pouch()
		out = {"why": X_SOUP_OFF, "before": now, "after": now, "diff": R.diff(now, now), "lapse": 0}
	elif cfg.on(Mod36Keys.SEED):
		out = p.soup_look(a, b)
	else:
		var before := p.pouch()
		var why := R.soup_why(p.record, p.held(), a, b)
		var after := before
		if why == R.X_OK:
			var copy := p.record.duplicate(true)
			var key := str(p.chapter())
			var had: Variant = _kept_now(p)
			P._soup_into(copy, a, b, p.held())
			_put_back(copy, key, had)
			after = R.pouch(copy, p.held())
		out = {"why": why, "before": before, "after": after, "diff": R.diff(before, after), "lapse": 0}
	out["stamp"] = stamp(p, cfg)
	out["pair"] = [a, b]
	return out


## 生吃（原 eat）；留籽关着时把本章留籽还原到吃之前。{why, dropped（本该新记、没记的种类）}
static func eat(p: P07GardenerSeedPractice, cfg: Mod36Config, rec: Dictionary, uid: int) -> Dictionary:
	var key := str(p.chapter())
	var had: Variant = _kept_now(p)
	var why := p.eat(uid)
	var gone: Array = []
	if why == R.X_OK and not cfg.on(Mod36Keys.SEED):
		gone = _put_back(p.record, key, had)
		for id in gone:
			(rec["dropped"] as Array).append({"ch": int(key), "id": id, "by": "eat", "uid": uid})
	return {"why": why, "dropped": gone}


## 开战。[param opts]：soup [a, b]（空 = 不熬汤）、row（原战斗的 kit / foe / seconds）、id（确认号，空 = 不记）、
## look（确认所依据的预览，可空）。返回 {why, plan, out, kept, dropped, replay, fresh（stale 时的新预览）}
static func fight(p: P07GardenerSeedPractice, cfg: Mod36Config, rec: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var id := String(opts.get("id", ""))
	var done: Dictionary = rec["confirms"]
	if id != "" and done.has(id):
		var first: Dictionary = (done[id] as Dictionary).duplicate(true)
		first["replay"] = true
		return first
	var soup: Array = opts.get("soup", [])
	var row: Dictionary = opts.get("row", {})
	if not soup.is_empty() and not cfg.on(Mod36Keys.SOUP):
		return _no(X_SOUP_OFF)
	var lk: Dictionary = opts.get("look", {})
	if not lk.is_empty() and String(lk.get("stamp", "")) != stamp(p, cfg):
		var r := _no(X_STALE)
		r["fresh"] = look(p, cfg, int(soup[0]), int(soup[1])) if soup.size() == 2 else {}
		return r
	var res: Dictionary
	if soup.is_empty() or cfg.on(Mod36Keys.SEED):
		var before := (p.record["fights"] as Array).size()
		var o := p.fight({"soup": soup, "row": row})
		if String(o["why"]) != R.X_OK:
			return _no(String(o["why"]))
		var f: Dictionary = (p.record["fights"] as Array)[before]
		res = {"why": R.X_OK, "plan": o["plan"], "out": o["out"], "kept": f["kept"], "dropped": []}
	else:
		res = _fight_seed_off(p, rec, soup, row)
		if String(res["why"]) != R.X_OK:
			return res
	res["replay"] = false
	res["fresh"] = {}
	res["brief"] = brief(res)
	if id != "":
		var keep := res.duplicate(true)
		keep.erase("out")
		done[id] = keep
	return res


static func _no(why: String) -> Dictionary:
	return {"why": why, "plan": {}, "out": {}, "kept": [], "dropped": [], "replay": false, "fresh": {}, "brief": {}}


## 带汤、留籽关：原 fight 的同一顺序（soup_why → 关事件 → 扣料 → 用牌 → 开场 → 战斗 → 记一场），扣料后还原本章留籽
static func _fight_seed_off(p: P07GardenerSeedPractice, rec: Dictionary, soup: Array, row: Dictionary) -> Dictionary:
	var a := int(soup[0])
	var b := int(soup[1])
	var why := R.soup_why(p.record, p.held(), a, b)
	if why != R.X_OK:
		return _no(why)
	p.record["event"] = {}
	var key := str(p.chapter())
	var had: Variant = _kept_now(p)
	P._soup_into(p.record, a, b, p.held())
	var gone := _put_back(p.record, key, had)
	for g in gone:
		(rec["dropped"] as Array).append({"ch": int(key), "id": g, "by": "soup", "uid": 0})
	(p.record["uses"] as Array).append({"card": "06S1", "ch": p.chapter(), "uids": [a, b]})
	var bag := p.pouch()
	var plan := {"kinds": int(bag["kinds"]), "shield": int(bag["shield"]), "p1": int(bag["p1"]),
		"soup": int(R.NUMBERS["s1_heal"])}
	var out := F.play_plan(plan, row)
	var n := (p.record["fights"] as Array).size() + 1
	(p.record["fights"] as Array).append({"n": n, "ch": p.chapter(), "kinds": plan["kinds"], "shield": plan["shield"],
		"p1": plan["p1"], "soup": plan["soup"], "hp": int(out["my_hp"]), "max": int(out["my_max"]),
		"mix": int((out["mix"] as Dictionary).get("got", 0)), "souped": int((out["soup"] as Dictionary).get("got", 0)),
		"kept": []})
	(p.record["log"] as Array).append({"act": "fight", "n": n, "kinds": plan["kinds"], "shield": plan["shield"],
		"p1": plan["p1"], "soup": soup.duplicate(), "kept": [], "hp": int(out["my_hp"]), "max": int(out["my_max"]),
		"ch": p.chapter(), "mod36": "seed_off"})
	return {"why": R.X_OK, "plan": plan, "out": out, "kept": [], "dropped": gone}


## 一场的摘要：开场种类 / 盾 / 06P1 档 / 汤是否备好；战斗里汤（-1 = 未触发）、额外档、结束生命与上限
static func brief(res: Dictionary) -> Dictionary:
	if res.get("out", {}).is_empty():
		return res.get("brief", {})
	var out: Dictionary = res["out"]
	var pl: Dictionary = res["plan"]
	var sl: Dictionary = out["soup"]
	var mx: Dictionary = out["mix"]
	return {"kinds": int(pl["kinds"]), "shield": int(pl["shield"]), "p1": int(pl["p1"]), "ready": int(pl["soup"]) > 0,
		"soup": int(sl.get("got", 0)) if String(sl.get("act", "")) == E.A_SOUP else -1,
		"soup_dead": String(sl.get("act", "")) == E.A_SOUP_DEAD,
		"mix": int(mx.get("got", 0)) if not mx.is_empty() else -1, "end": int(out["my_hp"]), "max": int(out["my_max"]),
		"took": F.shield_total(out), "kept": res.get("kept", []).duplicate()}


## 判定：真做了汤（本场备好）且开场盾 ≥ 9。没熬汤的 9 盾不算
static func verdict(b: Dictionary) -> Dictionary:
	if b.is_empty():
		return {"met": false, "why": "none"}
	if not bool(b["ready"]):
		return {"met": false, "why": "soup"}
	if int(b["shield"]) < GOAL:
		return {"met": false, "why": "shield"}
	return {"met": true, "why": ""}
