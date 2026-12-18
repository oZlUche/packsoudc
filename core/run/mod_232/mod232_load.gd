## MOD-232 多把法杖抢用同一晶石：把「候选」（装载格压着、谁都算）和「实际参战集合内的唯一归属」分开列。
## 只读：实际归属一律取原编译给的 [member CombatantSpec.loads]（原 BattleCompiler.load_assignments(board, 参战集合, 有效信仰)），
## 本层自己按原判据（标签、有效信仰、破损、不参战、置入顺序、同序按 uid 大）逐对算一遍原因，对不上记 mismatch，不改它。
## 不重排物品、不改消耗、不碰编译与战斗。
##
## 每颗晶石一行：{crystal, def, claimants（装载格压着它的所有法杖，含不参战的）, eligible（合格的）, staff（实际给谁，-1 = 没装）,
##   why（没装的原因）, pairs: [{staff, why}]}；另给 map（晶石 → 法杖）、ui_map（界面不带参战集合时原函数的答案）与 ui_diff。
class_name Mod232Load
extends RefCounted

const PREFIX := "mod232:"

# 晶石 × 法杖 这一对的结论
const P_LOADED := "loaded"
const P_LATER := "lost:later"            # 另一把后放（placed_seq 大）
const P_SAME_SEQ := "lost:same_seq_uid"  # 同序，uid 大的那把拿走
const P_HOLDER_OUT := "holder_out"       # 法杖不在参战集合（不参战 / 不进编译）
const P_HOLDER_DORMANT := "holder_dormant"  # 法杖休眠：留着通用效果仍参战，但不参与邻接与装载（原编译 social 集合）
const P_CRYSTAL_OUT := "crystal_out"     # 晶石不在参战集合（不参战）
const P_DORMANT := "dormant"             # 晶石整件休眠（有效信仰不是它的）
const P_TAG := "tag_mismatch"            # 晶石不是这把装载格认的种类
const P_FILTER := "filter_mismatch"      # 晶石的供给不认这把法杖
const P_BROKEN := "broken"               # 晶石用坏了

# 一颗晶石没装的原因
const W_IDLE := "idle"                   # 没压在任何装载格上
const W_NONE := "no_eligible"            # 压着，但没有一把合格（逐对原因见 pairs）
const W_OUT := "crystal_out"
const W_BROKEN := "broken"
const W_DORMANT := "dormant"


## 棋盘上带供给的（晶石一类）
static func _feeders(board: GridInventory) -> Array:
	var out: Array = []
	for raw in board.items():
		var inst := raw as ItemInstance
		var fp: AdjacencyProfile = inst.def.adjacency if inst.def != null else null
		if fp != null and fp.has_feed() and not board.acts_as_bag(inst.def):
			out.append(inst)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	return out


## 装载格压着这颗晶石的所有法杖（不看标签、信仰、破损、参战）
static func _touching(board: GridInventory, crystal: ItemInstance) -> Array[int]:
	var out: Array[int] = []
	for raw in board.items():
		var holder := raw as ItemInstance
		var prof: AdjacencyProfile = holder.def.adjacency if holder.def != null else null
		if holder == crystal or prof == null or not prof.has_load() or holder.def.shape == null:
			continue
		for cell in holder.absolute_cells(prof.load_cells):
			if board.cell_uid(cell) == crystal.uid:
				out.append(holder.uid)
				break
	out.sort()
	return out


## 这一对合不合格（不比先后）；合格 = ""
static func _pair_why(_board: GridInventory, crystal: ItemInstance, holder: ItemInstance, fighters: Dictionary, active: StringName) -> String:
	if crystal.def.has_faith() and FaithState.is_inert(crystal.def, active):
		return P_DORMANT
	if not fighters.has(crystal.uid) or crystal.is_benched():
		return P_CRYSTAL_OUT
	if not fighters.has(holder.uid):
		return P_HOLDER_OUT
	if holder.def.has_faith() and FaithState.is_dormant(holder.def, active) and not FaithState.keeps_base_layer(holder.def):
		return P_HOLDER_DORMANT
	var prof: AdjacencyProfile = holder.def.adjacency
	if not AdjacencyProfile.accepts(prof.load_tags(), crystal.def):
		return P_TAG
	if crystal.is_broken():
		return P_BROKEN
	if not AdjacencyProfile.accepts(crystal.def.adjacency.feed_filter, holder.def):
		return P_FILTER
	return ""


static func _later(a: ItemInstance, b: ItemInstance) -> bool:
	return a.placed_seq > b.placed_seq or (a.placed_seq == b.placed_seq and a.uid > b.uid)


## 主入口。[param spec] = 原编译结果（实际参战集合与归属都从它取）；[param active] = 编译用的有效信仰标签
static func table(board: GridInventory, spec: CombatantSpec, active: StringName, cfg: Mod232Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod232Config.from({})
	var actual: Dictionary = spec.loads.duplicate() if spec != null else {}
	var ui_map := BattleCompiler.load_assignments(board) if board != null else {}
	var out := {"map": actual, "ui_map": ui_map, "ui_diff": _diff(actual, ui_map), "detail": c.why() == "", "why": c.why()}
	if c.why() != "" or board == null:
		out["rows"] = []
		return out     # 停明细：映射照给，候选与原因不算
	var fighters := {}
	for item in spec.items:
		fighters[(item as CompiledItem).source_uid] = true
	var rows: Array = []
	var mismatch: Array = []
	for raw in _feeders(board):
		var crystal := raw as ItemInstance
		var touching := _touching(board, crystal)
		var pairs: Array = []
		var eligible: Array[int] = []
		var best: ItemInstance = null
		for uid in touching:
			var holder := board.get_item(uid)
			var w := _pair_why(board, crystal, holder, fighters, active)
			pairs.append({"staff": uid, "why": w})
			if w == "":
				eligible.append(uid)
				if best == null or _later(holder, best):
					best = holder
		var mine := best.uid if best != null else -1
		for p in pairs:
			if String(p["why"]) != "":
				continue
			var h := board.get_item(int(p["staff"]))
			if int(p["staff"]) == mine:
				p["why"] = P_LOADED
			else:
				p["why"] = P_SAME_SEQ if h.placed_seq == best.placed_seq else P_LATER
		var staff := int(actual.get(crystal.uid, -1))
		var why := ""
		if staff < 0:
			if touching.is_empty():
				why = W_IDLE
			elif crystal.def.has_faith() and FaithState.is_inert(crystal.def, active):
				why = W_DORMANT
			elif not fighters.has(crystal.uid) or crystal.is_benched():
				why = W_OUT
			elif crystal.is_broken():
				why = W_BROKEN
			else:
				why = W_NONE
		if staff != mine:
			mismatch.append(crystal.uid)
		rows.append({"crystal": crystal.uid, "def": String(crystal.def.id), "seq": crystal.placed_seq, "claimants": touching,
			"eligible": eligible, "staff": staff, "why": why, "pairs": pairs})
	out["rows"] = rows
	out["mismatch"] = mismatch
	out["staves"] = _by_staff(rows)
	return out


## 法杖 → 实际装了哪几颗（晶石 uid 升序）
static func _by_staff(rows: Array) -> Dictionary:
	var out := {}
	for r in rows:
		var s := int((r as Dictionary)["staff"])
		if s >= 0:
			(out.get_or_add(s, []) as Array).append(int(r["crystal"]))
	return out


## 两张映射不一样的晶石 uid
static func _diff(a: Dictionary, b: Dictionary) -> Array:
	var keys := {}
	for k in a:
		keys[int(k)] = true
	for k in b:
		keys[int(k)] = true
	var out: Array = []
	for k in keys:
		if int(a.get(k, -1)) != int(b.get(k, -1)):
			out.append(k)
	out.sort()
	return out


## 局内入口：照原 compile_player 编一次，再列
static func of_run(run: RunState, cfg: Mod232Config = null) -> Dictionary:
	return table(run.board, run.compile_player(), FaithTags.tag_of(run.active_faith_id()), cfg)


## 只给映射的稳定字符串（读回对照用）：按晶石 uid 升序「晶石>法杖」
static func stamp(map: Dictionary) -> String:
	var keys: Array = []
	for k in map:
		keys.append(int(k))
	keys.sort()
	var parts: PackedStringArray = []
	for k in keys:
		parts.append("%d>%d" % [k, int(map[k])])
	return ",".join(parts)
