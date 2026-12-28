## 冷却旋转遮罩（103 第 7 条）：盖在回放里一方棋盘（[InventoryView]）上，每件有冷却的道具一块扇形遮罩，
## 从 12 点起顺时针转，转完一圈就绪。只认日志喂进来的「这一轮从几秒到几秒」，不认识模拟。
##
## 进度一律由 [member now] 算（[CooldownClock.progress]），[BattleView] 每帧把带倍速的回放时刻写进来 —— 倍速、跳转都对。
## 道具是不规则形状：扇形按道具包围盒算，再和每一格求交，只画在道具自己的格子上
class_name CooldownOverlay
extends Control

const MASK := Color(0.0, 0.0, 0.0, 0.55)
## 157：出手那一下格子亮一下（回放时刻的 0.15 秒 —— 倍速快了自然就短）
const FLASH := Color(1.0, 0.95, 0.7, 0.4)
const FLASH_SEC := 0.15
const LINK_SEC := 0.6
## FOE-READ-01：机关图标亮多久、多大
const SIGN_SEC := 0.8
const SIGN_PX := 44.0
const LINK_W := 4.0
## FORD-BOSS-03：掉到冰下的那几件
const FALLEN := Color(0.05, 0.1, 0.16, 0.8)

var view: InventoryView = null
## uid → [这一轮开始（秒）, 就绪（秒）, 周期]
var cycles: Dictionary = {}
## 157：uid → 亮到几秒（回放时刻）
var _flash: Dictionary = {}
## 合上的乐器：[一件, 另一件, 从几秒起]
var _links: Array = []
## uid -> 亮多久（秒）
var _flash_sec: Dictionary = {}
## 157：亮过几次（测试看：跳转时一次都不该有）
var flashes: int = 0
## 175：轮读的法杖 uid → 下一下读第几颗（1 起），格子左上角标罗马数字（第一下出手之前不标）
var steps: Dictionary = {}
## HOUR-BOSS-03：棋盘右边画他的钟面，从第几秒起少掉（负数 = 不画）
var missing_from := -1
## RUINS-BOSS-03：登记过的几件，第几次 → [uid…]
var listed: Dictionary = {}
## uid → 几秒掉的（回放时刻）
var fallen: Dictionary = {}
## THROW-01：扔出去的：uid → [[从几秒, 到几秒（−1 = 不回来）], ...]
var thrown: Dictionary = {}
## MAP07-D：背包最下面被淹了几行（[TideRise]）
var water: int = 0:
	set(v):
		water = v
		queue_redraw()
## MINE-BOSS-03：监工的灯照着哪一块（[LampSweep]）；空 = 没有灯
var lamp := Rect2i():
	set(v):
		lamp = v
		queue_redraw()
## HULK-BOSS-03：水淹着哪一段（[HullChoir]）；空 = 没有水
var flood := Rect2i():
	set(v):
		flood = v
		queue_redraw()
var now: float = 0.0:
	set(v):
		now = v
		_veil_thrown()
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## 回放从头开始：清空，按开战时的首个就绪时刻起算（第一轮从 0 秒开始）
func reset(initial: Dictionary) -> void:
	clear_duel()
	cycles.clear()
	_flash.clear()
	steps.clear()
	fallen.clear()
	thrown.clear()
	_veil_thrown()
	water = 0
	listed.clear()
	lamp = Rect2i()
	flood = Rect2i()
	for uid in initial:
		var ready_ := float(initial[uid])
		cycles[int(uid)] = [0.0, ready_, ready_]
	queue_redraw()


## 一件道具出手（或因耐力不够跳过）：新一轮从 [param at] 到 [param ready_at]。
## 一件道具多条冷却规则时只跟周期最长的那条（103）：周期更短的那条不覆盖正在走的长周期
func note_cycle(uid: int, at: float, ready_at: float) -> void:
	var period := ready_at - at
	var cur: Array = cycles.get(uid, [])
	if not cur.is_empty() and period + 0.0001 < float(cur[2]) and at + 0.0001 < float(cur[1]):
		return
	cycles[uid] = [at, ready_at, period]
	queue_redraw()


## 推进已显示的那条冷却。较短或其他规则不会覆盖现有长周期。
func shorten_cycle(uid: int, previous_ready: float, ready_at: float) -> void:
	var current: Array = cycles.get(uid, [])
	if current.is_empty() or not is_equal_approx(float(current[1]), previous_ready):
		return
	var start := float(current[0])
	cycles[uid] = [start, ready_at, ready_at - start]
	queue_redraw()


## FORD-BOSS-03：这件从 [param at] 起掉到冰下，整件盖暗，不再画冷却
func fall(uid: int, at: float) -> void:
	fallen[uid] = at
	queue_redraw()


## THROW-01：这件从 [param at] 起不在，格子空着；[param back] = 几秒回来（−1 = 不回来）
func leave(uid: int, at: float, back: float) -> void:
	(thrown.get_or_add(uid, []) as Array).append([at, back])
	queue_redraw()


## 不在的那件不画，露出空格
func _veil_thrown() -> void:
	if view == null:
		return
	var off := {}
	for uid: int in thrown:
		if is_thrown(uid):
			off[uid] = true
	if off != view.veiled:
		view.veiled = off
		view.queue_redraw()


func is_thrown(uid: int) -> bool:
	return thrown.has(uid) and (thrown[uid] as Array).any(func(s: Array) -> bool: return now >= float(s[0]) and (float(s[1]) < 0.0 or now < float(s[1])))


func is_fallen(uid: int) -> bool:
	return fallen.has(uid) and now >= float(fallen[uid])


## 落雷：正在走的那条冷却往后推 [param by] 秒
func delay_cycle(uid: int, at: float, by: float) -> void:
	var current: Array = cycles.get(uid, [])
	if not current.is_empty() and float(current[1]) >= at:
		cycles[uid] = [float(current[0]) + by, float(current[1]) + by, current[2]]
		queue_redraw()


## 角琴：正在走的那条冷却提前 [param by] 秒走完
func hurry_cycle(uid: int, at: float, by: float) -> void:
	var current: Array = cycles.get(uid, [])
	if not current.is_empty() and float(current[1]) >= at:
		var ready_at := maxf(at, float(current[1]) - by)
		cycles[uid] = [float(current[0]), ready_at, ready_at - float(current[0])]
		queue_redraw()


## INSTR-01：两件乐器合上了，中间亮一条线
func link(a: int, b: int, at: float) -> void:
	_links.append([a, b, at])
	queue_redraw()


func linked() -> Array:
	_links = _links.filter(func(l: Array) -> bool: return now < float(l[2]) + LINK_SEC)
	return _links.filter(func(l: Array) -> bool: return now >= float(l[2]))


## 175：轮读的法杖下一下读第几颗（[param next] 0 起，一轮 [param count] 颗）；一轮只有一颗不标
func note_step(uid: int, next: int, count: int) -> void:
	if count <= 1:
		steps.erase(uid)
	else:
		steps[uid] = next + 1
	queue_redraw()


## 157：一件出手了（或它的规则触发了）：从 [param at] 起亮 [param sec] 秒
func flash(uid: int, at: float, sec: float = FLASH_SEC) -> void:
	flashes += 1
	_flash[uid] = at + sec
	_flash_sec[uid] = sec
	queue_redraw()


## FOE-READ-01：机关发动时，图标在那件上亮一下：[uid, 图标, 框里的数, 到几秒]
var _sign: Array = []


func show_sign(uid: int, kind: StringName, number: int, at: float) -> void:
	_sign = [uid, kind, number, at + SIGN_SEC]
	queue_redraw()


func signing() -> bool:
	return not _sign.is_empty() and now < float(_sign[3]) and now >= float(_sign[3]) - SIGN_SEC


func flashing(uid: int) -> bool:
	return _flash.has(uid) and now < float(_flash[uid]) and now >= float(_flash[uid]) - float(_flash_sec[uid])


func progress_of(uid: int) -> float:
	var c: Array = cycles.get(uid, [])
	return CooldownClock.progress(float(c[0]), float(c[1]), now) if not c.is_empty() else 1.0


func _draw() -> void:
	if view == null or view.inventory == null:
		return
	var cell := InventoryView.CELL
	if missing_from >= 0:
		var r := cell * 1.4
		MissingDial.paint(self, Vector2(view.inventory.size.x * cell + r + cell * 0.9, r + cell * 0.2), r, missing_from, now)
	for i: int in listed:
		FoeZone.draw_listed(self, view.inventory, listed[i], i, cell)
	if water > 0:
		FoeZone.draw_water(self, view.inventory, 1, water, cell)
	if flood.has_area():
		FoeZone.draw_flood(self, view.inventory, flood, cell)
	if lamp.has_area():
		FoeZone.draw_dark(self, view.inventory, lamp, cell)
	for uid in _flash:
		if not flashing(int(uid)):
			continue
		var lit := view.inventory.get_item(int(uid))
		if lit != null:
			for c in lit.cells():
				draw_rect(Rect2(Vector2(lit.origin + c) * cell, Vector2(cell, cell)), FLASH)
	for uid: int in fallen:
		var gone := view.inventory.get_item(uid)
		if gone != null and is_fallen(uid):
			for c in gone.cells():
				draw_rect(Rect2(Vector2(gone.origin + c) * cell, Vector2(cell, cell)), FALLEN)
	for uid in cycles:
		var p := progress_of(uid)
		if p >= 1.0 or is_fallen(int(uid)) or is_thrown(int(uid)):
			continue
		var item := view.inventory.get_item(int(uid))
		if item == null:
			continue
		var top := Vector2(item.origin) * cell
		var box := Rect2(top, Vector2(item.size()) * cell)
		var fan := CooldownClock.sector(box.get_center(), box.size.length(), p)
		if fan.is_empty():
			continue
		for c in item.cells():
			var at := Vector2(item.origin + c) * cell
			var square := PackedVector2Array([at, at + Vector2(cell, 0), at + Vector2(cell, cell), at + Vector2(0, cell)])
			for piece in Geometry2D.intersect_polygons(fan, square):
				draw_colored_polygon(piece, MASK)
	for l: Array in linked():
		var from := view.inventory.get_item(int(l[0]))
		var to := view.inventory.get_item(int(l[1]))
		if from != null and to != null:
			var a := (Vector2(from.origin) + Vector2(from.size()) * 0.5) * cell
			var b := (Vector2(to.origin) + Vector2(to.size()) * 0.5) * cell
			var fade := 1.0 - (now - float(l[2])) / LINK_SEC
			draw_line(a, b, Color(0.0, 0.0, 0.0, 0.5 * fade), LINK_W + 4.0, true)
			draw_line(a, b, Color(FLASH, fade), LINK_W, true)
	_draw_duel(Vector2(view.inventory.size) * cell)
	_draw_steps(int(cell))
	var signed := view.inventory.get_item(int(_sign[0])) if signing() else null
	if signed != null:
		var middle := (Vector2(signed.origin) + Vector2(signed.size()) * 0.5) * cell
		FoeSignLayer.paint(self, Rect2(middle - Vector2.ONE * SIGN_PX * 0.5, Vector2.ONE * SIGN_PX), _sign[1], int(_sign[2]))


#region AV3：两块棋盘各自的内沿朝向战记，动效不越过棋盘。出手和受击可以同时发生。
const GOLD := Color("ffbe51")
const GUARD := Color("6fd9ff")
const HIT := Color("ff6640")
var right_side := false
var _opening := 1.0
var _attack := 1.0
var _hit := 1.0
var _source_uid := 0
var _shield_uid := 0
var _blocked := false


func open_duel() -> void:
	_opening = 0.0
	queue_redraw()


func strike(uid: int) -> void:
	_source_uid = uid
	_attack = 0.0
	queue_redraw()


func receive_hit(blocked: bool, shield_uid: int) -> void:
	_blocked = blocked
	_shield_uid = shield_uid if blocked else 0
	_hit = 0.0
	queue_redraw()


func clear_duel() -> void:
	_opening = 1.0
	_attack = 1.0
	_hit = 1.0
	queue_redraw()


func advance_duel(seconds: float) -> void:
	if _opening >= 1.0 and _attack >= 1.0 and _hit >= 1.0:
		return
	_opening = minf(1.0, _opening + seconds / 0.56)
	_attack = minf(1.0, _attack + seconds / 0.36)
	_hit = minf(1.0, _hit + seconds / 0.31)
	queue_redraw()


func _draw_duel(board: Vector2) -> void:
	var inward := 1.0 if right_side else -1.0
	var edge := Vector2(4.0 if right_side else board.x - 4.0, board.y * 0.5)
	if _opening < 1.0:
		# 进场的两点金光沿上下两道包边相向而行，到内侧收住。
		var phase := ease(_opening, 0.45)
		var fade := 1.0 - _opening * _opening
		for y: float in [5.0, board.y - 5.0]:
			var tip := Vector2(edge.x + inward * (board.x - 10.0) * (1.0 - phase), y)
			var tail := tip + Vector2(inward * minf(132.0, phase * (board.x - 10.0)), 0)
			draw_line(tip, tail, Color(GOLD, 0.35 * fade), 8.0, true)
			draw_line(tip, tail, Color("fff3be", fade), 2.0, true)
			draw_circle(tip, 4.0, Color("fff6d5", fade), true, -1.0, true)
	if _attack < 1.0:
		var fade := 1.0 - _attack * _attack
		_trace_item(_source_uid, GOLD, fade)
		# 双箭头朝向对手。只在内沿上移动，战记和道具本体始终可读。
		for i in 2:
			var tip := edge + Vector2(inward * (16.0 * (1.0 - _attack) + i * 12.0), 0)
			var mark := PackedVector2Array([tip + Vector2(11 * inward, -15), tip, tip + Vector2(11 * inward, 15)])
			draw_polyline(mark, Color("472306", fade), 7.0, true)
			draw_polyline(mark, Color(GOLD, fade), 4.0, true)
			draw_polyline(mark, Color("fff5cb", fade), 1.5, true)
	if _hit < 1.0:
		var tint := GUARD if _blocked else HIT
		var fade := (1.0 - _hit) * (1.0 - _hit)
		_trace_item(_shield_uid, tint, 1.0 - _hit * _hit)
		var reach := Vector2(0, minf(board.y * 0.48, 52.0 + 100.0 * _hit))
		var inset := Vector2(inward * (16.0 + 18.0 * _hit), 0)
		# 受击涟漪向里散开，渐隐到透明，避免整块背包闪屏。
		var clear := Color(tint, 0.0)
		for end: Vector2 in [edge - reach, edge + reach]:
			draw_polygon(PackedVector2Array([end, edge, edge + inset]), PackedColorArray([clear, Color(tint, fade), clear]))
		draw_line(edge - reach * 0.42, edge + reach * 0.42, Color(tint, fade), 6.0, true)
		draw_line(edge - reach * 0.34, edge + reach * 0.34, Color(Color.WHITE, fade), 2.0, true)


## 按实际占格描外轮廓。凹口留空，不画相邻两格之间的缝。
func _trace_item(uid: int, tint: Color, fade: float) -> void:
	if uid <= 0 or is_fallen(uid) or is_thrown(uid):
		return
	var item := view.inventory.get_item(uid)
	if item == null:
		return
	var cells := item.cells()
	var half := InventoryView.CELL * 0.5
	for c in cells:
		var center := (Vector2(item.origin + c) + Vector2(0.5, 0.5)) * InventoryView.CELL
		for direction: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			if cells.has(c + direction):
				continue
			var mid := center + Vector2(direction) * (half - 3.0)
			var span := Vector2(direction).orthogonal() * (half - 1.0)
			draw_line(mid - span, mid + span, Color(tint, fade * 0.32), 8.0, true)
			draw_line(mid - span, mid + span, Color(tint, fade), 4.0, true)
			draw_line(mid - span, mid + span, Color("fff8df", fade), 1.5, true)
#endregion


## 175：法杖第一格左上角的罗马数字（Ⅰ Ⅱ …，和倍速同一套字形）
func _draw_steps(cell: int) -> void:
	if steps.is_empty():
		return
	var font := view.label_font if view.label_font != null else get_theme_default_font()
	for uid in steps:
		var item := view.inventory.get_item(int(uid))
		if item == null or item.cells().is_empty():
			continue
		var at := Vector2(item.origin + item.cells()[0]) * cell + Vector2(4, 16)
		var text := TextTemplate.roman(int(steps[uid]))
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.85))
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.95, 0.75))
