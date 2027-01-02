## ROLE-ACTIONS-01：角色专属按钮搬进顶栏「角色操作」一格（默认显示），旧的「技能」格仍随主动技能藏着。
## 五名角色从正式入口开局：占星师（改星）、拾荒者（拆分）、布鲁图斯（取货）、机关师（传动）、马库斯（这格不占位置）
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Guard := preload("res://tests/ui/test_q115_guardian_rack.gd")
const Take := preload("res://tests/ui/test_roles_80.gd")

## 角色 → 栏里应有的按钮（中文）
const WANT := {
	&"astrologer": ["改星 ×"],
	&"scavenger": ["拆分"],
	&"brutus": ["取货"],
	&"mechanist": ["传动"],
	&"marcus": [],
}
const WANT_EN := {&"astrologer": "Restar", &"scavenger": "Salvage", &"brutus": "Fetch", &"mechanist": "Gears"}


static func run_layout(t: TestCase) -> void:
	t.begin("ROLE-ACTIONS-01 · 布局：默认有「角色操作」、挨着回放；10 版旧布局补上这一格、其余不变；更旧的回默认；技能格照旧藏着")
	var d := HudLayout.default_for("map")
	var role := d.entry_of(&"role_actions")
	t.check(not role.is_empty() and bool(role["visible"]) and role["anchor"] == "bar_right", "默认显示在右槽")
	t.check(not bool(d.entry_of(&"skills")["visible"]), "技能格默认藏着")
	t.check(RunSkills.ACTIVE_HIDDEN, "主动技能仍对玩家隐藏")
	var ids: Array = d.entries.map(func(e: Dictionary) -> StringName: return StringName(e["id"]))
	t.eq(ids.find(&"role_actions"), ids.find(&"replays_button") + 1, "排在本局回放右边")
	# 一份 10 版的自定义布局：回放挪了位置、调试台不在，没有角色操作
	var old := d.to_dict()
	old["version"] = 10
	var widgets: Array = []
	for w: Dictionary in old["widgets"]:
		if w["id"] == "role_actions":
			continue
		if w["id"] == "wallet":
			w = w.duplicate()
			w["anchor"] = "top_left"
			w["offset"] = [40, 200]
		widgets.append(w)
	old["widgets"] = widgets
	var problems: Array[String] = []
	var path := HudLayout.user_path("map")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	var got := HudLayout.load_for("map", problems)
	t.eq(problems, [] as Array[String], "10 版读得进来")
	t.eq(got.entry_of(&"wallet")["offset"], Vector2(40, 200), "玩家挪过的读数位置不变")
	t.eq(got.entry_of(&"wallet")["anchor"], "top_left", "锚点不变")
	var gids: Array = got.entries.map(func(e: Dictionary) -> StringName: return StringName(e["id"]))
	t.eq(gids.find(&"role_actions"), gids.find(&"replays_button") + 1, "补上的格挨着回放")
	t.check(bool(got.entry_of(&"role_actions")["visible"]), "补上的格是显示的")
	old["version"] = 9
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	got = HudLayout.load_for("map")
	t.eq(got.entry_of(&"wallet")["anchor"], "bar_left", "9 版照旧回默认")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func frame_roles(t: TestCase, root: Window) -> void:
	for id: StringName in WANT:
		t.begin("ROLE-ACTIONS-01 · %s：正式开局，角色操作格的按钮在、点得开、执行得了" % id)
		var prefix := "roleact_%s" % id
		S.cleanup(prefix)
		var game: Variant = Setup._game(root, prefix, false)
		var why := prepare(t, game, id)
		if why != "":
			t.check(false, why)
		else:
			_check(t, game, id)
		UiText.lang = "zh"
		game.free()
		S.cleanup(prefix)


## 正式入口开一局，并让这名角色的按钮可用（布鲁图斯拿取货牌、出生点留一件再走一步；机关师拿传动牌）。返回空 = 准备好了
static func prepare(t: TestCase, game: Variant, id: StringName) -> String:
	var f: GameFlow = game.flow
	S.pass_tutorials(f)
	f.meta.funds = 300
	f.meta.grant_unlock(&"ascension_3")
	f.show_meta()
	f.new_run()
	var s: Variant = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s.choose_chapter(i)
	var ch := f.character_of(id)
	if ch == null or ch not in s._characters:
		return "选不了 %s" % id
	s.choose_character(s._characters.find(ch))
	s.choose_preset(-1)
	s.show_page(1)
	s.set_carry_funds(100)
	s.show_page(2)
	s.choose_scale(&"small")
	s.choose_difficulty(3)
	s.set_run_seed(2)
	s._sync_preview()
	if not s.pick_spawn(5) or not S.depart(s):
		return "无法正式出征 %s" % id
	var r := f.run
	var lv := LevelModule.of(r)
	S.skip_opening_pick(game.base(), r)
	if id == &"brutus":
		Take._take(t, game, lv, &"card_brutus_haul")
		var ore := ItemInstance.create(r.items.get_def(&"iron_ore"))
		if not r.storage.admit(ore):
			return "出生点留物"
		if not f.step_to(6):
			return "正式首步"
		for j in 20:
			if not GameFlow.is_overlay(f.screen):
				break
			if f.screen == GameFlow.Screen.LOOT:
				f.discard_loot()
			elif f.screen == GameFlow.Screen.EVENT and r.events.pending_event() != null:
				f.choose_event(r.events.pending_event().options.size() - 1)
			else:
				S.settle_one(f)
	elif id == &"scavenger":
		if not r.board.try_add(ItemInstance.create(r.items.get_def(&"brass_plating"))):
			return "护板入袋"
	elif id == &"mechanist":
		for key in ["train", "parallel"]:
			Take._take(t, game, lv, StringName("card_mechanist_" + key))
	Guard._finish_map(game)
	game.base().refresh()
	return ""


static func _texts(box: Node) -> Array[String]:
	var out: Array[String] = []
	for b in box.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion():
			out.append((b as Button).text)
	return out


static func _press(box: Node, prefix: String) -> Button:
	for b in box.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with(prefix) and not b.is_queued_for_deletion():
			(b as Button).pressed.emit()
			return b
	return null


## 占星师的改星在右下角那排图标里（#3899），字写在悬浮窗里
static func _check_restar(t: TestCase, game: Variant) -> void:
	var m: Variant = game.base()
	m.hud().arrange()
	var found: Callable = func() -> Button: return m._dock.skills.get_child(m._dock.skills.get_child_count() - 1) if m._dock.skills.get_child_count() > 0 else null
	t.check(not m.hud().widget(&"role_actions").visible, "没别的按钮，顶栏这格不占位置")
	var b: Button = found.call()
	t.check(b != null and b.is_visible_in_tree() and b.tooltip_text.begins_with(String(WANT[&"astrologer"][0])), "右下角有改星")
	if b == null:
		return
	m.toggle_bag()
	b.pressed.emit()
	t.check(not m.confirm_open(), "背包开着时不弹菜单")
	m.toggle_bag()
	b = found.call()
	b.pressed.emit()
	t.check(m.confirm_open(), "点开了改星")
	_execute(t, game, &"astrologer")
	m.cancel_extract()
	UiText.lang = "en"
	m.refresh()
	t.check((found.call() as Button).tooltip_text.begins_with(String(WANT_EN[&"astrologer"])), "英文提示")


static func _check(t: TestCase, game: Variant, id: StringName) -> void:
	if id == &"astrologer":
		_check_restar(t, game)
		return
	var m: Variant = game.base()
	var host: HudHost = m.hud()
	host.arrange()
	var w := host.widget(&"role_actions") as HudPartWidget
	var box: HBoxContainer = m.hud_part(&"role_actions")
	var want: Array = WANT[id]
	t.check(w != null and w.part == box, "角色操作格装进了顶栏")
	var texts := _texts(box)
	t.eq(texts.size(), want.size(), "按钮数 %s" % [texts])
	for i in want.size():
		t.check(i < texts.size() and texts[i].begins_with(want[i]), "按钮 %s" % want[i])
	t.eq(w.visible, not want.is_empty(), "有按钮才占位置")
	var sk := host.widget(&"skills")
	t.check(sk == null or not sk.visible, "旧技能格仍藏着")
	for b in m.hud_part(&"skills").find_children("*", "Button", true, false):
		t.check(not ["咬牙", "脱身", "突击"].any(func(n: String) -> bool: return (b as Button).text.contains(n)) or not sk.visible, "旧技能不露面")
	if want.is_empty():
		return
	t.check(w.position.y + w.size.y <= host.bar_height() + 1, "在顶端栏里")
	var replay := host.widget(&"replays_button")
	if replay != null and replay.visible:
		t.check(w.position.x >= replay.position.x + replay.size.x - 1, "在本局回放右边")
	for other: HudWidget in host.widgets.values():
		if other != w and other.visible and HudLayout.in_bar(String(host.layout.entry_of(other.id).get("anchor", ""))) and other.id != &"hud_bar":
			t.check(not Rect2(w.position, w.size).grow(-1).intersects(Rect2(other.position, other.size)), "不压住 %s" % other.id)
	# 背包开着时点不开（误点保护：地图不可用时菜单不弹）
	m.toggle_bag()
	_press(box, String(want[0]))
	t.check(not m.confirm_open(), "背包开着时不弹菜单")
	m.toggle_bag()
	var b := _press(box, String(want[0]))
	t.check(b != null and not b.disabled, "按钮可点")
	if id == &"mechanist":
		t.check(not b.tooltip_text.is_empty(), "传动预览写在悬浮窗里")
	else:
		t.check(m.confirm_open(), "点开了 %s" % want[0])
		_execute(t, game, id)
		m.cancel_extract()
	# 英文
	UiText.lang = "en"
	m.refresh()
	texts = _texts(box)
	t.check(not texts.is_empty() and texts[0].begins_with(String(WANT_EN[id])), "英文按钮 %s" % [texts])


## 点开后真的执行一次
static func _execute(t: TestCase, game: Variant, id: StringName) -> void:
	var m: Variant = game.base()
	var r: RunState = game.flow.run
	if id == &"astrologer":
		var left := AstrologerChart.stars(r)
		var pick: MapPick = m._confirm
		var id_ := pick.lit[0]
		pick.press(id_)
		t.eq(AstrologerChart.stars(r), left, "选中不扣")
		m.escape()
		t.check(m.confirm_open() and pick.chosen.is_empty(), "退一步松开选中的点")
		pick.press(id_)
		pick.press(id_)
		if m.confirm_open():     # 三解：再选一项
			for b in m._confirm.find_children("*", "Button", true, false):
				if not (b as Button).text.begins_with("取消") and not (b as Button).disabled:
					(b as Button).pressed.emit()
					break
		t.eq(AstrologerChart.stars(r), left - 1, "改星扣一次")
	elif id == &"scavenger":
		var n := r.board.items().size()
		for b in m._confirm.find_children("*", "Button", true, false):
			if (b as Button).text.contains("→") and not (b as Button).disabled:
				(b as Button).pressed.emit()
				break
		t.eq(r.board.items().size(), n - 1, "拆分执行了")
	elif id == &"brutus":
		var left := int(r.map.layout_meta.get("haul_left", 0))
		var boxes: Array = m._confirm.find_children("*", "CheckBox", true, false)
		for c in boxes:
			if (c as CheckBox).has_meta("index"):
				(c as CheckBox).button_pressed = true
				break
		for b in m._confirm.find_children("*", "Button", true, false):
			if (b as Button).text == "取到脚下" and not (b as Button).disabled:
				(b as Button).pressed.emit()
				break
		t.eq(int(r.map.layout_meta.get("haul_left", 0)), left - 1, "取货扣一次额度")
