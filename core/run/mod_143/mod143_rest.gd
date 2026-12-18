## MOD-143：休息点各次机会与离点状态。原 NodeEvents（_proceed / rest_part_used / settle_rest / forge_used / hearth_open）、
## 休息点事件 rest_default、神坛模块、铸炉一律只读，资格与「两份都用完才算走过」的条件照原样。
##
## - view() 只读：这一屏每个选项的角色（rest / altar / pray / forge / fletch / leave / other）、原锁定原因、本卡开关；
##   各份机会用没用过（rest / altar / forge / fletch）、奉没奉神、体力、通用休息这一下实际能回多少（不超上限）、
##   还剩哪几份、休息完点会不会结束（神坛用过或没奉神）。不调任何原方法写东西。
## - go(ticket, req)：stamp 变了 = stale；同号同凭据 = replay；号换凭据 = req_reused；走的那一下里再调 = busy；
##   本卡关掉的那一项拒且什么都不动（关休息不碰神坛 / 铸炉；关神坛、铸炉时离开那一项永远可选，玩家不会被困在点上）；
##   然后只调一次原 choose。回执：实际回了多少、rested 次数、各份前后、走过前后、剩余机会、时钟前后。
class_name Mod143Rest
extends RefCounted

const X_NO_PENDING := "mod143:no_pending"
const X_NOT_REST := "mod143:not_rest"
const X_NO_OPTION := "mod143:no_option"
const X_STALE := "mod143:stale"
const X_LOCKED := "mod143:locked"
const X_OFF := "mod143:off"
const X_REFUSED := "mod143:refused"
const X_REPLAY := "mod143:replay"
const X_REQ_REUSED := "mod143:req_reused"
const X_BUSY := "mod143:busy"

const PARTS := ["rest", "altar", "forge", "fletch"]

var run: RunState = null
var cfg: Mod143Config = null
var save_id: String = ""
var book: Dictionary = {}
var _busy: bool = false
var _rested: int = 0


static func fresh_book() -> Dictionary:
	return {"reqs": {}}


func _init(p_run: RunState, p_cfg: Mod143Config, p_save: String, p_book: Dictionary = {}) -> void:
	run = p_run
	cfg = p_cfg if p_cfg != null else Mod143Config.from({})
	save_id = p_save
	book = p_book if not p_book.is_empty() else fresh_book()


## 选项的角色（按后果认，不看文字）
static func role_of(o: EventOption) -> String:
	if o.outcomes.is_empty():
		return "leave"
	for out in o.outcomes:
		if out is Proceed:
			return "rest"
		if out is OpenAltar or out is AltarPray:
			return "altar" if out is OpenAltar else "pray"
		if out is OpenForge:
			return "forge"
		if out is RefillAmmo:
			return "fletch"
	return "other"


static func key_of(role: String) -> StringName:
	match role:
		"rest":
			return Mod143Config.REST
		"altar", "pray":
			return Mod143Config.ALTAR
		"forge":
			return Mod143Config.FORGE
	return &""


## 各份机会用没用过（原标志，只读）
static func parts_of(node: MapNode) -> Dictionary:
	return {"rest": NodeEvents.rest_part_used(node, &"rest"), "altar": NodeEvents.rest_part_used(node, &"altar"),
		"forge": NodeEvents.forge_used(node), "fletch": NodeEvents.rest_part_used(node, &"fletch")}


func _faith() -> bool:
	return run.events.hooks.has_faith()


## 还剩哪几份（原资格：休息没用过；奉神且神坛没用过；铸炉没熄）
func remaining(node: MapNode) -> Array:
	var p := parts_of(node)
	var out: Array = []
	if not p["rest"]:
		out.append("rest")
	if _faith() and not p["altar"]:
		out.append("altar")
	if NodeEvents.hearth_open(node):
		out.append("forge")
	return out


func _facts(node: MapNode) -> Dictionary:
	var v := run.vitality
	return {"parts": parts_of(node), "faith": _faith(), "vit": v.current if v != null else 0, "max": v.maximum if v != null else 0,
		"visited": node.is_visited(), "remaining": remaining(node), "clock": run.travel.clock.total if run.travel != null else 0,
		"pending": not run.events.pending.is_empty()}


func view() -> Dictionary:
	var ev := run.events if run != null else null
	if ev == null or ev.pending.is_empty():
		return {"why": X_NO_PENDING}
	var node := ev.pending_node()
	var def := ev.pending_event()
	if node == null or def == null or NodeEvents.effective_type(node) != &"rest" or int(ev.pending.get("hunter", -1)) >= 0:
		return {"why": X_NOT_REST}
	var f := _facts(node)
	var opts: Array = []
	for i in def.options.size():
		var o := def.options[i] as EventOption
		var role := role_of(o)
		var st := ev.option_state(i)
		var key := key_of(role)
		var why := String(st["why"])
		if why == "" and key != &"" and not cfg.on(key):
			why = X_OFF + ":" + String(key)
		opts.append({"i": i, "role": role, "key": String(key), "ok": why == "", "why": why, "hidden": o.hide_when_locked and not bool(st["ok"])})
	var bonus := ev.hooks.run_context().rest_bonus if ev.hooks != null else 0
	var amount := (ev.rules.rest_restore if ev.rules != null else 0) + bonus
	var gain := mini(amount, maxi(0, int(f["max"]) - int(f["vit"])))
	var stamp := JSON.stringify([save_id, node.id, String(def.id), f["parts"], f["faith"], f["vit"], f["max"], cfg.query()]).sha256_text()
	return {"why": "", "node": node.id, "event": String(def.id), "options": opts, "facts": f, "rest_gain": gain,
		"finish_after_rest": bool(f["parts"]["altar"]) or not bool(f["faith"]), "stamp": stamp}


func pick(v: Dictionary, i: int) -> Dictionary:
	if String(v.get("why", "")) != "":
		return {"why": v["why"]}
	var opts: Array = v["options"]
	if i < 0 or i >= opts.size():
		return {"why": X_NO_OPTION}
	return {"why": "", "i": i, "stamp": v["stamp"], "role": opts[i]["role"], "node": v["node"]}


static func _sig(ticket: Dictionary) -> String:
	return JSON.stringify([ticket.get("i", -1), ticket.get("stamp", "")]).sha256_text()


func _on_rested(_n: MapNode, _got: int) -> void:
	_rested += 1


func go(ticket: Dictionary, req: String) -> Dictionary:
	var reqs: Dictionary = book["reqs"]
	var sig := _sig(ticket)
	if reqs.has(req):
		var old: Dictionary = reqs[req]
		if String(old.get("sig", "")) == sig:
			return {"ok": true, "why": X_REPLAY, "receipt": old}
		return {"ok": false, "why": X_REQ_REUSED}
	if _busy:
		return {"ok": false, "why": X_BUSY}
	if String(ticket.get("why", "")) != "":
		return {"ok": false, "why": ticket["why"]}
	var v := view()
	if String(v["why"]) != "":
		return {"ok": false, "why": X_STALE if String(ticket.get("stamp", "")) != "" else v["why"]}
	if String(v["stamp"]) != String(ticket.get("stamp", "")):
		return {"ok": false, "why": X_STALE}
	var i := int(ticket["i"])
	var o: Dictionary = (v["options"] as Array)[i]
	if not bool(o["ok"]):
		return {"ok": false, "why": X_OFF if String(o["why"]).begins_with(X_OFF) else X_LOCKED, "lock": o["why"]}
	var ev := run.events
	var node := ev.pending_node()
	var before := _facts(node)
	_busy = true
	_rested = 0
	ev.rested.connect(_on_rested)
	var ok := ev.choose(i)
	ev.rested.disconnect(_on_rested)
	_busy = false
	if not ok:
		return {"ok": false, "why": X_REFUSED}
	var after := _facts(node)
	var rc := {"req": req, "save": save_id, "sig": sig, "node": node.id, "i": i, "role": o["role"],
		"restored": int(after["vit"]) - int(before["vit"]), "rested": _rested, "before": before, "after": after}
	reqs[req] = rc
	return {"ok": true, "why": "", "receipt": rc}
