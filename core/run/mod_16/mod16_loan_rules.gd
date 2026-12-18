## MOD-16 A1：开局页的借包，按有效值（[method Mod16LoanKeys.effective]）摆板、换包，规则全走原服务 [P07ExpeditionBags]。
##
## [method prepare] 照原开局页（setup_screen._rebuild_board 的包那一段）摆这一页：开着 = 三只借包摆推荐位、不发首赠、
## 不从包架自动摆；关着 = 不生成借件，首赠按原逻辑（每名角色只一次，[member MetaState.bag_grants]），包架里的初始包照原样摆。
## [method step] 换自有、卸下预览、卸下、放回、恢复推荐：关着整步拒绝（mod16:off），开着交原服务；原服务拒绝时真实棋盘一格不动。
## [method snapshot] 把这一页的格子、实例、包架、卸下的借包抄成可比的字典（拒绝前后、出发前后对照用）。
class_name Mod16LoanRules
extends RefCounted


const WHY_OFF := "mod16:off"
const OPS: Array[String] = ["preview", "swap", "unload", "put_back", "restore"]


## 摆这一页的包。[param board] 已由 [method CharacterDef.shape_board] 钉好随身之物。返回 {"loans": [实例], "gifted": 发了几只,
## "from_rack": [uid]}；[param off] 收推荐位被占、没摆上的借包
static func prepare(eff: Dictionary, board: GridInventory, ch: CharacterDef, meta: MetaState, db: ItemDatabase, off: Array) -> Dictionary:
	var out := {"loans": [], "gifted": 0, "from_rack": []}
	if board == null or ch == null or meta == null or db == null:
		return out
	var on := bool(eff.get("on", false))
	if on:
		out["loans"] = P07ExpeditionBags.lay(board, ch, db, meta.allocate_uid, P07ExpeditionBags.next_trip(meta, ch), off)
		return out
	out["gifted"] = meta.grant_starting_bags(ch, db)
	board.begin_batch()
	for id in ch.starting_bags:
		var inst := meta.rack.first_of(id)
		if inst == null:
			continue
		meta.rack.remove(inst.uid)
		if board.try_add(inst, true):
			(out["from_rack"] as Array).append(inst.uid)
		else:
			meta.put_bag(inst)
	board.end_batch()
	return out


## 走一步。[param op] 见 [constant OPS]，[param args] 同 [method P07ExpeditionBags.step]。返回 {"ok", "why", "note"}
static func step(eff: Dictionary, board: GridInventory, ch: CharacterDef, meta: MetaState, db: ItemDatabase, off: Array, op: String,
		args: Array = []) -> Dictionary:
	if not bool(eff.get("on", false)):
		return {"ok": false, "why": WHY_OFF, "note": {"eff": String(eff.get("why", ""))}}
	if not OPS.has(op):
		return {"ok": false, "why": P07ExpeditionBags.L.WHY_NOTHING, "note": {}}
	return P07ExpeditionBags.step(board, ch, meta, db, off, op, args)


## 某个借包槽的「换自有」能不能按（关着 = 不能；包架没有同款 = 不能）
static func can_swap(eff: Dictionary, meta: MetaState, board: GridInventory, slot: String) -> bool:
	return bool(eff.get("on", false)) and P07ExpeditionBags.own_for(meta, board, slot) != null


## 这一页可比的样子：{"board": [[uid, id, at, rot, 借包标记]...], "rack": [uid...], "off": [uid...], "loans": [uid...]}
static func snapshot(board: GridInventory, meta: MetaState, off: Array) -> Dictionary:
	var rows: Array = []
	var loans: Array = []
	if board != null:
		for it in board.items():
			var inst := it as ItemInstance
			rows.append([inst.uid, String(inst.def.id), inst.origin, inst.rotation, P07ExpeditionBags.tag_of(inst)])
			if P07ExpeditionBags.is_loan(inst):
				loans.append(inst.uid)
	rows.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	loans.sort()
	var rack: Array = []
	if meta != null and meta.rack != null:
		for it in meta.rack.items():
			rack.append((it as ItemInstance).uid)
	rack.sort()
	var off_ids: Array = []
	for it in off:
		off_ids.append((it as ItemInstance).uid)
	off_ids.sort()
	return {"board": rows, "rack": rack, "off": off_ids, "loans": loans}
