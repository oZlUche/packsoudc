## 独立真实容器布局检查，不模拟输入，也不替代原生界面截图。
## --script .../check_layout.gd -- ISOLATED_META_JSON OUTPUT_JSON
extends SceneTree

const Support := preload("res://tests/ui/test_run_records_261.gd")
var results: Array[Dictionary] = []
var failures: Array[String] = []


func _initialize() -> void:
	check.call_deferred()


func settle() -> void:
	for i in 8:
		await process_frame


func check() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		push_error("需要独立测试样本和输出路径")
		quit(2)
		return
	UiTheme.install()
	root.content_scale_size = Vector2i(1600, 1000)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	for resolution in [Vector2i(1280, 720), Vector2i(1280, 800)]:
		root.size = resolution
		await settle()
		for language in ["zh", "en"]:
			for tier in [&"medium", &"large"]:
				var f := Support._flow()
				f.meta = MetaSave.from_text(FileAccess.get_file_as_string(args[0]), f.items, GameFlow.load_meta_rules(), f.tech_defs)
				f.settings = GameSettings.new()
				f.settings.language = language
				f.settings.text_size = tier
				UiText.apply(f.settings)
				UiTheme.refresh(f.settings)
				var screen = Support._screen(f, root)
				for page in ["nursery", "warehouse", "alchemy"]:
					screen.show_tab(page)
					await settle()
					if page == "nursery":
						var panel = screen.nursery_panel()
						for plot in f.meta.nursery.fields.size():
							panel.show_plot(plot)
							for group in panel.groups():
								panel.show_group(group)
								await settle()
								screen.layout()
								await settle()
								var row := snapshot(screen, resolution, language, tier, page)
								row["plot"] = plot
								row["crop_group"] = String(group)
								results.append(row)
					else:
						screen.layout()
						await settle()
						results.append(snapshot(screen, resolution, language, tier, page))
				root.remove_child(screen)
				screen.free()
				await settle()
	var file := FileAccess.open(args[1], FileAccess.WRITE)
	file.store_string(JSON.stringify({"engine": Engine.get_version_info()["string"], "results": results, "failures": failures}, "  "))
	file.close()
	print("UI layout: %d cases, %d failures" % [results.size(), failures.size()])
	for failure in failures:
		print(failure)
	quit(0 if failures.is_empty() else 1)


func rect(value: Rect2) -> Array:
	return [value.position.x, value.position.y, value.size.x, value.size.y]


func snapshot(screen, resolution: Vector2i, language: String, tier: StringName, page: String) -> Dictionary:
	var viewport: Rect2 = screen.get_global_rect()
	var board: Rect2 = screen.shelf().view.get_global_rect()
	var frame: Rect2 = screen._shelf_frame.get_global_rect()
	var row := {"resolution": [resolution.x, resolution.y], "language": language, "tier": String(tier), "page": page,
		"viewport": rect(viewport), "warehouse": rect(board), "frame": rect(frame), "navigation_width": screen.navigation_width(),
		"cell": screen.shelf().view.cell_px, "inside": viewport.grow(1.0).encloses(frame)}
	if not row["inside"]:
		failures.append("%s %s %s %s: warehouse outside viewport" % [resolution, language, tier, page])
	if page == "nursery":
		var nursery = screen.nursery_panel()
		row["nursery_minimum"] = nursery.get_combined_minimum_size().x
		row["middle_budget"] = screen.middle_width(viewport.size)
		row["slip_columns"] = nursery._slips.columns
		row["field"] = rect(nursery.field_view.get_global_rect())
		if nursery.get_combined_minimum_size().x > screen.middle_width(viewport.size) + 1.0:
			failures.append("%s %s %s: nursery minimum exceeds budget" % [resolution, language, tier])
	return row
