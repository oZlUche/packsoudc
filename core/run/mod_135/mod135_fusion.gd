## MOD-135：拖拽合成的悬停预览与放手确认（候选，不改宿主）。
##
## 原 [CraftingModule]：拿起一件 a、松手压在另一件 b 上（棋盘或地上），能合（[method CraftingModule.partner_ok]）就开确认窗
## （[method CraftingModule.preview]），按「合成」才 [method CraftingModule.fuse_items]：两件消耗，成品落在 b 的位置
## （棋盘：b 的格 → 加上 a 的格 → 盖住 b 的某一格 → 随便找空；地上：b 那一处），放不下原样不动（no_room）。
## 这里在外面加两样：
## - 悬停预览 [method look]：只读。两件的来源容器（棋盘 / 地上）、实例与位置、配方与成品、认识程度、预计落点
##   （棋盘副本上照原顺序预演，成品用预览实例，不分配真实 UID）、合完是否因侵蚀满层损毁；附凭据。
##   合不了时 [code]move = "normal"[/code]：宿主按普通摆放处理这次放手，不用合成预览替玩家决定摆放。
## - 放手确认 [method drop]：凭据复核（两件实例 / 定义 / 位置、配方与成品、整盘摆放与地面、合成开关），变了 = stale 交回新预览；
##   合不了（关了、停了、不配、放不下）= 拒绝且 move = normal，一件不动；通过才调原 fuse 一次（带预览成品 id），
##   事后核两件都没了、成品落在预计处、done 只发一次、合成计数 +1。
class_name Mod135Fusion
extends RefCounted

const WHY_OFF := "off"              # 这一局没装合成（开局关）
const WHY_PAUSED := "paused"        # 中途停
const WHY_OVER := "over"
const WHY_MISSING := "missing"      # 两件有一件不在棋盘 / 地上
const WHY_SAME := "same"            # 同一件压自己
const WHY_NO_PARTNER := "no_partner"
const WHY_NOT_READY := "not_ready"  # 有配方但不能直接合（禁忌待办等）
const WHY_NO_OUTPUT := "no_output"
const WHY_NO_ROOM := "no_room"
const WHY_STALE := "stale"
const WHY_CHECK := "check"
const WHY_BAD := "bad_request"

const MOVE_NORMAL := "normal"
const MOVE_FUSE := "fuse"


static func status(run: RunState) -> String:
	if run == null:
		return WHY_OFF
	if run.module_paused(CraftingModule.ID) and run.modules.get(CraftingModule.ID) is CraftingModule:
		return WHY_PAUSED
	var cm := CraftingModule.of(run)
	if cm == null:
		return WHY_OFF
	if cm.paused:
		return WHY_PAUSED
	if run.is_over():
		return WHY_OVER
	return ""


static func _where(run: RunState, uid: int) -> String:
	if run.board != null and run.board.has_item(uid):
		return "board"
	if run.storage != null and run.storage.has_item(uid):
		return "storage"
	return ""


static func _side(run: RunState, uid: int) -> Dictionary:
	var w := _where(run, uid)
	var out := {"uid": uid, "where": w}
	if w == "board":
		var inst := run.board.get_item(uid)
		out["def"] = String(inst.def.id)
		out["at"] = [inst.origin.x, inst.origin.y]
		out["rot"] = inst.rotation
	elif w == "storage":
		var inst := run.storage.get_item(uid)
		out["def"] = String(inst.def.id)
		out["index"] = run.storage.index_of(uid)
	return out


static func _inst_of(run: RunState, uid: int) -> ItemInstance:
	var w := _where(run, uid)
	if w == "board":
		return run.board.get_item(uid)
	if w == "storage":
		return run.storage.get_item(uid)
	return null


## 悬停预览：[param a_uid] 手上那件，[param b_uid] 被压那件
static func look(run: RunState, a_uid: int, b_uid: int) -> Dictionary:
	var out := {"why": status(run), "a": _side(run, a_uid) if run != null else {}, "b": _side(run, b_uid) if run != null else {}}
	if run == null:
		out["move"] = MOVE_NORMAL
		out["ticket"] = {}
		return out
	var a := _inst_of(run, a_uid)
	var b := _inst_of(run, b_uid)
	var cm := CraftingModule.of(run)
	if out["why"] == "":
		if a == null or b == null:
			out["why"] = WHY_MISSING
		elif a_uid == b_uid:
			out["why"] = WHY_SAME
		elif not cm.partner_ok(a, b):
			out["why"] = WHY_NO_PARTNER
	if out["why"] == "":
		var res := cm.resolve(a.def, b.def)
		out["recipe"] = String(res.get("recipe_id", ""))
		out["status"] = String(res.get("status", ""))
		var pv := cm.preview(a, b)
		if not pv.is_empty():
			out["shown"] = String((pv["output"] as ItemDef).id)
			out["known"] = int(pv["known"])
		if String(res.get("status", "")) != FusionResolve.READY:
			out["why"] = WHY_NOT_READY
		else:
			var out_def := run.items.get_def(StringName(res["output_id"])) if run.items != null else null
			if out_def == null:
				out["why"] = WHY_NO_OUTPUT
			else:
				out["output"] = String(out_def.id)
				var land := _predict(run, a, b, out_def)
				out["land"] = land
				if land.is_empty():
					out["why"] = WHY_NO_ROOM
				var p := ItemInstance.create_preview(out_def, b.rotation, 1)
				ItemErosion.carry(p, [a, b])
				out["destroyed"] = ItemErosion.is_full(p)
	out["move"] = MOVE_FUSE if out["why"] == "" else MOVE_NORMAL
	out["ticket"] = _ticket(run, out)
	return out


## 照原 fuse_items 的落位顺序在副本上预演；放不下 = 空
static func _predict(run: RunState, a: ItemInstance, b: ItemInstance, out_def: ItemDef) -> Dictionary:
	var a_where := _where(run, a.uid)
	if _where(run, b.uid) == "storage":
		var order: Array = []
		for it in run.storage.items():
			order.append((it as ItemInstance).uid)
		var at := order.find(b.uid)
		order.erase(b.uid)
		order.erase(a.uid)     # 原规则：a 不论在哪都从它的家里拿走（在棋盘上就从棋盘拿）
		return {"where": "storage", "index": clampi(at, 0, order.size())}
	var copy := GridInventory.from_dict(run.board.to_dict(), run.items)
	var bc := copy.get_item(b.uid)
	var ac := copy.get_item(a.uid) if a_where == "board" else null
	var a_on := ac != null
	copy.remove(bc.uid)
	if a_on:
		copy.remove(ac.uid)
	var p := ItemInstance.create_preview(out_def, b.rotation, 1)
	for freed in ([[bc], [bc, ac]] if a_on else [[bc]]):
		var spot := Fusion.landing(copy, freed, out_def)
		if not spot.is_empty() and copy.place(p, spot["origin"], int(spot["rot"])):
			return {"where": "board", "at": [p.origin.x, p.origin.y], "rot": p.rotation, "how": "freed" if (freed as Array).size() == 1 else "freed_both"}
	var cover := Fusion.covering(copy, bc, out_def)
	if not cover.is_empty() and copy.place(p, cover["origin"], int(cover["rot"])):
		return {"where": "board", "at": [p.origin.x, p.origin.y], "rot": p.rotation, "how": "cover"}
	if copy.try_add(p, true):
		return {"where": "board", "at": [p.origin.x, p.origin.y], "rot": p.rotation, "how": "anywhere"}
	return {}


## 放手确认
static func drop(run: RunState, ticket: Dictionary) -> Dictionary:
	if run == null or not (ticket.get("a", null) is int) or not (ticket.get("b", null) is int) or not (ticket.get("stamp", null) is String):
		return {"ok": false, "why": WHY_BAD, "move": MOVE_NORMAL}
	var now := look(run, int(ticket["a"]), int(ticket["b"]))
	if String((now["ticket"] as Dictionary)["stamp"]) != String(ticket["stamp"]):
		return {"ok": false, "why": WHY_STALE, "move": String(now["move"]), "look": now}
	if String(now["why"]) != "":
		return {"ok": false, "why": String(now["why"]), "move": MOVE_NORMAL, "look": now}
	var cm := CraftingModule.of(run)
	var board_before := {}
	for it in run.board.items():
		board_before[(it as ItemInstance).uid] = true
	var ground_before := {}
	for it in run.storage.items():
		ground_before[(it as ItemInstance).uid] = true
	var crafts0 := int(run.tally.get("crafts", 0))
	var seen: Array = []
	var hook := func(d: Dictionary) -> void: seen.append(d)
	cm.done.connect(hook)
	var got := cm.fuse(int(ticket["a"]), int(ticket["b"]), StringName(String(now["output"])))
	cm.done.disconnect(hook)
	var bad: Array = []
	if not bool(got.get("ok", false)):
		bad.append("refused %s" % String(got.get("reason", "")))
	var fresh: Array = []
	for it in run.board.items():
		var inst := it as ItemInstance
		if not board_before.has(inst.uid):
			fresh.append({"uid": inst.uid, "def": String(inst.def.id), "where": "board", "at": [inst.origin.x, inst.origin.y], "rot": inst.rotation})
	for it in run.storage.items():
		var inst := it as ItemInstance
		if not ground_before.has(inst.uid) and not board_before.has(inst.uid):
			fresh.append({"uid": inst.uid, "def": String(inst.def.id), "where": "storage", "index": run.storage.index_of(inst.uid)})
	var destroyed := bool(now.get("destroyed", false))
	var land: Dictionary = now["land"]
	var product: Dictionary = fresh[0] if fresh.size() == 1 else {}
	if destroyed:
		if not fresh.is_empty():
			bad.append("destroyed product still there")
	elif fresh.size() != 1:
		bad.append("products %d" % fresh.size())
	elif String(product["def"]) != String(now["output"]) or String(product["where"]) != String(land["where"]):
		bad.append("product")
	elif String(land["where"]) == "board" and (product["at"] != land["at"] or int(product["rot"]) != int(land["rot"])):
		bad.append("land")
	elif String(land["where"]) == "storage" and int(product["index"]) != int(land["index"]):
		bad.append("index")
	if _where(run, int(ticket["a"])) != "" or _where(run, int(ticket["b"])) != "":
		bad.append("source left")
	if seen.size() != 1:
		bad.append("done x%d" % seen.size())
	if int(run.tally.get("crafts", 0)) != crafts0 + 1:
		bad.append("tally")
	var res := {"ok": bad.is_empty(), "why": "" if bad.is_empty() else WHY_CHECK, "move": MOVE_FUSE, "a": now["a"], "b": now["b"],
		"recipe": String(now["recipe"]), "output": String(now["output"]), "product": product, "destroyed": destroyed, "events": seen.size()}
	if not bad.is_empty():
		res["check"] = bad
	return res


## 凭据：两件（实例、定义、位置 / 地上序号）、配方与成品、整盘摆放、地面（件数 + 顺序）、合成状态、当前信仰
static func _ticket(run: RunState, lk: Dictionary) -> Dictionary:
	var lay: Array = []
	if run.board != null:
		for it in run.board.items():
			var inst := it as ItemInstance
			lay.append([inst.uid, String(inst.def.id), inst.origin.x, inst.origin.y, inst.rotation, inst.is_locked_by_player()])
	lay.sort_custom(func(x, y): return int(x[0]) < int(y[0]))
	var ground: Array = []
	if run.storage != null:
		for it in run.storage.items():
			ground.append((it as ItemInstance).uid)
	var key := [lk["why"], lk["a"], lk["b"], lk.get("recipe", ""), lk.get("output", ""), lk.get("status", ""), lay, ground,
		String(run.active_faith_id())]
	return {"a": int((lk["a"] as Dictionary).get("uid", -1)), "b": int((lk["b"] as Dictionary).get("uid", -1)), "stamp": str(hash(JSON.stringify(key)))}
