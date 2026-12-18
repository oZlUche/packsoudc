## MOD-210 放弃返营棋盘余货时回收背包：沿原 [method MetaState.discard_board]（棋盘上 [method BagRack.holds] 认的包进包架、货没了、板清掉）
## 与 [method MetaState.drop_empty_board]（搬空了的板收起）区分两种：板上还有东西 = 主动放弃余货（discard），空板 = 收起（empty）。
## [method look] 只读：逐 UID 列回包架的包与放弃的货，在同容量的包架副本上试插（原 discard_board 插不进的包会白丢，本层预览就拒）；
## [method confirm] 复核板、物品、归属与包架都没变（变了拒旧确认），调原入口一次，落完对账；对不上、插到一半失败或存档写失败 =
## 整板与包架退回原样。不碰撤离建板、一键入库与开局暂存，不新增自动丢弃路径；放弃的货不折钱。
## 账本 book = {v, done: {请求号: 回执}}
class_name Mod210Discard
extends RefCounted

const PREFIX := "mod210:"
const X_NO_BOARD := "no_board"
const X_NO_RID := "no_request"
const X_ROOM := "no_room"            # 包架副本插不全：原入口会白丢包，本层不放弃
const X_STALE := "stale"             # 预览后板、物品、归属或包架变了
const X_DONE := "done"
const X_MISMATCH := "mismatch"
const X_ROLLBACK := "rolled_back"    # 落完对不上 / 插到一半失败 / 存档写失败：整板与包架退回

const KIND_DISCARD := "discard"
const KIND_EMPTY := "empty"

const BLOCKED := [
	{"at": "MetaState.discard_board", "need": "ignores rack.insert failures (a bag that does not fit is lost with the goods); MOD-210 refuses before the original runs"},
	{"at": "GameFlow.discard_board", "need": "calls meta.discard_board then save_meta without checking the save; MOD-210 rolls back on a failed save"},
]


static func new_book() -> Dictionary:
	return {"v": 1, "done": {}}


static func stamp(meta: MetaState) -> String:
	var b: Variant = null
	if meta.board != null:
		b = meta.board.to_dict()
	return "%s@%s@%d" % [hash(JSON.stringify(b)), hash(JSON.stringify(meta.rack.to_save())), meta.rack.capacity]


static func _row(inst: ItemInstance) -> Dictionary:
	return {"uid": inst.uid, "def": String(inst.def.id), "at": [inst.origin.x, inst.origin.y], "rot": inst.rotation}


## 只读预览：{ok, why, kind, bags: 回包架 [{uid, def, at, rot}], goods: 放弃 [...], stamp}
static func look(meta: MetaState) -> Dictionary:
	if meta.board == null:
		return {"ok": false, "why": PREFIX + X_NO_BOARD}
	var st := stamp(meta)
	if meta.board.item_count() == 0:
		return {"ok": true, "why": "", "kind": KIND_EMPTY, "bags": [], "goods": [], "stamp": st}
	var bags: Array = []
	var goods: Array = []
	for raw in meta.board.items():
		var inst := raw as ItemInstance
		if BagRack.holds(inst.def):
			bags.append(_row(inst))
		else:
			goods.append(_row(inst))
	var shadow := BagRack.new(meta.rack.id, meta.rack.capacity)     # 包架副本：原有各只 + 这次的包，按原顺序试插
	for raw in meta.rack.items():
		var cp := ItemInstance.create((raw as ItemInstance).def, 0)
		cp.uid = (raw as ItemInstance).uid
		shadow.insert(cp)
	var fit := 0
	for b in bags:
		var cp := ItemInstance.create(meta.board.get_item(int(b["uid"])).def, 0)
		cp.uid = int(b["uid"])
		if shadow.insert(cp):
			fit += 1
	var ok := fit == bags.size()
	return {"ok": ok, "why": "" if ok else PREFIX + X_ROOM, "kind": KIND_DISCARD, "bags": bags, "goods": goods, "fit": fit, "stamp": st}


## 确认。opts：{save: () -> bool（宿主存档；缺省不存）, fail_after: 测试注入，真包架收完第几只后当作插不进}
static func confirm(meta: MetaState, cfg: Mod210Config, book: Dictionary, ticket: Dictionary, rid: String, opts: Dictionary = {}) -> Dictionary:
	if rid == "":
		return {"why": PREFIX + X_NO_RID}
	var done: Dictionary = book["done"]
	if done.has(rid):
		var old: Dictionary = done[rid]
		if String(old["stamp"]) != String(ticket.get("stamp", "")):
			return {"why": PREFIX + X_MISMATCH}
		return {"why": PREFIX + X_DONE, "receipt": old.duplicate(true)}
	var now := look(meta)
	if String(now.get("why", "")) == PREFIX + X_NO_BOARD:
		return {"why": PREFIX + X_NO_BOARD}
	if String(now["stamp"]) != String(ticket.get("stamp", "")) or String(now["kind"]) != String(ticket.get("kind", "")):
		return {"why": PREFIX + X_STALE}
	if not bool(now["ok"]):
		return {"why": String(now["why"]), "look": now}
	var funds := meta.funds
	var wh := JSON.stringify(meta.warehouse.to_dict())
	var rack_before: Array = meta.rack.items().map(func(x: ItemInstance) -> int: return x.uid)
	var old_board := meta.board
	var keep: Array = []
	for raw in old_board.items():
		var inst := raw as ItemInstance
		keep.append([inst, inst.origin, inst.rotation, inst.container_id])
	if String(now["kind"]) == KIND_EMPTY:
		meta.drop_empty_board()     # 原收起一次
	else:
		if opts.has("fail_after"):
			meta.rack.capacity = meta.rack.item_count() + int(opts["fail_after"])
		meta.discard_board()     # 原放弃一次
		if opts.has("fail_after"):
			meta.rack.capacity = 0
	var bad := ""
	if meta.board != null:
		bad = "board"
	for b in now["bags"]:
		if bad == "" and not meta.rack.has_item(int(b["uid"])):
			bad = "bag:%d" % int(b["uid"])
	for g in now["goods"]:
		if bad == "" and (meta.rack.has_item(int(g["uid"])) or meta.warehouse.has_item(int(g["uid"]))):
			bad = "goods:%d" % int(g["uid"])
	if bad == "" and (meta.funds != funds or JSON.stringify(meta.warehouse.to_dict()) != wh):
		bad = "ledger"
	if bad == "" and meta.rack.item_count() != rack_before.size() + (now["bags"] as Array).size():
		bad = "rack"
	if bad == "" and opts.has("save") and not bool((opts["save"] as Callable).call()):
		bad = "save"
	if bad != "":     # 退回：这次进包架的拿出来，各件归属与位置复原，板放回
		meta.rack.begin_batch()
		for raw in meta.rack.items():
			if not rack_before.has((raw as ItemInstance).uid):
				meta.rack.remove((raw as ItemInstance).uid)
		meta.rack.end_batch()
		for k in keep:
			var inst: ItemInstance = k[0]
			inst.origin = k[1]
			inst.rotation = k[2]
			inst.container_id = k[3]
		meta.board = old_board
		meta.changed.emit()
		return {"why": PREFIX + X_ROLLBACK + ":" + bad, "look": now}
	var dw := cfg.detail_why()
	var rec := {"stamp": String(now["stamp"]), "kind": String(now["kind"]), "bags_n": (now["bags"] as Array).size(), "goods_n": (now["goods"] as Array).size(),
		"detail_off": dw, "detail": {"bags": now["bags"], "goods": now["goods"]} if dw == "" else {}}
	done[rid] = rec
	return {"why": "", "receipt": rec.duplicate(true)}
