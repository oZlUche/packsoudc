## SCENE-01 失火的神坛的取舍框：改奉哪位（会拿掉几张牌、补选几次、材料救不下来），或者救下材料留着改信。
## 规则在 [ShrineFire]，这里只画、只转交 [GameFlow]；关掉什么都不变
class_name ShrineFireBox
extends VBoxContainer

signal closed()
## 做成了一样；[param line] 是要说一句的话（空 = 不说）
signal chosen(line: String)

const WIDTH := 460.0

var _flow: GameFlow = null


func _init(flow: GameFlow) -> void:
	_flow = flow
	add_theme_constant_override("separation", 10)
	custom_minimum_size.x = WIDTH


func _ready() -> void:
	var run := _flow.run
	var item := RescueParcel.item_name(run)
	var gods := ShrineFire.gods(run)
	if gods.is_empty():
		_line(AltarModule.of(run).convert_refusal() if AltarModule.of(run) != null else UiText.t("altar.convert_none"))
	else:
		var old := Names.of(run.active_faith())
		var n := LevelModule.of(run).cards_of(run.selected_faith)
		_line(ShrineFire.tx("lose") % [old, n] if n > 0 else ShrineFire.tx("lose_none") % old)
		_line(ShrineFire.tx("used_up") % item)
		var row := HFlowContainer.new()
		for god in gods:
			var def := run.faith_defs.get(god, null) as FaithDef
			var b := UiTheme.make_button(ShrineFire.tx("follow") % (Names.of(def) if def != null else String(god)),
				func(): convert_to(god), UiPalette.Tier.SECONDARY, 14)
			b.name = "Follow_%s" % god
			row.add_child(b)
		add_child(row)
	var save_key := UiTheme.make_button(ShrineFire.tx("save") % item, save_goods, UiPalette.Tier.SECONDARY, 14)
	save_key.name = "Save"
	add_child(save_key)
	var no := UiTheme.make_button(ShrineFire.tx("cancel"), func(): closed.emit(), UiPalette.Tier.MINOR, 14)
	no.name = "Cancel"
	add_child(no)


func _line(text: String) -> void:
	add_child(UiTheme.make_wrapped(text, 14, UiPalette.DIM, WIDTH))


func convert_to(god: StringName) -> String:
	var def := _flow.run.faith_defs.get(god, null) as FaithDef
	var line := UiText.t("altar.converted") % (Names.of(def) if def != null else String(god))
	return _done(_flow.shrine_convert(god), line)


func save_goods() -> String:
	return _done(_flow.shrine_save(), "")


func _done(why: String, line: String) -> String:
	if why == "":
		chosen.emit(line)
	else:
		closed.emit()
	return why
