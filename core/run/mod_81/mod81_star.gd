## MOD-81：改星结果与地图一起提交。MOD-71 的替身与原对象共用世界和记录（原服务一边走一边写真实对象）；本层给
## confirm / choose / adopt / keep 一个隔离提交接口：
## - [method look]（只读）给凭据 {map 地图版本, pending 待选身份}；地图版本 = 图名@章@整份地图与行进的摘要，
##   待选身份 = 待选（点、原型、候选顺序、双选、距离）的摘要，没有待选为空；
## - 提交：同号先查请求簿（同参只读回首次回执，异参拒）；核凭据的地图版本与待选身份（跨图、换过待选都拒）；
##   确认还要过 MOD-24 闸门（同 MOD-71）；然后在隔离件上走原服务：地图由存档形式重建一份、记录与请求簿深拷贝、
##   持牌 = 有效持牌；建点后、扣次后、结清前三处可注入失败（[param opts] fail_at），回调（probe）读的是完整旧图；
## - 原规则拒绝：只把隔离件新增的诊断行（至多一行）补进真实日志，别的不动；写入失败（store_fail）整笔丢弃；
## - 成功：提交前再核一次地图版本，一次把地图、记录、请求簿交回。牌号沿用 MOD-71 / MOD-24，不新建键、不迁移。
class_name Mod81Star
extends RefCounted

const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const R := preload("res://core/run/faith/p07_star_reroll.gd")
const M := preload("res://core/run/faith/p07_star_reroll_maps.gd")
const G24 := preload("res://core/run/mod_24/mod24_star.gd")
const S71 := preload("res://core/run/mod_71/mod71_star.gd")
const SH := preload("res://core/run/mod_81/mod81_shadow.gd")

const X_NO_REQ := "mod81:no_req"
const X_REQ_REUSED := "mod81:req_reused"     # 同号异参
const X_MAP := "mod81:map_changed"           # 凭据的地图不是现在这张（跨图 / 地图变过）
const X_PENDING := "mod81:pending_changed"   # 凭据的待选不是现在这一份
const X_FAILED := "mod81:failed"             # 注入失败：整笔丢弃
const X_STORE := "mod81:store_failed"        # 写入失败：整笔丢弃

const DIAG_MAX := 1


static func new_state() -> Dictionary:
	return {"done": {}}


#region read-only
static func map_version(p: P07StarRerollPractice) -> String:
	var body := JSON.stringify({"graph": p.graph().to_dict(), "travel": p.travel().to_dict()}, "", true)
	return "%s@%d@%s" % [p.map_key, p.chapter(), body.sha256_text().substr(0, 16)]


static func pending_id(p: P07StarRerollPractice) -> String:
	var w := p.pending()
	if w.is_empty():
		return ""
	var body := JSON.stringify({"node": int(w["node"]), "from": String(w["from"]), "types": Array(w["types"]).map(func(x: Variant) -> String: return String(x)),
		"two": bool(w.get("two", false)), "dist": int(w.get("dist", -1)), "cards": w.get("cards", [])}, "", true)
	return body.sha256_text().substr(0, 16)


## 凭据：{map, pending}
static func look(p: P07StarRerollPractice) -> Dictionary:
	return {"map": map_version(p), "pending": pending_id(p)}
#endregion


#region isolated copy
## 隔离件：地图由存档形式重建一份，记录深拷贝，持牌 = 有效持牌；真实对象不动
static func shadow(p: P07StarRerollPractice, cfg: Mod24Config) -> Mod81Shadow:
	var off := cfg.off_cards()
	var sh := SH.new() as Mod81Shadow
	sh.map_key = p.map_key
	sh.seed_base = p.seed_base
	sh.faithless = p.faithless
	sh.picking = p.picking
	sh.no_enemies = p.no_enemies
	sh.world = M.world(p.map_key, p.no_enemies, {"graph": p.graph().to_dict(), "travel": p.travel().to_dict()})
	sh.record = p.record.duplicate(true)
	sh.picks = p.picks.filter(func(r: Variant) -> bool: return not off.has(String((r as Dictionary).get("card", ""))))
	return sh


static func _commit(p: P07StarRerollPractice, cfg: Mod24Config, st: Dictionary, req: String, ticket: Dictionary, kind: String,
		args: Dictionary, f: Callable, opts: Dictionary) -> Dictionary:
	if req == "":
		return {"why": X_NO_REQ, "req": req, "replay": false}
	var sig := JSON.stringify({"kind": kind, "args": args, "map": String(ticket.get("map", "")), "pending": String(ticket.get("pending", ""))}, "", true)
	var done: Dictionary = st["done"]
	if done.has(req):
		var first: Dictionary = (done[req] as Dictionary).duplicate(true)
		if String(first.get("sig", "")) != sig:
			return {"why": X_REQ_REUSED, "req": req, "replay": false}
		first["replay"] = true
		return first
	var ver := map_version(p)
	if String(ticket.get("map", "")) != ver:
		return {"why": X_MAP, "req": req, "replay": false}
	if String(ticket.get("pending", "")) != pending_id(p):
		return {"why": X_PENDING, "req": req, "replay": false}
	if kind == "confirm":
		var gate := G24.gate(cfg, args.get("opts", {}))
		if gate != "":
			return {"why": gate, "req": req, "replay": false, "off": true}
	var sh := shadow(p, cfg)
	var fail_at := String(opts.get("fail_at", ""))
	var probe: Variant = opts.get("probe", null)
	var hit := {"stage": ""}
	sh.hook = func(stage: String) -> void:
		if probe is Callable:
			(probe as Callable).call(p, stage)
		if stage == fail_at and String(hit["stage"]) == "":
			hit["stage"] = stage
	var log0 := (p.record["log"] as Array).size()
	var raw: Dictionary = f.call(sh)
	var out: Dictionary = S71._plain(raw) if raw.has("types") else raw.duplicate()
	sh.hook = Callable()
	if String(hit["stage"]) != "":
		return {"why": X_FAILED, "stage": String(hit["stage"]), "req": req, "replay": false}
	if String(out.get("why", "")) != R.W_OK:
		var extra: Array = (sh.record["log"] as Array).slice(log0, log0 + DIAG_MAX)
		(p.record["log"] as Array).append_array(extra.duplicate(true))
		out["req"] = req
		out["replay"] = false
		return out
	if bool(opts.get("store_fail", false)):
		return {"why": X_STORE, "req": req, "replay": false}
	if map_version(p) != ver:
		return {"why": X_MAP, "req": req, "replay": false}
	out["req"] = req
	out["replay"] = false
	out["sig"] = sig
	out["map_after"] = map_version(sh)
	var book: Dictionary = done.duplicate(true)
	book[req] = out.duplicate(true)
	p.world = sh.world
	p.record = sh.record
	st["done"] = book
	return out
#endregion


#region acts
static func confirm(p: P07StarRerollPractice, cfg: Mod24Config, st: Dictionary, req: String, ticket: Dictionary, id: int,
		opts: Dictionary = {}, how: Dictionary = {}) -> Dictionary:
	return _commit(p, cfg, st, req, ticket, "confirm", {"id": id, "opts": opts},
		func(sh: P07StarRerollPractice) -> Dictionary: return sh.confirm(id, opts), how)


## 结清（已得权益，不看开关，同 MOD-71）
static func choose(p: P07StarRerollPractice, cfg: Mod24Config, st: Dictionary, req: String, ticket: Dictionary, i: int,
		how: Dictionary = {}) -> Dictionary:
	return _commit(p, cfg, st, req, ticket, "choose", {"i": i}, func(sh: P07StarRerollPractice) -> Dictionary: return sh.choose(i), how)


static func adopt(p: P07StarRerollPractice, cfg: Mod24Config, st: Dictionary, req: String, ticket: Dictionary,
		how: Dictionary = {}) -> Dictionary:
	return _commit(p, cfg, st, req, ticket, "adopt", {}, func(sh: P07StarRerollPractice) -> Dictionary: return sh.adopt(), how)


static func keep(p: P07StarRerollPractice, cfg: Mod24Config, st: Dictionary, req: String, ticket: Dictionary,
		how: Dictionary = {}) -> Dictionary:
	return _commit(p, cfg, st, req, ticket, "keep", {}, func(sh: P07StarRerollPractice) -> Dictionary: return sh.keep(), how)


## 走路、换章、只读查询照 MOD-71
static func step_to(p: P07StarRerollPractice, cfg: Mod24Config, id: int) -> Dictionary:
	return S71.step_to(p, cfg, id)


static func next_chapter(p: P07StarRerollPractice, cfg: Mod24Config) -> Dictionary:
	return S71.next_chapter(p, cfg)


## 对照：{map, pending, types（待选原候选顺序）, left, nodes（每点 id:有效类型）, edges, changed}
static func facts(p: P07StarRerollPractice) -> Dictionary:
	var nodes: Array = []
	var ids: Array = p.graph().nodes.keys()
	ids.sort()
	for id in ids:
		nodes.append("%d:%s" % [int(id), String(NodeEvents.effective_type(p.graph().get_node(int(id))))])
	var g: Dictionary = p.graph().to_dict()
	return {"map": map_version(p), "pending": pending_id(p), "types": S71.rights(p)["types"], "left": p.left(),
		"nodes": nodes, "edges": JSON.stringify(g.get("edges", []), "", true).sha256_text().substr(0, 16),
		"changed": (p.record["changed"] as Dictionary).keys()}
#endregion
