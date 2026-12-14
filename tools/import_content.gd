## 作者数据 JSON → 引擎资产 .tres（架构文档 10.2 / 10.3）。
##
##     "E:/Godot/..._console.exe" --headless --path . --script res://tools/import_content.gd
##
## [b]全有或全无。[/b] 任何一个文件有错就整批不产出 —— 半套资产比没有资产更难查，
## 因为游戏照样跑得起来，只是有几件道具悄悄不对。
##
## 导入顺序是有讲究的：增益 → 套装 → 物品。后者可以按 id 引用前者。
extends CliTool

## 目录约定集中在 [ContentPaths] —— 编辑器也用同一份，免得两边读写不同目录


func run() -> void:
	var ctx := ContentImporter.Context.new()
	ctx.strict = true     # 146：只认这一趟导入的 buff 与构件，不回头读盘上的旧资产
	var report := ImportReport.new()
	var built := {}  # 相对输出路径 -> Resource

	for kind in ContentPaths.ORDER:
		for id in ContentPaths.ids_in(ContentPaths.KINDS[kind][0]):     # 按文件名排好的：顺序稳定，报错顺序才可复现
			report.source = "%s/%s.json" % [kind, id]
			var data := _read_json(ContentPaths.authoring_file(kind, id), report)
			if data.is_empty():
				continue
			# id 必须和文件名一致：不一致时产出的资产名对不上，
			# 而游戏按 id 查表，表现为「这件道具凭空消失」
			if String(data.get("id", "")) != id:
				report.error("id", "id '%s' 与文件名 '%s' 不一致" % [data.get("id", ""), id])
				continue
			for hit in TextLint.scan(data):     # 104 第十节：说明文本里的数要读字段
				report.error(String(hit["path"]), "说明文本里有写死的数字「%s」—— 写成 {字段名}（docs/text-placeholders.md）" % hit["text"])
			var res := ContentImporter.import_of(kind, data, ctx, report)
			if res != null:
				built[ContentPaths.asset_file(kind, id)] = res

	report.source = "chapters"
	ContentImporter.validate_main_route(ctx.chapters, report)
	report.source = "faiths"
	ContentImporter.validate_wear_targets(ctx, report)     # 208：碎晶得是 1 格的道具
	ContentImporter.validate_block_integer(ctx, report)     # 305：格挡只许整数加减
	report.source = "balance/affix_rules.json"
	ContentImporter.validate_affix_rules(ctx, report)     # P04：词条清单对着道具查
	report.source = "balance/craft_rules.json"
	ContentImporter.validate_economy(ctx, report, built)     # P05-3b：同物同价的无风险闭环校验
	report.source = "faiths"
	ContentImporter.validate_event_text_refs(ctx, report)     # 112：事件文本里的 {item:} {enemy:} 得存在
	ContentImporter.validate_help_pages(ctx, report)     # 114：百科页的「相关」指得到
	report.source = "techs"
	ContentImporter.validate_techs(ctx, report)     # 118：科技树的前置存在、不成环
	ContentImporter.validate_smith_recipe_techs(ctx, report)     # 252：配方要的科技在、级数够

	if not report.warnings.is_empty():
		print(report.to_text())
	if not report.ok():
		print("")
		print("导入失败，%s —— 未产出任何资产" % report.summary())
		print(report.to_text())
		finish(1)
		return

	for path in built:
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		if ResourceSaver.save(built[path], path) != OK:
			push_error("写入失败: " + path)
			finish(1)
			return

	print("导入成功：%d 份资产，%d 条警告" % [built.size(), report.warnings.size()])
	finish(0)


func _read_json(path: String, report: ImportReport) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		report.error("", "读不到文件或文件为空")
		return {}
	var parsed = JSON.parse_string(text)
	if parsed == null:
		report.error("", "JSON 语法错误")
		return {}
	if not (parsed is Dictionary):
		report.error("", "顶层应该是一个对象")
		return {}
	return parsed
