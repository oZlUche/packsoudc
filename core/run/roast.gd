## 458 补充（作者 2026-12-06）：烤肉 —— 在食堂或篝火把任意生肉放进去烤，成品只跟生肉的稀有度挂钩（白 / 绿 / 蓝 / 紫 / 金五档）。
##
## 生肉 = 食堂表里归「肉」的食材，器官（带进食特性的）不算。一件生肉烤成一件烤肉，大小、种类都不管。
## - 局内：站在休息点（篝火）上，背包里的生肉多一个【烤】/【全部烤】（[method roast_on_board]）：就地换成烤肉，原位放不下就找空位，再放不下落到地上。
## - 局外：食堂页【烤肉】把食材仓库里选的生肉烤了，烤肉进仓库（[method roast_pantry]）。
## 纯逻辑，界面在 [InventoryPanel] / [CanteenPanel]
class_name Roast
extends RefCounted

const Bundle := preload("res://core/run/scavenger_bundle.gd")

## 稀有度 0～4 对应的烤肉（更高的按金档）
const TIERS: Array[StringName] = [&"roast_meat_0", &"roast_meat_1", &"roast_meat_2", &"roast_meat_3", &"roast_meat_4"]


## 能不能烤：食堂表里的「肉」，不是器官
static func is_raw_meat(def: ItemDef) -> bool:
	if def == null or not Canteen.is_ingredient(def) or OrganTraits.is_organ(def):
		return false
	return String(Canteen.table_entry(def, Canteen.load_rules()).get("category", "")) == "meat"


## 这件生肉烤出来是哪件（只看稀有度）
static func roast_id(def: ItemDef) -> StringName:
	return TIERS[clampi(def.rarity if def != null else 0, 0, TIERS.size() - 1)]


## 现在站在篝火边没有（当前点是休息点）
static func at_fire(run: RunState) -> bool:
	if run == null or run.is_over():
		return false
	var node := run.current_node()
	return node != null and NodeEvents.effective_type(node) == &"rest"


## MOD-07：这一趟能不能烤（键 run.roast；关了不改生食规则，局外食堂另判）
static func enabled(run: RunState) -> bool:
	return run != null and (run.mod07 == null or run.mod07.on(Mod07Keys.ROAST))


## 篝火边、而且这一趟允许烤
static func can_roast(run: RunState) -> bool:
	return enabled(run) and at_fire(run)


## 局内：把棋盘上的 [param inst] 烤了。返回烤出来的那件（烤不了 = null）
static func roast_on_board(run: RunState, inst: ItemInstance) -> ItemInstance:
	if not can_roast(run) or inst == null or inst.is_staked() or not is_raw_meat(inst.def) or run.board == null or run.board.get_item(inst.uid) == null:
		return null
	var out_def := run.items.get_def(roast_id(inst.def))
	if out_def == null:
		return null
	var at := inst.origin
	var one := Bundle.take_one(run.board, inst.uid)     # CHK-1225-150：一捆只烤一件
	var roast := ItemInstance.create(out_def)
	CraftingModule.carry_basis(roast, [one])     # 319
	if not run.board.place(roast, at) and not run.board.try_add(roast, true):
		run.storage.admit(roast)     # 棋盘上放不下：落到地上
	return roast


## 局内：棋盘上的生肉全烤了，返回烤了几件
static func roast_all_on_board(run: RunState) -> int:
	if not can_roast(run) or run.board == null:
		return 0
	var raw: Array[ItemInstance] = []
	for it in run.board.items():
		var inst := it as ItemInstance
		if is_raw_meat(inst.def):
			for _i in Bundle.units(inst):
				raw.append(inst)
	var n := 0
	for inst in raw:
		if roast_on_board(run, inst) != null:
			n += 1
	return n


## 棋盘上有几件能烤的
static func raw_on_board(run: RunState) -> int:
	if run == null or run.board == null:
		return 0
	var n := 0
	for it in run.board.items():
		if is_raw_meat((it as ItemInstance).def):
			n += Bundle.units(it as ItemInstance)     # CHK-1225-107：一捆按件数
	return n


## 食材仓库里有哪些生肉：{生肉 id: 件数}
static func raw_in_pantry(meta: MetaState) -> Dictionary:
	var out := {}
	if meta == null or meta.canteen == null or meta.canteen.store == null:
		return out
	for it: ItemInstance in meta.canteen.store.items():
		if is_raw_meat(it.def):
			out[it.def.id] = int(out.get(it.def.id, 0)) + 1
	return out


## 局外：食材仓库里的生肉烤了，烤肉进仓库。[param want] = 每种烤几件（{生肉 id: 件数}），空的 = 全烤。返回 {烤肉 id: 件数}
static func roast_pantry(meta: MetaState, items: ItemDatabase, want: Dictionary = {}) -> Dictionary:
	var out := {}
	if meta == null or meta.canteen == null or meta.canteen.store == null or items == null:
		return out
	var raw: Array[ItemInstance] = []
	var left := want.duplicate()
	for it in meta.canteen.store.items():
		var inst := it as ItemInstance
		if not is_raw_meat(inst.def):
			continue
		if not want.is_empty():
			if int(left.get(inst.def.id, 0)) <= 0:
				continue
			left[inst.def.id] -= 1
		raw.append(inst)
	for inst in raw:
		var def := items.get_def(roast_id(inst.def))
		if def == null:
			continue
		meta.canteen.store.remove(inst.uid)
		var roast := ItemInstance.create(def)
		roast.uid = meta.allocate_uid()
		if not meta.stash_item(roast):     # 仓库满了：这件不烤，放回去，后面的也不烤了
			meta.canteen.store.try_add(inst, true)
			break
		out[def.id] = int(out.get(def.id, 0)) + 1
	return out
