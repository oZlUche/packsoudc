## 河滩垦户社 · 采种人：借一只占 1 格的种袋，封一件本局得到的普通作物；带出时留原物，或换成同档的另一种作物。
## 另一种在封的时候按种子定，只从苗圃现在种得了的作物里出
extends SwapCaseEffect

const BAG := &"growers_seedbag"


func text_values() -> Dictionary:
	return {"cells": 1, "count": 1}


func loan() -> StringName:
	return BAG


## 食材作物要灰灯食堂开了才种得了；没开时没有同档的可换，先不让带
func why(ctx: Dictionary, _pick: StringName) -> String:
	var meta: MetaState = ctx.get("meta")
	return "" if meta == null or meta.canteen_open() else UiText.t("spec.need_canteen")


func accepts(def: ItemDef) -> bool:
	return def.has_tag(Nursery.PLANTABLE) and not (def.is_unique() or def.is_blessed() or def.is_commission() or def.is_ticket() or def.is_sealed())


## KIT-03：接穗剪、育苗匣动过的那件不收
func fits(run: RunState, inst: ItemInstance) -> bool:
	return super(run, inst) and not TradeKits.touched(inst)


func choices_for(run: RunState, inst: ItemInstance) -> Array[StringName]:
	var pool: Array[StringName] = []
	for id in run.items.ids():
		var def := run.items.get_def(id)
		if def.id != inst.def.id and def.rarity == inst.def.rarity and accepts(def) and Nursery.why_not_seed(run.meta, def) == "":
			pool.append(def.id)
	if pool.is_empty():
		return pool
	pool.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:seedbag:%s" % [run.run_seed, inst.def.id])
	return [pool[rng.randi_range(0, pool.size() - 1)]]
