## 图书馆 · 成就（图书馆稿 #achievements 暂定稿）：左边分类，顶上全部 / 已解锁 / 未解锁，右边一枚一行三栏：名字和条件、状态和进度条、奖励。
## 隐藏的没完成前三栏都遮着；一次性的不画进度条
class_name LibraryAchievements
extends VBoxContainer

const SIDE_W := 220.0
const KEY := Vector2(0, 38)
const COL_STATE := 300.0
const COL_GIFT := 330.0
const BAR := Vector2(230, 12)
const ICON := 44.0
## 分类 → 收哪些条件（[constant AchievementDef.KINDS]）；没写进来的归「营地」
const GROUPS := [["all", []], ["trip", [&"extractions", &"runs", &"deaths", &"best_value", &"chapter_extractions", &"faces", &"feat"]],
	["fight", [&"boss_kills", &"battles_won", &"core_kill", &"core_pair", &"core_maps"]],
	["collect", [&"codex_count", &"codex_has", &"keepsake", &"marks", &"letters"]], ["camp", []]]

var flow: GameFlow = null
var filter := "all"
var group := "all"
var filter_btns: Dictionary = {}
var warn: HeaderTag = null
## 现在列着的：[{id, done}]
var rows: Array[Dictionary] = []
var _group_btns := {}
var _list: VBoxContainer = null


func setup(p_flow: GameFlow) -> void:
	flow = p_flow
	add_theme_constant_override("separation", 12)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var head := UiTheme.hbox(8)
	add_child(head)
	for pair in [["all", "meta.all"], ["done", "meta.ach_filter_done"], ["todo", "meta.ach_filter_todo"]]:
		var b := UiTheme.make_stone_button(UiText.t(pair[1]), show_filter.bind(pair[0]), false, KEY, 17)
		b.toggle_mode = true
		filter_btns[pair[0]] = b
		head.add_child(b)
	warn = HeaderTag.new(UiText.t("meta.ach_unlock_all_on"))     # 226 批三：「全部解锁开着」改一枚警示签
	head.add_child(warn)
	var cols := UiTheme.hbox(14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(cols)
	var side := StoneKit.frame(14)
	side.custom_minimum_size.x = SIDE_W
	cols.add_child(side)
	var cats := UiTheme.vbox(4)
	side.add_child(cats)
	for g: Array in GROUPS:
		var b := StoneChip.entry("", show_group.bind(g[0]))
		b.name = "Group_" + String(g[0])
		cats.add_child(b)
		_group_btns[g[0]] = b
	var scroll := UiTheme.vscroll()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(scroll)
	_list = UiTheme.vbox(6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	refresh()


func show_filter(key: String) -> void:
	filter = key if filter_btns.has(key) else "all"
	refresh()


func show_group(key: String) -> void:
	group = key
	refresh()


static func group_of(def: AchievementDef) -> String:
	for g: Array in GROUPS:
		if (g[1] as Array).has(def.kind):
			return g[0]
	return "camp"


func refresh() -> void:
	UiTheme.clear_children(_list)
	rows.clear()
	var m := flow.meta
	var done_n := 0
	var per := {}
	for def in flow.achievement_defs:
		var done := m.has_achievement(def.id)
		done_n += 1 if done else 0
		for g: String in ["all", group_of(def)]:
			per[g] = int(per.get(g, 0)) + 1
		if filter == "done" and not done or filter == "todo" and done or group != "all" and group_of(def) != group:
			continue
		rows.append({"id": def.id, "done": done})
		_list.add_child(_row(def, done))
	warn.visible = flow.settings != null and flow.settings.unlock_all
	(filter_btns["all"] as Button).text = UiText.t("meta.ach_all_count") % [done_n, flow.achievement_defs.size()]
	for k: String in filter_btns:
		(filter_btns[k] as Button).set_pressed_no_signal(k == filter)
	for k: String in _group_btns:
		(_group_btns[k] as Button).text = UiText.t("ach.group_" + k) + "　" + str(int(per.get(k, 0)))
		(_group_btns[k] as Button).set_pressed_no_signal(k == group)


func _row(def: AchievementDef, done: bool) -> Control:
	var m := flow.meta
	var secret := def.hidden and not done
	var p := StoneKit.strip([20, 10, 20, 10])
	p.name = "Ach_" + String(def.id)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line := UiTheme.hbox(20)
	p.add_child(line)
	var what := UiTheme.vbox(2)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	what.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(what)
	what.add_child(UiTheme.make_label(UiText.t("meta.secret") if secret else Names.of(def), 21, UiPalette.GOOD if done else UiTheme.STONE_INK))
	if not secret:
		what.add_child(UiTheme.make_wrapped(Names.description_of(def), 16, UiPalette.DIM, 200))
	var state := UiTheme.vbox(6)
	state.custom_minimum_size.x = COL_STATE
	state.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(state)
	if done:
		var at := m.achievement_time(def.id)
		state.add_child(UiTheme.make_label(UiText.t("meta.ach_done") + (UiText.t("meta.ach_done_date") % Time.get_date_string_from_unix_time(at) if at > 0 else ""), 17, UiPalette.GOOD))
	elif not secret and def.goal() > 1:
		state.add_child(UiTheme.make_label(def.progress_text(m), 19, UiTheme.STONE_INK))
		var bar := RepBar.new()
		bar.part = clampf(float(def.progress(m)) / float(def.goal()), 0.0, 1.0)
		bar.custom_minimum_size = BAR
		bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		state.add_child(bar)
	else:
		state.add_child(UiTheme.make_label(UiText.t("meta.ach_not_done"), 17, UiPalette.DIM))
	line.add_child(_gift(def, secret))
	return p


## 奖励：开的道具画图写名，别的只写名；只有徽章的写一句
func _gift(def: AchievementDef, secret: bool) -> Control:
	var box := UiTheme.vbox(4)
	box.custom_minimum_size.x = COL_GIFT
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	if secret:
		return box
	for g in def.grants:
		var items := flow.items.all_ids().filter(func(id: StringName) -> bool: return flow.items.get_def(id).requires_unlock == g)
		# 赐福版跟着原件一起开，不另写
		var names := flow.unlock_names(g).filter(func(n: String) -> bool:
			return not items.any(func(id: StringName) -> bool: return flow.items.get_def(id).is_blessed() and n.contains("「%s」" % Names.of(flow.items.get_def(id)))))
		var line := UiTheme.hbox(10)
		for id: StringName in items.filter(func(i: StringName) -> bool: return not flow.items.get_def(i).is_blessed()).slice(0, 1):
			var icon := ForgeDrawer.MatIcon.new()
			icon.def = flow.items.get_def(id)
			icon.custom_minimum_size = Vector2.ONE * ICON
			line.add_child(icon)
		var l := UiTheme.make_wrapped(UiText.t("hud.buff_sep").join(names) if not names.is_empty() else UiText.t("meta.unlock_id") % g, 17, UiTheme.STONE_INK, 160)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(l)
		box.add_child(line)
	if def.grants.is_empty():
		box.add_child(UiTheme.make_label(UiText.t("meta.ach_badge_only"), 16, UiPalette.DIM))
	return box
