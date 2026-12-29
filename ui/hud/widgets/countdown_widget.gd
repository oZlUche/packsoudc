## 150：倒计时「剩 / 总」。这一章没有倒计时就不显示。地图上那个撤离点的关闭标记仍由地图屏画。
##
## 190（189 作者 2026-10-18 定案：倒计时换成刻在槽底的半圆日规，去掉数字，停上去弹悬浮窗）：
## 栏上只画一枚刻在槽底的半圆日规（[constant SIZE]，轴心 / 半径 / 各阶染色读 `hud/dial/dial.json`），不写字：
## 走过的扇面淡淡染色 → 表盘刻线（`face`）→ 深色刻凿的影子绕轴心转到当前时刻（`shadow_<阶段>`）→ 轴心（`hub`）。
## 停上去弹悬浮窗：「倒计时」/「倒计时还剩 N（共 M）」/「最近的撤离点倒计时剩 N 时关闭」，开着时走一步字跟着变（193 补充一：钟的数不说「步」）。
## 小档按 0.5 缩
##
## 局内界面布局方案 §4.1：精确的剩余数平时还收在悬浮窗里（既有设计）；剩得少（[constant LOW]）时直接刻在晷面上，
## 设置「日晷读数：始终显示」时一直刻着（[member GameSettings.dial_number_always]）。只写剩几，不写「还能走几步」——
## 进阶多扣、负重、免费步让每一步扣的不一样，每一步实际扣几看地图点的行动预览
##
## 作者 11-30（侵蚀提示 A）：侵蚀不再挂一行字在栏下，刻进日晷 —— 每次还没发生、落在倒计时之内的侵蚀推进刻一道红刻痕，
## 第一道刻痕之后的扇面蒙雾，每过一道深一级；快推进时下一道刻痕闪；全图了整块晷面蒙最深的雾。精确步数写在悬浮窗最后一行
##
## 日晷是顶栏前的独立图层。静态表盘作为背后精灵，扇面、指针、轴心与读数由本件绘制，
## 落在底座的轴心上（`topbar.json` 的 `dial`：180° 在左、90° 正下、0° 在右，y 朝下），停在晷面上开悬浮窗。拖出栏照旧是上面那枚小日规
extends HudWidget

const HudBarScript := preload("res://ui/hud/widgets/hud_bar.gd")
const SKIN := HudBarScript.SKIN

const DIAL_DIR := "hud/dial/"
## 画布大小（和表盘图一样）
const SIZE := Vector2(104, 52)
## 阶段：calm 剩余过半；half 不过半；low 不到四分之一或只剩五步以内
const CALM := &"calm"
const HALF := &"half"
const LOW := &"low"
const LOW_STEPS := 5
## 阶段 → 悬浮窗里数字用的字色样式
const STAGE_STYLE := {CALM: "val", HALF: "stamina", LOW: "hp"}
## §4.1 晷面上那个数的字号（栏里 / 拖出栏的小日规）与它在轴心下方多远（半径的几成）
const NUMBER_PX := 22
const NUMBER_PX_SMALL := 14
const NUMBER_DROP := 0.5

## 侵蚀刻痕与雾（规格 `art/ui/s-erosion-hud/规格.md`，尺寸按栏里半径 94 量，小日规按比例缩）
const EROSION_RED := Color("#8E2A22")
## 雾色与地图上的侵蚀雾（「侵蚀改成雾气缩圈」D 版绿灰，`ErosionFog.LOOK` 的 fog_color）对齐
const EROSION_FOG := Color("#8F9E8C")
const NOTCH_IN := 70.0 / 94.0
const NOTCH_OUT := 100.0 / 94.0
const NOTCH_WIDTH := 4.0 / 94.0
const FOG_IN := 40.0 / 94.0
const FOG_OUT := 96.0 / 94.0
const FOG_ALPHA := 0.26
const FOG_STEP := 0.16
const FOG_MAX := 0.74
## 预警闪：透明度在 [PULSE_LOW, 1] 之间，一个来回 [PULSE_PERIOD] 秒
const PULSE_LOW := 0.6
const PULSE_PERIOD := 1.0

var _meta: Dictionary = {}
## 悬浮窗是不是这一件开的（开着时走一步只换字）
var _tip_open: bool = false
var _face := Sprite2D.new()


func _init() -> void:
	super()
	_meta = UiTheme.art_meta(DIAL_DIR + "dial")
	_face.name = "SundialFace"
	_face.centered = false
	_face.show_behind_parent = true
	_face.visible = false
	add_child(_face)
	_text.visible = false


func title() -> String:
	return "倒计时"


func watch() -> Array[Signal]:
	var sigs: Array[Signal] = [run.stepped, run.phase_changed]
	var f := _erosion()
	if f != null:
		sigs.append(f.advanced)
	var food := FoodModule.of(run)
	if food != null:
		sigs.append(food.food_changed)     # 吃东西也可能拨回倒计时
	return sigs


## 日规的五张图都在
static func has_dial() -> bool:
	for n in ["face", "hub", "shadow_calm", "shadow_half", "shadow_low"]:
		if UiTheme.art_cached(DIAL_DIR + n) == null:
			return false
	return true


func _cd() -> CountdownModule:
	var cd := CountdownModule.of(run) if run != null else null
	return cd if cd != null and cd.has_countdown() else null


func text_of() -> String:
	return UiText.t("hud.countdown") if _cd() != null else ""     # 只为显隐：栏上不写字


## 现在在哪一阶（没有倒计时按 calm）
func stage() -> StringName:
	var cd := _cd()
	if cd == null:
		return CALM
	var left := cd.left()
	var ratio := float(left) / float(maxi(cd.limit(), 1))
	return LOW if (ratio <= 0.25 or left <= LOW_STEPS) else (HALF if ratio <= 0.5 else CALM)


## 影子此刻的角度（度）：180 = 左端（刚开始），0 = 右端（走完），影子从左往右扫
func angle() -> float:
	var cd := _cd()
	if cd == null:
		return 180.0
	var used := 1.0 - clampf(float(cd.left()) / float(maxi(cd.limit(), 1)), 0.0, 1.0)
	return 180.0 - 180.0 * used


func _scale() -> float:
	return 0.5 if tier == Tier.SMALL else 1.0


func _pivot() -> Vector2:
	var p: Array = _meta.get("pivot", [52, 46])
	return Vector2(float(p[0]), float(p[1]))


func set_tier(t: Tier) -> void:
	super(t)
	_sync_size()


func _bar_changed() -> void:
	_sync_size()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_sync_size()


## 日规的大小：画布 × 档位，外加底的内边距（拖出栏时自带凹槽）。235：在石刻栏里没有底、只占晷面那么宽（画在栏皮的晷面上）
func _sync_size() -> void:
	var want := UiTheme.PANEL_BARE if _skin_bar() != null else UiTheme.PANEL_HUD
	if theme_type_variation != want:
		theme_type_variation = want
		UiTheme.apply_tone(self, want)
	if want == UiTheme.PANEL_BARE:
		custom_minimum_size = Vector2(float(_dial().get("face_radius", 102)) * 2.0, 0.0)
		return
	var box := get_theme_stylebox("panel")
	custom_minimum_size = SIZE * _scale() + (box.get_minimum_size() if box != null else Vector2.ZERO)


## 和指针共用轴心。拖出栏时隐藏大盘，恢复自带的小日规。
func _place_face() -> void:
	var bar := _skin_bar()
	_face.visible = bar != null
	if bar == null:
		return
	var d := _dial()
	var p: Array = d.get("pivot", [122, 23])
	_face.texture = UiTheme.art_cached(SKIN + String(d.get("file", "dial_base")))
	_face.scale = Vector2.ONE * HudBarScript.art_scale()
	_face.position = _skin_pivot(bar) - Vector2(float(p[0]), float(p[1]))
	queue_redraw()


## 235：在石刻栏里时那条栏（不在栏里 / 栏藏着 = null）
func _skin_bar() -> HudWidget:
	if not in_bar or not (host is HudHost):
		return null
	var bar := (host as HudHost).widget(&"hud_bar")
	return bar if bar != null and bar.visible else null


func _dial() -> Dictionary:
	return HudBarScript.skin().get("dial", {})


## 235：栏皮晷面的轴心（这一件的坐标）
func _skin_pivot(bar: HudWidget) -> Vector2:
	return bar.global_position + bar.call("dial_pivot") - global_position


## 235：在石刻栏里时教程指整块晷面（下半圆的包围盒）
func focus_rect() -> Rect2:
	var bar := _skin_bar()
	if bar == null:
		return super()
	var r := float(_dial().get("face_radius", 102))
	var p := global_position + _skin_pivot(bar)
	return Rect2(p.x - r, p.y, r * 2.0, r)


## 235：在石刻栏里时，晷面那个下半圆都算停在这一件上
func _has_point(point: Vector2) -> bool:
	var bar := _skin_bar()
	if bar == null:
		return Rect2(Vector2.ZERO, size).has_point(point)
	var d := point - _skin_pivot(bar)
	return d.y >= -float(_dial().get("pivot", [0, 6])[1]) and d.length() <= float(_dial().get("face_radius", 102))


func refresh() -> void:
	super()
	queue_redraw()     # §4.1：晷面上的数跟着设置 / 剩余变
	set_process(erosion_warning())     # 11-30：预警时下一道刻痕闪，要一直重画
	if _tip_open:
		var tip := _tip()
		if tip != null:
			tip.update_status(tip_parts())


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	super()
	if not has_dial() or _cd() == null:
		return
	var bar := _skin_bar()
	if bar != null:
		_draw_on_bar(_skin_pivot(bar))
		_draw_number(_skin_pivot(bar), float(_dial().get("radius", 94)), NUMBER_PX)
		return
	var s := _scale()
	var origin := ((size - SIZE * s) * 0.5).round()
	var pivot := _pivot()
	var radius := float(_meta.get("radius", 40))
	var st := stage()
	var a := angle()
	# 1. 走过的扇面：从左端扫到现在，淡淡染色
	if a < 180.0:
		var stages: Dictionary = _meta.get("stages", {})
		var wash := Color(String((stages.get(String(st), {}) as Dictionary).get("wash", "#6b6255")))
		wash.a = float(_meta.get("wash_opacity", 0.16))
		var pts := PackedVector2Array([origin + pivot * s])
		var steps := maxi(2, int((180.0 - a) / 4.0) + 1)
		for i in steps + 1:
			var deg := lerpf(180.0, a, float(i) / float(steps))
			pts.append(origin + (pivot + Vector2(cos(deg_to_rad(deg)), -sin(deg_to_rad(deg))) * radius) * s)
		draw_colored_polygon(pts, wash)
	# 2. 表盘刻线
	draw_texture_rect(UiTheme.art_cached(DIAL_DIR + "face"), Rect2(origin, SIZE * s), false)
	_draw_erosion(origin + pivot * s, radius * s, -1.0)     # 11-30：小日规晷面朝上
	# 3. 影子：图朝正上（90°），绕轴心转到当前角度（Godot 的 y 朝下，正角顺时针）
	draw_set_transform(origin + pivot * s, deg_to_rad(90.0 - a), Vector2(s, s))
	draw_texture_rect(UiTheme.art_cached(DIAL_DIR + "shadow_" + String(st)), Rect2(-pivot, SIZE), false)
	draw_set_transform(Vector2.ZERO)
	# 4. 轴心
	draw_texture_rect(UiTheme.art_cached(DIAL_DIR + "hub"), Rect2(origin, SIZE * s), false)
	# 5. §4.1 读数（小日规的晷面朝上：数写在轴心上方）
	_draw_number(origin + pivot * s, -radius * s, NUMBER_PX if s >= 1.0 else NUMBER_PX_SMALL)


## §4.1：晷面上要不要刻剩余数 —— 剩得少，或设置了始终显示
func shows_number() -> bool:
	return _cd() != null and (stage() == LOW or number_always())


## §4.1：设置「日晷读数：始终显示」（读不到设置按默认：危险时才显示）
func number_always() -> bool:
	var f = screen.get("flow") if screen != null else null
	return f != null and f.settings != null and bool(f.settings.dial_number_always)


## §4.1：剩余数，描边、按阶段着色，居中写在轴心往下 [param drop] × [constant NUMBER_DROP] 处（[param drop] 为负 = 往上）
func _draw_number(pivot: Vector2, drop: float, px: int) -> void:
	if not shows_number():
		return
	var font := get_theme_default_font()
	if font == null:
		return
	var num := TextTemplate.roman_letters(_cd().left())     # 作者 2026-12-29：罗马数字，跟设置「数字写法」
	var w := font.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2(pivot.x - w * 0.5, pivot.y + drop * NUMBER_DROP + px * 0.35).round()
	draw_string_outline(font, at, num, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiTheme.OUTLINE_SIZE + 2, UiTheme.OUTLINE_COLOR)
	draw_string(font, at, num, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiPalette.style_color(String(STAGE_STYLE[stage()]), &"dark"))


## 235：画在栏皮的晷面上 —— 走过的扇面（180° 扫到现在）→ 指针（图朝正下，绕轴心转 a − 90°）→ 轴心
func _draw_on_bar(pivot: Vector2) -> void:
	var d := _dial()
	var radius := float(d.get("radius", 94))
	var st := stage()
	var a := angle()
	if a < 180.0:
		var wash := Color(String(((d.get("stages", {}) as Dictionary).get(String(st), {}) as Dictionary).get("wash", "#6b6255")))
		wash.a = float(d.get("wash_opacity", 0.16))
		var pts := PackedVector2Array([pivot])
		var steps := maxi(2, int((180.0 - a) / 4.0) + 1)
		for i in steps + 1:
			var deg := deg_to_rad(lerpf(180.0, a, float(i) / float(steps)))
			pts.append(pivot + Vector2(cos(deg), sin(deg)) * float(d.get("wash_radius", radius)))     # 作者 2026-12-29：染色铺到铜环内缘
		for part in _under_bar(pts, pivot):
			draw_colored_polygon(part, wash)
	_draw_erosion(pivot, radius, 1.0)     # 11-30：雾与红刻痕压在走过的扇面上、指针底下
	var hand_meta: Dictionary = d.get("hand", {})
	var hand := UiTheme.art_cached(SKIN + String((hand_meta.get("files", {}) as Dictionary).get(String(st), "dial_hand_" + String(st))))
	if hand != null:
		var hp: Array = hand_meta.get("pivot", [12, 8])
		var k := HudBarScript.art_scale()     # 473：2 倍图缩着画（轴心按图里的像素）
		draw_set_transform(pivot, deg_to_rad(a - 90.0), Vector2(k, k))
		draw_texture(hand, -Vector2(float(hp[0]), float(hp[1])))
		draw_set_transform(Vector2.ZERO)
	var hub := UiTheme.art_cached(SKIN + "dial_hub")
	if hub != null:
		var hs := hub.get_size() * HudBarScript.art_scale()
		draw_texture_rect(hub, Rect2((pivot - hs * 0.5).round(), hs), false)


## 235：指针此刻指向哪（这一件的坐标；测试读）。不在石刻栏里 = 空
func hand_tip() -> Vector2:
	var bar := _skin_bar()
	if bar == null:
		return Vector2.INF
	var a := deg_to_rad(angle())
	return _skin_pivot(bar) + Vector2(cos(a), sin(a)) * float(_dial().get("radius", 94))


#region 侵蚀（作者 11-30 A）
func _erosion() -> ErosionField:
	return run.travel.erosion if run != null and run.travel != null else null


## 这个累计行动点在晷面上的角度（和 [method angle] 同一把尺：倒计时扣的数按 [method CountdownModule.spent] 的算法）
func angle_at(total: int) -> float:
	var cd := _cd()
	if cd == null:
		return 180.0
	var pct := run.difficulty.countdown_percent if run.difficulty != null else 0
	@warning_ignore("integer_division")
	var spent := total * (100 + maxi(0, pct)) / 100
	return 180.0 - 180.0 * clampf(float(spent) / float(maxi(cd.limit(), 1)), 0.0, 1.0)


## 还没发生、落在倒计时之内的每一次侵蚀推进的角度（先到的在前）。没有侵蚀 / 全图了 = 空
func erosion_marks() -> Array[float]:
	var out: Array[float] = []
	var f := _erosion()
	var cd := _cd()
	if f == null or cd == null or f.is_total() or f.mechanic == null:
		return out
	var pct := run.difficulty.countdown_percent if run.difficulty != null else 0
	var at := f.next_at_action + BorrowedUmbrella.saved_steps(run)     # CHAIN-03
	for i in f.max_band - f.eroded_bands:
		@warning_ignore("integer_division")
		if at * (100 + maxi(0, pct)) / 100 > cd.limit():
			break
		out.append(angle_at(at))
		at += maxi(1, f.mechanic.interval_actions)
	return out


## 离下一次推进不到预警步数了（下一道刻痕要闪）
func erosion_warning() -> bool:
	var f := _erosion()
	if f == null or f.mechanic == null or f.is_total() or _cd() == null:
		return false
	var left := f.actions_left()
	return left >= 0 and left <= f.mechanic.warn_lead_actions


## 雾与刻痕。[param up] = 1：栏里的晷面朝下（y 朝下，180° 在左）；-1：小日规晷面朝上
func _draw_erosion(pivot: Vector2, radius: float, up: float) -> void:
	var f := _erosion()
	if f == null:
		return
	if f.is_total():
		_draw_band(pivot, radius, up, 180.0, 0.0, FOG_MAX)
		return
	var marks := erosion_marks()
	for i in marks.size():
		var to := marks[i + 1] if i + 1 < marks.size() else 0.0
		_draw_band(pivot, radius, up, marks[i], to, minf(FOG_ALPHA + FOG_STEP * i, FOG_MAX))
	var pulse := 1.0
	if erosion_warning():
		var t := float(Time.get_ticks_msec()) / 1000.0
		pulse = lerpf(PULSE_LOW, 1.0, 0.5 + 0.5 * cos(TAU * t / PULSE_PERIOD))
	var width := maxf(1.5, NOTCH_WIDTH * radius)
	for i in marks.size():
		var c := EROSION_RED
		if i == 0:
			c.a = pulse
		var dir := _dir(marks[i], up)
		draw_line(pivot + dir * radius * NOTCH_IN, pivot + dir * radius * NOTCH_OUT, c, width, true)
		draw_circle(pivot + dir * radius * NOTCH_IN, width * 0.5, c)
		draw_circle(pivot + dir * radius * NOTCH_OUT, width * 0.5, c)


func _dir(deg: float, up: float) -> Vector2:
	var r := deg_to_rad(deg)
	return Vector2(cos(r), sin(r) * up)


## 一段环形扇面（从 [param from] 度扫到 [param to] 度）
func _draw_band(pivot: Vector2, radius: float, up: float, from: float, to: float, alpha: float) -> void:
	if from - to < 0.5:
		return
	var c := EROSION_FOG
	c.a = alpha
	var steps := maxi(2, int((from - to) / 4.0) + 1)
	var outer := float(_dial().get("wash_radius", radius * FOG_OUT)) if up > 0.0 else radius * FOG_OUT     # 栏里：雾也铺到晷边
	var pts := PackedVector2Array()
	for i in steps + 1:
		pts.append(pivot + _dir(lerpf(from, to, float(i) / float(steps)), up) * outer)
	for i in steps + 1:
		pts.append(pivot + _dir(lerpf(to, from, float(i) / float(steps)), up) * radius * FOG_IN)
	for part in (_under_bar(pts, pivot) if up > 0.0 else [pts]):
		draw_colored_polygon(part, c)


## 栏里的晷面从栏下沿才开始（`face_top`）：扇面和雾只画下沿以下那部分，不染到栏的石面上
func _under_bar(pts: PackedVector2Array, pivot: Vector2) -> Array[PackedVector2Array]:
	var d := _dial()
	if not d.has("face_top"):
		return [pts]
	var y := pivot.y + float(d["face_top"]) - float((d.get("pivot", [0, 0]) as Array)[1])
	var r := float(d.get("face_radius", 104)) + 8.0
	var clip := PackedVector2Array([Vector2(pivot.x - r, y), Vector2(pivot.x + r, y), Vector2(pivot.x + r, y + r), Vector2(pivot.x - r, y + r)])
	var out: Array[PackedVector2Array] = []
	for part in Geometry2D.intersect_polygons(pts, clip):
		if part.size() >= 3 and not Geometry2D.is_polygon_clockwise(part):
			out.append(part)
	return out


## 悬浮窗最后那句侵蚀（没有侵蚀 = 空）
func erosion_line() -> String:
	var f := _erosion()
	if f == null:
		return ""
	if f.is_total():
		return UiText.t("hud.erosion_total")
	if not f.started():
		return UiText.t("hud.erosion_soon") % [f.actions_left(), maxi(1, f.mechanic.interval_actions) if f.mechanic != null else 1]
	return UiText.t("hud.erosion_band") % [f.eroded_bands + 1, f.actions_left()]
#endregion


#region 悬浮窗
## 悬浮窗的名字行与两行字（[method HoverTip.show_status] 的参数）；没有倒计时是空字典
func tip_parts() -> Dictionary:
	var cd := _cd()
	if cd == null:
		return {}
	var p := TextTemplate.STYLE_PREFIX
	var num := "[color=%s%s]%%d[/color]" % [p, STAGE_STYLE[stage()]]
	var left := cd.left()
	var lines: Array[String] = []
	lines.append(UiText.t("hud.countdown_left") % [num % left, p, cd.limit()])
	var closing := cd.closing_extract_id()
	if closing >= 0:
		var node := run.map.get_node(closing)
		if cd.extract_closed(node):
			lines.append(UiText.t("hud.nearest_closed") % p)
		else:
			lines.append(UiText.t("hud.nearest_closes") % (num % PaidExtracts.closes_at(node)))
	var bell := BellModule.of(run)
	if bell != null and bell.owed() > 0:
		lines.append(UiText.t("bell.owed") % [bell.owed(), BellModule.plan_text(bell.parts)])     # BELL-01
	var ero := erosion_line()
	if ero != "":     # 11-30：侵蚀一句，粗体红字（悬浮窗是深底，用调色板里随底色变的红，不用刻痕那种暗红）
		lines.append("[b][color=%shp]%s[/color][/b]" % [p, ero])
	return {
		"head": Glossary.tip_head(UiText.t("hud.countdown"), p + "tip_fg"),
		"body": "[font_size=%d][color=%stip_fg]%s[/color][/font_size]" % [Glossary.BODY_SIZE, p, "\n".join(lines)],
	}


## 测试读：悬浮窗里的字（去掉标记）
func tip_plain() -> String:
	var parts := tip_parts()
	return "" if parts.is_empty() else Glossary.strip_bbcode(String(parts["head"]) + "\n" + String(parts["body"]))


func _tip() -> HoverTip:
	return screen.get("_tip") if screen != null else null


func _idle_mouse_filter() -> Control.MouseFilter:
	return Control.MOUSE_FILTER_STOP


func open_tip() -> void:
	var tip := _tip()
	var parts := tip_parts()
	if tip == null or parts.is_empty() or editing:
		return
	var bar := _skin_bar()
	var at := global_position + Vector2(0, size.y)
	if bar != null:     # 235：晷面底下
		var r := float(_dial().get("face_radius", 102))
		at = bar.global_position + Vector2(bar.call("dial_pivot").x - r, HudBarScript.dial_bottom() + 6.0)
	tip.show_status(parts, at)
	_tip_open = true


func close_tip() -> void:
	_tip_open = false
	var tip := _tip()
	if tip != null:
		tip.release()


func _ready() -> void:
	if host is HudHost:
		(host as HudHost).arranged.connect(_place_face)
	set_process(erosion_warning())
	mouse_filter = _idle_mouse_filter()
	mouse_entered.connect(open_tip)
	mouse_exited.connect(close_tip)
	focus_entered.connect(open_tip)     # §4.1：键盘停到日晷上也能读到精确数
	focus_exited.connect(close_tip)
#endregion
