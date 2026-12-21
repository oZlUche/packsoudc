extends RefCounted

const PanelScene := preload("res://ui/game/inventory_panel.gd")
const Changes := preload("res://core/run/equipment_changes.gd")


static func _click(strip: StatsStrip) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	strip.get_node("dps").gui_input.emit(event)


static func frame_compare(t: TestCase, root: Window) -> void:
	t.begin("出征背包固定基准，移出磨刀石后撤回")
	var c := TestSupport.load_content()
	var run := RunState.start(c.chapter, 5, c.items, c.enemies, c.sets)
	run.board = GridInventory.new(Vector2i(8, 6), 1, true)
	var bag := ItemInstance.create(run.items.get_def(&"bag_leather"))
	var sword := ItemInstance.create(run.items.get_def(&"shortsword"))
	var stone := ItemInstance.create(run.items.get_def(&"whetstone"))
	t.check(run.board.place(bag, Vector2i.ZERO), "背包")
	t.check(run.board.place(sword, Vector2i.ZERO), "剑")
	t.check(run.board.place(stone, Vector2i.RIGHT), "石")
	var panel := PanelScene.new()
	panel.setup(run, UiPalette.cjk_font())
	root.add_child(panel)
	var strip := panel.strip
	var count := BattleSim.started
	t.check(strip.tip_text(StatsStrip.DPS).contains("固定当前装备"), "入口可见")
	_click(strip)
	t.check(strip.tip_text(StatsStrip.DPS).contains("清除比较"), "已固定")
	t.eq(run.board.remove(stone.uid), stone, "实际移出")
	var report := strip.tip_text(StatsStrip.DPS)
	t.check(report.contains("↓") and report.contains("↑"), "输出减少余格增加")
	t.check(report.contains("− " + Names.of_item(stone)), "移出实例")
	t.eq(report.count("↔"), 2, "双向联动仅列一条，加图例")
	t.check(run.board.place(stone, Vector2i.RIGHT), "放回原位")
	var restored := strip.tip_text(StatsStrip.DPS)
	t.check(not restored.contains("− ") and not restored.contains("↓"), "原状无损失")
	t.eq(BattleSim.started, count, "比较不跑战斗")
	_click(strip)
	t.check(not strip.tip_text(StatsStrip.DPS).contains("清除比较"), "主动清除")
	run.board.remove(stone.uid)
	_click(strip)
	run.board.place(stone, Vector2i.RIGHT)
	var gained := strip.tip_text(StatsStrip.DPS)
	t.check(gained.contains("+ " + Names.of_item(stone)) and gained.count("↔") == 2, "新增物件及联动")
	var lang := UiText.lang
	UiText.lang = "en"
	t.check(strip.tip_text(StatsStrip.DPS).contains("Pinned → current"), "英文比较")
	UiText.lang = lang
	strip.refresh(run.compile_player(), null)
	t.check(not strip.tip_text(StatsStrip.DPS).contains("固定当前装备"), "非出征栏不提供操作")
	strip.refresh(run.compile_player(), run)
	t.check(strip.tip_text(StatsStrip.DPS).contains("固定当前装备"), "解绑后清除基准")
	panel.free()
	run.dispose()


static func run_diff(t: TestCase) -> void:
	t.begin("同名物件和多条联动")
	var old := {"names":{1:"A",2:"B",3:"B"}, "links":[Vector2i(1,2),Vector2i(1,3)]}
	var now := {"names":{1:"A",4:"B"}, "links":[Vector2i(1,4),Vector2i(1,4)]}
	var diff := Changes.changes(old, now)
	t.eq(diff.added, [4], "新增")
	t.eq(diff.removed, [2,3], "移出两件")
	t.eq(diff.gained, [Vector2i(1,4)], "新联动去重")
	t.eq(diff.lost.size(), 2, "原物消失时联动一并列出")
