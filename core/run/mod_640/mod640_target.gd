## MOD-640 隔离副本：科技上交按钮的有效目标。宿主右板每画一行材料就造一个【交 k】，绑的只有「道具 id、k」，
## 按下时 submit_many 交给**按下那一刻选中的节点**（_selected），不看这颗按钮是给谁画的。
## 本副本在画按钮那一刻记一张凭据（节点、树、道具、k、那一级、需要、已交、拥有），按下时拿凭据对照当时的面板：
## 树换了 / 选中换了 / 那一级变了 / 已交齐 / 仓库没了 → 拒绝（不扣、不交）；对得上 → 只交给凭据上那个节点、最多交到还差的件数。
## 一次只交一处。副本在 MetaState 的拷贝上交（to_dict / from_dict），不碰正式存档、不发 changed。
class_name Mod640Target
extends RefCounted

const OK := ""
const WHY_NO_TICKET := "no_ticket"
const WHY_SELECTION := "selection_moved"     # 按下时选中的不是凭据上的节点
const WHY_TREE := "tree_moved"     # 按下时页签不是凭据上的那棵树
const WHY_LEVEL := "level_moved"     # 凭据上那一级已经升过（需要变了）
const WHY_DONE := "need_met"     # 这件材料已交齐
const WHY_STOCK := "no_stock"     # 仓库里没有这件
const WHY_LOCKED := "locked"     # 前置没满足


## 画按钮那一刻的凭据
static func ticket(meta: MetaState, def: TechDef, item_id: StringName, k: int) -> Dictionary:
	if meta == null or def == null:
		return {}
	var tier := TechService.next_tier(meta, def)
	return {"node": String(def.id), "tree": String(def.tree), "item": String(item_id), "k": k, "level": TechService.level(meta, def.id),
		"need": int(tier.items.get(item_id, tier.items.get(String(item_id), 0))) if tier != null else 0, "have": TechService.deposited(meta, def.id, item_id),
		"owned": owned(meta, item_id)}


static func owned(meta: MetaState, item_id: StringName) -> int:
	var n := 0
	for inst in meta.warehouse.items():
		var it := inst as ItemInstance
		if it.def != null and it.def.id == item_id:
			n += 1
	return n


## 按下那一刻：拿凭据对照当时的面板（选中、页签）与存档，给出有效目标与能交几件。纯读
static func check(meta: MetaState, tk: Dictionary, selected: StringName, tree_id: StringName, def: TechDef) -> Dictionary:
	if tk.is_empty() or def == null:
		return {"why": WHY_NO_TICKET, "target": "", "k": 0}
	var item := StringName(String(tk["item"]))
	var out := {"why": OK, "target": String(tk["node"]), "k": 0, "host_target": String(selected)}
	if String(tree_id) != String(tk["tree"]):
		out["why"] = WHY_TREE
	elif String(selected) != String(tk["node"]):
		out["why"] = WHY_SELECTION
	elif TechService.level(meta, def.id) != int(tk["level"]):
		out["why"] = WHY_LEVEL
	elif not TechService.prereqs_met(meta, def):
		out["why"] = WHY_LOCKED
	else:
		var still := int(TechService.needed(meta, def).get(String(item), 0))
		var have := owned(meta, item)
		if still <= 0:
			out["why"] = WHY_DONE
		elif have <= 0:
			out["why"] = WHY_STOCK
		else:
			out["k"] = mini(int(tk["k"]), mini(still, have))
	return out


## 在 [param meta_copy] 上照 [method check] 的结果交：只交给凭据上那个节点。返回 {done, uids, deposits（交后凭据上节点这件已交几件）}
static func submit_on(meta_copy: MetaState, def: TechDef, tk: Dictionary, verdict: Dictionary) -> Dictionary:
	var out := {"done": 0, "uids": [], "deposits": 0}
	if String(verdict.get("why", WHY_NO_TICKET)) != OK or def == null:
		return out
	var item := StringName(String(tk["item"]))
	var uids: Array[int] = []
	for inst in meta_copy.warehouse.items():
		var it := inst as ItemInstance
		if uids.size() < int(verdict["k"]) and it.def != null and it.def.id == item:
			uids.append(it.uid)
	for uid in uids:
		if TechService.submit(meta_copy, def, uid):
			out["done"] = int(out["done"]) + 1
			(out["uids"] as Array).append(uid)
	out["deposits"] = TechService.deposited(meta_copy, def.id, item)
	return out
