## YARD-01：图鉴「门前的院子」—— 院子里见过的动静，按先后一行一样
extends "res://ui/widgets/letters_view.gd"


func setup(flow: GameFlow) -> void:
	super(flow)
	name = "YardNotes"


func refresh() -> void:
	UiTheme.clear_children(_list)
	for id: String in _flow.meta.yard.seen:
		_list.add_child(_line(UiText.t("yard.see_" + id), HORIZONTAL_ALIGNMENT_LEFT))
		_list.add_child(HSeparator.new())
