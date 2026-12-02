## 左栏已揭示的匕首，右栏已有一把。核对拾取前后同一组物品的首次提示。
extends SceneTree
const Slice := preload("res://tests/ui/test_slice_v614.gd")
const Fusion := preload("res://tests/inventory/test_fusion_279.gd")
const ContainerPanel := preload("res://ui/game/container_screen.gd")

func _initialize() -> void:
	check.call_deferred()

func check() -> void:
	UiTheme.install()
	for mode in ["loot", "search"]:
		var run := Slice._hint_run(true)
		var flow := GameFlow.new(run.items, run.enemies, run.sets, run.meta)
		flow.run = run
		flow.settings = GameSettings.new()
		var box := GridInventory.new(Vector2i(5, 4), 2, false)
		var session := SearchSession.new(MapNode.new(), SearchRules.new(), run.items, RandomNumberGenerator.new())
		session.haul_box = box
		Fusion._put(run.board, run.items, &"knife", Vector2i.ZERO)
		var other := Fusion._put(box, run.items, &"knife", Vector2i.ZERO)
		var screen := ContainerPanel.new()
		screen.flow = flow
		screen.font = UiPalette.cjk_font()
		root.add_child(screen)
		screen.open({"session": session} if mode == "search" else {"container": box})
		screen.skip_reveal()
		await process_frame
		print(mode, " revealed=", screen.loot_view().is_revealed(other.uid), " pair_before=", screen._inv.fuse_hint_pair().size(), " shown_before=",run.meta.flag(screen._inv.FLAG_FUSE_HINT))
		var moved := screen.quick_take(other.uid)
		await process_frame
		await process_frame
		print(mode, " quick_take=", moved, " pair_after=", screen._inv.fuse_hint_pair().size(), " shown_after=", run.meta.flag(screen._inv.FLAG_FUSE_HINT), " hint=",screen._inv.last_hint)
		screen.free()
		run.dispose()
	quit()
