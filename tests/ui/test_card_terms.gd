## 作者 12-05：「给带关键词的效果牌（包括质变牌）也加入悬浮窗」，尤其是额外机制 ——
## 效果牌文字里的机制词（怒气、连击、白昼、黑夜、枯萎、新生、大地、穹顶、支柱、基石）、状态、固定词条、别的神牌名都认得；
## 选牌窗牌面上标下划线，停上去开说明窗；神恩区的悬浮窗也带词条
extends RefCounted


static func _ids(found: Array) -> Array[String]:
	var out: Array[String] = []
	for f in found:
		out.append(String((f as Dictionary)["id"]))
	return out


static func run(t: TestCase) -> void:
	t.begin("效果牌关键词 · 机制词：每个都有名字和说明，说明取核心效果那一句")
	for id in CardTerms.MECHANICS:
		t.check(CardTerms.mechanic_name(String(id)) != "", "%s 有名字" % id)
	t.check(CardTerms.mechanic_text("rage").contains("怒气"), "怒气说明是暴怒核心那句：%s" % CardTerms.mechanic_text("rage"))
	t.check(CardTerms.mechanic_text("combo").contains("连击"), "连击说明是技巧核心那句")
	t.check(CardTerms.mechanic_text("day").contains("白昼") and CardTerms.mechanic_text("night").contains("黑夜"), "白昼 / 黑夜说明是日月那句")
	t.check(not CardTerms.mechanic_text("rage").contains("%"), "数填好了，不留占位符")
	t.eq(CardTerms.mechanic_text("pillar"), UiText.t("tip.role_pillar_text"), "支柱说明同道具窗的")

	t.begin("效果牌关键词 · 牌面文字里认得机制词、状态、固定词条")
	var ids := _ids(CardTerms.found_in(String(UiText.TEXT["gcard.god_brute_burn"]["zh"])))
	t.check(ids.has("mech:rage") and ids.has("buff:scorch"), "「每 N 层怒气使攻击附带 N 层【灼伤】」认出怒气、灼伤：%s" % [ids])
	ids = _ids(CardTerms.found_in(String(UiText.TEXT["gcard.god_earth_pillar"]["zh"])))
	t.check(ids.has("mech:ground") and ids.has("mech:dome") and ids.has("mech:pillar"), "支柱牌认出大地、穹顶、支柱：%s" % [ids])
	ids = _ids(CardTerms.found_in(String(UiText.TEXT["gcard.god_sun_dusk"]["zh"])))
	t.check(ids.has("mech:day") and ids.has("mech:night"), "黄昏牌认出白昼、黑夜")
	ids = _ids(CardTerms.found_in(String(UiText.TEXT["gcard.god_brute_pain"]["zh"])))
	t.check(ids.has("直接伤害"), "固定词条照认（直接伤害）")
	var bb := LevelPickPanel.body_bbcode("每层怒气 +5% 伤害", CardTerms.found_in("每层怒气 +5% 伤害"))
	t.check(bb.contains("[url=term:mech:rage]"), "牌面富文本把怒气标成关键词：%s" % bb)
	var parts := HoverTip.term_parts(CardTerms.dict(CardTerms.found_in("每层怒气")), "mech:rage")
	t.check(Glossary.strip_bbcode(String(parts["bb"])).begins_with("怒气"), "说明窗写名字和说明")

	t.begin("效果牌关键词 · 英文按英文名认")
	var was := UiText.lang
	UiText.lang = "en"
	ids = _ids(CardTerms.found_in(String(UiText.TEXT["gcard.god_brute_burn"]["en"])))
	UiText.lang = was
	t.check(ids.has("mech:rage"), "英文认出 Rage：%s" % [ids])


static func _run_with_level() -> RunState:
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	var chars := GameFlow.load_characters()
	for s in range(23, 83):
		var started := RunState.start(chapter, s, items, enemies, sets, [] as Array[StringName], RunBuffs.load_all(), [] as Array[StringName], chars[0] if not chars.is_empty() else null)
		if started != null:
			return started
	return null


class PickProbe extends LevelPickPanel:
	var choices := 0

	func choose(_i: int) -> void:
		choices += 1


static func frame_pick_panel_hover(t: TestCase, root: Window) -> void:
	t.begin("效果牌关键词 · 别的神牌名认得、自己的名字不标")
	var r := _run_with_level()
	t.check(r != null, "开得了一局")
	if r == null:
		return
	var lv := LevelModule.of(r)
	var cornered_more := &"god_brute_cornered_more"
	if lv.rules().card(cornered_more).is_empty():
		t.check(false, "没有 %s 这张牌" % cornered_more)
		r.dispose()
		return
	var ids := _ids(CardTerms.found_in(lv.card_text(cornered_more), lv, cornered_more))
	t.check(ids.has("card:god_brute_cornered"), "「【困兽】的叠加加成」认出困兽那张牌：%s" % [ids])
	var cornered_name := Names.of(lv.card_def(&"god_brute_cornered"))
	ids = _ids(CardTerms.found_in("%s：%s" % [cornered_name, lv.card_text(&"god_brute_cornered")], lv, &"god_brute_cornered"))
	t.check(not ids.has("card:god_brute_cornered"), "困兽牌自己的名字不标")

	t.begin("效果牌关键词 · 选牌窗：停在牌面关键词上 0.25 秒开说明窗，贴着牌；离开关键词收")
	lv.gain(float(lv.rules().total_for(2)), LevelModule.SRC_BATTLE)
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var panel := PickProbe.new(lv)
	host.add_child(panel)
	panel.tip = HoverTip.new()
	host.add_child(panel.tip)
	var card := panel._card(0, &"god_brute_burn")
	panel._cards.add_child(card)
	var body := card.find_child("Body", true, false) as RichTextLabel
	t.eq(body.mouse_filter, Control.MOUSE_FILTER_PASS, "普通文字点击仍传给牌")
	t.check(body.text.contains("[url=term:mech:rage]"), "牌面上怒气标成关键词")
	t.check(LevelPickPanel.card_terms(card).has("mech:rage"), "牌记着自己的词条")
	panel._term_entered("term:mech:rage", card)
	panel.hover_tick(0.1, Vector2(10, 10))
	t.check(not panel.tip.is_showing(), "停不够 0.25 秒不开")
	panel.hover_tick(0.2, Vector2(10, 10))
	t.check(panel.tip.is_showing(), "停够了开说明窗")
	t.eq(panel.tip.showing_term(), "mech:rage", "写的是怒气")
	t.check(panel.tip.text().contains(CardTerms.mechanic_text("rage").left(6)), "说明是核心效果那句：%s" % panel.tip.text())
	panel._term_left()
	t.check(not panel.tip.is_showing(), "没钉住时离开关键词就收")
	panel._term_entered("term:mech:rage", card)
	panel.hover_tick(0.3, Vector2(10, 10))
	body.meta_clicked.emit("term:mech:rage")
	t.check(panel.tip.is_pinned(), "点击已预览的关键词立刻钉住")
	panel._term_left()
	t.check(panel.tip.is_showing(), "钉住了离开关键词还留着")
	panel.tip.hide_tip()
	var button := card as Button
	button.button_down.emit()
	body.meta_clicked.emit("term:buff:scorch")
	button.pressed.emit()
	t.eq(panel.choices, 0, "关键词点击不触发选牌或删除")
	t.check(panel.tip.is_pinned() and panel.tip.showing_term() == "buff:scorch", "不等悬停就能点击钉住灼伤")
	button.button_down.emit()
	button.pressed.emit()
	t.eq(panel.choices, 1, "下一次普通点击仍能选牌")
	panel.rebuild()
	t.check(not panel.tip.is_showing(), "牌重排（选了 / 重选）收掉")
	host.queue_free()
	r.dispose()

	t.begin("效果牌关键词 · 神恩区悬浮窗带词条")
	var run2 := _run_with_level()
	if run2 == null:
		return
	var lv2 := LevelModule.of(run2)
	var favor := FavorPanel.new()
	favor.level = lv2
	favor._slots.assign([{"id": "god_brute_burn", "count": 1, "rect": Rect2()}])
	t.check(favor.tip_terms(0).has("mech:rage"), "神恩区第 0 格认得怒气")
	t.check(favor.tip_text(0).contains("[url=term:mech:rage]"), "悬浮窗正文标出怒气")
	favor.free()
	run2.dispose()
