## 255 补充一：定宽按钮里的字放不下就缩字号（英文比中文长）—— 按钮宽不变，旁边的面板不用让
class_name TextFit
extends RefCounted

const BASE_META := &"text_fit_base"


## [param b] 的字按它的 [member Control.custom_minimum_size] 宽（扣掉皮的左右边）缩到放得下，最小 [param floor_size]；
## 起点是第一次叫时的字号（记在 meta 上，换了字再叫会先回到它）；几行字按最宽那行算
static func shrink_button(b: Button, floor_size: int = 14) -> void:
	if b == null or b.custom_minimum_size.x <= 0.0:
		return
	var box := b.get_theme_stylebox("normal")
	shrink_button_to(b, b.custom_minimum_size.x - (box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT) if box != null else 0.0), floor_size)


## 同一颗键会换字（继续 / 出发）：几种字各缩一遍、都用最小的那号，换字时大小不变
static func shrink_button_same(b: Button, texts: Array[String]) -> void:
	if b == null:
		return
	var shown := b.text
	var px := 1000
	for text in texts:
		b.text = text
		shrink_button(b)
		px = mini(px, b.get_theme_font_size("font_size"))
	b.text = shown
	b.add_theme_font_size_override("font_size", px)
	if b.get_parent() is Container:     # 试字时键被大字号撑宽过，前后最小宽一样，容器不会自己重排（CHK-1225-14）
		(b.get_parent() as Container).queue_sort()


## 同上，但字区宽直接给（[param room]）：皮上两头有装饰、没留边距的美术按钮（难度铜牌）用
static func shrink_button_to(b: Button, room: float, floor_size: int = 14) -> void:
	if b == null or room <= 0.0:
		return
	var base: int = b.get_meta(BASE_META, b.get_theme_font_size("font_size"))
	b.set_meta(BASE_META, base)
	var font := b.get_theme_font("font")
	var px := base
	while px > floor_size and font != null and font.get_multiline_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	b.add_theme_font_size_override("font_size", px)


## 258：定宽美术字区里的一行字（纸卷上的挑战行）—— 从 [param base] 号缩到一行放得下 [param width]，最小 [param floor_size]（小档字号）
static func shrink_label(l: Label, width: float, base: int, floor_size: int) -> void:
	if l == null:
		return
	set_size(l, size_for(l.get_theme_font("font"), l.text, base, width, floor_size))


## 会折行的一段字：最长的那个词一行放不下 [param width] 就缩字号，免得从词中间拆开。只管用空格分词的字，中文随处能折
static func shrink_words(l: Label, width: float, base: int, floor_size: int) -> void:
	if l == null:
		return
	var px := base
	for word in l.text.split(" ", false):
		if word.unicode_at(0) < 0x2e80:
			px = mini(px, size_for(l.get_theme_font("font"), word, base, width, floor_size))
	set_size(l, px)


## 定死一个字号（几行共用一个字号时，先量出来再一起贴）
static func set_size(l: Label, px: int) -> void:
	if l != null:
		l.add_theme_font_size_override("font_size", px)


## 一行字放不下 [param width] 就缩字号：从 [param base] 号一号一号往回缩，最小 [param floor_size]（字由自己画的控件也用）
static func size_for(font: Font, text: String, base: int, width: float, floor_size: int) -> int:
	var px := base
	while px > floor_size and font != null and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	return px


## 258：定高卡里放不下时一号一号往回缩 —— [param l] 比 [param floor_size]（小档字号）大就小一号，返回缩了没有
static func step_down(l: Label, floor_size: int) -> bool:
	if l == null or l.get_theme_font_size("font_size") <= floor_size:
		return false
	var px := l.get_theme_font_size("font_size")
	l.add_theme_font_size_override("font_size", px - 1)
	return true


## 258：定高美术字区里的一行字（结算页标题木牌）—— 一行高过 [param height] 就小一号，最小 [param floor_size]（小档字号）
static func shrink_label_height(l: Label, height: float, floor_size: int) -> void:
	var font := l.get_theme_font("font")
	var px := l.get_theme_font_size("font_size")
	var base := px
	while px > floor_size and font != null and font.get_height(px) > height:
		px -= 1
	if px != base:
		l.add_theme_font_size_override("font_size", px)


## 260 测试反馈：定高板上的折行字（铸炉说明板）—— 先回到 [param base] 号，几行加起来高过 [param height] 就一号一号缩，最小 [param floor_size]
static func fit_wrapped_height(l: Label, height: float, base: int, floor_size: int) -> void:
	if l == null:
		return
	l.add_theme_font_size_override("font_size", base)
	while l.get_minimum_size().y > height and step_down(l, floor_size):
		pass


## 从左往右排、排满换行的一块键：按 [param width] 排起来高过 [param height]，就从 [param base] 号一号一号缩，最小 [param floor_size]。
## 原来就比那号小的键不放大
static func shrink_rows(zone: HFlowContainer, width: float, height: float, base: int, floor_size: int) -> void:
	if zone == null:
		return
	var keys := zone.find_children("*", "Button", true, false)
	for k: Button in keys:
		var was: int = k.get_meta(BASE_META, k.get_theme_font_size("font_size"))
		k.set_meta(BASE_META, was)
		k.add_theme_font_size_override("font_size", was)
	var px := base
	while px > floor_size and _rows_height(zone, width) > height:
		px -= 1
		for k: Button in keys:
			k.add_theme_font_size_override("font_size", mini(px, k.get_meta(BASE_META)))


## 一排键（[param row] 里的都算）比 [param width] 宽，就一起一号一号缩，最小 [param floor_size]；放得下的保持原字号
static func shrink_line(row: Control, width: float, floor_size: int = 13) -> void:
	if row == null or width <= 0.0:
		return
	var keys := row.find_children("*", "Button", true, false)
	var px := 0
	for k: Button in keys:
		var was: int = k.get_meta(BASE_META, k.get_theme_font_size("font_size"))
		k.set_meta(BASE_META, was)
		k.add_theme_font_size_override("font_size", was)
		px = maxi(px, was)
	while px > floor_size and row.get_combined_minimum_size().x > width:
		px -= 1
		for k: Button in keys:
			k.add_theme_font_size_override("font_size", mini(px, k.get_meta(BASE_META)))


static func _rows_height(zone: HFlowContainer, width: float) -> float:
	var gap := float(zone.get_theme_constant("h_separation"))
	var x := 0.0
	var tall := 0.0
	var total := 0.0
	for c: Control in zone.get_children():
		if not c.visible:
			continue
		var need := c.get_combined_minimum_size()
		if x > 0.0 and x + gap + need.x > width:
			total += tall + zone.get_theme_constant("v_separation")
			x = 0.0
			tall = 0.0
		x += need.x + (gap if x > 0.0 else 0.0)
		tall = maxf(tall, need.y)
	return total + tall
