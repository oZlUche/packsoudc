## P05-3 金档准备（Codex acceptance.md「P05-3 紫档合批 · 62df4619e」：准备金档普通配方名单、专属排除、科技与宝石差异，金档保持关闭）。
## 列出所有产物稀有度 4 的铁匠配方：铺级、科技、点名材料、材料格（种类 / 件数 / 最低品质）、每行能不能用尘补、尘价、产物标签、现在的排除原因（CraftCatalog）。
## 用法：godot --headless --path . -s res://tools/p05/gold_prep.gd -- <输出 tsv 绝对路径>
extends SceneTree

const P00 := preload("res://tests/run/test_p00_baseline.gd")


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path := args[0] if not args.is_empty() else "user://gold_prep.tsv"
	var items := P00._content().items
	var r := StandardCraft.rules()
	var lines: Array[String] = ["配方\t产物\t铺\t科技\t点名\t材料格\t尘补\t标签\t排除原因"]
	var all := SmithRecipeDef.load_all()
	all.sort_custom(func(a: SmithRecipeDef, b: SmithRecipeDef) -> bool: return String(a.id) < String(b.id))
	for rec in all:
		var out := items.get_def(rec.output)
		if out == null or out.rarity != 4:
			continue
		var dust: Array[String] = []
		for key in Smithy.line_keys(rec):
			var cost := Alchemy.line_cost(rec, key, items)
			dust.append("%s=%s" % [key, str(cost) if cost >= 0 else "不能补"])
		var why := CraftCatalog.exclusion_of(rec, out, r)
		lines.append("%s\t%s（%s）\t%d\t%s\t%s\t%s\t%s\t%s\t%s" % [rec.id, out.id, Names.of(out), rec.level,
			"%s %d" % [rec.tech, rec.tech_level] if rec.tech != &"" else "无", JSON.stringify(rec.inputs), JSON.stringify(rec.slots()),
			"、".join(dust), ",".join(out.tags.map(func(t: StringName) -> String: return String(t))), why])
	var fh := FileAccess.open(out_path, FileAccess.WRITE)
	fh.store_string("\n".join(lines) + "\n")
	fh.close()
	print("金档配方 %d 张" % (lines.size() - 1))
	quit(0)
