## 安德烈乌斯的无信者专属牌沿用个人质变的石碑和阴刻标签，效果说明保留在悬浮页。
class_name P07FaithlessRunCards
extends RefCounted


## One own card (name "Own_<id>"); [param on_press] takes it
static func make(panel: LevelPickPanel, cid: String, on_press: Callable) -> Button:
	var icon := UiTheme.art_cached(P07FaithlessRun.card_icon(cid))
	var btn := panel.make_card("Own_" + cid, on_press, P07FaithlessRun.card_name(cid), PickArt.new("faithless_" + cid, icon, UiTheme.INK, panel.look))
	var tag := UiText.t("level.kind_qual") if panel.look == PickBackdrop.STARS else P07FaithlessRun.tx("ribbon")
	btn.add_child(LevelPickPanel.make_ribbon(PickCardTrim.ribbon_box(panel.look), tag))
	if panel.look == PickBackdrop.STARS:
		preload("res://ui/game/carve/card.gd").new(btn, StringName(cid), "andreus", tag)
	var sheet := panel.add_sheet(btn, P07FaithlessRun.card_name(cid), panel.plain_body(P07FaithlessRun.card_rules(cid)), P07FaithlessRun.card_kind(cid))
	sheet.finish("", {})
	return btn
