## MOD-264 宝箱长按、松手回退与离开资格：不靠画面也能驱动的开锁输入与进度服务。里面就是原 [LockHold]（按下 / 松手 / 推进 / 能不能走
## 一行不改），外面照宝箱屏的规矩管两路输入（鼠标、确认键都松了才算松手）、走满后把原开箱入口调且只调一次、离开前先问能不能走。
## 不重做 MOD-123 的开箱资格与抽奖（交回的就是原 GameFlow.open_chest / NodeEvents.open_chest）；进度不存档，离开再开从零来。
class_name Mod264Hold
extends RefCounted

const NAMES := ["idle", "holding", "releasing", "unlocked"]

var hold: LockHold = null
var node: MapNode = null
## 原开箱入口：func(node) -> bool
var opener: Callable = Callable()
var cfg: Mod264Config = null
var by_mouse := false
var by_key := false
## 原 unlocked 信号响了几次
var signals := 0
## 交给原开箱入口几次、那次的结果
var handed := 0
var open_result: Variant = null
## 走满那一步多出来、被原 advance 丢掉的秒数（大步长跨终点）
var overshoot := 0.0
var left := false
var now := 0.0
var events: Array = []     # [{t, what, state, progress}]


## 照宝箱屏的取法建一个：时长与回退倍速从本局规则读（没有局 = 原默认 1 秒、2 倍）
static func for_node(run: RunState, p_node: MapNode, p_opener: Callable, p_cfg: Mod264Config = null) -> Mod264Hold:
	var seconds := 1.0
	var decay := 2.0
	if run != null and run.events != null:
		seconds = run.events.chest_hold_seconds(p_node)
		decay = run.events.chest_rules().release_decay
	return Mod264Hold.new(seconds, decay, p_node, p_opener, p_cfg)


func _init(seconds: float = 1.0, decay: float = 2.0, p_node: MapNode = null, p_opener: Callable = Callable(), p_cfg: Mod264Config = null) -> void:
	hold = LockHold.new(seconds, decay)
	node = p_node
	opener = p_opener
	cfg = p_cfg
	hold.unlocked.connect(func() -> void: signals += 1)


## 按下（[param key] = 确认键，否则鼠标）。已开、已离开不理；重复按下只记一路
func press(key: bool = false) -> bool:
	if left or _opened():
		return false
	if key:
		by_key = true
	else:
		by_mouse = true
	var changed := hold.press()
	_log("press_key" if key else "press_mouse")
	return changed


## 松手：两路都松了才真松（原 release）
func release(key: bool = false) -> bool:
	if left:
		return false
	if key:
		by_key = false
	else:
		by_mouse = false
	if by_key or by_mouse:
		_log("release_one")
		return false
	var changed := hold.release()
	_log("release")
	return changed


## 推进 [param delta] 秒（原 advance）。刚走满：两路输入清掉，原开箱入口调一次。返回这一步是不是刚走满
func step(delta: float) -> bool:
	if left or handed > 0:
		return false
	var before := hold.progress
	var holding := hold.is_holding()
	now += delta
	var done := hold.advance(delta)
	if done:
		if holding:
			overshoot = maxf(0.0, delta - (1.0 - before) * hold.hold_seconds)
		by_mouse = false
		by_key = false
		_log("unlocked")
		handed += 1
		open_result = opener.call(node) if opener.is_valid() else null
		_log("handed")
	return done


## 照固定帧长连推 [param seconds] 秒（低帧率 = 帧长大）。返回走满那一帧的下标，没满 -1
func run_for(seconds: float, frame: float) -> int:
	var n := ceili(seconds / maxf(frame, 0.0001))
	for i in n:
		if step(minf(frame, seconds - frame * i)):
			return i
	return -1


## 离开：原 can_leave（按着的时候不能走）且没在开 / 没开过。走了以后这个服务就停了（再来要新建一个，从零开始）
func leave() -> bool:
	if left or _opened() or not hold.can_leave():
		_log("leave_refused")
		return false
	left = true
	_log("left")
	return true


func can_leave() -> bool:
	return not left and not _opened() and hold.can_leave()


func _opened() -> bool:
	return hold.state == LockHold.State.UNLOCKED or handed > 0


## 现在的样子：{state, progress, can_leave, mouse, key, signals, handed, open_result, overshoot, left, hint}
func look() -> Dictionary:
	return {"state": NAMES[hold.state], "progress": hold.progress, "can_leave": can_leave(), "mouse": by_mouse, "key": by_key,
		"signals": signals, "handed": handed, "open_result": open_result, "overshoot": overshoot, "left": left, "hint": hint()}


## 提示（开关关 / 非布尔 = 空，只停这一行字；按满与只开一次照旧）
func hint() -> String:
	if cfg != null and cfg.why() != "":
		return ""
	return "%s %d%%" % [NAMES[hold.state], roundi(hold.progress * 100.0)]


## 对账：信号至多一次、交回至多一次、两者相等；开了以后进度满；离开过就没开
func check() -> Array:
	var bad: Array = []
	if signals > 1:
		bad.append("解锁信号响了 %d 次" % signals)
	if handed > 1:
		bad.append("交回原开箱入口 %d 次" % handed)
	if signals != handed:
		bad.append("信号 %d 次、交回 %d 次" % [signals, handed])
	if handed > 0 and hold.progress < 1.0:
		bad.append("开了但进度 %.2f" % hold.progress)
	if left and handed > 0:
		bad.append("离开了又开了")
	return bad


func _log(what: String) -> void:
	events.append({"t": now, "what": what, "state": NAMES[hold.state], "progress": hold.progress})
