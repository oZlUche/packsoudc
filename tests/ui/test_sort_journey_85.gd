extends RefCounted

const Setup := preload("res://tests/ui/test_panel_70.gd")
const Flow := preload("res://tests/run/flow_support.gd")
const Pick := preload("res://tests/ui/test_roles_80.gd")
const Bundle := preload("res://core/run/scavenger_bundle.gd")
const SORT := &"card_scavenger_sort"


static func frame_sort(t: TestCase, root: Window) -> void:
	t.begin("分拣装箱正式选牌显示旧上限和新上限")
	var prefix := "sort85"
	var info := Setup._start(t, root, prefix)
	var game: Variant = info.game
	if info.has("lv"):
		_play(t, game, info.lv)
	game.free()
	Flow.cleanup(prefix)


static func _play(t: TestCase, game: Variant, lv: LevelModule) -> void:
	var f: GameFlow = game.flow
	t.check(Bundle.sort_preview(f.run).is_empty(), "未选压舱货时没有预览")
	Pick._take(t, game, lv, &"card_scavenger_ballast")
	if lv.pending() == 0:
		lv.gain(lv.rules().cost_at(lv.level()), &"test")
	var index := lv.offer().find(SORT)
	t.check(index >= 0, "普通升级正式出现分拣装箱")
	if index < 0:
		return
	var rows := Bundle.sort_preview(f.run)
	var first := _card_body(game, lv, index)
	t.check(first.contains("20 → 30"), "非随机来源白色金属扣件入档")
	t.check(not rows.is_empty(), "本趟存在可用零件品质档")
	for row: Dictionary in rows:
		t.check(first.contains("%d → %d" % [row.before, row.after]), "牌面显示选前及选后容量")
	t.eq(_card_body(game, lv, index), first, "关闭重开不重抽")
	t.eq(lv.count_of(SORT), 0, "预览不领取牌")
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "选择前可存退续玩")
		return
	lv = LevelModule.of(f.run)
	index = lv.offer().find(SORT)
	t.check(index >= 0, "续玩保留待选牌")
	if index < 0:
		return
	t.eq(_card_body(game, lv, index), first, "续玩后候选数值不重抽")
	var panel := LevelPickPanel.new(lv)
	game.add_child(panel)
	panel.choose(index)
	panel.free()
	t.eq(lv.count_of(SORT), 1, "正式确认只选一层")
	for row: Dictionary in rows:
		var d: ItemDef = null
		for id in f.items.ids(true):
			var candidate := f.items.get_def(id)
			if candidate.rarity == int(row.rarity) and candidate.has_tag(&"component") and not candidate.has_tag(&"material") and not candidate.has_effect():
				d = candidate
				break
		t.not_null(d, "每行有真实来源品质")
		if d != null:
			t.eq(Bundle.capacity(f.run, d), int(row.after), "实际堆叠上限等于选前显示")
	for i in 2:
		var clasp := ItemInstance.create(f.items.get_def(&"metal_clasp"))
		t.check(f.run.board.try_add(clasp), "带扣件回营核结算")
	preload("res://tests/ui/test_three_roles.gd")._extract(t, game, f)


static func _card_body(game: Variant, lv: LevelModule, index: int) -> String:
	var panel := LevelPickPanel.new(lv)
	game.add_child(panel)
	var result := ""
	for i in lv.offer().size():
		panel._select_page(i)
		var card := panel._cards.find_child("Card%d" % index, true, false)
		var body := card.find_child("Body", true, false) if card != null else null
		if body != null:
			result = String(body.get_meta("card_text", ""))
			break
	panel.free()
	return result
