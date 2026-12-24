## 魔法师协会 · 标本研究：借一只占 2 格的封盒，封一枚本局得到的火焰、冰霜、闪电晶石；带出时留原样，或换成同档另一系的。
## 只认这三种基础晶石，不碰高档晶石和晶核
extends SwapCaseEffect

const BOX := &"society_case"
const CRYSTALS: Array[StringName] = [&"fire_crystal_low", &"ice_crystal_low", &"lightning_crystal_low"]


func text_values() -> Dictionary:
	return {"cells": 2, "count": 1}


func loan() -> StringName:
	return BOX


func accepts(def: ItemDef) -> bool:
	return CRYSTALS.has(def.id)


func choices_for(run: RunState, inst: ItemInstance) -> Array[StringName]:
	return CRYSTALS.filter(func(id: StringName) -> bool:
		var def := run.items.get_def(id)
		return id != inst.def.id and def != null and def.rarity == inst.def.rarity)
