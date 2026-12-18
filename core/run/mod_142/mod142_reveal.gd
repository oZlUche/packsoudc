## MOD-142：随机节点首次揭晓与再访。原 NodeEvents（reveal / _reveal_exclude / effective_type）、RunState.step_to、MOD-06 一律只读。
##
## - peek(id) 只读：随机点没揭开时只给可揭成的候选（原权重表去掉本趟关掉的类型，再去掉原 _reveal_exclude 的相邻禁排），不给结果，
##   不掷随机数（原揭晓用节点种子现建随机数，本卡根本不建）；揭开了给类型；揭开后那一类关了 = closed。
## - go(to, req)：只调一次原 RunState.step_to。进随机点那一下节点事件换成 [Mod06RulesView] 的规则副本（现有关闭策略：
##   关掉的类型不进权重表，所以关项不能经随机入口回来），走完立刻还原。首次揭晓按原排除表取型，连同原初始化写进点里的
##   敌人 / 宝箱 / 事件一并记一条（键、内容摘要、揭晓次数）；之后进同一点沿用 resolved_type，不重抽。
## - 揭开后那一类关了（closed）：这一步里 resolved_type 临时当过路点（junction），原 handle 走到底就是标走过，不开店、不开搜、
##   不弹事件（点里配的事件这一步临时藏起），走完还原原类型与事件；上回没选就走开留下的、属于这一类的那一屏收掉（dropped）。
##   普通定型节点原样走。
## - 同请求号同目标 = replay（不再走）；目标不同 = req_reused；走的那一下里再调 = busy。
class_name Mod142Reveal
extends RefCounted

const X_BUSY := "mod142:busy"
const X_REPLAY := "mod142:replay"
const X_REQ_REUSED := "mod142:req_reused"
const X_REFUSED := "mod142:refused"
const X_NO_NODE := "mod142:no_node"

const K_PLAIN := "plain"
const K_REVEAL := "reveal"
const K_REVISIT := "revisit"
const K_CLOSED := "closed"

const PASS := "junction"

var run: RunState = null
var cfg: Mod06Config = null
var save_id: String = ""
var book: Dictionary = {}
var _busy: bool = false
var _seen: int = 0


static func fresh_book() -> Dictionary:
	return {"reqs": {}, "reveals": {}}


func _init(p_run: RunState, p_cfg: Mod06Config, p_save: String, p_book: Dictionary = {}) -> void:
	run = p_run
	cfg = p_cfg if p_cfg != null else Mod06Config.from({})
	save_id = p_save
	book = p_book if not p_book.is_empty() else fresh_book()


static func _digest(node: MapNode) -> String:
	return JSON.stringify(node.content, "", true).sha256_text()


## 揭开后那一类被关了
func _closed(type: String) -> bool:
	var key := Mod06Keys.key_of_type(StringName(type))
	return key != &"" and not cfg.on(key)


## 只读预查：不给没揭开的结果
func peek(id: int) -> Dictionary:
	if run == null or run.map == null or not run.map.has_node(id):
		return {"why": X_NO_NODE}
	var n := run.map.get_node(id)
	if n.type != &"random":
		return {"why": "", "id": id, "random": false, "state": K_PLAIN, "type": String(NodeEvents.effective_type(n))}
	var got := String(n.content.get("resolved_type", ""))
	var off: Array = Mod06RulesView.random_exclude(cfg).map(func(x: StringName) -> String: return String(x))
	var near: Array = run.events._reveal_exclude(n).map(func(x) -> String: return String(x))
	var cands: Array = []
	for k in run.events.rules.random_weights:
		var s := String(k)
		if not off.has(s) and not near.has(s):
			cands.append(s)
	cands.sort()
	var state := "hidden" if got == "" else (K_CLOSED if _closed(got) else "revealed")
	return {"why": "", "id": id, "random": true, "state": state, "type": got, "candidates": cands, "off": off, "near": near}


func _on_revealed(_n: MapNode, _t: StringName) -> void:
	_seen += 1


## 走进 [param to]：只调一次原 step_to
func go(to: int, req: String) -> Dictionary:
	var reqs: Dictionary = book["reqs"]
	if reqs.has(req):
		var old: Dictionary = reqs[req]
		if int(old.get("to", -1)) == to:
			return {"ok": true, "why": X_REPLAY, "receipt": old}
		return {"ok": false, "why": X_REQ_REUSED}
	if _busy:
		return {"ok": false, "why": X_BUSY}
	if run == null or run.map == null or not run.map.has_node(to):
		return {"ok": false, "why": X_NO_NODE}
	var n := run.map.get_node(to)
	var random := n.type == &"random"
	var got := String(n.content.get("resolved_type", ""))
	var kind := K_PLAIN
	if random:
		kind = K_REVEAL if got == "" else (K_CLOSED if _closed(got) else K_REVISIT)
	var keys0: Array = n.content.keys().map(func(x) -> String: return String(x))
	var ev := run.events
	var rules0 := ev.rules
	_busy = true
	_seen = 0
	ev.revealed.connect(_on_revealed)
	if random:
		ev.rules = Mod06RulesView.node_rules(rules0, cfg)
	var hid_event: Variant = null
	var dropped := ""
	if kind == K_CLOSED:
		n.content["resolved_type"] = PASS
		hid_event = n.content.get("event", null)
		n.content.erase("event")
		# 上回没选就走开留下的那一屏（宿主不清）：属于这个已关的类型，过路时收掉，不能借它回到关掉的玩法
		if not ev.pending.is_empty() and int(ev.pending.get("node", -1)) == to and String(ev.pending.get("type", "")) == got:
			dropped = String(ev.pending.get("event", ""))
			ev.pending = {}
	var ok := run.step_to(to)
	if kind == K_CLOSED:
		if String(n.content.get("resolved_type", "")) == PASS:
			n.content["resolved_type"] = got
		if hid_event != null and not n.content.has("event"):
			n.content["event"] = hid_event
	ev.rules = rules0
	ev.revealed.disconnect(_on_revealed)
	_busy = false
	if not ok:
		return {"ok": false, "why": X_REFUSED}
	var now := String(n.content.get("resolved_type", "")) if random else String(NodeEvents.effective_type(n))
	var added: Array = []
	for k in n.content.keys():
		if not keys0.has(String(k)):
			added.append(String(k))
	added.sort()
	var rc := {"req": req, "save": save_id, "to": to, "kind": kind, "type": now, "reveals": _seen, "added": added,
		"clock": run.travel.clock.total, "visited": n.is_visited(), "digest": _digest(n), "dropped": dropped}
	if kind == K_REVEAL and now != "":
		(book["reveals"] as Dictionary)[str(to)] = {"type": now, "init": added, "digest": _digest(n), "req": req}
	reqs[req] = rc
	return {"ok": true, "why": "", "receipt": rc}


## 某随机点首次揭晓时记下的（没有 = 空）
func reveal_of(id: int) -> Dictionary:
	return (book["reveals"] as Dictionary).get(str(id), {})
