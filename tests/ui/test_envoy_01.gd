## ENVOY-01 · 边境使团的界面：登场通知、营地里并排核对、裁决时摆证据、出征页的执照、地图右下的取证和核对、头一家店的【打听】
extends RefCounted

const F := preload("res://tests/ui/test_faction_specialty.gd")
const M := preload("res://tests/meta/test_envoy_01.gd")
const G := preload("res://tests/meta/test_guild_01.gd")


## 打赢过沙漏的存档，使团声望 [param rep]，[param done] 已经办成
static func _game(root: Window, rep: int, done: Array = []):
	var game = F._game(root, {})
	var flow: GameFlow = game.flow
	for id in ["base_tour", "god_pick", "level_pick"]:
		flow.meta.coach_seen.append(id)
	flow.meta.core_clears.append(&"clockwork_hourglass")
	M._done(flow, done, rep)
	return game


static func _camp(game):
	game.flow.show_meta()
	var s = game.base()
	if s._arrival != null:
		s.close_arrival(M.ENVOY)
	s.show_tab("commissions")
	return s


static func _press(host: Node, id: String) -> bool:
	var b := host.find_child(id, true, false) as Button if host != null else null
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true


static func frame_camp(t: TestCase, root: Window) -> void:
	t.begin("ENVOY-01 · 营地：到来通知一次；两份材料并排、点错留着点对收；印样点格子；裁决窗列证据")
	var game = _game(root, 0)
	var flow: GameFlow = game.flow
	flow.show_meta()
	var s = game.base()
	t.eq(s.arrival_due(), M.ENVOY, "该通知使团")
	s.close_arrival(M.ENVOY)
	t.eq(s.arrival_due(), &"", "只通知一次")
	s.show_tab("commissions")
	t.check(_press(s._commissions, "Compare_envoy_two_seals"), "卡上有【比对】")
	var win: Control = s._arrival
	t.check(win != null and win.find_child("CaseSheet", true, false) != null, "并排两份")
	t.eq(win.find_children("Line_*", "Button", true, false).size(), 8, "各四条")
	_press(win.find_child("Left", true, false), "Line_0")
	t.check(s._arrival == win and (win.find_child("Slate", true, false).get_child(0) as RichTextLabel).get_parsed_text().contains(UiText.t("case.same")), "点错：说一句，不收")
	_press(win.find_child("Right", true, false), "Line_2")
	t.eq(flow.meta.commissions.is_done(M.SEALS), true, "点右边那条也算对")
	s._close_choice()
	t.check(_press(s._commissions, "Compare_envoy_seal_paste"), "《印泥》")
	var seals: Array = s._arrival.find_children("Stamp", "", true, false)
	t.eq(seals.size(), 2, "两枚印")
	var at := CaseFile.odd(Commissions.def(M.PASTE).stages[0].params, CaseFile.seed_of(flow.meta, M.PASTE))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	@warning_ignore("integer_division")
	click.position = (Vector2(at % CaseFile.SIDE, at / CaseFile.SIDE) + Vector2(0.5, 0.5)) * CaseSheet.STAMP_CELL
	seals[0]._gui_input(click)
	t.eq(flow.meta.commissions.is_done(M.PASTE), true, "点中那一格")
	s._close_choice()
	M._done(flow, M.EARLY + [M.SITE, M.WITNESS], 30)
	flow.meta.commissions.entries[String(M.SITE)]["pick"] = "relic"
	s._commissions.rebuild()
	t.check(_press(s._commissions, "Choose_envoy_name_beneath"), "裁决")
	var said := (s._arrival.find_child("Slate", true, false).get_child(0) as RichTextLabel).get_parsed_text()
	t.eq(said.count("· "), 4, "四句证据")
	t.check(_press(s._arrival, "Choice_joint"), "共同保管")
	t.eq(String(flow.meta.commissions.entry(M.NAME)["pick"]), "joint", "记下")
	F._close(game)


static func frame_licence(t: TestCase, root: Window) -> void:
	t.begin("ENVOY-01 · 出征页：选行商执照，不占背包；带进局里")
	var game = _game(root, 50, M.EARLY)
	var flow: GameFlow = game.flow
	var setup = F._setup(game)
	setup.open_bar(setup.BAR_SPECIALTY)
	t.check(setup._spec_picker.find_child("Spec_envoy", true, false) != null, "列出来")
	t.check(setup.hire(M.ENVOY), "选上：%s" % setup.specialty_why(M.ENVOY, &""))
	t.check(not setup.board.items().any(func(i: ItemInstance) -> bool: return LoanCase.is_loan(i)), "不占背包")
	var run: RunState = F._depart(t, game, setup)
	t.check(SpecialtyModule.of(run) != null and RouteQuoteModule.of(run) != null, "进局：50 声望能打听")
	var shops: Array = M.Licence._shops(run.map, run.travel.current_id)
	run.travel.current_id = shops[0]
	run.events._open_shop(run.map.get_node(shops[0]))
	flow._flush()
	var screen = game.overlay()
	t.check(_press(screen, "QuoteKey"), "店里有【打听】")
	t.check(RouteQuoteModule.of(run).node >= 0 and not screen._quote_btn.visible, "问过收起")
	F._close(game)


static func frame_field(t: TestCase, root: Window) -> void:
	t.begin("ENVOY-01 · 局内：站在标出来的点上才有键；取证落地弹窗；核对点错留着、点对收起；Esc 先收纸片")
	var game = _game(root, 20, M.EARLY)
	var run: RunState = F._depart(t, game, F._setup(game))
	var map = game.base()
	map._sync_station()
	t.check(map._case_key == null or not map._case_key.visible, "不在那里没有键")
	run.travel.current_id = int(G._kinds(run, CommissionTracks.RELIC)[0]["node"])
	map._sync_station()
	t.eq(map._case_key.text, UiText.t("case.key_testify"), "【取证】")
	map.use_case()
	t.check(_press(map.case_panel(), "Take_rubbing"), "拓印")
	t.check(map.case_panel() == null and not map._case_key.visible, "取完收起")
	t.check(run.storage.items().any(func(i: ItemInstance) -> bool: return i.def.id == &"envoy_rubbing"), "在地上")
	run.travel.current_id = int(G._kinds(run, CommissionTracks.SITE)[0]["node"])
	map._sync_station()
	map.use_case()
	var panel: CasePanel = map.case_panel()
	_press(panel.find_child("Left", true, false), "Line_0")
	t.eq([map.case_panel(), panel._ask.text], [panel, UiText.t("case.same")], "点错留着")
	t.check(map.escape() and map.case_panel() == null, "Esc 收纸片")
	map.use_case()
	_press(map.case_panel().find_child("Left", true, false), "Line_1")
	t.check(map.case_panel() == null and CommissionModule.of(run).progress(M.WITNESS, 0) == 1, "点对：记下")
	F._close(game)
