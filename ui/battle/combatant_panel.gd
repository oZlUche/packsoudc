## 一方战斗单位的面板：资源条 + 增益层数 + 飘字。
## 087（作者定）：增益 / 减益画成一排**图标**，鼠标停上去发 [signal buff_hovered]，回放层开悬浮窗写具体效果。
## 175 补 5.5：图标走 [EffectIcons]（28×28，不画方格底和外框，层数在右下角）；缺图和被动条目照旧画名字的第一个字。
##
## [b]它只认日志喂进来的数值，不认识 [CombatantRuntime]。[/b]
## 回放是「照着一串事件重演」，不是「盯着一个活的模拟对象」——
## 这样同一套面板既能放回放，也能将来放录像、放别人的战斗。
class_name CombatantPanel
extends Control

const BAR_H := 18
const BAR_GAP := 6
## 175 补 5.5：一排格子的高 = 图标的边长（缺图的首字格也这么高，一排才齐）
const CHIP_H := 28
const PAD := 12
## 103：系统效果（鏖战、衰竭）的配色
const SYSTEM_COLOR := Color("e0b45c")

## 资源条的显示顺序。没列出的排在后面，按字典序 —— 顺序稳定，界面才不会乱跳。
##
## 106（作者定）：**护甲不在这里** —— 它不画成独立的一条，而是生命条外侧的一圈粗白框
## （长度 = 护甲 / 生命上限，护甲顶得住几成血一眼看得出），见 [method armor_frame_ratio]
const ORDER := ["hp", "stamina", "mana"]
## 护甲的资源键：不画条，画框
const ARMOR_KEY := "armor"
## 那圈框的粗细（px）
const FRAME_W := 3.0
## 157：挨打抖动（像素、秒）与 buff 上身弹出（从几倍、秒）
const SHAKE_PX := 3.0
const SHAKE_SEC := 0.1
const POP_FROM := 0.6
const POP_SEC := 0.12

## 铜面板三屏（UI替换美术 battle_stats v2 `battle_bars` + bronze3，作者 2026-10-21）：[member bronze] 时没有黑底，
## 条和状态小标直接压在斗技场图上 —— 生命在上、耐力在下（隔 [constant ART_BAR_GAP]），左头一枚火漆，槽 + 九宫填充 + 护甲盖在生命上；
## 字浅色深描边写在槽里；每个状态小标垫一块小嵌槽（[constant SLOT_SIZE]），层数浅字写在槽里；「▸ 武器名」那行删了（226 批一：出手的物品自己会闪）
const ART_DIR := "stats_strip/"
const ART_BAR_H := 26.0
const ART_BAR_GAP := 10.0
const ART_TROUGH_X := 30.0
const ART_RIGHT := 10.0
const ART_SLICE := 8.0
const ART_SEAL_SCALE := 0.72
const ART_SEAL_AT := Vector2(14, 13)
const ART_TEXT := Color("fbf2de")
const ART_OUTLINE := Color("2a1a10")
const ART_TEXT_SIZE := 17
const ART_TEXT_OUTLINE := 5
const SLOT_SIZE := Vector2(34, 30)
const SLOT_ART := "bronze/tag_inlay"
## 嵌槽图里看得见的那段（上下各 8 透明）与九宫边
const SLOT_REGION := Rect2(0, 8, 90, 42)
const SLOT_MARGIN := 10.0
const ART_FILL := {"hp": "bar_fill_hp", "stamina": "bar_fill_vigor"}
const ART_SEAL := {"hp": "seal_hp", "stamina": "seal_vigor"}

signal buff_hovered(buff_id: String, at: Vector2)
signal buff_unhovered

var display_name: String = ""
## 铜面板三屏的画法（进树之前设）
var bronze := false
## 顶上画不画名字那一行（作者 2026-10-13：战斗屏有名牌了，这行去掉；回放浏览器没名牌照画）
var show_title: bool = true:
	set(v):
		show_title = v
		queue_redraw()
var label_font: Font
## buff id → 定义（画图标用名字的第一个字、悬浮窗写效果）。103：来自 [member BattleResult.buffs] —— 上过身的都在
var buff_defs: Dictionary = {}
## 103：这一方的常驻加成（[PassiveNote]）：灰底、不随事件变，排在最后。图标 id 是 `passive:<下标>`
var passives: Array = []
const PASSIVE_PREFIX := "passive:"
## 103：标准轴的格（4.3）：`axis:<轴>`，值是内容层的带符号层数；加时的「鏖战 ×n」格是 OVERTIME_CHIP
const AXIS_PREFIX := "axis:"
const OVERTIME_CHIP := "system:overtime"
## 153（作者定）：常驻的「格挡 N」格 —— N = 生效的那层（几面盾取最高）+ 加固 / 破绽（轴内容层 + 身上 buff 带的）。
## 格挡轴不另画一格，并进这一格；悬浮窗列各层与修正
const BLOCK_CHIP := "system:block"
## 153：开战快照里的格挡层 `[{uid, id, value（取整后）}]`，从高到低
var block_layers: Array = []
## P07-L1-20：马库斯协防这一刻的结果（开战快照的 `block_pick`；定点）。空 = 原规则
var block_pick: Dictionary = {}
## 格挡轴的内容层（[method set_axis] 收进来，不另画格）
var _block_axis: int = 0
## 现在画着的图标：[Rect2, id]
var _chips: Array = []
## 166 补充二：图标那一排的顶（面板内；上一次画的）
var _chip_y: float = 0.0
var _hover_id: String = ""

## key -> [current, max]。
##
## [b]单位是取整后的显示值，不是定点。[/b] 两个来源的单位本来不一致 ——
## 快照（ResourcePool.snapshot）已经取过整，而事件载荷是定点 ——
## 换算统一在 [BattleView] 那一层做完，面板这里只管画。
## 混着用的后果是血条显示 0 / 0 却画成满格，而且只在其中一条路径上出现。
var _resources: Dictionary = {}
## buff id -> 层数
var _stacks: Dictionary = {}
## 388：不挂进效果栏的状态（有日月盘时的【白昼】【黑夜】）
var hidden_ids: Array[String] = []
## 175 补充四：buff id -> 保底层数（凝毒 / 冻疮；status_stacked 的 guard 键）
var guards: Dictionary = {}
## 185（作者 2026-10-17 16:24）：限时状态的计时 —— id → {"end": 到期时刻（回放秒）, "total": 这一轮的总长}；图标上画计时环、悬浮窗写还剩几秒
var timers: Dictionary = {}
## 回放时刻（[method set_now]）
var now: float = 0.0
## 计时环：粗细；底下垫一圈半透明黑（浅沙地上也看得见）
const TIMER_RING_W := 2.0
const TIMER_RING_UNDER := Color(0, 0, 0, 0.45)
## buff id -> 第几个上身的（103：各组内按上身先后排）
var _arrival: Dictionary = {}
var _arrivals: int = 0
var _dead: bool = false

## uid -> 显示名。日志里只有 uid，名字是表现层的事。
var item_names: Dictionary = {}
## 157：回放的两种反馈的计数（测试看：跳转时一次都不该有）
var shakes: int = 0
var pops: int = 0
var _shake_x: float = 0.0
var _shake_tw: Tween = null
var _pop_id: String = ""
var _pop_t: float = 1.0
var _pop_tw: Tween = null


func _ready() -> void:
	custom_minimum_size = Vector2(320, 110 if bronze else 190)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	var mm := event as InputEventMouseMotion
	if mm == null:
		return
	var over := chip_at(mm.position)
	if over == _hover_id:
		return
	_hover_id = over
	if over == "":
		buff_unhovered.emit()
	else:
		buff_hovered.emit(over, global_position + mm.position)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _hover_id != "":
		_hover_id = ""
		buff_unhovered.emit()


## 166 补充二：buff 图标那一排（面板内坐标，战斗教程指它）—— 有图标 = 它们的包围盒；还没有 = 那一排该在的位置，一格高
func chips_rect() -> Rect2:
	if _chips.is_empty():
		return Rect2(PAD, _chip_y, maxf(0.0, size.x - PAD * 2), CHIP_H)
	var r: Rect2 = _chips[0][0]
	for c in _chips:
		r = r.merge(c[0] as Rect2)
	return r


## KEYS-01：每枚图标一处，停上去出说明
func key_spots() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for c in _chips:
		out.append(c[0])
	return out


## 这个位置（面板内坐标）压着哪个 buff 的图标；没有空串
func chip_at(local: Vector2) -> String:
	for c in _chips:
		if (c[0] as Rect2).has_point(local):
			return String(c[1])
	return ""


## 缺图时格子上写的字：名字的第一个字
func icon_of(id: String) -> String:
	if id == OVERTIME_CHIP:
		return UiText.t("battle.overtime").substr(0, 1)
	if id == BLOCK_CHIP:
		return UiText.t("battle.block").substr(0, 1)
	if id.begins_with(AXIS_PREFIX):
		return StatAxes.name_of(axis_of(id), int(_stacks.get(id, 0))).substr(0, 1)
	var note := passive_of(id)
	if note != null:
		return note.name.substr(0, 1)
	var def: BuffDef = buff_defs.get(StringName(id), null)
	var name_ := Names.of(def) if def != null and Names.of(def) != "" else id
	return name_.substr(0, 1)


func stacks() -> Dictionary:
	return _stacks


## 轴格的轴 id；不是轴格空
static func axis_of(id: String) -> StringName:
	return StringName(id.substr(AXIS_PREFIX.length())) if id.begins_with(AXIS_PREFIX) else &""


## 图标 id 是常驻格的话给那条 [PassiveNote]，否则 null
func passive_of(id: String) -> PassiveNote:
	if not id.begins_with(PASSIVE_PREFIX):
		return null
	var i := int(id.substr(PASSIVE_PREFIX.length()))
	return passives[i] as PassiveNote if i >= 0 and i < passives.size() else null


## 103：栏里的顺序 —— 系统 → 减益 → 增益（各组内按上身先后），最后是常驻
func ordered_ids() -> Array:
	var ids: Array = _stacks.keys()
	ids.sort_custom(func(a, b):
		var ga := _group_of(String(a))
		var gb := _group_of(String(b))
		if ga != gb:
			return ga < gb
		return int(_arrival.get(a, 0)) < int(_arrival.get(b, 0)))
	for i in passives.size():
		ids.append(PASSIVE_PREFIX + str(i))
	return ids


func _group_of(id: String) -> int:
	if id == OVERTIME_CHIP:
		return 0
	if id == BLOCK_CHIP:
		return 1 if block_value() < 0 else 2
	if id.begins_with(AXIS_PREFIX):
		return 1 if is_bad_axis(id) else 2
	var note := passive_of(id)
	if note != null:     # 常驻的轴格（开战带进来的层数）跟轴格一样按符号分增益 / 减益着色
		return 1 if EffectIcons.passive_is_bad(note) else 2
	var def: BuffDef = buff_defs.get(StringName(id), null)
	if def == null:
		return 2
	if def.system:
		return 0
	return 1 if def.is_debuff else 2


## 轴格是不是减益：受到伤害轴正层是坏事（易伤），别的轴负层是坏事
func is_bad_axis(id: String) -> bool:
	var v := int(_stacks.get(id, 0))
	return v > 0 if axis_of(id) == StatAxes.DAMAGE_TAKEN else v < 0


## 首字格上的字 + 层数（缺图时画它）。不可叠层的不画 ×1（103）；常驻格的层数是阶 / 档位，一律画；轴格画 ×|层数|
func chip_text(id: String) -> String:
	var n := chip_count(id)
	if n == "":
		return icon_of(id)
	return "%s %s" % [icon_of(id), n] if id == BLOCK_CHIP else "%s ×%s" % [icon_of(id), n]


## 格子的层数（图标格画在右下角）；不可叠层的空
func chip_count(id: String) -> String:
	if id == BLOCK_CHIP:
		return str(block_value())
	if id.begins_with(AXIS_PREFIX):
		return str(absi(int(_stacks.get(id, 0))))
	if passive_of(id) != null:
		return str(passive_of(id).stacks)
	var def: BuffDef = buff_defs.get(StringName(id), null)
	if def != null and not def.is_stackable():
		return ""
	return str(int(_stacks.get(id, 0)))


## 175 补 5.5：这一格的图标（保底的中毒 / 流血换彩色成品）；没有 null
func icon_texture(id: String) -> Texture2D:
	var note := passive_of(id)
	if note != null:     # 常驻格：轴格用轴的图、信仰格用神的徽记，别的照旧首字
		return EffectIcons.of_passive(note)
	return EffectIcons.of(id, int(_stacks.get(id, 0)), int(guards.get(id, 0)))


#region 由回放驱动
func reset(snapshot: Dictionary) -> void:
	clear_impacts()
	_resources.clear()
	_stacks.clear()
	guards.clear()
	timers.clear()
	now = 0.0
	_arrival.clear()
	_arrivals = 0
	_dead = false
	var res: Dictionary = snapshot.get("resources", {})
	for key in res:
		var pair: Array = res[key]
		_resources[String(key)] = [int(pair[0]), int(pair[1])]
	block_layers.clear()
	for l in snapshot.get("block_layers", []):
		block_layers.append({"uid": int(l["uid"]), "id": String(l["id"]), "value": StatMath.to_int(int(l["value"]))})
	block_pick = (snapshot.get("block_pick", {}) as Dictionary).duplicate(true)     # P07-L1-20
	_block_axis = 0
	_refresh_block()
	queue_redraw()


## 某条资源的上限（没有 = 0）；231 铜章看「大伤」用
func resource_max(key: String) -> int:
	return int((_resources.get(key, [0, 0]) as Array)[1])


func set_resource(key: String, current: int, maximum: int) -> void:
	_resources[key] = [current, maximum]
	queue_redraw()


func set_stacks(buff: String, p_stacks: int) -> void:
	_set_chip(buff, p_stacks, p_stacks > 0)
	if buff != BLOCK_CHIP:
		_refresh_block()     # buff 可能带格挡轴（弹开、标记）
	queue_redraw()


func _set_chip(id: String, p_stacks: int, present: bool) -> void:
	if present and hidden_ids.has(id):
		return     # 388：日月盘显示着的【白昼】【黑夜】不进栏
	if not present:
		_stacks.erase(id)
		_arrival.erase(id)
		guards.erase(id)
		timers.erase(id)
	else:
		if not _stacks.has(id):
			_arrivals += 1
			_arrival[id] = _arrivals
		_stacks[id] = p_stacks


## 185 补充一：一条 status_stacked（回放时刻 [param at]）带来的计时 —— 载荷的 `expires_at`（定点，-1 永续）与 `seconds_left`（按层计时）。
## 老回放存档没有这两个键：当永续（不画环、不写时间）
func note_stacked(id: String, payload: Dictionary, at: float) -> void:
	var def: BuffDef = buff_defs.get(StringName(id), null)
	if def == null:
		return
	var left := int(payload.get("seconds_left", 0))
	var expires := int(payload.get("expires_at", -1))
	if def.seconds_per_stack > 0 and def.is_stackable() and left > 0:
		timers[id] = {"end": at + float(left), "total": -1.0}     # 按层计时：写还剩几秒，不画环（层数在掉就是它的计时）
	elif expires >= 0 and def.duration_sec > 0.0:
		timers[id] = {"end": StatMath.to_float(expires), "total": def.duration_sec}
	elif payload.has("expires_at"):
		timers.erase(id)


## 还剩几秒；不限时的 -1
func time_left(id: String) -> float:
	if not timers.has(id):
		return -1.0
	return maxf(0.0, float(timers[id]["end"]) - now)


## 计时环剩几成（满 = 刚上身；不限时与按层计时的 -1）
func time_ratio(id: String) -> float:
	if not timers.has(id):
		return -1.0
	var total := float(timers[id]["total"])
	return clampf(time_left(id) / total, 0.0, 1.0) if total > 0.0 else -1.0


func set_now(t: float) -> void:
	now = t
	if not timers.is_empty():
		queue_redraw()


## 103：标准轴的内容层（带符号）。0 就收起这一格
func set_axis(axis: String, p_stacks: int) -> void:
	if StringName(axis) == StatAxes.BLOCK:     # 153：并进格挡格
		_block_axis = p_stacks
		_refresh_block()
		queue_redraw()
		return
	_set_chip(AXIS_PREFIX + axis, p_stacks, p_stacks != 0)
	queue_redraw()


## 103：加时叠了几次（「鏖战 ×n」格，说明受到伤害轴系统层的来源）
func set_overtime(count: int) -> void:
	set_stacks(OVERTIME_CHIP, count)


func axis_value(axis: StringName) -> int:
	if axis == StatAxes.BLOCK:
		return _block_axis
	return int(_stacks.get(AXIS_PREFIX + String(axis), 0))


## 153：身上 buff 带的格挡轴层数（弹开 +8、标记 −3 ……）
func block_carried() -> int:
	var n := 0
	for id in _stacks:
		var def: BuffDef = buff_defs.get(StringName(id), null)
		if def != null and not def.axes.is_empty():
			n += def.axis_stacks_per(StatAxes.BLOCK) * int(_stacks[id])
	return n


## 153：生效的那层（最高；没有层 = 0）
func block_layer() -> int:
	if not block_pick.is_empty():
		return maxi(0, StatMath.to_int(int(block_pick.get("value", 0))))     # P07-L1-20：协防的盾组与独立来源取高
	return maxi(0, int(block_layers[0]["value"])) if not block_layers.is_empty() else 0


## 现在的格挡 = 生效层 + 加固 / 破绽（轴的内容层 + buff 带的；系统层内容里没有人给）
func block_value() -> int:
	return block_layer() + _block_axis + block_carried()


## 有层或有修正就画「格挡 N」格（N 可以是 0 或负数：负是破绽）
func _refresh_block() -> void:
	_set_chip(BLOCK_CHIP, block_value(), not block_layers.is_empty() or _block_axis != 0 or block_carried() != 0)


func mark_dead() -> void:
	_dead = true
	queue_redraw()


## 157：挨打 —— 整块面板左右抖 3 像素、0.1 秒（[param time_scale] 是倍速给的缩短系数）。新的一下打断上一下，不叠加
func shake(time_scale: float = 1.0) -> void:
	shakes += 1
	if not is_inside_tree():
		return
	if _shake_tw != null and _shake_tw.is_valid():
		_shake_tw.kill()
	_shake_tw = create_tween()
	_shake_tw.tween_method(_set_shake, 0.0, 1.0, SHAKE_SEC * time_scale)


func _set_shake(p: float) -> void:
	_shake_x = 0.0 if p >= 1.0 else SHAKE_PX * sin(p * TAU * 2.0) * (1.0 - p)
	queue_redraw()


## 157：buff 上身（首层）—— 那一格从 0.6 倍弹到原大，0.12 秒
func pop(id: String, time_scale: float = 1.0) -> void:
	pops += 1
	if not is_inside_tree():
		return
	if _pop_tw != null and _pop_tw.is_valid():
		_pop_tw.kill()
	_pop_id = id
	_pop_tw = create_tween()
	_pop_tw.tween_method(_set_pop, 0.0, 1.0, POP_SEC * time_scale)


func _set_pop(p: float) -> void:
	_pop_t = p
	queue_redraw()


## 339：飘字的时长按回放倍速缩短（[param time_scale] = 1 / 倍速），有下限，再短就看不清
## 作者 11-28：伤害字停得再久些，四倍速下也至少 0.5 秒 —— 一倍 1.2 秒、下限 0.6 秒（2 倍起都是 0.6）
const POPUP_SEC := 1.2
const POPUP_MIN_SEC := 0.6
const POPUP_FADE_AT := 0.25 / 0.9
const REACTION_SEC := 1.2
const REACTION_MIN_SEC := 0.5
## 作者 11-28：反应名不总在同一处；12-05：还是挤在一起 —— 左右可散满整块面板，上下以三成高处为中心错开这么多
const REACTION_JITTER := Vector2(150, 40)
## 12-05：同时冒出几条时，抽几个候选位置，挑离场上还在飘的反应名最远的那个（尽量不叠）
const REACTION_TRIES := 24
var _reaction_labels: Array[Label] = []
## 339：暴击出现时先放大再弹回
const CRIT_PUNCH := 1.3
const CRIT_PUNCH_SEC := 0.12
const GRADIENT_SHADER := preload("res://ui/battle/popup_gradient.gdshader")
## 339：场上还在飘的字的补间（回放停住时一起停）
var _popup_tweens: Array[Tween] = []
var _popups_paused := false


## 飘字。伤害为正、治疗为负，颜色按伤害类型。
## 339：暴击仍是类型色，靠大一号、描边加粗、出现时放大一下来分；[param mix] 是反应的两种元素色（有两种才用渐变）
func popup(amount: int, type: StringName, heal: bool = false, crit: bool = false, time_scale: float = 1.0, mix: Array = []) -> Label:
	var l := Label.new()
	l.text = ("+%d" % amount) if heal else ("-%d" % amount)
	var color := UiPalette.HEAL if heal else UiPalette.damage_color(type)
	# 104：暴击的飘字大一号；339：描边细一层，暴击两倍
	l.label_settings = _popup_settings(UiTheme.sz((28 if crit else 20) if amount >= 10 else (22 if crit else 16)), color, UiTheme.OUTLINE_SIZE * (2 if crit else 1))
	l.set_meta(&"exempt_bare_text", "effect")     # 226 守门：战斗飘字是画面效果，不是一行字
	l.position = Vector2(
		PAD + randf_range(0.0, size.x - PAD * 2 - 40), size.y * 0.45 + randf_range(-8.0, 8.0)
	)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.reset_size()
	if not heal:
		_apply_gradient(l, mix)
	if crit and not heal:
		_add_crit_mark(l)

	var span := maxf(POPUP_MIN_SEC, POPUP_SEC * time_scale)
	var tw := _track(create_tween())
	l.set_meta(&"tween", tw)
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 42.0, span)
	tw.tween_property(l, "modulate:a", 0.0, span * (1.0 - POPUP_FADE_AT)).set_delay(span * POPUP_FADE_AT)
	if crit:
		var half := CRIT_PUNCH_SEC * minf(1.0, time_scale) * 0.5
		l.pivot_offset = l.size * 0.5
		tw.tween_property(l, "scale", Vector2.ONE * CRIT_PUNCH, half)
		tw.tween_property(l, "scale", Vector2.ONE, half).set_delay(half)
	tw.chain().tween_callback(l.queue_free)
	return l


## 175：反应弹字 —— 反应名、描边（170 的描边）；比伤害飘字大一号、停得久一点，从面板中线往上飘
## 339：两种元素色从左到右渐变（[param mix]），没有两种色就用 [param color]
func popup_text(text: String, color: Color, time_scale: float = 1.0, mix: Array = []) -> Label:
	var l := Label.new()
	l.text = text
	l.label_settings = _popup_settings(UiTheme.sz(26), color, UiTheme.OUTLINE_SIZE * 3)
	l.set_meta(&"exempt_bare_text", "effect")     # 226 守门：战斗飘字是画面效果，不是一行字
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.reset_size()
	l.position = _reaction_spot(l.size)
	_reaction_labels.append(l)
	_apply_gradient(l, mix)
	var span := maxf(REACTION_MIN_SEC, REACTION_SEC * time_scale)
	var tw := _track(create_tween())
	l.set_meta(&"tween", tw)     # 309：回放停住时，反应讲解指着的这条字跟着停
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 36.0, span)
	tw.tween_property(l, "modulate:a", 0.0, span * 0.6).set_delay(span * 0.4)
	tw.chain().tween_callback(l.queue_free)
	return l


## 反应名放哪：在范围里抽 [constant REACTION_TRIES] 个点，不压住还在飘的反应名的优先，其中取最远的（左上角坐标）
func _reaction_spot(box: Vector2) -> Vector2:
	var live: Array[Vector2] = []
	var boxes: Array[Rect2] = []
	var kept: Array[Label] = []
	for o in _reaction_labels:
		if is_instance_valid(o) and not o.is_queued_for_deletion():
			kept.append(o)
			live.append(o.position + o.size * 0.5)
			boxes.append(Rect2(o.position, o.size))
	_reaction_labels = kept
	var lo := Vector2(PAD, maxf(0.0, size.y * 0.3 - REACTION_JITTER.y))
	var hi := Vector2(maxf(PAD, size.x - PAD - box.x), maxf(lo.y, size.y * 0.3 + REACTION_JITTER.y))
	lo.x = maxf(lo.x, size.x * 0.5 - box.x * 0.5 - REACTION_JITTER.x)
	hi.x = maxf(lo.x, minf(hi.x, size.x * 0.5 - box.x * 0.5 + REACTION_JITTER.x))
	var best := Vector2(randf_range(lo.x, hi.x), randf_range(lo.y, hi.y))
	if live.is_empty():
		return best
	# 12-14：先看框压不压住还在飘的字，不压的优先；都压（面板太挤）才退回按远近挑
	var best_d := -1.0
	var best_clear := false
	for i in REACTION_TRIES:
		var p := best if i == 0 else Vector2(randf_range(lo.x, hi.x), randf_range(lo.y, hi.y))
		var clear := true
		for r in boxes:
			if Rect2(p, box).intersects(r):
				clear = false
				break
		if best_clear and not clear:
			continue
		var c := p + box * 0.5
		var d := INF
		for o in live:
			var gap := (c - o) / Vector2(maxf(1.0, box.x), maxf(1.0, box.y))     # 按字的宽高算远近（横着长）
			d = minf(d, gap.length())
		if (clear and not best_clear) or d > best_d:
			best_d = d
			best = p
			best_clear = clear
	return best


## 339：回放停住 / 接着放时，场上所有飘字一起停 / 接着飘
func pause_popups(paused: bool) -> void:
	_popups_paused = paused
	var live: Array[Tween] = []
	for tw in _popup_tweens:
		if tw != null and tw.is_valid():
			if paused:
				tw.pause()
			else:
				tw.play()
			live.append(tw)
	_popup_tweens = live


func popups_paused() -> bool:
	return _popups_paused


func _track(tw: Tween) -> Tween:
	_popup_tweens.append(tw)
	if _popups_paused:
		tw.pause()
	return tw


## 121 特例：飘字的字号、颜色、描边按数大小 / 类型 / 暴击变，画布那一类 —— 用 LabelSettings，不走主题覆写
static func _popup_settings(font_size: int, color: Color, outline: int) -> LabelSettings:
	var ls := LabelSettings.new()
	ls.font = UiPalette.cjk_font()
	ls.font_size = font_size
	ls.font_color = color
	ls.outline_size = outline
	ls.outline_color = UiTheme.OUTLINE_COLOR
	return ls


## 339 样张 2C（作者 2026-11-20）：暴击末尾的「!」单独一小段，染暴击金；数字仍是类型色。
## 是数字那条字的子节点：跟着飘、淡出、放大，不吃渐变（材质不往下传）
static func _add_crit_mark(l: Label) -> void:
	var mark := Label.new()
	mark.name = "CritMark"
	mark.text = "!"
	var ls := l.label_settings.duplicate() as LabelSettings
	ls.font_color = UiPalette.CRIT
	mark.label_settings = ls
	mark.set_meta(&"exempt_bare_text", "effect")     # 226 守门：战斗飘字是画面效果，不是一行字
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_child(mark)
	mark.reset_size()
	mark.position = Vector2(l.size.x, 0.0)


## 339：有两种色才挂渐变（字改成白色，着色器按横向位置乘上两色之间的颜色）；否则不动，保持单色
static func _apply_gradient(l: Label, mix: Array) -> void:
	if mix.size() < 2 or GRADIENT_SHADER == null:
		return
	var m := ShaderMaterial.new()
	m.shader = GRADIENT_SHADER
	m.set_shader_parameter(&"color_a", mix[0])
	m.set_shader_parameter(&"color_b", mix[1])
	m.set_shader_parameter(&"width", maxf(1.0, l.size.x))
	l.material = m
	l.label_settings.font_color = Color.WHITE
#endregion


func _ordered_keys() -> Array:
	var known: Array = []
	var rest: Array = []
	for key in _resources:
		if ORDER.has(key):
			known.append(key)
		else:
			rest.append(key)
	known.sort_custom(func(a, b): return ORDER.find(a) < ORDER.find(b))
	rest.sort()
	known.append_array(rest)
	return known


func _draw() -> void:
	draw_set_transform(Vector2(_shake_x, 0.0))     # 157：挨打的抖动
	if not bronze:
		draw_rect(Rect2(Vector2.ZERO, size), UiPalette.PANEL)
		draw_rect(Rect2(Vector2.ZERO, size), UiPalette.LINE, false, 1.0)
	if label_font == null:
		return

	var y := 0.0 if bronze else float(PAD)
	if show_title:
		var title := display_name + (UiText.t("battle.fallen_tag") if _dead else "")
		draw_string(
			label_font, Vector2(PAD, y + 14), title,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
			UiPalette.DIM if _dead else UiPalette.FG
		)
		y += 26

	for key in _ordered_keys():
		if key == ARMOR_KEY:
			continue     # 106：护甲画在生命条外面，不占一条
		var pair: Array = _resources[key]
		var cur: int = pair[0]
		var cap: int = pair[1]
		if cap <= 0:
			continue
		if bronze:
			_draw_art_bar(key, cur, cap, y)
			y += ART_BAR_H + ART_BAR_GAP
			continue
		_draw_bar(key, cur, cap, y)
		if key == "hp":
			_draw_armor_frame(y)
		y += BAR_H + BAR_GAP

	_layout_chips(y)
	for chip in _chips:
		var rect: Rect2 = chip[0]
		var id: String = chip[1]
		var def: BuffDef = buff_defs.get(StringName(id), null)
		var tex := icon_texture(id)
		var text := chip_text(id)
		var drawn := rect
		var k := 1.0
		if id == _pop_id and _pop_t < 1.0:     # 157：刚上身的那一格从小弹到原大
			k = lerpf(POP_FROM, 1.0, _pop_t)
			drawn = Rect2(rect.get_center() - rect.size * k * 0.5, rect.size * k)
		var group := _group_of(id)
		if bronze:
			_draw_slot(drawn)
			if tex != null:
				drawn = Rect2(drawn.position + Vector2(1, 1) * k, Vector2(EffectIcons.SIZE, EffectIcons.SIZE) * k * 0.9)
		if tex != null:
			_draw_icon_chip(id, def, group, tex, drawn, k)
		else:
			_draw_text_chip(id, group, text, drawn, k)
		_draw_timer_ring(id, drawn, EffectIcons.tint_of(id, def, group))
	_draw_impacts()


#region AV2：受击一侧的三种短促反馈。固定占用条槽右侧，避开左端读数和下方状态栏。
# 同类覆盖，异类并排；只记三段进度，不为连击创建节点或独立时钟。
var _crit_t := 1.0
var _block_t := 1.0
var _reaction_t := 1.0
var _elements: Array[Color] = []


func impact_crit() -> void:
	_crit_t = 0.0
	queue_redraw()


func impact_block() -> void:
	_block_t = 0.0
	queue_redraw()


func impact_reaction(colors: Array[Color]) -> void:
	if colors.size() >= 2:
		_elements = colors
		_reaction_t = 0.0
		queue_redraw()


func clear_impacts() -> void:
	_crit_t = 1.0
	_block_t = 1.0
	_reaction_t = 1.0
	queue_redraw()


func advance_impacts(seconds: float) -> void:
	if _crit_t >= 1.0 and _block_t >= 1.0 and _reaction_t >= 1.0:
		return
	_crit_t = minf(1.0, _crit_t + seconds / 0.34)
	_block_t = minf(1.0, _block_t + seconds / 0.38)
	_reaction_t = minf(1.0, _reaction_t + seconds / 0.48)
	queue_redraw()


func _draw_impacts() -> void:
	var end := Vector2(size.x - ART_RIGHT, ART_BAR_H + ART_BAR_GAP * 0.5 + (26.0 if show_title else 0.0))
	if _crit_t < 1.0:
		_draw_slash(end - Vector2(87, 0), _crit_t)
	if _block_t < 1.0:
		_draw_guard(end - Vector2(29, 0), _block_t)
	if _reaction_t < 1.0:
		_draw_orbit(end - Vector2(145, 0), _reaction_t)


func _draw_slash(at: Vector2, t: float) -> void:
	var alpha := 1.0 - t * t
	var blade := Vector2(22, -20)
	var tip := at + blade * ease(minf(t * 3.5, 1.0), 0.35)
	var tail := at + blade * (2.0 * t * t - 1.0)
	draw_line(tail, tip, Color("502410", alpha), 8.0, true)
	draw_line(tail, tip, Color("ffac36", alpha), 5.0, true)
	draw_line(tail, tip, Color("fff7cb", alpha), 2.0, true)
	# 两束金屑向切线两边散开，再随重力落下。
	for i in 8:
		var ray := Vector2.from_angle(0.35 + i * TAU / 8.0)
		var p := at + ray * (5.0 + (14.0 + (i % 3) * 3.0) * t) + Vector2(0, 9.0 * t * t)
		draw_line(p, p + ray * (1.0 - t) * 9.0, Color("ffe790", alpha), 2.0, true)


func _draw_guard(at: Vector2, t: float) -> void:
	var alpha := 1.0 - t * t
	var rim := PackedVector2Array()
	for offset in [Vector2(0, -16), Vector2(14, -11), Vector2(12, 4), Vector2(7, 12), Vector2(0, 17), Vector2(-7, 12), Vector2(-12, 4), Vector2(-14, -11)]:
		rim.append(at + offset)
	draw_colored_polygon(rim, Color("173550", alpha))
	draw_colored_polygon(PackedVector2Array([rim[0], rim[1], rim[2], rim[3], rim[4]]), Color("347fa1", alpha))
	rim.append(rim[0])
	draw_polyline(rim, Color("bdf8ff", alpha), 2.0, true)
	draw_line(at + Vector2(0, -10), at + Vector2(0, 10), Color("ffecb3", alpha), 2.0, true)
	for angle in [0.0, PI]:
		draw_arc(at, 17.0 + t * 10.0, angle - 0.8, angle + 0.8, 16, Color("83ddff", alpha), 2.0, true)


func _draw_orbit(at: Vector2, t: float) -> void:
	var alpha := 1.0 - t * t
	var radius := 10.0 + 14.0 * ease(t, 0.35)
	for i in 2:
		var angle := PI * i + t * 3.8
		var tip := at + Vector2.from_angle(angle) * radius
		draw_arc(at, radius, angle - 2.5, angle, 24, Color("291b1c", alpha), 7.0, true)
		draw_arc(at, radius, angle - 2.5, angle, 24, Color(_elements[i], alpha), 4.0, true)
		draw_circle(tip, 4.5, Color(_elements[i], alpha), true, -1.0, true)
		draw_circle(tip, 2.5, Color("fff8e4", alpha), true, -1.0, true)
#endregion


## 图标格的矩形（不画）：从 y 往下排，排满一行换行；[member _chips] = [rect, id]
func _layout_chips(y: float) -> void:
	_chips.clear()
	_chip_y = y + 4
	if _stacks.is_empty() and passives.is_empty():
		return
	y += 4
	var left := ART_TROUGH_X if bronze else float(PAD)
	var x := left
	var row_h := SLOT_SIZE.y if bronze else float(CHIP_H)
	for id in ordered_ids():
		var tex := icon_texture(String(id))
		var w := EffectIcons.SIZE if tex != null else label_font.get_string_size(chip_text(String(id)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 14
		if bronze:
			w = maxf(w, SLOT_SIZE.x) if tex == null else SLOT_SIZE.x
		if x + w > size.x - PAD:
			x = left
			y += row_h + 4
		_chips.append([Rect2(x, y, w, row_h), String(id)])
		x += w + 6


## 测试用：不画，只把图标格排出来（和 [method _draw] 同一套）
func layout_chips() -> void:
	if label_font == null:
		return
	var y := 0.0 if bronze else float(PAD)
	if show_title:
		y += 26
	for key in _ordered_keys():
		if key == ARMOR_KEY or int((_resources[key] as Array)[1]) <= 0:
			continue
		y += float(ART_BAR_H + ART_BAR_GAP) if bronze else float(BAR_H + BAR_GAP)
	_layout_chips(y)


## 175 补 5.5：图标格 —— 单色图按 [method EffectIcons.tint_of] 着色（保底的彩色成品用白），层数描边画在右下角；悬停时垫一层淡底
func _draw_icon_chip(id: String, def: BuffDef, group: int, tex: Texture2D, drawn: Rect2, k: float) -> void:
	var stacks_ := int(_stacks.get(id, 0))
	var tint := EffectIcons.tint_of(id, def, group)
	if id == _hover_id:
		draw_rect(drawn, Color(tint, 0.22))
	var guard_art := EffectIcons.is_guard_art(id, stacks_, int(guards.get(id, 0))) or EffectIcons.passive_full_color(passive_of(id))
	draw_texture_rect(tex, drawn, false, Color.WHITE if guard_art else tint)
	var n := chip_count(id)
	if n == "":
		return
	var px := maxi(6, roundi(12 * k))
	if bronze:     # 层数写在嵌槽右下角，浅字深描边
		var slot_at := Vector2(drawn.position.x - k, drawn.position.y - k + SLOT_SIZE.y * k - 3.0 * k)
		draw_string_outline(UiPalette.cjk_font_bold(), slot_at, n, HORIZONTAL_ALIGNMENT_RIGHT, SLOT_SIZE.x * k - 3.0 * k, px, 3, ART_OUTLINE)
		draw_string(UiPalette.cjk_font_bold(), slot_at, n, HORIZONTAL_ALIGNMENT_RIGHT, SLOT_SIZE.x * k - 3.0 * k, px, ART_TEXT)
		return
	var at := Vector2(drawn.position.x, drawn.end.y - 1.0)
	draw_string_outline(label_font, at, n, HORIZONTAL_ALIGNMENT_RIGHT, drawn.size.x, px, 3, UiPalette.BG)
	draw_string(label_font, at, n, HORIZONTAL_ALIGNMENT_RIGHT, drawn.size.x, px, UiPalette.FG)


## 185 补充一：限时状态图标外缘的计时环 —— 从十二点起顺时针，画剩下的那一段，颜色跟图标
func _draw_timer_ring(id: String, drawn: Rect2, color: Color) -> void:
	var r := time_ratio(id)
	if r <= 0.0:
		return
	var radius := maxf(drawn.size.x, drawn.size.y) * 0.5 + 1.0
	var c := drawn.get_center()
	var steps := maxi(8, roundi(48 * r))
	draw_arc(c, radius, -PI * 0.5, -PI * 0.5 + TAU * r, steps, TIMER_RING_UNDER, TIMER_RING_W + 2.0, true)
	draw_arc(c, radius, -PI * 0.5, -PI * 0.5 + TAU * r, steps, color, TIMER_RING_W, true)


## 缺图的首字格（103 的四种配色：系统琥珀、减益红、增益蓝、常驻灰）
func _draw_text_chip(id: String, group: int, text: String, drawn: Rect2, k: float) -> void:
	var line := UiPalette.ARMOR
	if passive_of(id) != null:
		line = UiPalette.DIM
	elif group == 0:
		line = SYSTEM_COLOR
	elif group == 1:
		line = UiPalette.HP
	draw_rect(drawn, Color(line, 0.3))
	draw_rect(drawn, line, false, 1.0 if id != _hover_id else 2.0)
	draw_string(
		label_font, Vector2(drawn.position.x + 7.0 * k, drawn.position.y + (CHIP_H * 0.5 + 4.0) * k), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(6, roundi(12 * k)), UiPalette.FG
	)


## 现在的护甲值（显示值；没有就 0）
func armor_value() -> int:
	var pair: Array = _resources.get(ARMOR_KEY, [0, 0])
	return int(pair[0])


## 106：护甲框占生命条的几成 —— `护甲 / 生命上限`，护甲 ≥ 上限时 1（整条框满）。
## 生命上限为 0 的假人返回 0，不画框
func armor_frame_ratio() -> float:
	var hp: Array = _resources.get("hp", [0, 0])
	var cap := int(hp[1])
	if cap <= 0 or armor_value() <= 0:
		return 0.0
	return clampf(float(armor_value()) / float(cap), 0.0, 1.0)


## 106（作者定）：生命条外侧的一圈粗白框，长度 = [method armor_frame_ratio] × 条宽。
## 只盖一部分时画成开口的框：上、下、左三边到那个长度为止，右端一道竖边收口
func _draw_armor_frame(y: float) -> void:
	var ratio := armor_frame_ratio()
	if ratio <= 0.0:
		return
	var w := size.x - PAD * 2
	var half := FRAME_W * 0.5
	var left := PAD - half
	var top := y - half
	var bottom := y + BAR_H + half
	var right := left + (w + FRAME_W) * ratio
	var c := UiPalette.ARMOR_FRAME
	draw_line(Vector2(left, top), Vector2(right, top), c, FRAME_W)
	draw_line(Vector2(left, bottom), Vector2(right, bottom), c, FRAME_W)
	draw_line(Vector2(left, top), Vector2(left, bottom), c, FRAME_W)
	draw_line(Vector2(right, top), Vector2(right, bottom), c, FRAME_W)


func _draw_bar(key: String, current: int, maximum: int, y: float) -> void:
	var w := size.x - PAD * 2
	var ratio := clampf(float(current) / float(maxi(1, maximum)), 0.0, 1.0)

	draw_rect(Rect2(PAD, y, w, BAR_H), UiPalette.BG)
	if ratio > 0.0:
		draw_rect(Rect2(PAD, y, w * ratio, BAR_H), UiPalette.resource_color(key))
	draw_rect(Rect2(PAD, y, w, BAR_H), UiPalette.LINE, false, 1.0)

	var text := "%s  %d / %d" % [Glossary.resource_name(StringName(key)), current, maximum]     # 221 F4（架构设计）：条上写资源名，中英一处来源
	if key == "hp" and armor_value() > 0:
		text += UiText.t("battle.armor_on_bar") % armor_value()     # 106：护甲的数写在生命条上，框只说明它顶得住几成
	draw_string(
		label_font, Vector2(PAD + 6, y + BAR_H - 4), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiPalette.FG
	)


## 铜面板：一条资源（槽、填充、护甲、火漆、字），见 battle_stats v2 `battle_bars`
func _draw_art_bar(key: String, current: int, maximum: int, y: float) -> void:
	var trough := Rect2(ART_TROUGH_X, y, maxf(0.0, size.x - ART_TROUGH_X - ART_RIGHT), ART_BAR_H)
	var inner := trough.size.x - 4.0
	var ratio := clampf(float(current) / float(maxi(1, maximum)), 0.0, 1.0)
	_hslice(UiTheme.art_cached(ART_DIR + "bar_trough"), trough)
	var fill := UiTheme.art_cached(ART_DIR + String(ART_FILL.get(key, "bar_fill_vigor")))
	var tint := Color.WHITE if ART_FILL.has(key) else UiPalette.resource_color(key)
	if ratio > 0.0:
		_hslice(fill, Rect2(trough.position + Vector2(2, 2), Vector2(inner * ratio, ART_BAR_H - 4.0)), tint)
	var text := "%d / %d" % [current, maximum]     # 作者 19:09：火漆已经说明是哪条，不再写「生命 / 耐力」
	if key == "hp":
		var hp_cap := maxi(1, maximum)
		var armor := armor_value()
		if armor > 0:
			_hslice(UiTheme.art_cached(ART_DIR + "bar_armor"), Rect2(trough.position + Vector2(2, 2), Vector2(inner * clampf(float(armor) / float(hp_cap), 0.0, 1.0), ART_BAR_H - 4.0)))     # 作者 10-22：护甲只看这层条，条上不再写「甲 N」
	var seal := UiTheme.art_cached(ART_DIR + String(ART_SEAL.get(key, "")))
	if seal != null:
		var side := seal.get_size() * ART_SEAL_SCALE
		draw_texture_rect(seal, Rect2((Vector2(0, y) + ART_SEAL_AT - side * 0.5).floor(), side), false)
	var font := UiPalette.cjk_font_bold()
	var at := Vector2(trough.position.x + 12.0, y + ART_BAR_H * 0.5 + 6.0)
	# 复测 v3.79：14 号细描边在红 / 橙填充上看不清 —— 17 号、描边 5
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, ART_TEXT_SIZE, ART_TEXT_OUTLINE, ART_OUTLINE)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, ART_TEXT_SIZE, ART_TEXT)


## 横向三段切（左右各 [constant ART_SLICE]，中段拉）；比两头还窄时两头按比例缩
func _hslice(tex: Texture2D, r: Rect2, p_modulate: Color = Color.WHITE) -> void:
	if tex == null or r.size.x <= 0.0:
		return
	var ts := tex.get_size()
	var cap := minf(ART_SLICE, r.size.x * 0.5)
	draw_texture_rect_region(tex, Rect2(r.position, Vector2(cap, r.size.y)), Rect2(0, 0, ART_SLICE, ts.y), p_modulate)
	if r.size.x > cap * 2.0:
		draw_texture_rect_region(tex, Rect2(r.position + Vector2(cap, 0), Vector2(r.size.x - cap * 2.0, r.size.y)), Rect2(ART_SLICE, 0, ts.x - ART_SLICE * 2.0, ts.y), p_modulate)
	draw_texture_rect_region(tex, Rect2(r.end.x - cap, r.position.y, cap, r.size.y), Rect2(ts.x - ART_SLICE, 0, ART_SLICE, ts.y), p_modulate)


## 铜面板：状态小标底下那块小嵌槽（`tag_inlay` 看得见的那段，九宫缩到 [constant SLOT_SIZE]）
func _draw_slot(r: Rect2) -> void:
	var tex := UiTheme.art_cached(SLOT_ART)
	if tex == null:
		return
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.region_rect = SLOT_REGION
	sb.set_texture_margin_all(SLOT_MARGIN)
	draw_style_box(sb, r)
