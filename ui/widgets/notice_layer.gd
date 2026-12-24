## 226 批一（作者 16:32「去掉所有界面里的裸露文字」）：全游戏一种「回话」载体 —— 告示层。
## 顶端栏下方居中往下叠，不接鼠标。[GameDirector] 造一层盖在所有屏之上（[method set_current]）；
## 没有导演（单测里单独造的屏）时由 [method GameScreen.notice_layer] 在屏上自己挂一层。
##
## NOTICE-01（docs/plans/2026-12-24-less-at-once.md 第二节）：自己冒出来的字分两档，要玩家选的走各自的窗：
## - **要你知道的**（[method tell]）：一张卷轴（[NoticeScroll]），同一时刻最多一条，停 [constant SHOW_SEC] 秒（要紧的 [constant URGENT_SEC] 秒）。
##   其余排队，最多排 [constant QUEUE_MAX] 条，要紧的排前面；再多的合成一条「还有 N 件」，点开看。
## - **顺便说说的**（[method mention]）和对玩家这一下的**回话**（[method push]）：卷轴下面一行小纸签，新的顶掉旧的。
##   一齐来的几句（一句里带换行的也拆开）一句一句地换，不丢。
## 有窗等着玩家选、或正在战斗时（[method hold_while]）只出回话，别的等完了再出。前两种同一句一趟最多出 [constant SAME_MAX] 次。
## 说过的都进最近记录（暂停菜单、回放簿里翻）
class_name NoticeLayer
extends Control

enum Kind { REPLY, ASIDE, KNOW }

const SHOW_SEC := 3.0
const URGENT_SEC := 5.0
const MAX_LINES := 2
const GAP := 6.0
## 小纸签后面还有话等着时，挂满这么久就换下一句
const HURRY_SEC := 1.0
## 后面还有要你知道的在排队时，前一条至少挂这么久
const KNOW_HURRY_SEC := 2.0
## 要你知道的最多排几条，再多的合成一条
const QUEUE_MAX := 2
## 同一句（不算回话）一趟最多出几次；再往后只进最近记录
const SAME_MAX := 2
## 小纸签最多等几句，再多丢最老的那句（最近记录里照样有）
const PENDING_MAX := 6
## 卷顶离屏顶（顶端栏下面；没有顶端栏的屏同一处）。235：地图屏上石刻栏的日晷下凸在屏中线上，卷排在它下面（屏的 `notice_top()`）
const TOP := 78.0
const MERGED_WIDTH := 420.0

static var _current: NoticeLayer = null
## 局内界面布局方案 §10：最近记录 —— 写过的告示按先后记下（只在内存里：读档不复播、换一局清掉），暂停菜单里「最近记录」翻看。
## 只记告示本身（本来就是给玩家看的话），不记开发日志。满了先丢最老的回话
const HISTORY_MAX := 30
static var _history: Array[Dictionary] = []
## 记录属于哪一局（[method claim_history]：换了一局就清）
static var _history_owner: int = 0
## 这一趟每一句出过几次
static var _told: Dictionary = {}

## 动效开不开（宿主按 [method UiMotion.enabled] 设）
var motion := false
## 挂着的那条要你知道的 / 那张小纸签（没有 = 空）：{"text", "urgent", "left" 还剩几秒, "sec" 一共挂几秒, "kind", "nth" 第几句, "age" 挂了几秒, "scroll"}
var _know: Dictionary = {}
var _row: Dictionary = {}
## 等着的（老的在前；要你知道的里要紧的在前）
var _know_wait: Array[Dictionary] = []
var _row_wait: Array[Dictionary] = []
## 排不下、合成一条的那几句
var _more: Array[String] = []
## 挂着的是那条「还有 N 件」时，里面的几句
var _merged: Array[String] = []
var _merged_paper: PanelContainer = null
## 在场时只出回话的那些：等玩家选的窗、战斗屏
var _holders: Array = []
## 有要你知道的挂着时让一让的纸签（第一次提示）：节点 → 本来看不看得见
var _yielding: Array = []
## 这一层最多几行（最近一次的 cap；1 = 两种不同时挂）
var _cap := MAX_LINES
var _nth := 0
var _col: VBoxContainer


static func current() -> NoticeLayer:
	return _current if is_instance_valid(_current) else null


static func set_current(layer: NoticeLayer) -> void:
	_current = layer


## 往 [param from] 所在的那一层写一句回话：导演的那层，没有就找最近的屏自己挂的那层；都没有不写
## （233 复测：卷数上限跟着那一屏走 —— 屏有 `notice_cap()` 就照它）
static func post(from: Node, text: String, urgent: bool = false, kind: Kind = Kind.REPLY) -> void:
	var n := from
	while n != null and not n.has_method("notice_layer"):
		n = n.get_parent()
	var layer := current()
	if layer == null:
		layer = n.call("notice_layer") if n != null else null
	if layer != null:
		layer.seat(int(n.call("notice_cap")) if n != null and n.has_method("notice_cap") else MAX_LINES,
			float(n.call("notice_beside")) if n != null and n.has_method("notice_beside") else 0.0,
			float(n.call("notice_top")) if n != null and n.has_method("notice_top") else 0.0)
		layer.add(kind, text, urgent)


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


## 回一句玩家刚做的事（[param urgent] = 做不成：朱红字、停得久）。随时都出。[param cap] 是这一屏最多留几行（233 复测：帐篷屏只留一行，第二行会压住窗顶的布招牌）；
## [param beside] 不是 0 = 卷不居中、左沿从屏中线往右这么远起排（神坛碑顶正对着卷的位置，v4.02 复测）；
## [param top] > [constant TOP] = 卷顶往下挪到这（235：地图屏让开日晷下凸）
## [param seconds] > 0 = 停这么久（313：商店头一回的提示）
func push(text: String, urgent: bool = false, cap: int = MAX_LINES, beside: float = 0.0, top: float = 0.0, seconds: float = 0.0) -> void:
	seat(cap, beside, top)
	add(Kind.REPLY, text, urgent, seconds)


## 要你知道的一条
func tell(text: String, urgent: bool = false) -> void:
	add(Kind.KNOW, text, urgent)


## 顺便说一句
func mention(text: String) -> void:
	add(Kind.ASIDE, text)


## 这一屏留几行、排在哪
func seat(cap: int = MAX_LINES, beside: float = 0.0, top: float = 0.0) -> void:
	_cap = maxi(1, cap)
	_place(beside, top)


func add(kind: Kind, text: String, urgent: bool = false, seconds: float = 0.0) -> void:
	for part in text.split("\n", false):     # 11-30：一句里几行（神恩一次给的几样）拆开
		var t := part.strip_edges()
		if t != "":
			_enqueue({"text": t, "urgent": urgent, "kind": kind, "left": seconds if seconds > 0.0 else (URGENT_SEC if urgent else SHOW_SEC)})
	_pump()


func _enqueue(e: Dictionary) -> void:
	var text := String(e["text"])
	remember(text, bool(e["urgent"]), int(e["kind"]))
	_nth += 1
	for old: Dictionary in _all():
		if old["text"] == text:     # 同一句还在：只把它的时间续上
			old["left"] = maxf(float(old["left"]), float(e["left"]))
			old["nth"] = _nth
			return
	if _more.has(text) or _merged.has(text):
		return
	if e["kind"] != Kind.REPLY:
		if int(_told.get(text, 0)) >= SAME_MAX:
			return
		_told[text] = int(_told.get(text, 0)) + 1
	e["nth"] = _nth
	e["sec"] = e["left"]
	if e["kind"] != Kind.KNOW:
		var at_ := _row_wait.size()
		while e["kind"] == Kind.REPLY and at_ > 0 and _row_wait[at_ - 1]["kind"] == Kind.ASIDE:     # 回话排在顺便说说的前面
			at_ -= 1
		var cut: bool = e["kind"] == Kind.REPLY and at_ == 0 and _row.get("kind", Kind.REPLY) == Kind.ASIDE
		e["behind"] = not cut and (at_ > 0 or (not _row.is_empty() and _row["age"] == 0.0))     # 和前一句一齐来的：让前一句挂满 HURRY_SEC
		_row_wait.insert(at_, e)
		if cut:     # 顺便说说的先让开；还没看过一眼的回头再说
			if float(_row["age"]) < HURRY_SEC:
				_row["behind"] = true
				_row_wait.insert(1, _row)
			_drop_row()
		while _row_wait.size() > PENDING_MAX:
			_row_wait.pop_front()
		return
	var at := _know_wait.size()
	while bool(e["urgent"]) and at > 0 and not bool(_know_wait[at - 1]["urgent"]):
		at -= 1
	_know_wait.insert(at, e)


## 该上的上、该换的换
func _pump() -> void:
	var held := holding()
	if held and not _know.is_empty() and _merged_paper == null:     # 要选的窗开了、开打了：先收着，完了从头再说
		if _merged.is_empty():
			var back := _know
			back["left"] = back["sec"]
			_know_wait.push_front(back)
		else:
			_more.append_array(_merged)
		_drop_know()
	# 小纸签：新的一句来了，旧的看过一眼就让
	var next := _next_row(held)
	if next >= 0 and not _row.is_empty() and float(_row["age"]) >= (HURRY_SEC if _row_wait[next]["behind"] else 0.0):
		_drop_row()
	if next >= 0 and _row.is_empty():
		_row = _row_wait.pop_at(next)
		_show(_row, true)
	if not held:
		if not _know.is_empty() and float(_know["age"]) >= KNOW_HURRY_SEC and _merged_paper == null and not (_know_wait.is_empty() and _more.is_empty()):
			_drop_know()
		if _know.is_empty() and (_cap > 1 or _row.is_empty()):
			if not _know_wait.is_empty():
				_know = _know_wait.pop_front()
				_show(_know, false)
			elif not _more.is_empty():
				_show_more()
		for e in _know_wait.slice(QUEUE_MAX):
			_more.append(String(e["text"]))
		_know_wait = _know_wait.slice(0, QUEUE_MAX)
	if _cap == 1 and not _row.is_empty() and not _know.is_empty() and _merged_paper == null:     # 只放得下一行：先回玩家的话
		if _merged.is_empty():
			_know_wait.push_front(_know)
		else:
			_more.append_array(_merged)
		_drop_know()
	_give_way()


## 下一张小纸签是第几句（没有 -1）；[param held] 时只挑回话
func _next_row(held: bool) -> int:
	for i in _row_wait.size():
		if not held or _row_wait[i]["kind"] == Kind.REPLY:
			return i
	return -1


func _show(e: Dictionary, small: bool) -> void:
	var s := NoticeScroll.make(String(e["text"]), bool(e["urgent"]), small)
	s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_col.add_child(s)
	if not small:
		_col.move_child(s, 0)
	e["scroll"] = s
	e["age"] = 0.0
	s.open(motion)
	visible = true


## 排不下的合成一条；只有一句就直接说那一句
func _show_more() -> void:
	if _more.size() == 1:
		_know = {"text": _more[0], "urgent": false, "kind": Kind.KNOW, "left": SHOW_SEC, "sec": SHOW_SEC, "nth": _nth}
		_more.clear()
		_show(_know, false)
		return
	_merged = _more.duplicate()
	_more.clear()
	_know = {"text": UiText.t("notice.more") % _merged.size(), "urgent": false, "kind": Kind.KNOW, "left": URGENT_SEC, "sec": URGENT_SEC, "nth": _nth}
	_show(_know, false)
	var s := _know["scroll"] as NoticeScroll
	s.mouse_filter = Control.MOUSE_FILTER_STOP
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	s.gui_input.connect(func(event: InputEvent) -> void:
		var b := event as InputEventMouseButton
		if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT:
			s.accept_event()
			open_merged())


## 点开「还有 N 件」：下面铺开一张纸，一行一句；再点一下收起
func open_merged() -> void:
	if _merged.is_empty():
		return
	if _merged_paper != null:
		_drop_know()
		_pump()
		return
	_merged_paper = UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 32, 12, 32, 12)
	_merged_paper.name = "MergedPaper"
	_merged_paper.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_merged_paper.gui_input.connect(func(event: InputEvent) -> void:
		var b := event as InputEventMouseButton
		if b != null and b.pressed:
			_merged_paper.accept_event()
			open_merged())
	var col := UiTheme.vbox(6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_merged_paper.add_child(col)
	for text in _merged:
		var line := UiTheme.make_wrapped(text, 16, UiTheme.INK, MERGED_WIDTH)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(line)
	_col.add_child(_merged_paper)
	_col.move_child(_merged_paper, 1)


## 「还有 N 件」里的几句（没挂着 = 空）
func merged() -> Array[String]:
	return _merged.duplicate()


## [param who] 还在、还看得见时只出回话：等玩家选的窗、战斗屏
func hold_while(who: CanvasItem) -> void:
	if not _holders.has(who):
		_holders.append(who)
	_pump()


func holding() -> bool:
	_holders = _holders.filter(func(w: Variant) -> bool: return is_instance_valid(w) and not (w as Node).is_queued_for_deletion())
	return _holders.any(func(w: CanvasItem) -> bool: return w.is_visible_in_tree())


## 有要你知道的挂着、等着吗（第一次提示等它说完）
func busy() -> bool:
	return not holding() and not (_know.is_empty() and _know_wait.is_empty() and _more.is_empty())


## [param paper]（第一次提示的纸签）在要你知道的挂着时先藏起来，说完再露出来
func yield_to_news(paper: Control) -> void:
	_yielding.append(paper)
	_give_way()


func _give_way() -> void:
	if _yielding.is_empty():
		return
	_yielding = _yielding.filter(func(p: Variant) -> bool: return is_instance_valid(p) and not (p as Node).is_queued_for_deletion())
	for p: Control in _yielding:
		p.visible = not busy()


## §10：记一句（紧挨着的同一句只记一次 —— 同一件事重复提醒不算两条）
static func remember(text: String, urgent: bool = false, kind: Kind = Kind.KNOW) -> void:
	if text == "":
		return
	if not _history.is_empty() and String(_history[-1]["text"]) == text:
		return
	_history.append({"text": text, "urgent": urgent, "kind": kind})
	if _history.size() > HISTORY_MAX:
		var oldest := 0
		for i in _history.size() - 1:
			if _history[i]["kind"] == Kind.REPLY:
				oldest = i
				break
		_history.remove_at(oldest)


## §10：最近记录，新的在前 `[{"text", "urgent", "kind"}]`
static func history() -> Array[Dictionary]:
	var out: Array[Dictionary] = _history.duplicate()
	out.reverse()
	return out


## §10：这些记录归 [param owner_id]（一局的实例号）；换了主人就清空 —— 读档、新开一局都从空的开始
static func claim_history(owner_id: int) -> void:
	if owner_id != _history_owner:
		_history_owner = owner_id
		_history.clear()
		_told.clear()


## 收掉 [param text] 那一句（没有不做事）
func dismiss(text: String) -> void:
	for wait: Array[Dictionary] in [_know_wait, _row_wait]:
		for i in wait.size():
			if wait[i]["text"] == text:
				wait.remove_at(i)
				return
	if _row.get("text", "") == text:
		_drop_row()
	elif _know.get("text", "") == text:
		_drop_know()
	_pump()


## 现在挂着的几句（要你知道的在前）
func lines() -> Array[String]:
	var out: Array[String] = []
	for e: Dictionary in [_know, _row]:
		if not e.is_empty():
			out.append(String(e["text"]))
	return out


func _all() -> Array:
	return [_know, _row].filter(func(e: Dictionary) -> bool: return not e.is_empty()) + _know_wait + _row_wait


## 最新说的一句（可能还在等）；没有空串
func current_text() -> String:
	return String(_newest().get("text", ""))


func is_urgent() -> bool:
	return bool(_newest().get("urgent", false))


func _newest() -> Dictionary:
	var out := {}
	for e: Dictionary in _all():
		if out.is_empty() or int(e["nth"]) > int(out["nth"]):
			out = e
	return out


## 现在挂着的卷（测试看）
func scrolls() -> Array[NoticeScroll]:
	var out: Array[NoticeScroll] = []
	for e: Dictionary in [_know, _row]:
		if not e.is_empty():
			out.append(e["scroll"])
	return out


## 走时间（测试直接喂）：到点的收
func step(delta: float) -> void:
	for e: Dictionary in [_know, _row]:
		if not e.is_empty():
			e["left"] = float(e["left"]) - delta
			e["age"] = float(e["age"]) + delta
	if not _row.is_empty() and float(_row["left"]) <= 0.0:
		_drop_row()
	if not _know.is_empty() and float(_know["left"]) <= 0.0 and _merged_paper == null and not _hovered():
		_drop_know()
	_pump()


## 鼠标正停在「还有 N 件」上：先不收
func _hovered() -> bool:
	var s := _know["scroll"] as NoticeScroll
	return not _merged.is_empty() and s.is_inside_tree() and s.get_global_rect().has_point(s.get_global_mouse_position())


## 还没挂上来的几句（要你知道的在前）
func pending() -> Array[String]:
	var out: Array[String] = []
	for e: Dictionary in _know_wait + _row_wait:
		out.append(String(e["text"]))
	return out


## 排不下、要合成一条的几句
func overflow() -> Array[String]:
	return _more.duplicate()


func _process(delta: float) -> void:
	step(delta)


## 卷顶挪到 [param top]（不到 [constant TOP] 按 TOP）；挂着的卷跟着挪
func set_top(top: float) -> void:
	_col.offset_top = maxf(TOP, top)


## 只收回话和顺便说说的：换页签、开暂停窗，上一页的「买不了」不跟过去；要你知道的照样等着
func clear_replies() -> void:
	_row_wait.clear()
	_drop_row()
	_pump()


## 收掉全部
func clear() -> void:
	_know_wait.clear()
	_row_wait.clear()
	_more.clear()
	_drop_row()
	_drop_know()
	_give_way()


func _drop_row() -> void:
	_close(_row)
	_row = {}


func _drop_know() -> void:
	_close(_know)
	_know = {}
	_merged.clear()
	if _merged_paper != null:
		_col.remove_child(_merged_paper)
		_merged_paper.queue_free()
		_merged_paper = null


## 收卷完了再释放（关着动效当场释放）
func _close(e: Dictionary) -> void:
	if e.is_empty():
		return
	var s: NoticeScroll = e["scroll"]
	e.erase("scroll")
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.close(motion and s.is_inside_tree(), func():
		if is_instance_valid(s):
			s.queue_free())
	if s.get_parent() != _col:
		return
	if motion and s.is_inside_tree():
		s.reparent(self)     # 收卷的时候不占行，下一句不用往下跳
		move_child(s, 0)     # 垫在下一句后面
	else:
		_col.remove_child(s)


## 卷排在哪：[param beside] = 0 居中；不是 0 = 卷左沿从屏中线往右这么远起排（负 = 中线左边；游戏测试 v4.26：设置页卷排在导出石签右边）
func _place(beside: float, top: float = 0.0) -> void:
	set_top(top)
	_col.grow_horizontal = Control.GROW_DIRECTION_END if beside != 0.0 else Control.GROW_DIRECTION_BOTH
	_col.offset_left = beside
	_col.offset_right = beside
