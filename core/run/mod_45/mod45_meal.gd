## MOD-45 A1：采集记载按实例交给熬汤。同一份 [P07GardenerSeedPractice] 记录：自然收种、移种、借地、接枝、赠送的来源 / 章号 /
## UID / 入囊原因 / 消耗状态由 [Mod21Garden] 按采集开关读出（[method rows]），熬汤（预览、开战、生吃）走 MOD-36 的 Mod36Soup，
## 调用时 06P3 / 06P4 关着照 MOD-21 临时拿出持牌表（[method Mod21Garden._with]），所以两边看到的是同一批原料、同一个入囊判定。
##
## 预览带本层戳（关着的键 + 章号 + 日志条数 + 两件的移交行），提交先认同号重发（只回第一次，不扣料不开战），再核：
## 同一 UID 两次 = dup；提交的两件不是预览那两件（同名换件也算）= swap；戳变了（开关、章、任何一步、两件状态）= stale，附新预览。
## 都过了才交 Mod36Soup.fight，原料、用牌、留籽、开战全是原服务的事。下锅与读回不调尝鲜，不发经验。
## 赠送件不入囊就是原服务的 not_counted；接枝换进囊的赠送件按原规则算数（见记录的问题 1）。
class_name Mod45Meal
extends RefCounted

const R := preload("res://core/run/faith/p07_gardener_seed.gd")

const X_DUP := "mod45:dup"
const X_SWAP := "mod45:swap"
const X_STALE := "mod45:stale"


static func _soup() -> Variant:
	return Mod45Keys.m36(Mod45Keys.M36_SOUP)


#region handover
## 一件的移交行：{uid, id, src, ch, at, held, gone, reason（入囊原因，"" = 不入囊）, counted, own（亲采）, edible}
static func row(p: P07GardenerSeedPractice, cfg: Mod45Config, uid: int) -> Dictionary:
	var q := p.piece(uid)
	if q.is_empty():
		return {"uid": uid, "id": "", "src": "", "ch": 0, "at": "", "held": false, "gone": "", "reason": "", "counted": false,
			"own": false, "edible": false}
	var why := Mod21Garden.reason_of(p, cfg.c21, uid)
	return {"uid": uid, "id": String(q["id"]), "src": String(q["src"]), "ch": int(q.get("ch", 0)), "at": String(q.get("at", "")),
		"held": bool(q["held"]), "gone": String(q.get("gone", "")), "reason": why, "counted": why != "",
		"own": Mod21Garden.own_pick(p, cfg.c21, uid), "edible": R.is_edible(String(q["id"]))}


## 全部件的移交行（含已消耗）
static func rows(p: P07GardenerSeedPractice, cfg: Mod45Config) -> Array:
	var out: Array = []
	for q in p.pieces():
		out.append(row(p, cfg, int(q["uid"])))
	return out


static func _sig(r: Dictionary) -> String:
	return "%d:%s:%s:%d:%s:%s:%s" % [int(r["uid"]), r["id"], r["src"], int(r["ch"]), "h" if bool(r["held"]) else "-", r["gone"], r["reason"]]


## 本层戳：关着的键 @ 章 @ 日志条数 @ 两件移交行
static func stamp(p: P07GardenerSeedPractice, cfg: Mod45Config, a: int, b: int) -> String:
	return "%s@ch%d@log%d@%s|%s" % [",".join(cfg.off_keys()), p.chapter(), (p.record["log"] as Array).size(),
		_sig(row(p, cfg, a)), _sig(row(p, cfg, b))]
#endregion


#region acts
static func _absent(p: P07GardenerSeedPractice) -> Dictionary:
	var now := p.pouch()
	return {"why": Mod45Keys.WHY_ABSENT, "before": now, "after": now, "diff": R.diff(now, now), "lapse": 0, "stamp": "",
		"stamp45": "", "pair": [], "rows": [], "plan": {}, "out": {}, "kept": [], "dropped": [], "replay": false, "fresh": {},
		"brief": {}, "xp": 0}


## 熬汤预览（什么都不变）：Mod36Soup.look 的形状 + rows（两件的移交行）+ stamp45
static func look(p: P07GardenerSeedPractice, cfg: Mod45Config, a: int, b: int) -> Dictionary:
	if not cfg.ready36():
		return _absent(p)
	var out: Dictionary
	if a == b:
		var now := p.pouch()
		out = {"why": X_DUP, "before": now, "after": now, "diff": R.diff(now, now), "lapse": 0, "stamp": "", "pair": [a, b]}
	else:
		var s: Variant = _soup()
		out = Mod21Garden._with(p, cfg.c21, func() -> Dictionary: return s.look(p, cfg.c36, a, b))
	out["rows"] = [row(p, cfg, a), row(p, cfg, b)]
	out["stamp45"] = stamp(p, cfg, a, b)
	return out


## 开战（带汤或不带）。[param opts] 同 Mod36Soup.fight：soup [a, b]、row、id（确认号）、look（本层预览）。
## 返回 Mod36Soup.fight 的结果 + rows（开战前两件的移交行）+ xp（这一步的经验变化，应为 0）
static func fight(p: P07GardenerSeedPractice, cfg: Mod45Config, rec: Dictionary, opts: Dictionary = {}) -> Dictionary:
	if not cfg.ready36():
		return _absent(p)
	var s: Variant = _soup()
	var id := String(opts.get("id", ""))
	var xp0 := int(p.record.get("xp", 0))
	if id != "" and (rec["confirms"] as Dictionary).has(id):
		var first: Dictionary = Mod21Garden._with(p, cfg.c21, func() -> Dictionary: return s.fight(p, cfg.c36, rec, opts))
		first["xp"] = int(p.record.get("xp", 0)) - xp0
		return first
	var soup: Array = opts.get("soup", [])
	var pre: Array = []
	if soup.size() == 2:
		var a := int(soup[0])
		var b := int(soup[1])
		pre = [row(p, cfg, a), row(p, cfg, b)]
		if a == b:
			return _no(p, cfg, X_DUP, soup)
		var lk: Dictionary = opts.get("look", {})
		if not lk.is_empty():
			var pair: Array = lk.get("pair", [])
			if pair.size() != 2 or int(pair[0]) != a or int(pair[1]) != b:
				return _no(p, cfg, X_SWAP, soup)
			if String(lk.get("stamp45", "")) != stamp(p, cfg, a, b):
				return _no(p, cfg, X_STALE, soup)
	var res: Dictionary = Mod21Garden._with(p, cfg.c21, func() -> Dictionary: return s.fight(p, cfg.c36, rec, opts))
	res["rows"] = pre
	res["xp"] = int(p.record.get("xp", 0)) - xp0
	return res


static func _no(p: P07GardenerSeedPractice, cfg: Mod45Config, why: String, soup: Array) -> Dictionary:
	var fresh := look(p, cfg, int(soup[0]), int(soup[1])) if why != X_DUP else {}
	return {"why": why, "plan": {}, "out": {}, "kept": [], "dropped": [], "replay": false, "fresh": fresh, "brief": {},
		"rows": [row(p, cfg, int(soup[0])), row(p, cfg, int(soup[1]))], "xp": 0}


## 生吃：Mod36Soup.eat（留籽关着还原本章留籽）在采集开关下（06P4 关着不发经验）。{why, dropped, xp, counted}
static func eat(p: P07GardenerSeedPractice, cfg: Mod45Config, rec: Dictionary, uid: int) -> Dictionary:
	if not cfg.ready36():
		return {"why": Mod45Keys.WHY_ABSENT, "dropped": [], "xp": 0, "counted": false}
	var s: Variant = _soup()
	var xp0 := int(p.record.get("xp", 0))
	var counted := Mod21Garden.reason_of(p, cfg.c21, uid) != ""
	var out: Dictionary = Mod21Garden._with(p, cfg.c21, func() -> Dictionary: return s.eat(p, cfg.c36, rec, uid))
	out["xp"] = int(p.record.get("xp", 0)) - xp0
	out["counted"] = counted and String(out["why"]) == R.X_OK
	return out


## 达标判定（MOD-36 的 verdict：真做了汤且开场盾 ≥ 9）
static func verdict(p_brief: Dictionary) -> Dictionary:
	var s: Variant = _soup()
	if s == null:
		return {"met": false, "why": Mod45Keys.WHY_ABSENT}
	return s.verdict(p_brief)


static func fresh_rec() -> Dictionary:
	return {"confirms": {}, "dropped": []}
#endregion
