## P05-0 清单：把现有（功能基线 266dcad74）的配方、科技、回收口的数字原样导出成 TSV，给 P05-2 起的经济对照当「动手前」底账。
## 只读内容，不写存档。
##
## 用法：godot --headless --path . --script res://tools/p05/economy_inventory.gd -- <输出目录>
## 输出：recipes.tsv（每张铁匠配方：门槛、要料、要钱、产物价值、卖价、炼化得尘、尘补料价、尘打造是否开放的条件）
##       techs.tsv（每项科技：树、前置、每级的钱 / 洞察 / 材料、效果类型和目标）
##       loops.tsv（每张配方按现有规则走「造→卖」「造→炼」一圈的净账：以真材料基础价、尘补料价两种口径）
## 退出码：0 写好；2 写不了
extends SceneTree

var out_dir := ""


func _init() -> void:
	call_deferred("_main")


func _open(name: String) -> FileAccess:
	var f := FileAccess.open(out_dir.path_join(name), FileAccess.WRITE)
	if f == null:
		printerr("P05 清单 写不了 %s" % out_dir.path_join(name))
		quit(2)
	return f


static func _join(d: Dictionary) -> String:
	var keys := d.keys()
	keys.sort()
	var parts: Array[String] = []
	for k in keys:
		parts.append("%s×%s" % [k, d[k]])
	return ";".join(parts)


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("用法：-- <输出目录>")
		quit(2)
		return
	out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var items: ItemDatabase = c.items
	var arules := Alchemy.load_rules()
	var ratio := c.meta_rules.sell_ratio if c.meta_rules != null else 0.5
	var p_loss := arules.loss

	var rf := _open("recipes.tsv")
	if rf == null:
		return
	var lf := _open("loops.tsv")
	if lf == null:
		return
	rf.store_line("\t".join(["recipe", "group", "level", "tech", "tech_level", "funds", "inputs", "slots", "output", "output_rarity",
		"output_unique", "output_value", "sell_price", "dissolve_dust", "forged_cap", "recipe_dust_value", "dust_fill_cost", "undustable_lines"]))
	lf.store_line("\t".join(["recipe", "output", "real_cost_value", "funds", "sell_price", "craft_sell_net", "dissolve_dust", "dust_fill_cost",
		"craft_dissolve_net_dust", "note"]))
	var recipes := SmithRecipeDef.load_all()
	for rec in recipes:
		var out_def := items.get_def(rec.output)
		var out_inst := ItemInstance.create(out_def) if out_def != null else null
		var value := ItemValue.of_instance(out_inst) if out_inst != null else -1
		var sell := MetaState.sell_price_of(out_inst, ratio) if out_inst != null else -1
		var dust := Alchemy.dust_of_one(out_inst, p_loss, items) if out_inst != null and Alchemy.can_dissolve(out_inst, arules) else -1
		var cap := Alchemy.forged_cap(out_def, items)
		var rv := Alchemy.recipe_value(rec, items)
		# 全部用尘补：每一项都按尘补料价算；补不了的项记下来
		var fill := 0
		var undustable: Array[String] = []
		for key in Smithy.line_keys(rec):
			var lc := Alchemy.line_cost(rec, key, items, arules)
			var need := Smithy.line_need(rec, key)
			if lc < 0:
				undustable.append(key)
			else:
				fill += lc * need
		var slots_txt: Array[String] = []
		for s in rec.slots():
			slots_txt.append("%s>=%d×%d" % [s.get("material", ""), int(s.get("min", 0)), int(s.get("count", 1))])
		# 真材料成本：点名素材按 ItemValue 基础价（材料格按尘值近似，只作参考）
		var real := 0
		for key in rec.inputs:
			var d := items.get_def(StringName(String(key)))
			if d != null:
				real += ItemValue.of_instance(ItemInstance.create(d)) * int(rec.inputs[key])
		for s in rec.slots():
			real += Alchemy.slot_dust(s, items) * int(s.get("count", 1))
		rf.store_line("\t".join([rec.id, rec.group, rec.level, rec.tech, rec.tech_level, rec.funds, _join(rec.inputs), ";".join(slots_txt),
			rec.output, out_def.rarity if out_def != null else -1, out_def.is_unique() if out_def != null else false, value, sell, dust, cap, rv, fill,
			";".join(undustable)]))
		var note := ""
		if not undustable.is_empty():
			note = "有补不了尘的项"
		lf.store_line("\t".join([rec.id, rec.output, real, rec.funds, sell, sell - real - rec.funds, dust, fill,
			str(dust - fill) if dust >= 0 and undustable.is_empty() else "", note]))
	rf.close()
	lf.close()

	var tf := _open("techs.tsv")
	if tf == null:
		return
	tf.store_line("\t".join(["tech", "tree", "requires", "levels", "tier_costs", "effect", "effect_detail"]))
	var techs: Array = c.tech_defs if "tech_defs" in c else []
	if techs.is_empty():
		for res in ContentPaths.load_resources(ContentPaths.TECHS):
			if res is TechDef:
				techs.append(res)
	techs.sort_custom(func(a: TechDef, b: TechDef) -> bool: return String(a.id) < String(b.id))
	for raw in techs:
		var td := raw as TechDef
		var costs: Array[String] = []
		for tier in td.tiers:
			var tt := tier as TechTier
			costs.append("%d金/%d洞察/%s" % [tt.funds, tt.insight, _join(tt.items)])
		var eff := ""
		var detail := ""
		if td.effect != null:
			eff = td.effect.get_script().get_global_name() if td.effect.get_script() != null else "TechEffect"
			var props: Array[String] = []
			for p in td.effect.get_property_list():
				if int(p["usage"]) & PROPERTY_USAGE_STORAGE and not String(p["name"]).begins_with("resource_") and String(p["name"]) != "script":
					props.append("%s=%s" % [p["name"], td.effect.get(p["name"])])
			detail = ";".join(props)
		tf.store_line("\t".join([td.id, td.tree, ",".join(td.requires), td.tiers.size(), " | ".join(costs), eff, detail]))
	tf.close()
	print("P05 清单 完成：配方 %d 张，科技 %d 项，卖价比例 %.2f，炼化折损 %.2f → %s" % [recipes.size(), techs.size(), ratio, p_loss, out_dir])
	quit(0)
