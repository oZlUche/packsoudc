## TECH-TREE-03【并排】：高级配方 2 级起，把两件已经会打的成品放在一起，看共用哪些料、仓库够不够两件都打、各占几格。
## 只读仓库和配方，不预告随机词条
class_name SmithCompare
extends RefCounted

const LEVEL := 3     # 铁匠铺的级数：高级配方 2 级


static func open(meta: MetaState) -> bool:
	return Smithy.level(meta) >= LEVEL


## 能放进来比的：会打、级数够、打出来的不是材料
static func fits(meta: MetaState, r: SmithRecipeDef, items: ItemDatabase) -> bool:
	if r == null or not Smithy.knows(meta, r) or r.level > Smithy.level(meta):
		return false
	var def := items.get_def(r.output)
	return def != null and not def.has_tag(&"material")


## 两张合成一张的配料：点名的料相加，材料格接在后面（只用来数料）
static func merged(a: SmithRecipeDef, b: SmithRecipeDef) -> SmithRecipeDef:
	var out := SmithRecipeDef.new()
	for r in [a, b]:
		for key in r.inputs:
			out.inputs[String(key)] = int(out.inputs.get(String(key), 0)) + int(r.inputs[key])
		out.material_slots.append_array(r.slots())
	return out


## 每样料一行：{key, def, a, b, have}。共用的在前；同一种材料、同一档次的格算一样料。have = 两件都打时分得到几件
static func rows(meta: MetaState, a: SmithRecipeDef, b: SmithRecipeDef, items: ItemDatabase) -> Array[Dictionary]:
	var both := merged(a, b)
	if meta.prep == a.id or meta.prep == b.id:
		both.id = meta.prep     # TECH-LAB-01：给其中一张留的料也算
	var got := Smithy.have(meta, both)
	var by := {}
	var slots_a := a.slots().size()
	for side in 2:
		var r: SmithRecipeDef = [a, b][side]
		for key in r.inputs:
			var row: Dictionary = by.get_or_add(String(key), {"key": String(key), "def": items.get_def(StringName(String(key))), "a": 0, "b": 0, "have": int(got.get(String(key), 0))})
			row[["a", "b"][side]] = int(r.inputs[key])
		var slots := r.slots()
		for i in slots.size():
			var key := "%s:%d" % [slots[i]["material"], int(slots[i]["min"])]
			var row: Dictionary = by.get_or_add(key, {"key": key, "def": SmithRecipeDef.slot_sample(slots[i], items), "a": 0, "b": 0, "have": 0})
			row[["a", "b"][side]] = int(row[["a", "b"][side]]) + int(slots[i]["count"])
			row["have"] = int(row["have"]) + int(got.get(Smithy.SLOT_KEY % (i + (slots_a if side == 1 else 0)), 0))
	var out: Array[Dictionary] = []
	out.assign(by.values())
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var sx := int(x["a"]) > 0 and int(x["b"]) > 0
		var sy := int(y["a"]) > 0 and int(y["b"]) > 0
		return sx if sx != sy else String(x["key"]) < String(y["key"]))
	return out
