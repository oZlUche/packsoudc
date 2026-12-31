## 触发时机用朱红底、金色菱记。嵌入富文本时保留后续词条的链接与颜色。
extends RichTextLabel

const TRIGGERS := [
	"trig.battle_start", "trig.hit_taken", "trig.hit_dealt", "trig.hit_taken_before",
	"trig.hit_dealt_before", "trig.crit_taken", "trig.crit_dealt", "trig.foe_hit_taken",
	"trig.foe_hit_taken_before", "trig.blocked", "trig.self_fired", "trig.opp_fired",
	"trig.partner_fired",
]


static func badge(caption: String) -> String:
	return "[bgcolor=#883a26][color=#f2bb6e] ◆ [/color][b][color=#fff0ca]%s [/color][/b][/bgcolor]" % caption


static func decorate(source: String) -> String:
	if not source.contains("[") and not source.contains("【"):
		return source
	for key in TRIGGERS:
		var caption := UiText.t(key)
		if caption.is_empty() or caption.contains("%") or not source.contains(caption):
			continue
		var token := "[font_size=%d]%s[/font_size]" % [UiTheme.sz(17), badge(caption)]
		source = source.replace("[" + caption + "]", token).replace("【" + caption + "】", token)
	return source


func _init(caption: String, font: Font, pixels: int):
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	bbcode_enabled = true
	scroll_active = false
	autowrap_mode = TextServer.AUTOWRAP_OFF
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for face in ["normal", "bold"]:
		add_theme_font_override(face + "_font", font)
		add_theme_font_size_override(face + "_font_size", pixels)
	add_theme_constant_override("text_highlight_v_padding", 3)
	text = badge(caption)
	size = Vector2(ceilf(font.get_string_size(" ◆ " + caption + " ", HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x) + 4, 56)
