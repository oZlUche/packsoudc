## P07-L1-16: the note on the map while the hero stands on a fixed battle point they escaped from: 「已脱身 · 敌人仍在」
## and a 「再次挑战」 key (the fight waits again: the pre-battle page opens, a new encounter). Walking off needs nothing
## here: the map moves as usual and the note goes. Bottom centre, above the map, below the top bar.
class_name P07EncounterActionsStay
extends PanelContainer

const KEY_SIZE := Vector2(140, 36)
const BOTTOM := 96.0

var flow: GameFlow = null
var _again: Button = null


func _init(p_flow: GameFlow) -> void:
	flow = p_flow
	name = "EncounterStay"
	theme_type_variation = UiTheme.PANEL_HUD_WELL
	UiTheme.apply_tone(self, UiTheme.PANEL_HUD_WELL)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var row := UiTheme.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	var line := UiTheme.make_label(P07EncounterActions.tx("stayed"), 16, UiTheme.INK)
	line.name = "StayLine"
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(line)
	_again = UiTheme.flat_key(P07EncounterActions.tx("again"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER,
		UiTheme.INK, KEY_SIZE, 15)
	_again.name = "StayAgain"
	_again.pressed.connect(func(): again())
	row.add_child(_again)
	resized.connect(_place)


func _ready() -> void:
	_place()


## Bottom centre of the parent
func _place() -> void:
	var host := get_parent_area_size()
	position = Vector2((host.x - size.x) / 2.0, host.y - size.y - BOTTOM)


## 「再次挑战」: "" = the fight waits again (the page moved on); otherwise the reason, nothing changed
func again() -> String:
	if flow == null or _again.disabled:
		return P07EncounterActions.X_NO_STAY
	_again.disabled = true
	var why := flow.rechallenge()
	if why != "":
		_again.disabled = false
	return why


func again_key() -> Button:
	return _again
