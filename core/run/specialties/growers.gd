## 河滩垦户社 · 采种人：途中捡到的作物，成功带出时每件多得 1 件同样的，不限件数
extends SpecialtyEffect


func text_values() -> Dictionary:
	return {"count": 1}


## KIT-03：接穗剪、育苗匣动过的那件不算
func extra_of(m: SpecialtyModule, inst: ItemInstance) -> ItemDef:
	return inst.def if Transmute.kind_of(inst.def) == Transmute.CROP and found(m.run(), inst) and not TradeKits.touched(inst) else null


func rows(m: SpecialtyModule) -> Array[Dictionary]:
	return extra_rows(m, &"growers")
