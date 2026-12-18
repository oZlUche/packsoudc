## MOD-138：多种资源点的选项与本次搜索。原 NodeEvents（resource_variant / _pick_kind / _apply_kind）、ResourceNodes、SearchSession 一律只读。
##
## 只管资源点上「选哪一种 → 这一次搜索会话」的交接：普通搜索续玩、出生选点不归本卡。
## - 模式：single（只有一种）/ pick（宿主倾向开了且本卡手选开：原分项，选哪种搜哪种）/ random（手选关或宿主没开：原随机路径）。
## - look 只读：按节点、可选种类、本次搜索序号（node.content.searches）列选项；random 模式下预告这一次会随机到的那一种，
##   用和原 _pick_kind 同一条种子现算，不碰任何随机状态。凭据带 stamp（存档、节点、待选事件、显示的那份事件、模式、种类、序号、已选、开关）。
## - go(ticket, req)：stamp 变了 = stale（旧选项）；同请求号同凭据 = replay（不再搜），凭据不同 = req_reused；
##   搜索关了，开搜索的选项拒（search_off），别的选项照旧；然后只调一次原 choose。
##   random 模式下宿主倾向开着：choose 那一下把待选事件换成未拆的原事件、宿主手选位临时关，原随机路径走完再还原。
## - 回执：本次的种类、标签、混入比例、搜前 / 搜后序号、抽取次数、随机状态前后。
class_name Mod138Kind
extends RefCounted

const X_NO_PENDING := "mod138:no_pending"
const X_NOT_RESOURCE := "mod138:not_resource"
const X_NO_OPTION := "mod138:no_option"
const X_STALE := "mod138:stale"
const X_SEARCH_OFF := "mod138:search_off"
const X_REFUSED := "mod138:refused"
const X_REPLAY := "mod138:replay"
const X_REQ_REUSED := "mod138:req_reused"

const M_SINGLE := "single"
const M_PICK := "pick"
const M_RANDOM := "random"

var run: RunState = null
var cfg: Mod138Config = null
var save_id: String = ""
var book: Dictionary = {}


static func fresh_book() -> Dictionary:
	return {"reqs": {}}


func _init(p_run: RunState, p_cfg: Mod138Config, p_save: String, p_book: Dictionary = {}) -> void:
	run = p_run
	cfg = p_cfg if p_cfg != null else Mod138Config.from({})
	save_id = p_save
	book = p_book if not p_book.is_empty() else fresh_book()


func _ev() -> NodeEvents:
	return run.events if run != null else null


## 这个点按哪种模式出选项
func mode_of(node: MapNode) -> String:
	if ResourceNodes.kinds_of(node).size() < 2:
		return M_SINGLE
	return M_PICK if _ev().resource_pick and cfg.pick_on() else M_RANDOM


## 拆过的那份 → 原事件；本来就是原事件 = 原样
func _base_def(def: EventDef) -> EventDef:
	var id := String(def.id)
	var at := id.find(NodeEvents.RESOURCE_SUFFIX)
	if at < 0:
		return def
	var base := _ev().def_by_id(StringName(id.substr(0, at)))
	return base if base != null else def


## 这一次给玩家看的那份事件：pick = 原分项（原 resource_variant 现合成）；其他 = 未拆的原事件
func _shown_def(node: MapNode, def: EventDef, mode: String) -> EventDef:
	var base := _base_def(def)
	if mode != M_PICK:
		return base
	var was := _ev().resource_pick
	_ev().resource_pick = true
	var made := _ev().resource_variant(node, base)
	_ev().resource_pick = was
	return made


## random 模式这一次会随机到哪一种：和原 _pick_kind 同一条种子（节点 content_seed + 本次序号），新建一个随机数现算，不动别人的
static func expected_random(node: MapNode, searches: int) -> String:
	var kinds := ResourceNodes.kinds_of(node)
	if kinds.size() < 2:
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%s" % [node.content_seed, "resource_kind:%d" % searches])
	return String(kinds[rng.randi_range(0, kinds.size() - 1)])


static func _opens(o: EventOption) -> Array:
	for out in o.outcomes:
		if out is OpenSearch:
			return [true, (out as OpenSearch).kind]
	return [false, ""]


func _rng_now(node: MapNode) -> String:
	var s := _ev().current_search
	if s != null and s.node == node and s.rng != null:
		return str(s.rng.state)
	return String(node.content.get(SearchSession.RNG_KEY, "fresh"))


## 只读：模式、种类、本次序号、选项（各自开不开搜索、搜哪一种、能不能选）、random 的预告、stamp
func look() -> Dictionary:
	var ev := _ev()
	if ev == null or ev.pending.is_empty():
		return {"why": X_NO_PENDING}
	var node := ev.pending_node()
	var def := ev.pending_event()
	if node == null or def == null or not ResourceNodes.is_resource(node):
		return {"why": X_NOT_RESOURCE}
	var mode := mode_of(node)
	var shown := _shown_def(node, def, mode)
	var searches := int(node.content.get("searches", 0))
	var kinds := ResourceNodes.kinds_of(node)
	var ctx := ev._event_ctx(node)
	var opts: Array = []
	for i in shown.options.size():
		var o := shown.options[i] as EventOption
		var op := _opens(o)
		var why := o.locked_reason(ctx)
		if bool(op[0]) and not cfg.search_on():
			why = X_SEARCH_OFF
		opts.append({"i": i, "label": o.label_for("zh"), "opens": op[0], "kind": op[1], "ok": why == "", "why": why})
	var expect := expected_random(node, searches) if mode == M_RANDOM else ""
	var stamp_src := [save_id, node.id, String(def.id), String(shown.id), mode, kinds, searches,
		String(node.content.get(ResourceNodes.PICK, "")), bool(ev.pending.get("search_stage", false)), cfg.query()]
	return {"why": "", "node": node.id, "event": String(def.id), "shown": String(shown.id), "mode": mode, "kinds": kinds,
		"searches": searches, "pick": String(node.content.get(ResourceNodes.PICK, "")), "expect": expect,
		"options": opts, "stamp": JSON.stringify(stamp_src).sha256_text()}


## 玩家点了第 i 项（预览里那份）：凭据
func pick(view: Dictionary, i: int) -> Dictionary:
	if String(view.get("why", "")) != "":
		return {"why": view["why"]}
	var opts: Array = view["options"]
	if i < 0 or i >= opts.size():
		return {"why": X_NO_OPTION}
	var o: Dictionary = opts[i]
	return {"why": "", "i": i, "stamp": view["stamp"], "node": view["node"], "kind": o["kind"], "opens": o["opens"],
		"label": o["label"], "lock": o["why"]}


static func _sig(ticket: Dictionary) -> String:
	return JSON.stringify([ticket.get("i", -1), ticket.get("stamp", ""), ticket.get("kind", "")]).sha256_text()


## 提交：stale / search_off / locked 拒且什么都不动；过了只调一次原 choose
func go(ticket: Dictionary, req: String) -> Dictionary:
	var reqs: Dictionary = book["reqs"]
	var sig := _sig(ticket)
	if reqs.has(req):
		var old: Dictionary = reqs[req]
		if String(old.get("sig", "")) == sig:
			return {"ok": true, "why": X_REPLAY, "receipt": old}
		return {"ok": false, "why": X_REQ_REUSED}
	if String(ticket.get("why", "")) != "":
		return {"ok": false, "why": ticket["why"]}
	var v := look()
	if String(v["why"]) != "":
		# 凭据指的那一屏已经没了（正在搜、点已离开）= 旧选项
		return {"ok": false, "why": X_STALE if String(ticket.get("stamp", "")) != "" else v["why"]}
	if String(v["stamp"]) != String(ticket.get("stamp", "")):
		return {"ok": false, "why": X_STALE}
	var i := int(ticket["i"])
	var o: Dictionary = (v["options"] as Array)[i]
	if not bool(o["ok"]):
		return {"ok": false, "why": o["why"], "lock": o["why"]}
	var ev := _ev()
	var node := ev.pending_node()
	var before := facts(node)
	var old_id := String(ev.pending["event"])
	var was := ev.resource_pick
	ev.pending["event"] = String(v["shown"])
	ev.resource_pick = String(v["mode"]) == M_PICK
	var ok := ev.choose(i)
	ev.resource_pick = was
	if not ok:
		if not ev.pending.is_empty():
			ev.pending["event"] = old_id
		return {"ok": false, "why": X_REFUSED}
	_remap()
	var after := facts(node)
	var rc := {"req": req, "save": save_id, "sig": sig, "node": node.id, "i": i, "label": o["label"], "mode": v["mode"],
		"opens": o["opens"], "chosen": o["kind"], "expect": v["expect"], "kind": after["kind"],
		"searches_before": before["searches"], "searches_after": after["searches"],
		"draws": int(after["searches"]) - int(before["searches"]), "tags": after["tags"], "other_share": after["other_share"],
		"rng_before": before["rng"], "rng_after": after["rng"], "found": after["found"]}
	reqs[req] = rc
	return {"ok": true, "why": "", "receipt": rc}


## choose 里新挂的待选事件（再搜那屏）按宿主手选位还原成原 set_pending 会给的那份
func _remap() -> void:
	var ev := _ev()
	if ev.pending.is_empty():
		return
	var pn := ev.pending_node()
	var pd := ev.pending_event()
	if pn == null or pd == null:
		return
	var vd := ev.resource_variant(pn, _base_def(pd))
	if String(vd.id) != String(pd.id):
		ev.pending["event"] = String(vd.id)


## 这个点此刻：种类、序号、会话标签与混入比例、随机状态、会话找到的
func facts(node: MapNode) -> Dictionary:
	var s := _ev().current_search
	var own := s != null and s.node == node
	return {"kind": ResourceNodes.kind_of(node), "pick": String(node.content.get(ResourceNodes.PICK, "")),
		"searches": int(node.content.get("searches", 0)),
		"tags": (s.only_tags as Array).map(func(x) -> String: return String(x)) if own else [],
		"other_share": snappedf(s.other_share, 0.0001) if own else -1.0,
		"rng": _rng_now(node), "found": (s.found as Array).map(func(x) -> String: return String(x)) if own else []}
