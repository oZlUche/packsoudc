## FACTION-03（docs/plans/2026-12-15-faction-rewards.md 第一节）：河滩垦户社 50、75、100 声望的三项。
##
## - 留种册（50，`seed_book`）：给一块地做记号，下次收获要种子的作物时从实收里留 1 件作种，单独放着；再种同一种先用它，省一颗种子，随时能放回仓库。
## - 催熟床（75，`hasten_bed`）：一次只管一块地，让正在长的每一株少等 1 局，至少还要 1 局。标过的那一批收完才能再指定。
## - 轮作（100，`crop_rotation`）：催熟床改作轮作，播种前在空地上选；这一批和上一批不同时，收获可把 1 件换成上一批的作物，只换同档。
##
## 状态：[member Nursery.perks]（没动过就是空的，不写进存档），催熟过的株在 [member Nursery.growth] 里带 `fast`。
## 「收获并复种」整批照原样种回去，不动记号、不换作物
class_name NurseryPerks
extends RefCounted

const FACTION := &"growers"
const SEED_BOOK := &"seed_book"
const HASTEN := &"hasten_bed"
const ROTATION := &"crop_rotation"

const KEEP := "keep"     # 记号在第几块地
const SEED := "seed"     # 留着的种（道具 id）
const ROTATE := "rotate"     # 第几块地在轮作
const SWAP := "swap"     # 轮作收获时换不换
const LAST := "last"     # 第几块地 → 上一批
const FAST := "fast"


static func has(meta: MetaState, effect: StringName) -> bool:
	return meta != null and Commissions.has_effect(meta.commissions, Commissions.faction(FACTION), effect)


#region 留种册
static func keep_plot(n: Nursery) -> int:
	return int(n.perks.get(KEEP, -1))


static func seed_id(n: Nursery) -> StringName:
	return StringName(String(n.perks.get(SEED, "")))


## 给第 [param i] 块地做记号；已经做在这块地上就取消。留着种的时候不能再做
static func toggle_keep(meta: MetaState, i: int) -> bool:
	var n := meta.nursery
	if not has(meta, SEED_BOOK) or n.field(i) == null or seed_id(n) != &"":
		return false
	if keep_plot(n) == i:
		n.perks.erase(KEEP)
	else:
		n.perks[KEEP] = i
	meta.changed.emit()
	return true


## 把留着的种放回仓库；放不下就不动
static func release_seed(meta: MetaState, items: ItemDatabase) -> bool:
	var def := items.get_def(seed_id(meta.nursery)) if items != null and seed_id(meta.nursery) != &"" else null
	if def == null:
		return false
	var inst := ItemInstance.create(def, 0)
	inst.uid = meta.allocate_uid()
	if not meta.stash_item(inst):
		return false
	meta.nursery.perks.erase(SEED)
	meta.changed.emit()
	return true


## 留着的种能不能种 [param crop]
static func seed_for(n: Nursery, crop: StringName) -> bool:
	var id := seed_id(n)
	return id != &"" and not Nursery.is_free(crop) and StringName(String((Nursery.CROPS.get(crop, {}) as Dictionary).get("product", ""))) == id
#endregion


#region 催熟床与轮作
static func rotate_plot(n: Nursery) -> int:
	return int(n.perks.get(ROTATE, -1))


## 催熟过、还没收的那块地（没有 = -1）
static func hasten_plot(n: Nursery) -> int:
	for i in n.fields.size():
		for it in n.plants(i):
			if bool((n.growth.get(it.uid, {}) as Dictionary).get(FAST, false)):
				return i
	return -1


## 催熟床现在管着哪块地（没有 = -1）
static func bed_plot(n: Nursery) -> int:
	return maxi(rotate_plot(n), hasten_plot(n))


static func can_hasten(meta: MetaState, i: int) -> bool:
	if not has(meta, HASTEN) or bed_plot(meta.nursery) >= 0:
		return false
	return meta.nursery.plants(i).any(func(it: ItemInstance) -> bool: return _slow(meta.nursery, it.uid))


## 还能催的一株：至少还差 2 局；接穗剪（KIT-03）、水缸（FIELD-01）已经少等过的这一株不再叠
static func _slow(n: Nursery, uid: int) -> bool:
	var g: Dictionary = n.growth.get(uid, {})
	return n.left_of(uid) > 1 and not bool(g.get(TradeKits.GRAFTED, false)) and not g.has(FieldGear.HELPED)


## 催熟第 [param i] 块地：每株少等 1 局，至少还要 1 局
static func hasten(meta: MetaState, i: int) -> bool:
	if not can_hasten(meta, i):
		return false
	var n := meta.nursery
	for it in n.plants(i):
		var g: Dictionary = n.growth[it.uid]
		if _slow(n, it.uid):
			g["left"] = int(g["left"]) - 1
			g[FAST] = true
	meta.changed.emit()
	return true


static func last_crop(n: Nursery, i: int) -> StringName:
	return StringName(String((n.perks.get(LAST, {}) as Dictionary).get(str(i), "")))


## 空地、催熟床闲着、这块地收过一批，才能选轮作；选了还没播种可以取消
static func can_rotate(meta: MetaState, i: int) -> bool:
	var n := meta.nursery
	return has(meta, ROTATION) and n.field(i) != null and n.is_empty(i) and last_crop(n, i) != &"" and bed_plot(n) in [-1, i]


static func toggle_rotate(meta: MetaState, i: int) -> bool:
	if not can_rotate(meta, i):
		return false
	var n := meta.nursery
	if rotate_plot(n) == i:
		n.perks.erase(ROTATE)
	else:
		n.perks[ROTATE] = i
	n.perks.erase(SWAP)
	meta.changed.emit()
	return true


static func swap_on(n: Nursery) -> bool:
	return bool(n.perks.get(SWAP, true))


static func set_swap(meta: MetaState, on: bool) -> void:
	meta.nursery.perks[SWAP] = on
	meta.changed.emit()


## 第 [param crop] 这种能不能换成上一批 [param last]：不同种、同一档
static func swappable(crop: StringName, last: StringName, items: ItemDatabase) -> bool:
	return crop != last and last != &"" and _tier(crop, items) >= 0 and _tier(crop, items) == _tier(last, items)


static func _tier(crop: StringName, items: ItemDatabase) -> int:
	var def := Nursery._product(crop, items)
	return Commissions.gift_tier({"tier": "crop"}, def) if def != null else -1


## 现在收这块地会换成什么（没有能换的 = 空）
static func swap_preview(meta: MetaState, i: int, items: ItemDatabase) -> StringName:
	var n := meta.nursery
	if rotate_plot(n) != i:
		return &""
	var last := last_crop(n, i)
	for it in n.plants(i):
		if swappable(n.crop_of(it.uid), last, items):
			return last
	return &""
#endregion


## 普通收获之后：先轮作换 1 件，再留 1 件作种，最后记下这一批。[param got] 是收获的结果，补 `swapped`、`kept` 两项（道具 id）。
## [param regular] 是这一批的普通产物，都已经在仓库里
static func after_harvest(meta: MetaState, i: int, items: ItemDatabase, regular: Array[ItemInstance], got: Dictionary) -> void:
	var n := meta.nursery
	var by_product := {}
	for crop in got["crops"]:
		by_product[StringName(Nursery.CROPS[StringName(String(crop))]["product"])] = StringName(String(crop))
	if rotate_plot(n) == i:
		var last := last_crop(n, i)
		if swap_on(n):
			for k in regular.size():
				if swappable(by_product.get(regular[k].def.id, &""), last, items):
					var back := _trade(meta, regular[k], Nursery._product(last, items))
					if back != null:
						regular[k] = back
						got["swapped"] = String(back.def.id)
					break
		n.perks.erase(ROTATE)
		n.perks.erase(SWAP)
	if keep_plot(n) == i and has(meta, SEED_BOOK):
		for it in regular:
			if not Nursery.seed_of(Nursery.crop_of_product(it.def)).is_empty():
				Nursery._take(meta, it.uid)
				n.perks[SEED] = String(it.def.id)
				n.perks.erase(KEEP)
				got["kept"] = String(it.def.id)
				break
	remember(n, i, StringName(String(got["crop"])))


## 记下第 [param i] 块地这一批种的是什么
static func remember(n: Nursery, i: int, crop: StringName) -> void:
	var last: Dictionary = n.perks.get(LAST, {})
	last[str(i)] = String(crop)
	n.perks[LAST] = last


## 拿走一件、放进另一件；放不下就把原来那件放回去，返回 null
static func _trade(meta: MetaState, old: ItemInstance, def: ItemDef) -> ItemInstance:
	Nursery._take(meta, old.uid)
	var inst := ItemInstance.create(def, 0)
	inst.uid = meta.allocate_uid()
	if meta.stash_item(inst):
		return inst
	meta.stash_item(old)
	return null
