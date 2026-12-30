extends RefCounted

const Link := preload("res://tests/run/test_link_01.gd")
const SortTests := preload("res://tests/run/test_sort_85.gd")
const S := preload("res://tests/run/flow_support.gd")
const Bundle := preload("res://core/run/scavenger_bundle.gd")

static func run_same_trip(t: TestCase) -> void:
	t.begin("分拣装箱 · 同趟第二图不得重抽蓝档上限")
	var content := Link._content()
	for seed_value in [5, 7, 11]:
		var flow := Link._flow(t, content, seed_value, true, &"scavenger")
		if flow.run == null:
			continue
		_check(t, flow)
	S.cleanup(Link.PREFIX)


static func _check(t: TestCase, flow: GameFlow) -> void:
	var r := flow.run
	var lv := LevelModule.of(r)
	lv.taken["card_scavenger_ballast"] = 1
	lv.taken["card_scavenger_sort"] = 1
	var white := r.items.get_def(&"metal_clasp")
	var blue := r.items.get_def(&"brass_gear")
	t.check(white.rarity == 0 and blue.rarity == 2, "用真实白档和蓝档纯零件")
	var white_cap := Bundle.capacity(r, white)
	var blue_cap := Bundle.capacity(r, blue)
	t.eq(white_cap, 30, "白档 30")
	t.check(blue_cap >= 2 and blue_cap <= 4, "蓝档一次分拣是 2 到 4")
	var preview := LevelPickPanel.preview_text(lv, &"card_scavenger_sort")
	t.check(not preview.is_empty(), "分拣装箱正式预览有各档上限")
	var seed0 := r.run_seed
	var id := r.run_id
	Link._win(flow)
	t.eq(flow.screen, GameFlow.Screen.LINK, "正经接着走入口")
	if flow.screen != GameFlow.Screen.LINK:
		return
	t.eq(flow.take_link(flow.chapter_of(Link.NEXT)), "", "接着走去机关沙漏")
	r = flow.run
	t.eq(r.run_id, id, "仍是同一趟")
	t.eq(LevelModule.of(r).count_of(&"card_scavenger_sort"), 1, "分拣牌仍持有")
	t.eq(Bundle.capacity(r, white), white_cap, "白档保持")
	t.eq(LevelPickPanel.preview_text(LevelModule.of(r), &"card_scavenger_sort"), preview, "同趟预览保持")
	var reloaded := Link._reload(flow, Link._content())
	t.check(Link.t_ok and reloaded.run != null, "正式续玩")
	if not Link.t_ok or reloaded.run == null:
		return
	r = reloaded.run
	t.eq(LevelPickPanel.preview_text(LevelModule.of(r), &"card_scavenger_sort"), preview, "读档预览保持")
	var after := Bundle.capacity(r, blue)
	print("SORT LINK ", seed0, " -> ", r.run_seed, " | ", blue_cap, " -> ", after)
	t.eq(after, blue_cap, "种子 %d 的蓝档同趟不重抽" % seed0)
	lv = LevelModule.of(r)
	var blue_row: Dictionary = SortTests._row(Bundle.sort_preview(r), 2)
	t.check(not blue_row.is_empty(), "蓝档预览存在")
	if blue_row.is_empty():
		return
	# 固定本次普通候选，遍历自然抽取另由原专项覆盖。
	lv.gain(lv.rules().cost_at(lv.level()), &"test")
	lv.offer_ids.assign(["card_scavenger_sort"])
	lv.offer_qual = false
	t.eq(lv.pick(0), &"card_scavenger_sort", "正式普通选牌入口消费所示候选")
	t.eq(lv.count_of(&"card_scavenger_sort"), 2, "只增加一层")
	t.eq(Bundle.capacity(r, blue), int(blue_row["after"]), "实际容量与选前预览一致")
