## 226 批一（作者 16:32「去掉所有界面里的裸露文字」）：全游戏一种「回话」载体 —— 告示层。
## 一句一卷（[NoticeScroll]），顶端栏下方居中往下叠（间距 [constant GAP]），显示 [constant SHOW_SEC] 秒（要紧的 [constant URGENT_SEC] 秒）再收卷；
## 最多 [constant MAX_LINES] 卷；卷满了再来的句子排队（逐条显示，作者 11-30「多条消息同时弹出应该逐条显示」）：
## 排着队时最老的那卷挂满 [constant HURRY_SEC] 秒就收、让下一句顶上来；一句里带换行的拆成几句各占一卷。
## 动效开着时相邻两卷开卷至少隔 [constant STAGGER_SEC] 秒，一齐来的几句一卷一卷地展开。同一句还挂着就只把它的时间重置。不接鼠标。
## [GameDirector] 造一层盖在所有屏之上（[method set_current]）；没有导演（单测里单独造的屏）时由 [method GameScreen.notice_layer] 在屏上自己挂一层。
## 186 的地图提示行、各屏本地的回话行（商店、神坛、科技、仓库、保险箱、铸炉、出售、开局、读档）、腰带飘字都改走这里
class_name NoticeLayer
extends Control

const SHOW_SEC := 3.0
const URGENT_SEC := 5.0
const MAX_LINES := 2
const GAP := 6.0
## 有句子排队时，最老那卷挂满这么久就收（本来 3 秒）
const HURRY_SEC := 1.0
## 动效开着：相邻两卷开卷的最短间隔
const STAGGER_SEC := 0.35
## 排队最多几句，再多丢最老的那句（最近记录里照样有）
const PENDING_MAX := 6
## 卷顶离屏顶（顶端栏下面；没有顶端栏的屏同一处）。235：地图屏上石刻栏的日晷下凸在屏中线上，卷排在它下面（屏的 `notice_top()`）
const TOP := 78.0

static var _current: NoticeLayer = null
## 局内界面布局方案 §10：最近记录 —— 写过的告示按先后记下（只在内存里：读档不复播、换一局清掉），暂停菜单里「最近记录」翻看。
## 只记告示本身（本来就是给玩家看的话），不记开发日志
const HISTORY_MAX := 30
static var _history: Array[Dictionary] = []
## 记录属于哪一局（[method claim_history]：换了一局就清）
static var _history_owner: int = 0

## 动效开不开（宿主按 [method UiMotion.enabled] 设）
var motion := false
## 一卷一条：{"scroll": NoticeScroll, "left": 还剩几秒, "urgent": bool, "age": 挂了几秒}
var _lines: Array[Dictionary] = []
## 排着队还没上卷的：{"text", "urgent", "left"}（老的在前）
var _pending: Array[Dictionary] = []
## 这一卷最多几卷（最近一次 push 的 cap）
var _cap := MAX_LINES
## 上一卷开卷到现在几秒（[constant STAGGER_SEC]）
var _since_open := 1000.0
var _col: VBoxContainer


static func current() -> NoticeLayer:
	return _current if is_instance_valid(_current) else null


static func set_current(layer: NoticeLayer) -> void:
	_current = layer


## 往 [param from] 所在的那一层写一句：导演的那层，没有就找最近的屏自己挂的那层；都没有不写
## （233 复测：卷数上限跟着那一屏走 —— 屏有 `notice_cap()` 就照它）
static func post(from: Node, text: String, urgent: bool = false) -> void:
	var n := from
	while n != null and not n.has_method("notice_layer"):
		n = n.get_parent()
	var layer := current()
	if layer == null:
		layer = n.call("notice_layer") if n != null else null
	if layer != null:
		layer.push(text, urgent, int(n.call("notice_cap")) if n != null and n.has_method("notice_cap") else MAX_LINES,
			float(n.call("notice_beside")) if n != null and n.has_method("notice_beside") else 0.0,
			float(n.call("notice_top")) if n != null and n.has_method("notice_top") else 0.0)


func _init() -> void:
	name = "NoticeLayer"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_col = UiTheme.vbox(int(GAP))
	_col.name = "Scrolls"
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.alignment = BoxContainer.ALIGNMENT_BEGIN
	_col.anchor_left = 0.5
	_col.anchor_right = 0.5
	_col.offset_top = TOP
	_col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(_col)
	set_process(true)


func _exit_tree() -> void:
	if _current == self:
		_current = null


## 写一句（[param urgent] = 要紧：朱红卷、停得久）。[param cap] 是这一次最多留几卷（233 复测：帐篷屏只留一卷，第二卷会压住窗顶的布招牌）；
## [param beside] 不是 0 = 卷不居中、左沿从屏中线往右这么远起排（神坛碑顶正对着卷的位置，v4.02 复测）；
## [param top] > [constant TOP] = 卷顶往下挪到这（235：地图屏让开日晷下凸）
## [param seconds] > 0 = 这一卷停这么久（313：商店头一回的提示，见 [method hold]）
func push(text: String, urgent: bool = false, cap: int = MAX_LINES, beside: float = 0.0, top: float = 0.0, seconds: float = 0.0) -> void:
	if text == "":
		return
	_place(beside, top)
	_cap = maxi(1, cap)
	var left := seconds if seconds > 0.0 else (URGENT_SEC if urgent else SHOW_SEC)
	for part in text.split("\n", false):     # 11-30：一句里几行（神恩一次给的几样）拆开，一行一卷
		var t := part.strip_edges()
		if t != "":
			_enqueue(t, urgent, left)
	_pump()


func _enqueue(text: String, urgent: bool, left: float) -> void:
	remember(text, urgent)
	for l in _lines:
		if (l["scroll"] as NoticeScroll).text == text:
			l["left"] = maxf(float(l["left"]), left)
			return
	for p in _pending:
		if String(p["text"]) == text:
			p["left"] = maxf(float(p["left"]), left)
			return
	_pending.append({"text": text, "urgent": urgent, "left": left})
	while _pending.size() > PENDING_MAX:
		_pending.pop_front()


## 排队的句子能上卷就上；卷满了催最老那卷早点收
func _pump() -> void:
	while _lines.size() > _cap:     # 换到卷数更少的屏：多出来的老卷收掉
		_drop(0)
	while true:
		while not _pending.is_empty() and _lines.size() < _cap and (not motion or _lines.is_empty() or _since_open >= STAGGER_SEC):
			var p: Dictionary = _pending.pop_front()
			_show(String(p["text"]), bool(p["urgent"]), float(p["left"]))
		if _pending.is_empty() or _lines.is_empty() or _lines.size() < _cap:
			return
		var l: Dictionary = _lines[0]
		l["left"] = minf(float(l["left"]), maxf(HURRY_SEC - float(l["age"]), 0.0))
		if float(l["left"]) > 0.0:
			return
		_drop(0)     # 已经挂满 1 秒：当场收，新来的马上顶上（点了就有回话，不用等）


func _show(text: String, urgent: bool, left: float) -> void:
	var s := NoticeScroll.make(text, urgent)
	s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_col.add_child(s)
	_lines.append({"scroll": s, "left": left, "urgent": urgent, "age": 0.0})
	s.open(motion)
	_since_open = 0.0
	visible = true


## §10：记一句（紧挨着的同一句只记一次 —— 同一件事重复提醒不算两条）
static func remember(text: String, urgent: bool = false) -> void:
	if text == "":
		return
	if not _history.is_empty() and String(_history[-1]["text"]) == text:
		return
	_history.append({"text": text, "urgent": urgent})
	while _history.size() > HISTORY_MAX:
		_history.pop_front()


## §10：最近记录，新的在前 `[{"text", "urgent"}]`
static func history() -> Array[Dictionary]:
	var out: Array[Dictionary] = _history.duplicate()
	out.reverse()
	return out


## §10：这些记录归 [param owner_id]（一局的实例号）；换了主人就清空 —— 读档、新开一局都从空的开始
static func claim_history(owner_id: int) -> void:
	if owner_id != _history_owner:
		_history_owner = owner_id
		_history.clear()


## 收掉 [param text] 那一卷（没挂着不做事）
func dismiss(text: String) -> void:
	for i in _pending.size():
		if String(_pending[i]["text"]) == text:
			_pending.remove_at(i)
			return
	for i in _lines.size():
		if (_lines[i]["scroll"] as NoticeScroll).text == text:
			_drop(i)
			return


## 现在挂着的几句（老的在前）
func lines() -> Array[String]:
	var out: Array[String] = []
	for l in _lines:
		out.append((l["scroll"] as NoticeScroll).text)
	return out


## 最新的一句；没有空串
func current_text() -> String:
	return "" if _lines.is_empty() else (_lines[-1]["scroll"] as NoticeScroll).text


func is_urgent() -> bool:
	return not _lines.is_empty() and bool(_lines[-1]["urgent"])


## 现在挂着的卷（测试看）
func scrolls() -> Array[NoticeScroll]:
	var out: Array[NoticeScroll] = []
	for l in _lines:
		out.append(l["scroll"])
	return out


## 走时间（测试直接喂）：到点的收卷
func step(delta: float) -> void:
	_since_open += delta
	var i := 0
	while i < _lines.size():
		_lines[i]["left"] = float(_lines[i]["left"]) - delta
		_lines[i]["age"] = float(_lines[i]["age"]) + delta
		if float(_lines[i]["left"]) <= 0.0:
			_drop(i)
			continue
		i += 1
	_pump()


## 排着队还没上卷的几句（老的在前）
func pending() -> Array[String]:
	var out: Array[String] = []
	for p in _pending:
		out.append(String(p["text"]))
	return out


func _process(delta: float) -> void:
	step(delta)


## 卷顶挪到 [param top]（不到 [constant TOP] 按 TOP）；挂着的卷跟着挪
func set_top(top: float) -> void:
	_col.offset_top = maxf(TOP, top)


## 拿走第 [param i] 卷：收卷完了再释放（关着动效当场释放）
## 收掉全部（UI替换美术 10-22：暂停窗打开时，地图那一屏留着的「挑一个出生点」之类别压在窗上；窗里再说的照常出来）
func clear() -> void:
	_pending.clear()
	for i in range(_lines.size() - 1, -1, -1):
		_drop(i)


func _drop(i: int) -> void:
	var s: NoticeScroll = _lines[i]["scroll"]
	_lines.remove_at(i)
	s.close(motion and s.is_inside_tree(), func():
		if is_instance_valid(s):
			s.queue_free())
	if not motion and is_instance_valid(s) and s.get_parent() == _col:
		_col.remove_child(s)     # 关着动效：立刻离开排版（下一句马上顶上来）


## 卷排在哪：[param beside] = 0 居中；不是 0 = 卷左沿从屏中线往右这么远起排（负 = 中线左边；游戏测试 v4.26：设置页卷排在导出石签右边）
func _place(beside: float, top: float = 0.0) -> void:
	set_top(top)
	_col.grow_horizontal = Control.GROW_DIRECTION_END if beside != 0.0 else Control.GROW_DIRECTION_BOTH
	_col.offset_left = beside
	_col.offset_right = beside
