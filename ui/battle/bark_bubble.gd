## 423: the speech bubble beside the opponent's nameplate ([BarkScript] decides what is said and when).
## Same paper note as the NPC badges (`npc/note_*`, 300); never a bare line of text.
class_name BarkBubble
extends PanelContainer

const WIDTH := 260.0
## the paper around the text, both sides together
const PAD := 36.0
const FONT := 17
## seconds a line stays up (real time, so it reads the same at 4x; the animation thread's 0.5 s floor is well under it)
const HOLD := 2.6
const FADE := 0.18
const GAP := 10.0
## the tail of the note art sticks out this far
const TAIL := 14.0
## where the name ends when the anchor is not a nameplate (share of its width)
const NAME_SHARE := 0.3
## above the plate it sits on
const Z_OVER := 20

var label: Label = null
## the line showing now ("" = hidden); tests read it
var shown: String = ""
var _left := 0.0
var _anchor: Control = null
var _side := ""


func _init() -> void:
	theme_type_variation = UiTheme.PANEL_HOME_CHIP
	top_level = true
	z_as_relative = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var nm := UiTheme.art_meta(NpcBadge.NOTE_ART)
	var has_art := box_of("r") != null
	UiTheme.set_tone(self, StringName(String(nm.get("tone", "light"))) if has_art else UiTheme.tone_of(UiTheme.PANEL_HOME_CHIP))
	label = UiTheme.make_label("", FONT, Color(String(nm.get("ink", "#2e2219"))) if has_art else UiTheme.INK)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = WIDTH - PAD
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	set_process(false)


## the note art with its tail on [param side] (`l` / `r` / `b`); null without art
static func box_of(side: String) -> StyleBoxTexture:
	var tex := UiTheme.art_cached("%s_%s" % [NpcBadge.NOTE_ART, side])
	var spec: Dictionary = UiTheme.art_meta(NpcBadge.NOTE_ART).get(side, {})
	if tex == null or spec.is_empty():
		return null
	var s := UiTheme.nine_box(tex, spec["margin"], spec["content"])
	var ex: Array = spec["expand"]
	s.expand_margin_left = float(ex[0])
	s.expand_margin_top = float(ex[1])
	s.expand_margin_right = float(ex[2])
	s.expand_margin_bottom = float(ex[3])
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return s


## Sit on this control (the opponent's nameplate), in the empty stretch right of the name.
func attach(anchor: Control) -> void:
	_anchor = anchor


func say(text: String, hold: float = HOLD) -> void:
	if text == "":
		hush()
		return
	shown = text
	label.text = text
	_left = hold
	visible = true
	modulate.a = 1.0
	reset_size()
	_seat()
	set_process(true)


func hush() -> void:
	shown = ""
	visible = false
	set_process(false)


## [param running]: the replay is moving (a paused replay keeps the line up)
func tick(delta: float, running: bool) -> void:
	if not visible:
		return
	_seat()
	if not running:
		return
	_left -= delta
	modulate.a = clampf(_left / FADE, 0.0, 1.0)
	if _left <= 0.0:
		hush()


func _use(side: String) -> void:
	if _side == side:
		return
	_side = side
	NpcBadge.dress(self, box_of(side))
	reset_size()


func _seat() -> void:
	if _anchor == null or not is_instance_valid(_anchor) or not _anchor.is_inside_tree():
		return
	z_index = NpcBadge.abs_z(_anchor) + Z_OVER
	var r := _anchor.get_global_rect()
	_use("l")
	# inside the plate's empty stretch: right of the name, tail pointing back at the face
	var name_end := r.position.x + r.size.x * NAME_SHARE
	var plate := _anchor as Nameplate
	if plate != null and plate.name_label != null and plate.name_label.is_inside_tree():
		var nr := plate.name_label.get_global_rect()
		name_end = nr.position.x + plate.name_label.get_minimum_size().x
	# a short line stands right of the name; one that does not fit there starts at the face and covers the name while it is up
	var said := ceilf(label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x) + 2.0
	var x := name_end + GAP + TAIL
	if x + said + PAD > r.end.x - GAP and plate != null and plate.portrait_slot != null:
		x = plate.portrait_slot.get_global_rect().end.x + TAIL
	label.custom_minimum_size.x = minf(minf(WIDTH, r.end.x - GAP - x) - PAD, said)
	reset_size()
	var sz := get_combined_minimum_size()
	global_position = Vector2(maxf(r.position.x, x), r.position.y + (r.size.y - sz.y) * 0.5)
