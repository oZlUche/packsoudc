## MOD-197：开局整理与取消后归还（候选）。原版 MetaState.take_board_to_stash / return_stash 的顺序与去处照抄，另加逐件来源账与整体撤回。
##
## - [method take]：先拿货、再收包（原顺序）。包进包架、货进暂存；进不去的（包架满、暂存满）先查后拿，留在棋盘上并列出，不会拿下来又放不进。
##   每件记 {def, origin, rot, to: rack / stash, seq}。账绑这一份局外（换档就对不上）。
## - [method give_back]：先把还在包架上的包铺回原位（铺不回留在包架），再把暂存里的按原位 → 棋盘别处 → 券夹 → 仓库放回；
##   有一件哪儿都放不下就整体撤回（每一步都记了撤销），暂存原样保留并返回冲突；全放下了清账。玩家已经拖走的那件记 taken，不追。
## - 不增删物品：每件只在一个地方；同定义不同 uid 按 uid 认。
class_name Mod197Ledger
extends RefCounted

var entries := {}       # uid → {def, origin, rot, to, seq}
var owner_id := 0       # 这份账属于哪一份局外（MetaState 的实例号）
var seq := 0


func take(meta: MetaState, stash: ItemStash, cfg: Variant = {}) -> Dictionary:
	var sw := Mod197Keys.resolve(cfg)
	if not bool(sw["on"]):
		return {"ok": false, "why": "off" if String(sw["why"]) == "set" else "bad_value", "kept": [], "switch": sw}
	if meta == null or stash == null:
		return {"ok": false, "why": "no_meta", "kept": [], "switch": sw}
	if not entries.is_empty():
		return {"ok": false, "why": "pending", "kept": [], "switch": sw}     # 上一次整理还没还
	owner_id = meta.get_instance_id()
	var kept: Array = []
	if meta.board == null:
		return {"ok": true, "why": "", "kept": kept, "switch": sw}
	var order: Array = meta.board.items()
	order.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return not a.def.is_bag and b.def.is_bag)     # 先拿货、再收包
	for inst in order:
		var it := inst as ItemInstance
		var to := "rack" if BagRack.holds(it.def) else "stash"
		var box: ItemStash = meta.rack if to == "rack" else stash
		if not box.can_admit(it.def):
			kept.append({"uid": it.uid, "def": String(it.def.id), "why": to + "_full"})
			continue
		var origin := it.origin
		var rot := it.rotation
		if meta.board.remove(it.uid) == null:
			continue
		if not box.insert(it):
			meta.board.place(it, origin, rot)     # 不该发生：放回原位
			kept.append({"uid": it.uid, "def": String(it.def.id), "why": to + "_refused"})
			continue
		seq += 1
		entries[it.uid] = {"def": String(it.def.id), "origin": origin, "rot": rot, "to": to, "seq": seq}
	return {"ok": true, "why": "", "kept": kept, "switch": sw}


func give_back(meta: MetaState, stash: ItemStash) -> Dictionary:
	var done: Array = []
	if meta == null or stash == null:
		return {"ok": false, "why": "no_meta", "placed": done, "conflicts": []}
	if entries.is_empty():
		return {"ok": true, "why": "nothing", "placed": done, "conflicts": []}
	if meta.get_instance_id() != owner_id:
		return {"ok": false, "why": "stale", "placed": done, "conflicts": []}
	var steps: Array = []
	var had_board := meta.board != null
	var uids: Array = entries.keys()
	uids.sort_custom(func(a, b) -> bool: return int(entries[a]["seq"]) < int(entries[b]["seq"]))
	# 1. 包：还在包架上的铺回原位
	for uid in uids:
		var rec: Dictionary = entries[uid]
		if String(rec["to"]) != "rack":
			continue
		var bag := meta.rack.get_item(int(uid))
		if bag == null:
			done.append({"uid": int(uid), "def": rec["def"], "where": "taken"})
			continue
		if meta.board == null:
			meta.board = GridInventory.new(RunState.BOARD_SIZE, MetaState.BOARD_ID, true)
		meta.rack.remove(bag.uid)
		if meta.board.place(bag, rec["origin"], int(rec["rot"])):
			steps.append(["rack_to_board", bag])
			done.append({"uid": bag.uid, "def": rec["def"], "where": "origin"})
		else:
			meta.rack.insert(bag)
			done.append({"uid": bag.uid, "def": rec["def"], "where": "rack_kept"})
	# 2. 暂存里的：原位 → 棋盘别处 → 券夹 → 仓库
	var conflicts: Array = []
	for inst in stash.items():
		var it := inst as ItemInstance
		var at := stash.index_of(it.uid)
		stash.remove(it.uid)
		steps.append(["stash_out", it, at])
		if meta.board == null:
			meta.board = GridInventory.new(RunState.BOARD_SIZE, MetaState.BOARD_ID, false)
		var rec: Dictionary = entries.get(it.uid, {})
		var where := ""
		if rec.has("origin") and meta.board.place(it, rec["origin"], int(rec["rot"])):
			where = "origin"
		elif meta.board.try_add(it, true):
			where = "moved"
		if where != "":
			steps.append(["board", it])
		elif meta.pocket(it):
			where = "ticket"
			steps.append(["ticket", String(it.def.id), it.stack_count()])
		elif MetaState.keeps(it.def) and meta.warehouse.try_add(it, true):
			where = "warehouse"
			steps.append(["warehouse", it])
		if where == "":
			conflicts.append({"uid": it.uid, "def": String(it.def.id)})
			continue
		done.append({"uid": it.uid, "def": String(it.def.id), "where": where, "from": "ledger" if not rec.is_empty() else "stash"})
	for uid in uids:
		if String(entries[uid]["to"]) == "stash" and not done.any(func(d: Dictionary) -> bool: return int(d["uid"]) == int(uid)) \
				and not conflicts.any(func(d: Dictionary) -> bool: return int(d["uid"]) == int(uid)):
			done.append({"uid": int(uid), "def": entries[uid]["def"], "where": "taken"})
	if not conflicts.is_empty():
		_undo(meta, stash, steps)
		if not had_board and meta.board != null and meta.board.item_count() == 0:
			meta.board = null
		return {"ok": false, "why": "conflict", "placed": [], "conflicts": conflicts}
	if meta.board != null and meta.board.item_count() == 0:
		meta.board = null
	entries.clear()
	return {"ok": true, "why": "", "placed": done, "conflicts": []}


## 倒着撤：每一步原路退回
static func _undo(meta: MetaState, stash: ItemStash, steps: Array) -> void:
	for i in range(steps.size() - 1, -1, -1):
		var step: Array = steps[i]
		match String(step[0]):
			"rack_to_board":
				var bag: ItemInstance = step[1]
				meta.board.remove(bag.uid)
				meta.rack.insert(bag)
			"board":
				meta.board.remove((step[1] as ItemInstance).uid)
			"warehouse":
				meta.warehouse.remove((step[1] as ItemInstance).uid)
			"ticket":
				meta.tickets[String(step[1])] = meta.ticket_count(StringName(String(step[1]))) - int(step[2])
				if int(meta.tickets[String(step[1])]) <= 0:
					meta.tickets.erase(String(step[1]))
			"stash_out":
				stash.insert(step[1], int(step[2]))
