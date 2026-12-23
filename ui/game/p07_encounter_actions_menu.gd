## P07-L1-16 A2: on a narrow layout (large text) the pre-battle page folds the ambush (and, from L1-17, stealing) into
## one key 「行动 2/3」 (the shared chances: left / cap) above the escape key (which stays); pressing it opens and closes the list. The two
## boards and both stat rows keep their places; the 「开战」 flag stays where it is.
class_name P07EncounterActionsMenu
extends VBoxContainer

const KEY_SIZE := Vector2(112, 36)

var _key: Button = null
var _list: VBoxContainer = null


func _init(label: String, tip: String) -> void:
	name = "EncounterActions"
	alignment = BoxContainer.ALIGNMENT_END
	_list = UiTheme.vbox(6)
	_list.name = "ActionList"
	_list.visible = false
	add_child(_list)
	_key = UiTheme.flat_key(label, UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK, KEY_SIZE, 15)
	_key.name = "ActionKey"
	_key.tooltip_text = tip
	_key.pressed.connect(func(): toggle())
	add_child(_key)


## Move [param c] (one of the page's action keys) into the list
func hold(c: Control) -> void:
	if c == null:
		return
	if c.get_parent() != null:
		c.get_parent().remove_child(c)
	_list.add_child(c)


func toggle() -> void:
	_list.visible = not _list.visible


func opened() -> bool:
	return _list.visible


func key() -> Button:
	return _key


func held() -> Array[Control]:
	var out: Array[Control] = []
	for c in _list.get_children():
		out.append(c as Control)
	return out
