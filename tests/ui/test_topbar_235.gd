## 235（作者 2026-10-22「按推荐来」）：顶端栏丙款皮 —— 两头是真按钮（左 = 本局菜单，右 = 背包，右槽小背包钮并进来），
## 栏里的组按两头图标外沿 + 间隙排、在图标上下沿之间居中；正中下半圆日晷（底座归栏，扇面 / 指针 / 轴心归倒计时那件）；
## 旧布局里的 `bag_button` 静默丢掉、不整份回默认
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const HudBarScript := preload("res://ui/hud/widgets/hud_bar.gd")
const HOST_SIZE := Vector2(1600, 1000)
const PROBE := "test_topbar235"


## 记下两头按了哪头（地图屏的 `hud_end`）
class FakeScreen:
	extends Control
	var _tip: HoverTip
	var ends: Array[StringName] = []

	func hud_end(side: StringName) -> void:
		ends.append(side)


static func _host(root: Window, screen: Control) -> Array:
	var c := CS._content()
	var run := CS._start(c, CS._character(c, &"marcus"))
	if run == null:
		return []
	var layout := HudLayout.default_for("map")
	var host := HudHost.new()
	host.size = HOST_SIZE
	root.add_child(host)
	host.setup(run, screen, layout)
	host.arrange()
	return [host, run]


static func frame_skin(t: TestCase, root: Window) -> void:
	t.begin("473 · 浅石刻新皮（2 倍图画一半）：栏高 82（石面 74 + 线脚 8）；组左右各让 80（图标外沿 + 16）、在图标上下沿 12～68 之间居中；栏里的件不套方格；两头是 56 的图标，中心离屏边 36")
	var screen := FakeScreen.new()
	screen.size = HOST_SIZE
	root.add_child(screen)
	var got := _host(root, screen)
	if got.is_empty():
		t.check(false, "开不了局")
		screen.queue_free()
		return
	var host: HudHost = got[0]
	var bar := host.widget(&"hud_bar")
	t.eq(host.bar_height(), 82.0, "栏高 = 石面 74 + 线脚 8（日晷下凸不占布局）")
	t.eq(host.bar_side(), 80.0, "左右各让 80")
	t.eq(bar.get_theme_stylebox("panel").get_class(), "StyleBoxEmpty", "栏的底空着（皮由栏自己画）")
	var vit := host.widget(&"vitality")
	t.check(absf(vit.position.x - 80.0) < 0.5, "心从 x 80 开始（%s）" % vit.position.x)
	t.check(absf(vit.position.y + vit.size.y * 0.5 - 40.0) <= 1.0, "左组和图标一条中线 y 40（%s）" % (vit.position.y + vit.size.y * 0.5))
	t.eq(host._bar_frame(), Rect2(80, 12, HOST_SIZE.x - 160.0, 56), "栏里排组的那块：x 80 ～ 屏宽 − 80，y 12 ～ 68")
	var wallet := host.widget(&"wallet")
	t.eq(wallet.theme_type_variation, UiTheme.PANEL_HUD_CARVED, "栏里的件不套方格（473 排版 A）")
	t.eq(UiTheme.tone_at(wallet), UiTheme.TONE_LIGHT, "浅底墨字")
	t.eq(host.overhang(), 120.0, "栏往下伸到日晷下沿 120（告示卷排在它下面）")
	host.layout.entry_of(&"wallet")["anchor"] = "top_left"
	host.layout.entry_of(&"wallet")["offset"] = Vector2(0, 20)
	host.arrange()
	t.eq(wallet.theme_type_variation, UiTheme.PANEL_HUD, "拖出栏：回通用凹槽")
	host.layout.entry_of(&"wallet")["anchor"] = "bar_left"
	host.layout.entry_of(&"wallet")["offset"] = Vector2.ZERO
	host.arrange()
	t.eq(wallet.theme_type_variation, UiTheme.PANEL_HUD_CARVED, "拖回栏：又不套方格")
	var left: IconButton = bar.call("end_button", HudBarScript.LEFT)
	var right: IconButton = bar.call("end_button", HudBarScript.RIGHT)
	t.check(left != null and right != null and left.has_art() and right.has_art(), "左侧菜单卷轴与右侧背包均有图")
	var plates: Array[Rect2] = bar.call("plates")
	t.check(not plates.any(func(r: Rect2) -> bool: return r.intersects(vit.get_rect())), "体力直接嵌在石面上（%s）" % [plates])
	for i in range(1, plates.size()):
		t.check(plates[i].position.x >= plates[i - 1].end.x, "牌与牌不叠（%s，%s）" % [plates[i - 1], plates[i]])
	t.check((bar.call("dividers") as Array).any(func(x: float) -> bool: return x < HOST_SIZE.x * 0.5), "左边读数之间画竖刻槽（%s）" % [bar.call("dividers")])
	if left == null or right == null:
		host.queue_free()
		screen.queue_free()
		return
	t.eq([left.global_position, right.global_position], [Vector2(8, 12), Vector2(HOST_SIZE.x - 64.0, 12.0)], "两头图标中心离屏边 36、y 40")
	t.eq(bar.call("end_rect", HudBarScript.LEFT), Rect2(8, 12, 56, 56), "左头能点的那块 = 图标")
	t.eq(bar.call("end_rect", HudBarScript.RIGHT), Rect2(HOST_SIZE.x - 64.0, 12, 56, 56), "右头能点的那块 = 图标")
	var normal := left.icon
	left._set_hover(true)
	left._turn_tween.custom_step(IconButton.TURN_SECONDS * 0.5)
	var halfway := left.icon
	left._set_hover(false)
	t.check(halfway != normal and left.icon == halfway, "卷轴展开一半移出时从当前帧倒放")
	left._turn_tween.custom_step(IconButton.TURN_SECONDS)
	t.eq(left.icon, normal, "移出后卷轴合拢")
	left._set_hover(true)
	left._turn_tween.custom_step(IconButton.TURN_SECONDS)
	var hover := left.icon
	left._set_down(true)
	var pressed := left.icon
	left._set_down(false)
	left._set_hover(false)
	left._turn_tween.custom_step(IconButton.TURN_SECONDS)
	t.check(normal != null and hover != null and pressed != null and normal != hover and hover != pressed and left.icon == normal, "三态：常态 / 悬停 / 按下各一张")
	t.check(left.tooltip_text.begins_with("本局菜单（Esc）") and right.tooltip_text.begins_with("状态（B）"), "悬浮窗：本局菜单 / 状态（372：背包界面改叫状态界面）")
	left.pressed.emit()
	right.pressed.emit()
	t.eq(screen.ends, [&"left", &"right"] as Array[StringName], "按下：交给所在屏的 hud_end")
	t.eq(host.rect_of(&"bag_end"), bar.call("end_rect", HudBarScript.RIGHT), "教程目标 bag_end = 右头的图标")
	t.eq(host.rect_of(&"menu_end"), bar.call("end_rect", HudBarScript.LEFT), "教程目标 menu_end = 左头的图标")
	t.eq(CoachOverlay.problems([{"target": "bag_end", "text": "x", "texts": {"en": "x"}}]), [] as Array[String], "教程认得栏两头")
	host.queue_free()
	screen.queue_free()


static func frame_dial(t: TestCase, root: Window) -> void:
	t.begin("235 / 473 · 下半圆日晷：底座在栏正中（轴心 800, 0，直径贴着屏幕上缘），倒计时组件承载独立盘面、扇面、指针和轴心；180° 在左、90° 正下、0° 在右；晷面算停在这件上；拖出栏回小日规")
	var screen := FakeScreen.new()
	screen.size = HOST_SIZE
	root.add_child(screen)
	screen._tip = HoverTip.new()
	screen.add_child(screen._tip)
	var got := _host(root, screen)
	if got.is_empty():
		t.check(false, "开不了局")
		screen.queue_free()
		return
	var host: HudHost = got[0]
	var run: RunState = got[1]
	var bar := host.widget(&"hud_bar")
	var cd = host.widget(&"countdown")
	var cdm := CountdownModule.of(run)
	t.check(cdm != null and cdm.has_countdown() and cd.visible, "这一局有倒计时")
	if cdm == null or not cdm.has_countdown():
		host.queue_free()
		screen.queue_free()
		return
	t.eq(bar.call("dial_pivot"), Vector2(800, 0), "轴心在栏正中、y 0")
	t.eq(cd.theme_type_variation, UiTheme.PANEL_BARE, "栏里的日晷不带凹槽（画在栏皮的晷面上）")
	var lim := cdm.limit()
	var cases := [[0, Vector2(800 - 96, 0)], [lim / 2.0, Vector2(800, 96)], [lim, Vector2(800 + 96, 0)]]
	for cs in cases:
		run.travel.clock.total = int(cs[0])
		cd.refresh()
		var tip: Vector2 = cd.global_position + cd.hand_tip()
		if float(cs[0]) == lim / 2.0 and lim % 2 == 1:
			continue     # 奇数步数取不到正一半
		t.check(tip.distance_to(cs[1]) < 1.0, "用掉 %s / %d：指针尖在 %s（%s）" % [cs[0], lim, cs[1], tip])
	t.check(cd._has_point(Vector2(800, 96) - cd.global_position), "晷面下半圆算停在日晷上")
	t.check(not cd._has_point(Vector2(800, 133) - cd.global_position), "晷面外不算")
	t.eq(host.rect_of(&"countdown"), Rect2(800 - 104, 0, 208, 104), "教程指整块晷面")
	run.travel.clock.total = 0
	cd.refresh()
	cd.open_tip()
	t.check((screen._tip as HoverTip).is_showing(), "停上去：开悬浮窗")
	cd.close_tip()
	# 382 A：等级格紧挨日晷右沿往右排；经验值条全屏宽、贴在栏下沿
	var lw := host.widget(&"level")
	var cd_right := host.rect_of(&"countdown").end.x
	t.check(lw.visible and lw.in_bar and lw.position.x >= cd_right and lw.position.x <= cd_right + HudHost.GROWTH_GAP + 1.0,
		"等级格在日晷右边（%.0f，日晷右沿 %.0f）" % [lw.position.x, cd_right])
	var xp := host.widget(HudLayout.XP_BAR)
	t.check(xp.visible and is_equal_approx(xp.size.x, HOST_SIZE.x) and xp.position.x == 0.0, "经验值条全屏宽（%s）" % xp.size)
	t.check(is_equal_approx(xp.position.y, HudBarScript.design_height()) and is_equal_approx(xp.size.y, 8.0), "经验槽贴在栏下沿，热区与绘制同高（y %.0f，槽高 %.0f）" % [xp.position.y, xp.size.y])
	t.check(xp.get_index() < bar.get_index() and xp.get_index() < cd.get_index(), "横栏与独立日晷都压在经验值条上面")
	host.layout.entry_of(&"countdown")["anchor"] = "top_left"
	host.layout.entry_of(&"countdown")["offset"] = Vector2(0, 100)
	host.arrange()
	t.check(not cd.in_bar and cd.theme_type_variation == UiTheme.PANEL_HUD and cd.custom_minimum_size.y > 0.0, "拖出栏：回自带凹槽的小日规")
	t.eq(cd.hand_tip(), Vector2.INF, "不在栏里：不画栏上的指针")
	host.queue_free()
	screen.queue_free()


static func frame_left_room(t: TestCase, root: Window) -> void:
	t.begin("CHK-1225-100 · 16:10 左组五件全亮：间距一起收窄，星辰停在晷盘外；放得下时仍隔 32")
	var got := _host(root, null)
	if got.is_empty():
		t.check(false, "开不了局")
		return
	var host: HudHost = got[0]
	var run: RunState = got[1]
	var ids: Array[StringName] = [&"vitality", &"meal", &"hull", &"wallet", &"stars"]
	t.eq(host.widget(&"wallet").position.x - host.widget(&"vitality").get_rect().end.x, 32.0, "只有体力和货币：隔 32")
	var hull := HullModule.make((load("res://data/chapters/stranded_hulk.tres") as ChapterDef).hull_rule)
	run.modules[HullModule.ID] = hull
	hull.install(run)
	var meal := MealModule.of(run)
	meal.meal = {"probe": true}
	meal.satiety = 12
	var lv := LevelModule.of(run)
	lv.taken[String(SunCyclePerk.STARS)] = 1
	lv.god_state[SunCyclePerk.STARS_KEY] = 6
	run.wallet.balance = 12345
	for id in ids:
		host.widget(id).refresh()
	host.arrange()
	t.check(ids.all(func(id: StringName) -> bool: return host.widget(id).visible), "五件都在")
	var dial_left := HOST_SIZE.x * 0.5 - HudBarScript.dial_bottom()
	t.check(host.widget(&"stars").get_rect().end.x <= dial_left, "星辰右沿 %.0f 不进晷盘（左沿 %.0f）" % [host.widget(&"stars").get_rect().end.x, dial_left])
	for i in range(1, ids.size()):
		t.check(host.widget(ids[i]).position.x >= host.widget(ids[i - 1]).get_rect().end.x + HudHost.GAP, "%s 不压 %s" % [ids[i], ids[i - 1]])
	host.size.x = 2000.0
	host.arrange()
	t.eq(host.widget(&"stars").position.x - host.widget(&"wallet").get_rect().end.x, 32.0, "屏宽够：回到 32")
	host.queue_free()


static func frame_notice_top(t: TestCase, root: Window) -> void:
	t.begin("235 · 告示卷：地图屏说的话让到日晷下面（top），别的屏照旧 y 78；set_top 让挂着的卷跟着挪（开局屏留下的那卷）")
	var layer := NoticeLayer.new()
	root.add_child(layer)
	layer.push("一", false, NoticeLayer.MAX_LINES, 0.0, 130.0)
	var col := layer.get_node("Scrolls") as Control
	t.eq(col.offset_top, 130.0, "带 top：卷顶 130")
	layer.push("二")
	t.eq(col.offset_top, NoticeLayer.TOP, "不带：回 78")
	layer.set_top(130.0)
	t.eq(col.offset_top, 130.0, "set_top：挂着的卷跟着挪")
	layer.set_top(10.0)
	t.eq(col.offset_top, NoticeLayer.TOP, "不到 78 按 78")
	layer.queue_free()


static func run_layout(t: TestCase) -> void:
	t.begin("235 · 右槽小背包钮退役：登记表与默认布局都没有；旧布局文件里的 bag_button 静默丢掉，别的摆法照用（不整份回默认）")
	t.check(not HudWidgets.has(&"bag_button") and HudLayout.default_for("map").entry_of(&"bag_button").is_empty(), "没有 bag_button")
	t.eq(HudLayout.BAR_RIGHT, [&"replays_button", &"role_actions", &"skills", &"dev_drawer"] as Array[StringName], "右槽：本局回放（472：放大镜删了）、角色操作、技能、调试台箭头")
	var problems: Array[String] = []
	var old := HudLayout.from_dict({"widgets": [{"id": "wallet", "anchor": "top_left", "offset": [40, 120]}, {"id": "bag_button", "anchor": "bar_right"}]}, problems)
	t.check(old != null and problems.is_empty() and old.entry_of(&"bag_button").is_empty(), "读得进来、不报错、没有 bag_button（%s）" % "；".join(problems))
	var path := HudLayout.user_path(PROBE)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"screen": PROBE, "version": HudLayout.VERSION, "widgets": [
		{"id": "wallet", "anchor": "top_left", "offset": [40, 120], "tier": "double"},
		{"id": "bag_button", "anchor": "bar_right", "offset": [0, 0], "tier": "small"}]}))
	f.close()
	var loaded := HudLayout.load_for(PROBE)
	t.eq(String(loaded.entry_of(&"wallet").get("anchor", "")), "top_left", "存的摆法照用（货币还在左上角）")
	HudLayout.reset(PROBE)
	var coach := CoachOverlay.load_steps(&"prologue_map")
	t.check(coach.any(func(s: Dictionary) -> bool: return String(s["target"]) == "bag_end"), "序章教程的背包那步指栏的右头")
