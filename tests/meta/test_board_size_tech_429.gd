## 429（作者 2026-11-21 定、12-04 确认加入）：扩大角色背包的两项科技 —— 「加高背架」每级 +1 行、「加宽背架」每级 +1 列，各 2 级；
## 派生不入档、两项各管一维；开局屏、选角色屏预览与一局的棋盘都按「角色尺寸 + 科技」；超过九格宽的格子缩进九格的位子
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const Support := preload("res://tests/run/flow_support.gd")


static func _tech(id: String) -> TechDef:
	return load(ContentPaths.asset_file("techs", id)) as TechDef


static func run_content(t: TestCase) -> void:
	t.begin("429 · 内容：加高背架 / 加宽背架，数值树，各 2 级、每级 +1 行 / +1 列，下一次出征起生效")
	var rows := _tech("board_rows")
	var cols := _tech("board_cols")
	t.not_null(rows, "加高背架导出来了")
	t.not_null(cols, "加宽背架导出来了")
	if rows == null or cols == null:
		return
	for pair in [[rows, Vector2i(0, 1)], [cols, Vector2i(1, 0)]]:
		var def: TechDef = pair[0]
		var per: Vector2i = pair[1]
		t.eq(def.tree, TechDef.TREE_STAT, "%s 在数值树" % def.id)
		t.eq(def.max_level(), 2, "%s 2 级" % def.id)
		t.check(def.effect is TechBoardSize, "%s 用 TechBoardSize" % def.id)
		var eff := def.effect as TechBoardSize
		t.eq(Vector2i(eff.cols, eff.rows), per, "%s 每级加的列 / 行" % def.id)
		t.check(eff.applies_next_run(), "%s 下一次出征起生效" % def.id)
		t.check(def.tiers.all(func(tier: TechTier) -> bool: return tier.funds > 0 and not tier.items.is_empty()), "%s 每级要钱和材料" % def.id)


static func run_derive(t: TestCase) -> void:
	t.begin("429 · 派生：两项各管一维、互不覆盖；降回 0 级清掉；存档里不存")
	var m := MetaState.new(GameFlow.load_meta_rules())
	var defs := GameFlow.load_techs()
	m.tech_levels["board_rows"] = 2
	m.tech_levels["board_cols"] = 1
	TechService.derive(m, defs)
	t.eq(m.board_bonus, Vector2i(1, 2), "+1 列、+2 行")
	m.tech_levels["board_rows"] = 0
	TechService.derive(m, defs)
	t.eq(m.board_bonus, Vector2i(1, 0), "加高背架回 0：行清掉，列不动")
	t.check(not m.to_dict().has("board_bonus"), "不入档")
	var eff := _tech("board_cols").effect as TechBoardSize
	t.eq(eff.describe_level(2), "背包共 +2 列", "说明面板：到 2 级共 +2 列")


static func run_start(t: TestCase) -> void:
	t.begin("429 · 开局：模块输入里的加成加在角色棋盘上（新列在右、新行在下）；没给 / 乱给不加")
	t.eq(RunState.board_bonus_of({}), Vector2i.ZERO, "没给不加")
	t.eq(RunState.board_bonus_of({RunState.BOARD_INPUT: {"bonus": [-3, 2]}}), Vector2i(0, 2), "负数当 0")
	t.eq(RunState.board_bonus_of({RunState.BOARD_INPUT: {"bonus": "x"}}), Vector2i.ZERO, "格式不对不加")


static func frame_setup_and_run(t: TestCase, root: Window) -> void:
	t.begin("429 · 开局屏与一局：布鲁图斯 9×6 点满两项 → 11×8；开局屏格子缩进九格宽、图标牌写 11 × 8；出发后一局的棋盘 11×8")
	Support.cleanup("board429")
	var p := Support.paths("board429")
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	for gch in flow.chapters:
		if gch.grants_unlock != &"":
			flow.meta.grant_unlock(gch.grants_unlock)
	Support.pass_tutorials(flow)
	flow.meta.tech_levels["board_rows"] = 2
	flow.meta.tech_levels["board_cols"] = 2
	flow.derive_techs()
	flow.new_run()
	var setup = game.base()
	var bi := -1
	for i in flow.characters.size():
		if flow.characters[i].id == &"brutus":
			bi = i
	t.check(bi >= 0, "有布鲁图斯")
	if bi < 0:
		game.queue_free()
		return
	setup.choose_character(bi)
	var ch: CharacterDef = setup.character()
	var want := ch.board_size + Vector2i(2, 2)
	t.eq(flow.character_board_size(ch), want, "角色尺寸 + 科技")
	t.eq(setup._preview_board.size, want, "选角色屏预览按加过的尺寸")
	t.eq((setup._cap_tiles[1] as CapTile).value_label.text, "%d × %d" % [want.x, want.y], "图标牌写加过的尺寸")
	t.check(setup._preview_view.cell_px * want.x <= 9 * InventoryView.CELL + 0.5, "预览超过九格宽的格子缩进九格的位子")
	for gi in setup._chapters.size():
		if setup._chapters[gi].id == &"free_mode":
			setup.choose_chapter(gi)
	setup.show_page(1)
	t.not_null(setup.board, "第二页摆盘的棋盘建好了")
	if setup.board != null:
		t.eq(setup.board.size, want, "摆盘的棋盘按加过的尺寸")
		t.check(setup._board_view.cell_px * want.x <= 9 * InventoryView.CELL + 0.5, "摆盘的格子缩进九格的位子")
	flow.meta.briefing_seen.append(&"briefing_legion")
	t.check(Support.depart(setup), "出发")
	t.not_null(flow.run, "开了一局")
	if flow.run != null:
		t.eq(flow.run.board.size, want, "一局的棋盘 %s" % want)
	game.queue_free()
	Support.cleanup("board429")
