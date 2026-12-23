## BAG-PACK-02 无底袋：折成一格的一组同种普通材料。每件的编号记在 `bundle_members`（和打捆同一个键，撤离入库按它拆回原件），
## 折着的样子只改这一件的私有定义：占一格，重量、价值照原件写死，乘上件数和没折时一样。读档还原走 [method restore]
class_name FoldedGoods
extends RefCounted

const KEY := "folded"
const MEMBERS := "bundle_members"
const FLAT := &"flat_def"


static func held(inst: ItemInstance) -> bool:
	return inst != null and inst.state.has(KEY)


## 能折的：单件的普通材料（白、绿），不是包、零件、独一的、钉住的、锁住的、已经成摞的
static func can_fold(inst: ItemInstance) -> bool:
	return HaulRelief.is_cargo(inst) and inst.def.rarity <= 1 and not inst.def.stackable and inst.stack_count() == 1 \
		and not inst.is_locked_by_player() and not inst.is_benched()


## 两件能折在一起：同种、身上记的东西也一样
static func same(a: ItemInstance, b: ItemInstance) -> bool:
	return a.def.id == b.def.id and a.state == b.state


## 把 [param uids] 那几件折进 [param inst]（那几件由调用方从棋盘拿走）
static func fold(inst: ItemInstance, uids: Array) -> void:
	var members: Array = inst.state.get(MEMBERS, []).duplicate()
	members.append_array(uids)
	inst.state[MEMBERS] = members
	inst.set_stack(1 + members.size())
	if not held(inst):
		inst.state[KEY] = true
		_shrink(inst)


## 没折时的定义
static func flat_def(def: ItemDef) -> ItemDef:
	return def.get_meta(FLAT) as ItemDef if def != null and def.has_meta(FLAT) else def


static func restore(inst: ItemInstance) -> void:
	if not held(inst) or inst.def == null or inst.def.has_meta(FLAT):
		return
	inst.state[MEMBERS] = (inst.state.get(MEMBERS, []) as Array).map(func(v: Variant) -> int: return int(v))
	inst.set_stack(1 + (inst.state[MEMBERS] as Array).size())
	_shrink(inst)


static func _shrink(inst: ItemInstance) -> void:
	var flat := inst.def
	var small := flat.duplicate() as ItemDef
	var shape := ItemShape.new()
	var one: Array[Vector2i] = [Vector2i.ZERO]
	shape.cells = one
	small.shape = shape
	small.weight = ItemWeight.of(flat)
	small.value = ItemValue.of(flat)
	small.set_meta(FLAT, flat)
	inst.def = small
	inst.rotation = 0
