## HINT-01：第一次遇到一样新东西时，旁边的一句话。点一下就没，每个存档只出一次（记在 [member MetaState.coach_seen]）。
##
## 句子是 `data/authoring/coach/first_met.json`，写法同教程（[method CoachOverlay.load_steps]），多一个 `id`，百科页和它不同名的再写 `page`；指着哪里由那一屏给。
## 不压暗、不暂停、不抢焦点。同一时刻最多一句，没轮到的等下一次遇到。设置里能关掉（[member GameSettings.first_hints]）
class_name FirstMetNote
extends PanelContainer

const FILE := &"first_met"
const SEEN := "met_"
const FONT_SIZE := 18
const MAX_WIDTH := 380.0
const GAP := 10.0
const EDGE := 8.0
## 指不着目标时最多等几帧（那一屏还在排版，或者东西已经不在了）
const PATIENCE := 30

static var _current: FirstMetNote = null

## 一行字最宽多少，更长就折行（旁边窄的那一屏收窄些）
var max_width := MAX_WIDTH
var flow: GameFlow = null
## 这一屏有哪几样，要紧的在前：[[id, func() -> Rect2（全局坐标，空 = 现在指不着）], …]
var things: Array = []
## 除了这一屏的键、棋盘和字，还有哪里尽量别压住：func() -> Array[Rect2]
var avoid: Callable = Callable()
## 现在说的是哪一样（空 = 还没开口）
var id: StringName = &""
var _target: Callable = Callable()
var _waited := 0
## 上一回摆的时候目标在哪（没挪就不重摆）
var _at := Rect2()


## 正挂着一句吗
static func showing() -> bool:
	return is_instance_valid(_current) and not _current.is_queued_for_deletion() and _current.id != &""


static func lines() -> Dictionary:
	var out := {}
	for step: Dictionary in CoachOverlay.load_steps(FILE):
		out[StringName(String(step.get("id", "")))] = step
	return out


static func text_of(step: Dictionary) -> String:
	return TextTemplate.strip_bbcode(TextTemplate.render(UiText.pick({"zh": step.get("text", ""), "en": (step.get("texts", {}) as Dictionary).get("en", "")})))


## 这一句讲的东西在百科哪一页：写了 `page` 用它，没写就是同名那页
static func page_of(step: Dictionary) -> String:
	return String(step.get("page", step.get("id", "")))


static func due(p_flow: GameFlow, p_id: StringName) -> bool:
	return p_flow != null and p_flow.meta != null and (p_flow.settings == null or p_flow.settings.first_hints) \
		and not p_flow.meta.coach_seen.has(SEEN + String(p_id))


## 在 [param host] 上说 [param p_things] 里第一样没说过的。都说过、这一屏正挂着一句时返回 null
static func offer(host: Control, p_flow: GameFlow, p_things: Array, p_avoid: Callable = Callable()) -> FirstMetNote:
	var fresh := p_things.filter(func(x: Array) -> bool: return due(p_flow, x[0]))
	if fresh.is_empty() or (host is GameScreen and (host as GameScreen).guiding()):
		return null
	if is_instance_valid(_current) and not _current.is_queued_for_deletion():
		if _current.get_parent() == host:
			return null
		_current.close()     # 上一屏那句已经被盖住了
	var note := FirstMetNote.new()
	note.flow = p_flow
	note.things = fresh
	note.avoid = p_avoid
	_current = note
	host.add_child(note)
	return note


## 一块棋盘上的几样：旧物碎块、研究好了的摆法、乐器、星轨仪。
static func board_things(p_flow: GameFlow, board: GridInventory, view: InventoryView) -> Array:
	var out: Array = []
	if p_flow == null or p_flow.meta == null or board == null or view == null:
		return out
	var ring: ItemInstance = null
	var weapon: ItemInstance = null
	var met := {}     # CODEX-03：扔得出去的、会变样的，各认第一件
	var level := TechService.level(p_flow.meta, Stagger.TECH)
	for it: ItemInstance in board.items():
		if Relics.is_piece(it.def) and out.is_empty():
			out.append([CodexMet.RELIC, item_rect.bind(view, it.uid)])
		if ring == null and it.def.has_tag(Instruments.TAG):
			ring = it
		if not met.has(CodexMet.THROW) and CodexMet.throws(it.def):
			met[CodexMet.THROW] = it.uid
		if not met.has(CodexMet.CHANGE) and ItemChange.TABLE.has(it.def.id):
			met[CodexMet.CHANGE] = it.uid
		if not met.has(CodexMet.OLD_CHARM) and OldCharm.is_dusty(it.def):
			met[CodexMet.OLD_CHARM] = it.uid
		if not met.has(CodexMet.CHARM) and Charms.is_charm(it.def):
			met[CodexMet.CHARM] = it.uid
		if weapon == null and Stagger.action(board, it, level) != null:
			weapon = it
	if ring != null:
		out.append([CodexMet.INSTRUMENT, item_rect.bind(view, ring.uid)])
	for key: StringName in met:
		out.append([key, item_rect.bind(view, met[key])])
	for bag: ItemInstance in board.bags():
		if CodexMet.StarItems.READERS.has(bag.def.id):
			out.append([CodexMet.STAR, item_rect.bind(view, bag.uid)])
			break
	var run := p_flow.run
	if run != null and run.board == board and not StarColumns.reads(run) and StarHint.learned(run):     # STAR-READ-01：碰巧摆成的头一回
		for hit in StarHint.formed(run):
			out.push_front([StarHint.FORMED, item_rect.bind(view, int(hit["uids"][0]))])
	if p_flow.meta.stack_level > 0 and not board.stack_shut and BoardStack.any_pair(board):
		out.append([CodexMet.STACK, rect_of.bind(view)])
	if weapon != null:
		out.append([CodexMet.STAGGER, item_rect.bind(view, weapon.uid)])
	return out


static func rect_of(c: Variant) -> Rect2:
	return (c as Control).get_global_rect() if is_instance_valid(c) and (c as Control).is_visible_in_tree() else Rect2()


static func item_rect(view: Variant, uid: int) -> Rect2:
	if rect_of(view) == Rect2():
		return Rect2()
	var r := (view as InventoryView).item_rect(uid)
	return (view as InventoryView).get_global_transform() * r if r.has_area() else Rect2()


func _init() -> void:
	name = "FirstMetNote"
	theme_type_variation = UiTheme.PANEL_PARCHMENT
	visible = false
	UiTheme.panel_margins(self, UiTheme.PANEL_PARCHMENT, 38, 16, 38, 16)     # 左右是毛边，字母要让开


## 底下那一屏的话：上面开着别的界面时先收起来，关了再接着说
func _covered() -> bool:
	return get_parent().has_method("hint_covered") and bool(get_parent().call("hint_covered"))


func _process(_delta: float) -> void:
	if _covered():
		hide()
		_waited = 0
		return
	if id == &"":
		_waited += 1
		if _waited > 1 and speak():
			_waited = 0
		elif _waited >= PATIENCE:
			close()
		return
	place()
	_waited = 0 if visible else _waited + 1
	if _waited >= PATIENCE:     # 说的那样东西不在眼前了
		close()


## 挑一样指得着的，开口并记下
func speak() -> bool:
	for thing: Array in things:
		if not (thing[1] as Callable).is_valid() or not ((thing[1] as Callable).call() as Rect2).has_area():
			continue
		var step: Dictionary = lines().get(thing[0], {})
		if step.is_empty():
			continue
		id = thing[0]
		_target = thing[1]
		var text := text_of(step)
		var line := UiTheme.make_label(text, FONT_SIZE, UiTheme.INK)
		if line.get_minimum_size().x > max_width:
			line = UiTheme.make_wrapped(text, FONT_SIZE, UiTheme.INK, max_width)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var row_box := UiTheme.hbox(10)
		row_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_box.add_child(line)
		add_child(row_box)
		var page := page_of(step)
		if HoverTip.open_codex.is_valid() and flow.help_page(StringName(page)) != null:
			row_box.add_child(ScrollKey.short(UiText.t("intro.codex"), func() -> void:
				close()
				HoverTip.open_codex.call(page)))
		flow.meta.coach_seen.append(SEEN + String(id))
		flow.save_meta()
		reset_size()
		place()
		return true
	return false


## 贴着目标摆：右、左、上、下里挑压住东西最少的一边，四边都压着就看四个角，再看底下左对齐。目标不见了就先藏起来
func place() -> void:
	var at: Rect2 = _target.call() if _target.is_valid() else Rect2()
	visible = at.has_area() and not _covered()
	if not visible or at == _at:
		return
	_at = at
	var keep: Array[Rect2] = [at]
	keep.append_array(_in_the_way())
	if avoid.is_valid():
		keep.append_array(avoid.call())
	var room := get_viewport_rect().grow(-EDGE)
	var mid := at.get_center() - size * 0.5
	var best := INF
	for p: Vector2 in [Vector2(at.end.x + GAP, mid.y), Vector2(at.position.x - GAP - size.x, mid.y),
			Vector2(mid.x, at.position.y - GAP - size.y), Vector2(mid.x, at.end.y + GAP),
			Vector2(at.position.x - GAP - size.x, at.end.y + GAP), at.end + Vector2.ONE * GAP,
			Vector2(at.position.x - GAP - size.x, at.position.y - GAP - size.y), Vector2(at.end.x + GAP, at.position.y - GAP - size.y),
			Vector2(at.position.x, at.end.y + GAP)]:
		var r := Rect2(p.clamp(room.position, (room.end - size).max(room.position)), size)
		var covered := 0.0
		for k in keep:
			covered += r.intersection(k).get_area()
		if covered < best:
			best = covered
			global_position = r.position


## 这一屏上要点、要看的：键、棋盘、价签、天秤、店主、属性签、字
func _in_the_way() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for kind in ["BaseButton", "InventoryView", "PriceTag", "ShopScale", "NpcBadge", "StatsStrip", "FoldCard", "Label", "RichTextLabel"]:
		for c: Control in get_parent().find_children("*", kind, true, false):
			if c.is_visible_in_tree() and not is_ancestor_of(c):
				out.append(_shown(c))
	return out


## 真看得见的那一块：收起来的横条、滚动框会裁掉一部分
static func _shown(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var up := c.get_parent() as Control
	while up != null and r.has_area():
		if up.clip_contents:
			r = r.intersection(up.get_global_rect())
		up = up.get_parent() as Control
	return r


func _gui_input(event: InputEvent) -> void:
	var b := event as InputEventMouseButton
	if b != null and b.pressed:
		accept_event()
		close()


func close() -> void:
	hide()
	queue_free()
