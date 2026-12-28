## GALLERY-01 陈列室和结算页弹出来的一张：遮罩 + 石板框 + 右上角叉。点遮罩、叉或 Esc 关
extends ColorRect

var frame: OverlayFrame


static func open(host: Control, title: String, content: Control) -> ColorRect:
	var s := new()
	s.name = "GallerySheet"
	s.color = Color(0.04, 0.05, 0.07, 0.72)
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.z_index = 20
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(mid)
	s.frame = OverlayFrame.new(20)
	s.frame.set_title(title)
	s.frame.add_slot(UiTheme.cross_key(GameScreen.CLOSE_SIDE, UiText.t("replays.close"), s.close))
	mid.add_child(s.frame)
	s.frame.content.add_child(content)
	host.add_child(s)
	ModalFocus.open(s, false)
	return s


func close() -> void:
	ModalFocus.close(self)
	if get_parent() != null:
		get_parent().remove_child(self)
	queue_free()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		if event.button_index == MOUSE_BUTTON_LEFT:
			close()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and is_visible_in_tree():
		get_viewport().set_input_as_handled()
		close()
