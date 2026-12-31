## 选人和奉神共用的竖排选择栏。出征页负责解锁、保存和换人确认。
extends Control

const BOLD = preload("res://assets/fonts/serif_bold.otf")
const HEAVY = preload("res://assets/fonts/display_heavy.otf")
const GOLD = "f3ce89"
const LIGHT = "fff5df"
const RED = "873a26"
const IDS = ["", "brute", "nature", "sun", "skill", "hunt", "earth"]
const TINT = ["ffdfac", "ffb07a", "c7e698", "f4cb76", "e4c2ff", "ffe094", "f4cb99"]
const BASE = ["393637", "512825", "203f35", "1d303e", "392e4c", "503c22", "49352c"]
const INFO = [
	["靠自己", "不奉神，凭自己的本领应对险境。", "开局", "不领取神祇赐福", "质变", "安德烈乌斯可选自身专属牌", "01P1", "01P2", "01P3"],
	["怒气", "受伤时，按损失的生命获得怒气。", "持续", "每次获得的怒气独立持续 4 秒", "叠加", "怒气层数没有上限", "burn", "laurel", "lifesteal"],
	["枯荣", "持续伤害和持续恢复也计入。", "枯萎", "对手每失去 1 点生命，获得 1 层枯萎", "新生", "自身每恢复 1 点生命，获得 1 层新生", "wane", "cycle", "sow"],
	["昼夜交替", "开战时为白昼，此后昼夜每 6 秒交替。", "白昼", "造成的伤害", "黑夜", "急速", "eternal_day", "contrast", "eternal_night"],
	["连击", "每次攻击，自身获得 1 层连击。", "加速", "每层连击使急速提高 1%", "中断", "因耐力不足未能出手时，连击清零", "steady", "fist_shadow", "press"],
	["拆解", "选用分标后，可在战前指定副目标。", "第一档", "拆解对手的主目标", "第二档", "改拆副目标的第一档"],
	["位置", "道具所在的位置决定其归属。", "大地", "贴着棋盘边界的道具", "穹顶", "靠近棋盘中央且不属于大地的道具", "stone", "camp", "sisyphus"]]

# 选人页只列开局要点，完整能力说明保留在悬停提示中。
const HIGHLIGHTS = {"astrologer": [["改星", "可在地图上改星，换掉前方的遭遇。"], ["随行", "自带星轨仪和经尺，武器需自备。"]],
	"mechanist": [["机关匣", "匣内右侧武器带动左侧武器出手。各自消耗耐力，左侧武器默认不会自行出手。"], ["随行", "自带机关匣和棘轮锤，需另带一件武器。"]],
	"scavenger": [["破袋", "袋里放入材料，更容易搜到同一种。"], ["随行", "只带一只空破袋，武器需自备。"]],
	"gardener": [["留种", "每处首次搜索成功时，至少能找到一件可播种的作物。"], ["随行", "背包和装备需自备。"]],
	"gambler": [["下注", "出发时和每次结算赌注后，可押金币猜下次搜到的件数，或赌下场战斗的输赢。"], ["随行", "背包和装备需自备。"]],
	"collector": [["展示柜", "展品无法使用。每到一处，按展品总价获得金币和经验。"], ["宝库", "撤离成功后，展品可入藏或拍卖。"]],
	"tamer": [["驯兽", "击败普通或精英野兽后，可放弃战利品，带走它的幼崽。"], ["随行", "出征时借到一座兽栏和一只焰狼崽。"]],
	"merchant": [["送货", "借分栏货箱接单送货，赚取金币。"], ["通行", "可绕开普通敌人，用金币打发猎手。在本图赚够钱后，还能付钱请首领放行。"]]}

var screen
var meals = preload("res://ui/game/departure_meals.gd").new()
var faith := false
var choices := []
var tabs := []
var scroll := ScrollContainer.new()
var rows := VBoxContainer.new()
var details := Control.new()
var selected := -1
var textures := {}
var art_regions := {}


func bind_screen(host):
	screen = host
	size = Vector2(1534, 640)
	clip_contents = true
	details.position = Vector2(740, 220)
	details.size = Vector2(750, 230)
	details.mouse_filter = MOUSE_FILTER_PASS
	add_child(details)
	scroll.position = Vector2(2, 2)
	scroll.size = Vector2(255, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	rows.name = "Shrines"
	rows.add_theme_constant_override("separation", 0)
	rows.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(rows)
	add_child(meals)
	meals.bind_picker(self)


func _button(parent, title, action):
	var b := Button.new()
	b.flat = true
	b.accessibility_name = title
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for style in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	b.pressed.connect(action)
	for event in [b.mouse_entered, b.mouse_exited, b.focus_entered, b.focus_exited]:
		event.connect(b.queue_redraw)
	parent.add_child(b)
	return b


func refresh(is_faith):
	var ids := []
	if is_faith:
		ids.append(&"")
		ids.append_array(Pantheon.gods(screen.flow.faith_defs))
	else:
		for ch in screen._characters:
			ids.append(ch.id)
	var rebuild = faith != is_faith or ids != choices
	faith = is_faith
	choices = ids
	var index = choices.find(screen.flow.faith_choice()) if faith else screen.character_index
	var moved = selected != index or rebuild
	selected = index
	meals.visible = screen.bar(screen.BAR_MEAL).open
	scroll.visible = not meals.visible
	details.visible = not faith and not meals.visible
	if meals.visible:
		meals.refresh()
	if not faith and screen.character():
		var descriptions := PackedStringArray()
		for entry in screen.character().skill_entries():
			descriptions.append(entry.name+" · "+entry.text)
		details.tooltip_text = "\n".join(descriptions) if HIGHLIGHTS.has(screen.character().id) else ""
	if rebuild:
		UiTheme.clear_children(rows)
		for i in choices.size():
			var id = choices[i]
			var b = _button(rows, _name_for(i), _select.bind(i))
			b.name = ("Shrine_none" if id == &"" else "Choose_"+str(id)) if faith else "Role_"+str(id)
			b.custom_minimum_size.y = 80
			b.draw.connect(_row.bind(b, i))
	for i in choices.size():
		var b = rows.get_child(i)
		b.tooltip_text = "" if faith else screen.lock_reason(screen._characters[i])
		if faith and choices[i] != &"" and not screen.flow.god_open(choices[i]):
			b.tooltip_text = UiText.t("pantheon.locked" if screen.flow.temple_ready(choices[i]) else "pantheon.not_built")
		b.disabled = b.tooltip_text != ""
		if faith and screen.flow.meta.visiting != &"" and choices[i] != screen.flow.meta.visiting:
			b.disabled = true
			b.tooltip_text = UiText.t("pantheon.visiting_tip")
		b.mouse_default_cursor_shape = CURSOR_ARROW if b.disabled else CURSOR_POINTING_HAND
		b.queue_redraw()
	if moved and selected >= 0:
		_reveal.call_deferred(rebuild)
	var visible_tabs := []
	for id in screen._bars:
		if screen.bar(id).visible:
			visible_tabs.append(id)
	if visible_tabs != tabs:
		for child in get_children():
			if child != scroll and child != details and child != meals:
				remove_child(child)
				child.queue_free()
		tabs = visible_tabs
		for i in tabs.size():
			var id = tabs[i]
			var b = _button(self, _tab_title(id), screen.open_bar.bind(id))
			b.name = "Tab_"+str(id)
			b.position = Vector2(i*1534.0/tabs.size()+2, 571)
			b.size = Vector2(1534.0/tabs.size()-4, 65)
			b.draw.connect(_tab.bind(b, id))
	for child in get_children():
		child.queue_redraw()
	queue_redraw()


func _reveal(rebuilt):
	# Container 在下一轮布局才会更新滚动范围。用列表本地坐标，避免窗口缩放影响行位置。
	if not is_inside_tree():
		return
	if rebuilt:
		await RenderingServer.frame_post_draw
	if not is_inside_tree() or selected < 0 or selected >= rows.get_child_count():
		return
	var y := selected * 80
	var first := scroll.scroll_vertical
	if rebuilt or y < first or y + 80 > first + scroll.size.y:
		scroll.scroll_vertical = maxi(0, y + 80 - int(scroll.size.y)) if rebuilt or y >= first else y


func _select(i):
	if faith:
		screen.choose_god(choices[i])
	else:
		screen.switch_character(i)


func _name_for(i):
	if not faith:
		return Names.of(screen._characters[i])
	var id = choices[i]
	if id == &"":
		return UiText.t("pantheon.humanist")
	if not screen.flow.god_open(id):
		return tr_text("未开放", "Locked")
	return Names.of(screen.flow.faith_defs[id])


func tr_text(zh, en):
	return en if UiText.lang == "en" else zh


func _tab_title(id):
	return UiText.t({"character":"setup.character", "meal":"setup.card_meal", "faith":"setup.card_faith", "specialty":"spec.title"}[id])


func _text(node, s, x, y, sz, c, w, center = false, font = BOLD):
	while sz > 13 and font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w:
		sz -= 1
	node.draw_string(font, Vector2(x, y+sz*0.36), s, HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT, w, sz, Color(c))


func _tab(b, id):
	var active = screen.bar(id).open
	b.draw_rect(Rect2(Vector2.ZERO, b.size), Color(RED if active else "e9d8b8"))
	if b.is_hovered() or b.has_focus():
		b.draw_rect(Rect2(Vector2.ZERO, b.size), Color("ffffff24"))
	var head = screen.bar(id).summary.find_child("HeadText", true, false)
	_text(b, _tab_title(id), 28, 32, 20, GOLD if active else RED, 110)
	if id == screen.BAR_MEAL and not head:
		_text(b, UiText.t("canteen.empty_chip"), 142, 32, 23, LIGHT if active else "3e2c22", b.size.x-158, true)
	elif head:
		_text(b, head.text, 142, 32, 23, LIGHT if active else "3e2c22", b.size.x-158, true)


func _image(id):
	var path = "res://assets/ui/level/veil/%s.svg"%("independent" if id == &"" else id) if faith else "res://assets/portraits/departure/%s.png"%id
	if not textures.has(path):
		textures[path] = load(path) if ResourceLoader.exists(path) else null
	return textures[path]


func _row(b, i):
	var id = choices[i]
	if selected == i:
		b.draw_rect(Rect2(Vector2.ZERO, b.size), Color(RED))
		b.draw_rect(Rect2(0, 0, 5, 80), Color("f3c479"))
	if b.is_hovered() or b.has_focus():
		b.draw_rect(Rect2(Vector2.ZERO, b.size), Color("ffffff16"))
	if i:
		b.draw_rect(Rect2(13, 0, b.size.x-26, 1), Color("997a5166"))
	var t = _image(id)
	if b.disabled and (not faith or (id != &"" and not screen.flow.god_open(id))):
		_text(b, "?", 20, 40, 34, GOLD, 58, true)
	elif t and faith:
		b.draw_texture_rect(t, Rect2(23, 14, 52, 52), false, Color(TINT[IDS.find(id)]))
	elif t:
		var w = 70.0*t.get_width()/t.get_height()
		b.draw_texture_rect(t, Rect2(49-w/2, 5, w, 70), false)
	_text(b, _name_for(i), 98, 40, 25, "ffda91" if selected == i else "f5e9d5", b.size.x-102)


func _draw():
	if meals.visible:
		return
	if selected < 0 or selected >= choices.size():
		return
	var id = choices[selected]
	if faith:
		_god(id)
	else:
		_hero(id)
	draw_rect(Rect2(1, 1, 257, 562), Color("142430" if faith else "311c1b"))
	draw_rect(Rect2(257, 1, 2, 561), Color("aa8047"))
	draw_rect(Rect2(1, 1, 1532, 563), Color("aa8047"), false, 2)


func _line(x, y):
	draw_rect(Rect2(x, y, 1484-x, 1), Color("aa8047"))


func _hero(id):
	draw_rect(Rect2(258, 0, 1276, 563), Color("552b22"))
	for x in range(304, 1640, 120):
		for y in range(-54, 650, 120):
			var color := Color("75402f" if x < 734 else "633529")
			for r in [4, 16, 56, 64]:
				draw_polyline(PackedVector2Array([Vector2(x-r, y), Vector2(x, y-r), Vector2(x+r, y), Vector2(x, y+r), Vector2(x-r, y)]), color, 2, true)
	draw_rect(Rect2(0, 563, 1534, 77), Color("292323"))
	var t = _image(id)
	if t:
		var h = 462.0*t.get_height()/t.get_width()
		draw_texture_rect(t, Rect2(267, 562-h, 462, h), false)
	var ch = screen.character()
	var ctx = screen.meta_context()
	_text(self, Names.of(ch), 746, 63, 43, "ffda91", 570, false, HEAVY)
	var role = { "andreus":tr_text("探索者", "Explorer"), "brutus":tr_text("探索者", "Explorer"), "marcus":tr_text("军团士兵", "Legionary") }
	_text(self, role.get(id, ""), 1310, 64, 25, GOLD, 174, true)
	_line(746, 103)
	var stats = screen.stat_plaques(ch, ctx)
	var w = 744.0/stats.size()
	for j in stats.size():
		var x = 746+j*w
		draw_rect(Rect2(x, 133, w-1, 80), Color("31121085"))
		_text(self, stats[j][0], x+10, 173, 21, GOLD, w*0.49)
		_text(self, stats[j][1], x+w*0.52, 173, 26, LIGHT, w*0.46, true)
	var entries = ch.skill_entries()
	if id == &"andreus":
		entries.reverse()
	if UiText.lang == "zh" and HIGHLIGHTS.has(id):
		entries.clear()
		for row in HIGHLIGHTS[id]:
			entries.append({"name":row[0], "text":row[1]})
	if id == &"brutus":
		entries.append({"name":tr_text("负重", "Load"), "text":tr_text("背包更宽，能带上更多物资。", "A wider pack holds more supplies.")})
		entries.append({"name":tr_text("体力", "Vitality"), "text":tr_text("初始生命和体力较高，能承受更多次战败。", "High health and vitality help survive more defeats.")})
	for fixed in ch.fixed_items:
		var item = screen.flow.items.get_def(fixed.id)
		if item:
			var effect = Names.description_of(item)
			if fixed.id == &"legion_phalera":
				effect = tr_text("军功越高，牌边的武器越强。", "Merit strengthens weapons beside the medal.")
			entries.append({"name":Names.of(item), "text":effect})
	if not ch.flaw_entry().is_empty():
		entries.append(ch.flaw_entry())
	if entries.is_empty():
		entries.append({"name":tr_text("特长", "Strength"), "text":Names.description_of(ch)})
	var step = 226.0/entries.size()
	for j in entries.size():
		var e = entries[j]
		var y = 336+step*(j-(entries.size()-1)*0.5)
		var icon = EntryIcon.texture_for(e.skill) if e.has("skill") else null
		if icon:
			draw_texture_rect(icon, Rect2(746, y-21, 43, 43), false)
		else:
			draw_polyline(PackedVector2Array([Vector2(756, y), Vector2(768, y-12), Vector2(780, y), Vector2(768, y+12), Vector2(756, y)]), Color(GOLD), 2, true)
		_text(self, e.name, 800, y, 27, GOLD, 102)
		_paragraph(str(e.text).replace("核心点无法求饶。", ""), 914, y, 570, step-4)
	_line(746, 459)
	var caps = screen.cap_tiles(ch, ctx, screen.flow.board_bonus())
	var labels = {"board":tr_text("背包", "Pack"), "weight":tr_text("负重", "Load"), "carry":tr_text("带入", "Items"), "rarity":tr_text("稀有度", "Rarity")}
	caps.sort_custom(func(a, b): return a[0] == &"board" and b[0] != &"board")
	w = minf(306, 744.0/caps.size())
	for j in caps.size():
		_text(self, labels[caps[j][0]], 746+j*w, 509, 24, GOLD, 94)
		_text(self, caps[j][1], 846+j*w, 509, 27, LIGHT, w-102)


func _paragraph(s, x, y, w, h):
	var sz := 26
	var flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var extent = BOLD.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, w, sz, -1, flags)
	while extent.y > h and sz > 12:
		sz -= 1
		extent = BOLD.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, w, sz, -1, flags)
	draw_multiline_string(BOLD, Vector2(x, y-extent.y/2+BOLD.get_ascent(sz)), s, HORIZONTAL_ALIGNMENT_LEFT, w, sz, -1, Color(LIGHT), flags)


func _god(id):
	var k = IDS.find(id)
	if k < 0:
		return
	var color = Color(BASE[k])
	draw_rect(Rect2(258, 0, 1276, 563), color)
	var symbol = _image(id)
	if symbol:
		draw_texture_rect(symbol, Rect2(609, 2, 560, 560), false, color.lerp(Color(TINT[k]), 0.14))
	var d = INFO[k].duplicate()
	var tutorial = screen.flow.tutorial_chapters().has(screen.chapter())
	var special = screen.character() != null and screen.character().id == &"andreus" and P07FaithlessRun.declared(
		screen.flow.meta, id, screen.flow.faith_open(), tutorial)
	if k == 0 and not special:
		d[4] = "成长"
		d[5] = "通过升级和自身质变强化本领"
		d[6] = "crit_chance"
		d[7] = "regen"
		d[8] = "weapon_cost"
	_text(self, _name_for(selected), 316, 66, 45, "ffda91", 840, false, HEAVY)
	_text(self, tr_text("奉祀中" if k else "已选择", "Selected"), 1356, 67, 26, GOLD, 128, true)
	_line(316, 108)
	if UiText.lang == "en":
		_paragraph(screen.flow.faith_defs[id].core_text() if k and id != &"hunt" else "Before battle, mark a second target for dismantling." if k else "Rely on your own skills without a divine blessing.", 316, 245, 1158, 240)
	else:
		_text(self, d[0], 316, 161, 31, GOLD, 206)
		_text(self, d[1], 533, 161, 29, LIGHT, 940)
		for j in 2:
			var y = 206+83*j
			draw_rect(Rect2(316, y, 1158, 76), Color("08122066" if j else "81adc633"))
			if id == &"sun":
				draw_texture_rect(UiTheme.art_cached("effects/sun_"+("day" if not j else "night")), Rect2(338, y+11, 54, 54), false)
				_text(self, "+15%", 1330, y+38, 34, "ffda91", 144)
			_text(self, d[2+2*j], 418 if id == &"sun" else 350, y+38, 30, LIGHT, 140)
			_text(self, d[3+2*j], 561, y+38, 28, LIGHT, 820)
	_line(316, 403)
	if id == &"hunt":
		_text(self, tr_text("分标", "Split mark"), 316, 477, 28, GOLD, 200)
		_text(self, tr_text("若对手只有一种可拆解的本领，仍按原方式拆解。", "A single target is dismantled normally."), 527, 477, 27, LIGHT, 944)
		return
	_text(self, tr_text("代表卡牌", "Cards"), 316, 477, 28, GOLD, 195)
	for j in 3:
		var x = 527+j*330
		var cid = d[6+j]
		var tag = ("god_%s_"%id if k else ("faithless_" if special else "card_"))+cid
		var label = P07FaithlessRun.card_name(cid) if not k and special else Names.of(load("res://data/run_buffs/%s.tres"%tag))
		var art = UiTheme.art_cached("level/face_"+tag)
		if art:
			if not art_regions.has(tag):
				art_regions[tag] = art.get_image().get_used_rect()
			var region = art_regions[tag]
			var dims = Vector2(region.size)
			var fitted = dims * (108.0/maxf(dims.x, dims.y))
			draw_texture_rect_region(art, Rect2(Vector2(x+58, 477)-fitted/2, fitted), region)
		_text(self, label, x+135, 477, 27, LIGHT, 185)
