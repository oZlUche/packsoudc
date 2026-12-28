## P07-L1-04: Andreus's own cards on the level pick panel (on their own pages, four a page). Same face as the other
## cards (picture and name, [method LevelPickPanel.make_card]); kind and rules go on the sheet that pops up beside it; the ribbon reads 「专属」.
class_name P07FaithlessRunCards
extends RefCounted


## One own card (name "Own_<id>"); [param on_press] takes it
static func make(panel: LevelPickPanel, cid: String, on_press: Callable) -> Button:
	var icon := UiTheme.art_cached(P07FaithlessRun.card_icon(cid))
	var btn := panel.make_card("Own_" + cid, on_press, P07FaithlessRun.card_name(cid), PickArt.new("faithless_" + cid, icon, UiTheme.INK, panel.look))
	btn.add_child(LevelPickPanel.make_ribbon(UiTheme.art_box("level/ribbon_explore"), P07FaithlessRun.tx("ribbon")))
	var sheet := panel.add_sheet(btn, P07FaithlessRun.card_name(cid), panel.plain_body(P07FaithlessRun.card_rules(cid)), P07FaithlessRun.card_kind(cid))
	sheet.finish("", {})
	return btn
