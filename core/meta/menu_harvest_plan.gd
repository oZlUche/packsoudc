## 只给能一次补齐配方的第一片地报价。原菜单引用另存，避免同名副本接走旧点击。
extends RefCounted


static func offer(f: GameFlow, index: int) -> Dictionary:
	if f == null or f.meta == null or not f.writable() or not f.facility_open(&"canteen") or not f.facility_open(&"nursery"):
		return {}
	var c := f.meta.canteen
	if c.eaten or c.pot.item_count() != 0 or index < 0 or index >= c.menus.size():
		return {}
	var menu := c.menus[index]
	var need := {}
	for gap: Dictionary in c.coverage(menu.cells).gaps:
		var id := StringName(gap.id)
		need[id] = int(need.get(id, 0)) + 1
	if need.is_empty():
		return {}
	for plot in f.meta.nursery.fields.size():
		var quote := Nursery.replant_quote(f.meta, plot, f.items)
		if quote.why != "" or FieldGear.honey(f.meta.nursery, plot) > 0:     # 蜂箱里有蜜，收下的就不止配方要的
			continue
		var kept := {}
		if _matches(f, quote, need, kept):
			return {"meta": f.meta, "slot": f.slot, "path": f.meta_path, "index": index,
				"menu": menu, "snapshot": menu.duplicate(true), "store": c.store.to_dict().duplicate(true),
				"quote": quote, "net": need, "kept": kept}
	return {}


static func _matches(f: GameFlow, quote: Dictionary, need: Dictionary, kept: Dictionary) -> bool:
	var layout := f.meta.canteen.store.layout_copy()
	var net := {}
	var serial := 0
	for row: Dictionary in quote.rows:
		var spec: Dictionary = Nursery.CROPS[row.crop]
		var id: StringName = spec.product
		var def := f.items.get_def(id)
		if not need.has(id) or spec.has("bonus") or not Canteen.is_ingredient(def):
			return false
		# 留种的实物也要占位，整批装完才扣。任何外溢均不推荐。
		for k in int(spec["yield"]):
			serial += 1
			if not layout.try_add(ItemInstance.create_preview(def, 0, serial), true):
				return false
		if row.keep > 0:
			kept[id] = int(kept.get(id, 0)) + int(row.keep)
		net[id] = int(net.get(id, 0)) + int(spec["yield"]) - int(row.keep)
	return net == need


static func labels(items: ItemDatabase, counts: Dictionary) -> String:
	var parts := PackedStringArray()
	for id in counts:
		parts.append("%s ×%d" % [Names.of(items.get_def(id)), counts[id]])
	return " · ".join(parts) if not parts.is_empty() else UiText.pick({"zh": "无", "en": "none"})
