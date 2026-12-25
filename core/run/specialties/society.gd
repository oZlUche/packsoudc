## 魔法师协会 · 标本研究：途中捡到的晶石，成功带出时每枚多得 1 枚同档的另一系，不限枚数。
## 多得哪一系按这一局的种子和那一件定，读档不变
extends SpecialtyEffect


func text_values() -> Dictionary:
	return {"count": 1}


func extra_of(m: SpecialtyModule, inst: ItemInstance) -> ItemDef:
	if Transmute.kind_of(inst.def) != Transmute.CRYSTAL or not found(m.run(), inst):
		return null
	var pool := Transmute.pool(inst.def, m.run().items)
	if pool.is_empty():
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("specimen:%d:%d" % [m.run().run_seed, inst.uid])
	return pool[rng.randi_range(0, pool.size() - 1)]


func rows(m: SpecialtyModule) -> Array[Dictionary]:
	return extra_rows(m, &"society")
