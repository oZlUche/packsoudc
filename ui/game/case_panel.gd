## ENVOY-01：地图右下的小纸片，在标出来的点上办边境使团的事：取证（实物或拓印，只取一样），或拿证人的话和眼前比（[CaseSheet]）
class_name CasePanel
extends PanelContainer

## 取了哪一样：relic / rubbing
signal taken(what: StringName)
## 点了第几处
signal pointed(line: int)
signal closed()

## 翻开时站在哪
var at := -1
var _ask: Label = null


func _init(d: CommissionDef, stage: int, run: RunState) -> void:
	name = "CasePanel"
	at = run.travel.current_id
	UiTheme.panel_margins(self, UiTheme.PANEL_PARCHMENT, 32, 14, 24, 14)
	var col := UiTheme.vbox(10)
	add_child(col)
	col.add_child(UiTheme.make_label(Names.of(d), 18, UiPalette.FG))
	var st := d.stages[stage]
	var verify := st.goal == &"verify"
	_ask = UiTheme.make_wrapped(Commissions.words(st.params, "ask") if verify else UiText.t("case.one"), 16, UiPalette.FG, 560.0 if verify else 320.0)
	col.add_child(_ask)
	if verify:
		var sheet := CaseSheet.new(st.params)
		sheet.picked.connect(func(line: int): pointed.emit(line))
		col.add_child(sheet)
	else:
		for what: StringName in [&"relic", &"rubbing"]:
			var def := run.items.get_def(StringName(String(st.params.get(String(what), ""))))
			var b := ScrollKey.make(UiText.t("case.take" if what == &"relic" else "case.rub") % [Names.of(def), def.shape.cell_count()], func(): taken.emit(what))
			b.name = "Take_" + String(what)
			col.add_child(b)
	var close := ScrollKey.make(UiText.t("role.cancel"), func(): closed.emit())
	close.name = "Close"
	close.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(close)


## 点错了：说一句，纸不收
func wrong() -> void:
	_ask.text = UiText.t("case.same")
