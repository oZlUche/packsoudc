## MOD-208：休息点铸牌的选料与成品交接。对照 [method GameFlow.forge_token]：原来不核是不是当前点、三件在不在给的容器里、
## 三件是不是同一件；容器里没有那件就不拿走却照样铸出一枚（料没扣、牌多一枚）；铸牌只交回给调用方，存档在牌落进任何容器之前，
## 存没存成也不看（界面再把牌放进出牌槽，出牌槽不进档）。
## 这里把一次铸分成四段：
##   资格（[method look]）：有一局、铸牌没停（[constant KEY]）、站在这座休息点上、铸炉没熄、铸牌定义在。
##   选料（[method quote]）：三槽各一件，按号在给的原容器里找得到、三个号互异、不是铸牌、没上锁；给一份报价（绑点、三件号与定义、原容器、去处、附魔）。
##   交付试算：在去处的副本上拿掉三件、看放不放得下铸牌，放不下不动任何东西。
##   提交（[method confirm]）：重查一遍、和报价对不上就拒；拿走三件、铸牌落进去处、熄炉、写局档；写不成全部退回原样（三件回原位、牌拿走、炉不熄）。
## 同一请求号成了只做一次（重放原回执）；拒了的请求号可以再试。停铸牌只拒这里，不碰休息与神坛两份。
## 不动营地锻造、牌面效果、休息点完成条件。
class_name Mod208ForgeToken
extends RefCounted

## 铸牌开关（共享设置；没写 = 开，原路不变）
const Bundle := preload("res://core/run/scavenger_bundle.gd")
const KEY := &"run.forge_token"
const SLOTS: Array[StringName] = [&"timing", &"effect", &"value"]

const NO_RUN := "mod208:no_run"
const OFF := "mod208:off"
const NOT_HERE := "mod208:not_here"        # 不是脚下这一点
const NOT_REST := "mod208:not_rest"
const USED := "mod208:used"                # 铸炉熄了
const NO_TOKEN_DEF := "mod208:no_token_def"
const EMPTY := "mod208:empty"              # 某槽没放
const NOT_IN := "mod208:not_in"            # 给的原容器里没这件（放错槽 / 被移走 / 换了一件）
const SAME_UID := "mod208:same_uid"
const IS_TOKEN := "mod208:is_token"
const LOCKED := "mod208:locked"
const CANT_FORGE := "mod208:cant_forge"
const BAD_TARGET := "mod208:bad_target"    # 去处不是这一局的棋盘或地上（不进档）
const NO_ROOM := "mod208:no_room"
const NOT_FREE := "mod208:not_free"        # 拿不出来（例如装着东西的包）
const STALE := "mod208:stale"
const WRITE_FAILED := "mod208:write_failed"

var flow: GameFlow = null
## 请求号 → 回执（只记成了的）
var done: Dictionary = {}


func _init(f: GameFlow) -> void:
	flow = f


func on() -> bool:
	if flow == null:
		return false
	var v: Variant = flow.module_switches.get(String(KEY), flow.module_switches.get(KEY, true))
	return bool(v)


## 只读：这座点现在能不能铸。[code]{open, why}[/code]
func look(node: MapNode) -> Dictionary:
	var why := _gate(node)
	return {"open": why == "", "why": why}


func _gate(node: MapNode) -> String:
	var f := flow
	if f == null or f.run == null or f.run.is_over() or node == null:
		return NO_RUN
	if not on():
		return OFF
	if f.run.current_node() != node:
		return NOT_HERE
	if NodeEvents.effective_type(node) != &"rest":
		return NOT_REST
	if NodeEvents.forge_used(node):
		return USED
	if f.items == null or not f.items.has_def(Forge.TOKEN_ID):
		return NO_TOKEN_DEF
	return ""


## 选料：[param picks] 三件（时机、效果、数值），[param from] 各自的原容器，[param to] 铸牌去处（这一局的棋盘或地上）。
## 返回 [code]{ok, why, slots: [{slot, uid, def, why}], ench, ticket}[/code]；ok 才有报价
func quote(node: MapNode, picks: Array, from: Array, to: ItemContainer) -> Dictionary:
	var uids: Array = []
	for i in SLOTS.size():
		var inst: ItemInstance = picks[i] if i < picks.size() and picks[i] is ItemInstance else null
		uids.append(inst.uid if inst != null else -1)
	return _check(node, uids, from, to)


func _check(node: MapNode, uids: Array, from: Array, to: ItemContainer) -> Dictionary:
	var out := {"ok": false, "why": "", "slots": [], "ench": {}, "ticket": {}}
	var why := _gate(node)
	var insts: Array = []
	for i in SLOTS.size():
		var uid := int(uids[i]) if i < uids.size() else -1
		var c: ItemContainer = from[i] if i < from.size() and from[i] is ItemContainer else null
		var inst: ItemInstance = c.get_item(uid) if c != null and uid >= 0 else null
		var w := ""
		if uid < 0:
			w = EMPTY
		elif inst == null:
			w = NOT_IN
		elif uids.count(uid) > 1:
			w = SAME_UID
		elif Forge.is_token(inst):
			w = IS_TOKEN
		elif inst.is_locked_by_player():
			w = LOCKED
		insts.append(inst if w == "" else null)
		(out["slots"] as Array).append({"slot": String(SLOTS[i]), "uid": uid, "def": String(inst.def.id) if inst != null else "", "why": w})
		if why == "" and w != "":
			why = w
	if why == "" and not _run_box(to):
		why = BAD_TARGET
	var ench := {}
	if why == "":
		ench = Forge.forge((insts[0] as ItemInstance).def, (insts[1] as ItemInstance).def, (insts[2] as ItemInstance).def)
		if ench.is_empty():
			why = CANT_FORGE
	if why == "" and not _fits(to, flow.items.get_def(Forge.TOKEN_ID), uids, from):
		why = NO_ROOM
	out["why"] = why
	if why != "":
		return out
	out["ok"] = true
	out["ench"] = ench
	out["ticket"] = {"node": node.id, "run": flow.run.run_id, "uids": uids.duplicate(), "defs": (out["slots"] as Array).map(func(s): return s["def"]),
		"from": from.slice(0, SLOTS.size()), "to": to, "ench": ench.duplicate(true), "ver": _ver(node, uids, out["slots"], from, to, ench)}
	return out


func _ver(node: MapNode, uids: Array, slots: Array, from: Array, to: ItemContainer, ench: Dictionary) -> String:
	var ids: Array = []
	for i in SLOTS.size():
		ids.append((from[i] as Object).get_instance_id())
	var parts := [flow.run.run_id, node.id, uids, slots.map(func(s): return s["def"]), ids, to.get_instance_id(), ench]
	return JSON.stringify(parts).md5_text().substr(0, 12)


## 提交。[param ticket] = quote 给的报价。返回 [code]{ok, why, replayed, token_uid, sources, token, node, landed, saved}[/code]
func confirm(node: MapNode, ticket: Dictionary, req: String = "") -> Dictionary:
	if req != "" and done.has(req):
		var again: Dictionary = (done[req] as Dictionary).duplicate(true)
		again["replayed"] = true
		return again
	if ticket.is_empty():
		return _no(STALE)
	var q := _check(node, ticket.get("uids", []), ticket.get("from", []), ticket.get("to", null))
	if not bool(q["ok"]):
		return _no(String(q["why"]))
	var t: Dictionary = q["ticket"]
	if String(t["ver"]) != String(ticket.get("ver", "")) or int(ticket.get("node", -1)) != node.id or String(ticket.get("run", "")) != flow.run.run_id:
		return _no(STALE)
	var from: Array = t["from"]
	var to: ItemContainer = t["to"]
	var picks: Array = []
	for i in SLOTS.size():
		picks.append((from[i] as ItemContainer).get_item(int(t["uids"][i])))
	var token := Forge.make_token(flow.items, picks[0], picks[1], picks[2])
	if token == null:
		return _no(CANT_FORGE)
	CraftingModule.carry_basis(token, picks)
	var homes: Array = []
	var had_flag := node.content.has("used_forge")
	var old_flag: Variant = node.content.get("used_forge", null)
	for c in _boxes(from, to):
		(c as ItemContainer).begin_batch()
	var why := ""
	for i in SLOTS.size():
		var c := from[i] as ItemContainer
		var inst := picks[i] as ItemInstance
		var home := _home(c, inst)
		if c.remove(inst.uid) == null:
			why = NOT_FREE
			break
		homes.append(home)
	var rests: Array = []     # CHK-1225-150：一捆只用一件，剩下的先放回原处
	for h: Dictionary in homes if why == "" else []:
		var rest := Bundle.rest_of(h["inst"])
		if rest != null:
			_put_back(h.merged({"inst": rest}, true))
			rests.append([h["c"], rest.uid])
	if why == "" and not to.admit(token):
		why = NO_ROOM
	if why == "":
		NodeEvents.use_forge(node)
		if not flow.save():
			why = WRITE_FAILED
	if why != "":
		if to.has_item(token.uid):
			to.remove(token.uid)
		for r: Array in rests:
			(r[0] as ItemContainer).remove(int(r[1]))
		for k in range(homes.size() - 1, -1, -1):
			_put_back(homes[k])
		if had_flag:
			node.content["used_forge"] = old_flag
		else:
			node.content.erase("used_forge")
	for c in _boxes(from, to):
		(c as ItemContainer).end_batch()
	if why != "":
		return _no(why)
	var sources: Array = []
	for i in SLOTS.size():
		var inst := picks[i] as ItemInstance
		sources.append({"slot": String(SLOTS[i]), "uid": inst.uid, "def": String(inst.def.id), "from": _name(from[i]),
			"basis": inst.basis() if inst.has_basis() else -1})
	var r := {"ok": true, "why": "", "replayed": false, "token_uid": token.uid, "sources": sources,
		"token": {"def": String(token.def.id), "value": int(token.state.get(Forge.VALUE_KEY, 0)), "basis": token.basis() if token.has_basis() else -1,
			"ench": (token.state.get(Forge.KEY, {}) as Dictionary).duplicate(true)},
		"node": node.id, "landed": _name(to), "saved": true}
	if req != "":
		done[req] = r.duplicate(true)
	return r


func _no(why: String) -> Dictionary:
	return {"ok": false, "why": why, "replayed": false, "token_uid": -1, "sources": [], "token": {}, "node": -1, "landed": "", "saved": false}


## 去处必须是这一局的棋盘或地上（进档）
func _run_box(to: ItemContainer) -> bool:
	return to != null and flow != null and flow.run != null and (to == flow.run.board or to == flow.run.storage)


func _name(c: Variant) -> String:
	if flow != null and flow.run != null:
		if c == flow.run.board:
			return "board"
		if c == flow.run.storage:
			return "storage"
	return "other"


func _boxes(from: Array, to: ItemContainer) -> Array:
	var out: Array = [to]
	for c in from:
		if not out.has(c):
			out.append(c)
	return out


## 副本上试：去处拿掉三件里在它身上的那些，还放不放得下一枚铸牌
func _fits(to: ItemContainer, def: ItemDef, uids: Array, from: Array) -> bool:
	var freed: Array = []
	for i in SLOTS.size():
		if from[i] == to and Bundle.units(to.get_item(int(uids[i]))) < 2:     # 打了捆的还占着原处
			freed.append(int(uids[i]))
	if to is ItemStash:
		var s := to as ItemStash
		if not s.accepts(def):
			return false
		return s.capacity <= 0 or s.item_count() - freed.size() < s.capacity
	if to is GridInventory:
		var keep := ItemInstance._next_uid
		var copy := GridInventory.from_dict((to as GridInventory).to_dict(), flow.items, (to as GridInventory).size)
		ItemInstance._next_uid = keep
		copy.accept_filter = (to as GridInventory).accept_filter
		copy.only_tags = (to as GridInventory).only_tags.duplicate()
		copy.reject_tags = (to as GridInventory).reject_tags.duplicate()
		for uid in freed:
			if copy.has_item(uid) and copy.remove(uid) == null:
				return false
		return copy.can_admit(def)
	return to.can_admit(def)


func _home(c: ItemContainer, inst: ItemInstance) -> Dictionary:
	var h := {"c": c, "inst": inst}
	if c is GridInventory:
		h["origin"] = inst.origin
		h["rot"] = inst.rotation
	elif c is ItemStash:
		h["at"] = (c as ItemStash).index_of(inst.uid)
		h["spot"] = (c as ItemStash).spot_of(inst.uid)
	return h


func _put_back(h: Dictionary) -> void:
	var c := h["c"] as ItemContainer
	var inst := h["inst"] as ItemInstance
	if c is GridInventory:
		if not (c as GridInventory).put_back(inst, h["origin"], int(h["rot"])):
			c.admit(inst)
	elif c is ItemStash:
		(c as ItemStash).insert(inst, int(h["at"]), h["spot"])
	else:
		c.admit(inst)
