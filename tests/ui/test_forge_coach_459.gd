## 作者 12-05「营地的附魔铭牌增加教程和百科页面」（报告 459）：第一次进铸炉放 5 步讲解（看完不再放、炉熄不放）；
## 百科新页「铸牌与附魔」与「铸炉」互链；「铸炉」页下面列三个槽的对照表（作者「也要列表」）
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const F175 := preload("res://tests/run/test_forge_175.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const TARGETS := [&"slots", &"bag", &"text", &"forge_btn", &"output"]


static func run_steps(t: TestCase) -> void:
	t.begin("459 · 铸炉讲解：5 步、目标都认得、中英文都写了")
	var steps := CoachOverlay.load_steps(&"forge")
	t.eq(steps.size(), 5, "5 步")
	t.eq(CoachOverlay.problems(steps, TARGETS), [] as Array[String], "没问题")


static func run_codex(t: TestCase) -> void:
	t.begin("459 · 百科：「铸牌与附魔」与「铸炉」互链；「铸炉」页列三个槽的对照表")
	var book := Encyclopedia.build(GameFlow.load_help_pages(), F175._db())
	t.check(book.has_page("enchanting") and book.has_page("forge"), "两页都在")
	var page := book.render("enchanting")
	t.check(page.contains("[url=forge]"), "「铸牌与附魔」链到「铸炉」")
	var forge := book.render("forge")
	t.check(forge.contains("[url=enchanting]"), "「铸炉」链到「铸牌与附魔」")
	var lines := Forge.codex_lines()
	for slot in ForgeTable.SLOTS:
		t.check(lines.has(UiText.t("forge.codex_slot") % Forge.slot_name(slot)), "有【%s】槽" % Forge.slot_name(slot))
	var plain := Glossary.strip_bbcode("\n".join(lines))
	t.check(plain.contains("金属：") and plain.contains("盾：") and plain.contains("传说："), "材质、用途、稀有度都列了")
	t.check(plain.contains("攻式") and plain.contains("守式") and plain.contains("嗜血的"), "效果槽写攻守两式与前缀")
	t.check(not plain.contains("%s") and not plain.contains("%d"), "没有漏填的占位")
	t.check(forge.contains(lines[lines.size() - 1]), "对照表接在「铸炉」页正文下面")
	if OS.get_environment("PACKSDC_DUMP_FORGE_CODEX") != "":
		print(Glossary.strip_bbcode(forge))


static func frame_coach(t: TestCase, root: Window) -> void:
	t.begin("459 · 第一次进铸炉放讲解：5 步都指到东西；走完记进 coach_seen，再进不放")
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	Support.cleanup("forge459")
	var game = (load(GAME) as PackedScene).instantiate()
	game.save_path = String(Support.paths("forge459")["run"])
	game.meta_path = String(Support.paths("forge459")["meta"])
	game.settings_path = String(Support.paths("forge459")["settings"])
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.chapters = [c.chapter] as Array[ChapterDef]
	flow.player_baseline = CombatantBaseline.with_hp(10000.0)
	flow.meta.coach_seen.erase("forge")
	var node := F175._rest_next_to_spawn(flow, c, kit)
	t.check(node != null and flow.step_to(node.id) and flow.open_forge(node), "走上休息点、开铸炉")
	var screen = game.overlay()
	t.check(screen != null and screen.has_method("coach"), "叠层是铸炉屏")
	if screen == null or not screen.has_method("coach"):
		game.queue_free()
		Support.cleanup("forge459")
		return
	screen._show_coach()
	var coach: CoachOverlay = screen.coach()
	t.not_null(coach, "放了讲解")
	if coach != null:
		for id in TARGETS:
			t.check(screen.coach_rect(id).has_area(), "「%s」指得到（%s）" % [id, screen.coach_rect(id)])
		t.check(screen.coach_rect(&"slots").encloses(screen.coach_rect(&"text")) == false, "三槽合起来不含便条")
		for i in 5:
			coach.acknowledge()
		t.check(flow.meta.coach_seen.has("forge"), "走完记进 coach_seen")
	screen._show_coach()
	t.eq(screen.coach(), null, "看过不再放")
	game.queue_free()
	Support.cleanup("forge459")
