## 铸炉屏（175 第三批，作者定；补充二：铸炉在休息点里，从休息屏的「铸炉」一栏或站在休息点上「重新打开」进来）。上面三个凹槽【时机】【效果】【数值】，任意道具都能进任意槽（一槽一件），
## 三槽都填了「铸」才亮；预览写将要铸出的那一枚（名字与那一句附魔）。194 §2：每槽下面三行小字，放进一件立刻写它在这个槽里贡献什么；
## 两槽满时灰字按空槽的 default 行试算一枚。194 §1：入口是休息点事件的「铸炉」选项（和神坛并列），不再挂在休息屏里。铸完三件消失、出牌槽出现一枚铸牌，铸炉熄掉。
## 「返回」= 接着看排着的、没有就回地图：槽里的东西先回背包，出牌槽里没拿走的铸牌也放回背包（放不下到地上）。没铸过还能再来
## 196 §5（美术定稿「乙 炉台版」，作者 2026-10-19）：不再是石板叠层，是「走到铁炉前」的整屏近景 —— 底图 cover 铺满（铸过换冷炉），
## 三槽、出牌槽、槽下小字、背包、「将铸出」几行、说明石板都按 `assets/ui/forge/layout.json` 摆（底图像素，跟底图同一个缩放与偏移）；
## 【时机】【效果】【数值】和「铸炉」画在底图里，代码不写。「铸牌」= 台面右端的铜盾牌键（作者 2026-10-27，原来是左上风箱把手；可铸 / 没放满 / 铸过 三张图），「返回」= 左下路标
extends GameScreen

const SLOT_SIZE := Vector2i(4, 4)
## 194 §2：槽下小字的字号
const SUMMARY_SIZE := 14
## 说明石板：字号、板面离石板外框的边（底图像素）
const SLATE_SIZE := 15
## 「铸牌」键 / 路标悬停时提亮
const HOVER_LIFT := 1.12
const SLATE_INSET := Vector2(28, 36)
## 「将铸出」便条上的字号
const PREVIEW_SIZE := 15
## 便条钉在哪（底图像素）：layout 的 text 区（工作台正面）让背包下的数值栏占了，便条钉在挂板下沿（上沿压住下框 16），同挂板一样宽；高随行数
const NOTE_RECT := Rect2(1316, 330, 560, 0)
## 作者 12-05：关闭 × 嵌在说明挂板板面的右上角（底图坐标；挂板 1316..1876）。16:9 窗底图上下各裁 60，y 取 100 才看得见；
## 板面的字右边让出 [constant CLOSE_ROOM]，不被 × 压住
const CLOSE_RECT := Rect2(1812, 100, 40, 40)
const CLOSE_ROOM := 52.0
## 槽下便条：上沿（底图像素，槽框下 8）与左右内边距
const SLOT_NOTE_TOP := 980.0
const NOTE_PAD := 12
## 便条左上角有图钉：字从图钉下面起
const NOTE_PIN_ROOM := 18

var _node: MapNode = null
## 时机、效果、数值三个槽
var _slots: Array[GridInventory] = []
var _slot_views: Array[InventoryView] = []
var _out: GridInventory = null
var _out_view: InventoryView = null
## MOD-237：三槽与出牌槽里放的都是「引用」（原件的副本，带 REF 标记）：原件留在棋盘 / 地上不挪，铸成时才一次扣掉。
## _refs[i] = {uid, from}（原件的号与原容器）；_home = 刚被拖 / 双击进槽的那件原来在哪（[method _absorb] 把它送回去）
const REF := &"forge_ref"
var _refs: Array = [{}, {}, {}]
var _home: Dictionary = {}
var _absorbing := false
var _preview: Label
## 194 §2：每槽下面的三行小字（时机、效果、数值）
var _summaries: Array[RichTextLabel] = []
var _slot_notes: Array[PanelContainer] = []
## 194 §2：两槽满时按空槽 default 行试算的那一句
## 「铸牌」键（三张图跟着状态换）
var _forge_btn: TextureButton
var _inv: InventoryPanelScript = null
var _layout: Dictionary = {}
var _bg: TextureRect
## 摆在底图上的几块（底图像素的矩形 → 屏上）：Control → Rect2
var _spots: Dictionary = {}
var _slate: Label
var _text_box: VBoxContainer
var _text_note: PanelContainer
var _bag_host: Control
## 槽与出牌槽的宿主（视图在里面居中）
var _slot_hosts: Array[Control] = []
var _out_host: Control


## 236 第三项：整屏底图盖死地图
func covers_base() -> bool:
	return true


func open(payload: Dictionary) -> void:
	_node = payload.get("node", null)
	_layout = layout()
	_backdrop(Color("07090d"))
	_bg = UiTheme.picture(null, TextureRect.STRETCH_SCALE)     # 跟各块同一个变换（见 _place）
	add_child(_bg)
	set_meta(&"tone", UiTheme.TONE_DARK)     # 夜里的炉台：字一律浅色

	var slot_rects: Array = _layout.get("slots", [])
	var caption_rects: Array = _layout.get("captions", [])
	for i in ForgeTable.SLOTS.size():
		var host := _host(_rect(slot_rects[i] if i < slot_rects.size() else {}))
		var g := GridInventory.new(SLOT_SIZE, 0, false)
		g.transit = true
		var v := InventoryView.make(g, font)
		host.add_child(v)
		_slot_frame(v)
		_slot_hosts.append(host)
		var note := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_SUMMARY_NOTE, NOTE_PAD, NOTE_PIN_ROOM, NOTE_PAD, 10)     # 226 批四：槽下小字写在便条上（石带在游戏里看不出来）
		note.name = "SlotNote%d" % i
		note.visible = false
		add_child(note)
		var cap := _rect(caption_rects[i] if i < caption_rects.size() else {})
		_spots[note] = Rect2(cap.position.x, SLOT_NOTE_TOP, cap.size.x, 0.0)
		var sum := UiTheme.rich_block(float(SLOT_SIZE.x * InventoryView.CELL), SUMMARY_SIZE)
		note.add_child(sum)
		_slot_notes.append(note)
		_summaries.append(sum)
		_slots.append(g)
		_slot_views.append(v)
	_out_host = _host(_rect(_layout.get("output", {})))
	_out = GridInventory.new(Vector2i(1, 1), 0, false)
	_out.transit = true
	_out_view = InventoryView.make(_out, font)
	_out_host.add_child(_out_view)
	_slot_frame(_out_view)

	_slate = _wrapped(UiText.t("forge.description"), SLATE_SIZE, UiPalette.FG, 400)
	add_child(_slate)
	_slate.set_meta(&"exempt_bare_text", "ForgeArt")     # 226 守门：字写在底图的挂板上
	_spots[_slate] = _rect(_layout.get("slate", {}))
	_text_note = UiTheme.panel(PanelContainer.new(), -1, UiTheme.PANEL_SUMMARY_NOTE)     # 226 批四：「将铸出」几行写在一张便条上（浅纸墨字）
	_text_note.name = "ForgeNote"
	add_child(_text_note)
	_spots[_text_note] = NOTE_RECT
	_text_box = _vbox(2)
	_text_note.add_child(_text_box)
	_preview = _label("", PREVIEW_SIZE, UiTheme.INK)
	_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART     # 便条定宽：长句折行
	_text_box.add_child(_preview)

	_forge_btn = _piece_button("forge_btn", UiText.t("forge.forge_btn"), forge)     # 作者 2026-10-27：右下铜盾「铸牌」键（原左上风箱把手）
	_forge_btn.disabled = true
	_close_corner(UiText.t("forge.back_tip"), to_map, false)     # 作者 12-05：右上角 ×（右上角是说明挂板：× 嵌在板面右上角），左下的「返回」路标删了
	_spots[close_key] = CLOSE_RECT

	_bag_host = _host(_rect(_layout.get("bag", {})))
	_inv = _mount_bag(_bag_host, _slot_views[0], null, "player", true)     # 227：夜里的炉台用深色皮带框     # 棋盘上双击 → 第一个空槽（见 put_in）
	move_child(_drag, -1)
	move_child(_tip, -1)
	for i in _slot_views.size():
		if i > 0:
			_drag.register_view(_slot_views[i])
			_tip.watch(_slot_views[i])
		var idx := i
		_slot_views[i].item_double_clicked.connect(func(_v: ContainerView, uid: int): take_back(idx, uid))
	_drag.register_view(_out_view)
	_tip.watch(_out_view)
	_out_view.item_double_clicked.connect(func(_v: ContainerView, _uid: int): take_token())
	for v in _slot_views:
		_tip_double(v, "act.take_back")     # 230
	_tip_double(_out_view, "act.take")
	_tip_quick(_inv, "act.to_forge")
	_drag.drag_started.connect(func(uid: int): _note_home(uid))
	_drag.drop_filter = func(inst: ItemInstance, target: ItemContainer) -> bool:
		if inst.has_meta(REF):
			return false     # MOD-237：槽里是引用，拖不走（双击取回 / 取走）；原件一直在棋盘或地上
		if target == _out:
			return false     # 出牌槽只出不进
		var i := _slots.find(target)
		if i < 0:
			return true
		if not _forge_open() or Forge.is_token(inst) or inst.is_locked_by_player():     # 230：锁住的不进铸炉
			return false
		var g := _slots[i]
		return g.item_count() == 0 or (g.item_count() == 1 and g.has_item(inst.uid))     # 一槽一件
	move_child(_drag, -1)
	move_child(_tip, -1)
	for g in _slots:
		g.changed.connect(_absorb)
		g.changed.connect(_refresh)
	_out.changed.connect(_refresh)
	if not resized.is_connected(_place):
		resized.connect(_place)
	_refresh()
	_place()
	_show_coach.call_deferred()


## 作者 12-05：第一次进铸炉放一段讲解（看完记进 coach_seen，不再放）；炉熄了不放
const COACH := &"forge"
var _coach: CoachOverlay = null


func _show_coach() -> void:
	if not is_inside_tree() or _coach != null or not _forge_open() or not CoachOverlay.due(flow, COACH):
		return
	_coach = CoachOverlay.run_on(self, COACH, flow, font, coach_rect)
	if _coach != null:
		_coach.closed.connect(func(): _coach = null)


func coach() -> CoachOverlay:
	return _coach


## 讲解指的地方（全局坐标）：`slots` 三槽合起来，别的同 [method spot_rect]
func coach_rect(id: StringName) -> Rect2:
	var which := String(id)
	if which == "slots":
		var r := _slot_hosts[0].get_global_rect()
		for h in _slot_hosts:
			r = r.merge(h.get_global_rect())
		return r
	var local := spot_rect(which)
	return Rect2(get_global_transform() * local.position, local.size) if local.has_area() else Rect2()


## 300 §2.4：包里这件双击 / 右键去哪：铸炉第一个空槽（铸炉用过 / 不收这件 = null）
func _quick_pick(inst: ItemInstance) -> ItemContainer:
	if not _forge_open() or Forge.is_token(inst) or inst.is_locked_by_player():
		return null
	for g in _slots:
		if g.item_count() == 0:
			_note_home(inst.uid)     # MOD-237：双击进槽后 _absorb 把原件送回这里
			return g
	return null


## layout.json（底图尺寸、各块的矩形、切图的尺寸与原点）；读不出给空字典
static func layout() -> Dictionary:
	return UiTheme.art_meta("forge/layout")


static func _rect(d: Dictionary) -> Rect2:
	return Rect2(float(d.get("x", 0)), float(d.get("y", 0)), float(d.get("w", 0)), float(d.get("h", 0)))


## 227：槽套深色素框 —— 框往外挪一个缩进，格子还在底图那块槛上
## 槽下便条左右贴齐槽框外沿（框摆好之后才知道实际 rect）；高随行数
func _align_slot_notes() -> void:
	for i in _slot_notes.size():
		var frame := _slot_views[i].get_parent() as Control
		var note := _slot_notes[i]
		if frame == null:
			continue
		var r := frame.get_global_rect()
		var left := float(NOTE_PAD)
		var box := note.get_theme_stylebox("panel")
		if box != null:
			box.content_margin_left = left
		_summaries[i].custom_minimum_size.x = maxf(0.0, r.size.x - left - NOTE_PAD)
		note.global_position.x = r.position.x
		note.reset_size()


func _slot_frame(v: InventoryView) -> void:
	var f := BoardFrame.wrap(v, "plain", true)
	f.position = -Vector2.ONE * f.inset()


## 一块空的宿主，按底图上的矩形摆
func _host(r: Rect2) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	_spots[c] = r
	return c


## 「铸牌」键 / 路标：切图按钮，原点对齐 layout 里那一点；[param text] 只给读屏和测试看
func _piece_button(which: String, text: String, handler: Callable) -> TextureButton:
	var b := TextureButton.new()
	b.name = text
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(func(): handler.call())
	b.mouse_entered.connect(func(): b.modulate = Color(HOVER_LIFT, HOVER_LIFT, HOVER_LIFT) if not b.disabled else Color.WHITE)     # 悬停提亮一点
	b.mouse_exited.connect(func(): b.modulate = Color.WHITE)
	b.set_meta(&"piece", which)
	add_child(b)
	return b


## 底图的缩放与偏移重算，各块跟着摆（窗口改大小时也走这里）。按宽铺满、竖直居中：比 16 : 10 宽的屏裁掉上下的天和地，
## 比它窄的（4 : 3）上下留暗边 —— 左边的路标、右边的背包都贴着画边，cover 一裁就出屏了
func _place() -> void:
	var wh: Array = _layout.get("scene", [1920, 1200])
	var scene := Vector2(float(wh[0]), float(wh[1]))
	var s := size.x / scene.x
	var offset := (size - scene * s) * 0.5
	_bg.position = offset
	_bg.size = scene * s
	for c in _spots:
		var r: Rect2 = _spots[c]
		var ctl := c as Control
		ctl.position = offset + r.position * s
		if ctl is Label:
			ctl.custom_minimum_size.x = r.size.x * s
			ctl.size = Vector2(r.size.x * s, 0)
		elif ctl is RichTextLabel:
			ctl.custom_minimum_size.x = r.size.x * s
			ctl.size.x = r.size.x * s
		else:
			ctl.size = r.size * s
	for i in _slot_hosts.size():
		_slot_views[i].position = ((_slot_hosts[i].size - _slot_views[i].size) * 0.5).floor()     # 格子 60 像素不缩放，在槽口里居中
	_out_view.position = ((_out_host.size - _out_view.size) * 0.5).floor()
	_slate.position += SLATE_INSET * s     # 板面在框里面
	_slate.custom_minimum_size.x = maxf(0.0, _slate.custom_minimum_size.x - (SLATE_INSET.x * 2.0 + CLOSE_ROOM) * s)
	_slate.size.x = _slate.custom_minimum_size.x
	# 测试 v4.60：英文说明比中文长，中号字最后一行压到下面的便条 —— 板面到便条上沿放不下就缩字
	TextFit.fit_wrapped_height(_slate, slate_room() * s, UiTheme.sz(SLATE_SIZE), SLATE_SIZE - 3)
	_preview.custom_minimum_size.x = maxf(0.0, _text_note.size.x - _text_note.get_theme_stylebox("panel").get_minimum_size().x)     # 便条定宽、按行数收高
	_text_note.reset_size.call_deferred()
	_align_slot_notes.call_deferred()
	_place_piece(_forge_btn, "forge_btn", s, offset)


## 说明板的字能占多高（设计坐标）：板面上沿到便条上沿，留一点缝
func slate_room() -> float:
	var r := _rect(_layout.get("slate", {}))
	return NOTE_RECT.position.y - r.position.y - SLATE_INSET.y - 4.0


func _place_piece(b: TextureButton, which: String, s: float, offset: Vector2) -> void:
	var at: Array = (_layout.get(which, {}) as Dictionary).get("pos", [0, 0])
	var key := "forge_btn_ready"
	var meta: Dictionary = (_layout.get("pieces", {}) as Dictionary).get(key, {})
	var sz: Array = meta.get("size", [0, 0])
	var org: Array = meta.get("origin", [0, 0])
	b.position = offset + (Vector2(float(at[0]), float(at[1])) - Vector2(float(org[0]), float(org[1]))) * s
	b.size = Vector2(float(sz[0]), float(sz[1])) * s


#region 公开动作
## 把棋盘 / 地上的一件「选进」第 [param p_slot] 个槽（0 时机、1 效果、2 数值）：槽里放它的引用，原件不挪。
## 槽里有东西、铸过了、别的槽已选了这一件不收。测试直接调
func put_in(p_slot: int, uid: int) -> bool:
	var from := flow.run.holder_of(uid)
	if from == null or p_slot < 0 or p_slot >= _slots.size() or not _forge_open() or _slots[p_slot].item_count() > 0:
		return false
	var inst := from.get_item(uid)
	if inst == null or Forge.is_token(inst) or inst.is_locked_by_player() or _picked_uid(uid) >= 0:
		return false
	return _set_ref(p_slot, inst, from)


## 槽里的引用撤掉（原件本来就在棋盘 / 地上，不用搬）
func take_back(p_slot: int, uid: int) -> bool:
	if p_slot < 0 or p_slot >= _slots.size() or _slots[p_slot].get_item(uid) == null:
		return false
	_absorbing = true
	_slots[p_slot].remove(uid)
	_absorbing = false
	_refs[p_slot] = {}
	_refresh()
	return true


## 出牌槽：铸成那一刻铸牌已经落进棋盘或地上并存了档，这里只是它的引用 —— 「取走」撤掉引用，不再发一枚
func take_token() -> bool:
	for inst in _out.items().duplicate():
		_out.remove((inst as ItemInstance).uid)
	return true


## 三槽选的三件原件（没放满、原件不在原容器了返回空）
func picked() -> Array:
	var out: Array = []
	for i in _slots.size():
		var ref: Dictionary = _refs[i]
		var c: ItemContainer = ref.get("from", null)
		var inst: ItemInstance = c.get_item(int(ref.get("uid", -1))) if c != null else null
		if inst == null:
			return []
		out.append(inst)
	return out


## 三槽各自的原容器（[method picked] 的同序）
func picked_from() -> Array:
	return _refs.map(func(r: Dictionary): return r.get("from", null))


func _picked_uid(uid: int) -> int:
	for i in _refs.size():
		if int((_refs[i] as Dictionary).get("uid", -1)) == uid:
			return i
	return -1


## 原件的副本（同号、同定义与状态）进槽，记下原件与原容器
func _set_ref(i: int, inst: ItemInstance, from: ItemContainer) -> bool:
	var ref := ItemInstance.from_dict(inst.to_dict(), flow.items)
	if ref == null:
		return false
	ref.set_meta(REF, true)
	_absorbing = true
	for old in _slots[i].items().duplicate():
		_slots[i].remove((old as ItemInstance).uid)
	var ok := _slots[i].try_add(ref)
	_absorbing = false
	if ok:
		_refs[i] = {"uid": inst.uid, "from": from}
	_refresh()
	return ok


## 拖 / 双击要进槽的那件：记下它在这一局的哪儿（棋盘的格位与朝向，地上的序位）
func _note_home(uid: int) -> void:
	var from := flow.run.holder_of(uid) if flow.run != null else null
	var inst := from.get_item(uid) if from != null else null
	_home = flow.forge_desk()._home(from, inst) if inst != null else {}


## 槽里进了一件原件（拖进来或双击进来的）：原件送回原处，槽里换成引用
func _absorb() -> void:
	if _absorbing:
		return
	for i in _slots.size():
		for inst in _slots[i].items().duplicate():
			var it := inst as ItemInstance
			if it.has_meta(REF):
				continue
			_absorbing = true
			_slots[i].remove(it.uid)
			var from: ItemContainer = null
			if not _home.is_empty() and (_home["inst"] as ItemInstance) == it:
				flow.forge_desk()._put_back(_home)
				from = _home["c"]
			elif InventoryService.transfer_auto(_slots[i], it.uid, flow.run.board) or flow.run.board.admit(it):
				from = flow.run.board
			else:
				flow.run.storage.admit(it)
				from = flow.run.storage
			_absorbing = false
			_home = {}
			if from != null and from.get_item(it.uid) != null and _picked_uid(it.uid) < 0:
				_set_ref(i, it, from)


## 将要铸出的那一枚的附魔（没放满 = 空）
func preview() -> Dictionary:
	var p := picked()
	if p.is_empty():
		return {}
	return Forge.forge((p[0] as ItemInstance).def, (p[1] as ItemInstance).def, (p[2] as ItemInstance).def)


## 按「铸」：三件消失、出牌槽里一枚铸牌、铸炉熄掉。返回铸牌（没铸成 null）
## MOD-237：扣料、成品落进棋盘（放不下到地上）、熄炉、写局档一次提交；出牌槽只放这枚成品的引用。
## 没成：什么都没动（写失败也已退回），说原因；选的原件不在了就把那一槽撤掉
func forge() -> ItemInstance:
	var p := picked()
	if not _forge_open():
		return null
	if p.is_empty():
		_drop_stale_refs()
		warn(UiText.t("forge.stale"))
		return null
	var token := flow.forge_token(_node, p[0], p[1], p[2], picked_from())
	if token == null:
		warn(_forge_why(String(flow.last_forge.get("why", ""))))
		_drop_stale_refs()
		_refresh()
		return null
	_absorbing = true
	for i in _slots.size():
		for inst in _slots[i].items().duplicate():
			_slots[i].remove((inst as ItemInstance).uid)
		_refs[i] = {}
	_absorbing = false
	var shown := ItemInstance.from_dict(token.to_dict(), flow.items)
	if shown != null:
		shown.set_meta(REF, true)
		_out.try_add(shown)
	say(UiText.t("forge.done") % Names.of_item(token))
	_refresh()
	return token


func _forge_why(why: String) -> String:
	match why:
		Mod208ForgeToken.WRITE_FAILED: return UiText.t("forge.write_failed")
		Mod208ForgeToken.NO_ROOM: return UiText.t("forge.no_room")
		Mod208ForgeToken.OFF: return UiText.t("forge.off")
		Mod208ForgeToken.NOT_IN, Mod208ForgeToken.STALE, Mod208ForgeToken.SAME_UID, Mod208ForgeToken.LOCKED, Mod208ForgeToken.EMPTY:
			return UiText.t("forge.stale")
		Mod208ForgeToken.USED: return UiText.t("forge.used")
	return UiText.t("forge.failed")


## 原件不在原容器（挪走 / 卖掉 / 换掉）的槽撤掉引用
func _drop_stale_refs() -> void:
	for i in _slots.size():
		var ref: Dictionary = _refs[i]
		var c: ItemContainer = ref.get("from", null)
		if not ref.is_empty() and (c == null or c.get_item(int(ref["uid"])) == null):
			take_back(i, int(ref["uid"]))


## 返回：槽与出牌槽里只是引用，撤掉就行（原件、铸牌都在棋盘或地上，铸成那一刻已存档）
func to_map() -> bool:
	for i in _slots.size():
		for inst in _slots[i].items().duplicate():
			take_back(i, (inst as ItemInstance).uid)
	take_token()
	return flow.leave_forge()


func escape() -> bool:
	return to_map()


func preview_text() -> String:
	return _preview.text if _preview != null else ""


## 194 §2：第 [param i] 个槽下面的三行（去掉标记）
func summary_text(i: int) -> String:
	return Glossary.strip_bbcode(_summaries[i].text) if i >= 0 and i < _summaries.size() else ""


## 194 §2：两槽满时的试算句；别的时候空（226 批二：那一行删了，句子进「铸牌」键的悬浮窗）
func guess_text() -> String:
	var g := guess() if _forge_open() else {}
	return "" if g.is_empty() else UiText.t("forge.guess") % [Forge.prefix(g), Glossary.strip_bbcode(Forge.sentence(g))]


## 194 §2：两槽满、一槽空时按空槽的 default 行试算的附魔；别的时候空
func guess() -> Dictionary:
	var defs: Array = []
	var filled := 0
	for g in _slots:
		var inst: ItemInstance = g.items()[0] if g.item_count() == 1 else null
		defs.append(inst.def if inst != null else null)
		filled += 1 if inst != null else 0
	if filled != _slots.size() - 1:
		return {}
	return Forge.forge(defs[0], defs[1], defs[2], true)


func slot(i: int) -> GridInventory:
	return _slots[i]


func output() -> GridInventory:
	return _out
#endregion


func _forge_open() -> bool:
	return _node != null and not NodeEvents.forge_used(_node)


func _refresh() -> void:
	var open_ := _forge_open()
	var empty: GridInventory = null     # 棋盘上双击 → 第一个空槽
	for g in _slots:
		if g.item_count() == 0 and empty == null:
			empty = g
	if _inv != null:     # 300 §2.4：铸炉能用，包里双击 / 右键就是「放进去」
		_inv.set("quick_target", empty if open_ else null)
		_inv.set("quick_pick", _quick_pick)
		_inv.set("quick_refused", UiText.t("forge.quick_none"))
	for i in _slots.size():
		var inst: ItemInstance = _slots[i].items()[0] if _slots[i].item_count() == 1 else null
		var lines := Forge.slot_summary(ForgeTable.SLOTS[i], inst.def) if inst != null else ([] as Array[String])
		UiTheme.set_rich(_summaries[i], _summary_bbcode(lines))
		_slot_notes[i].visible = not lines.is_empty()
	_align_slot_notes.call_deferred()     # 字换了行数，便条跟着收放
	var ench := preview()
	_forge_btn.disabled = ench.is_empty() or not open_
	_forge_btn.texture_normal = UiTheme.art_cached(UiTheme.lang_art("forge/forge_btn_ready"))     # 221：键上画着字，英文版另一套
	_forge_btn.texture_disabled = UiTheme.art_cached(UiTheme.lang_art("forge/forge_btn_%s" % ("idle" if open_ else "off")))
	if _forge_btn.texture_click_mask == null:
		_forge_btn.texture_click_mask = _click_mask(_forge_btn.texture_normal)
	_bg.texture = UiTheme.art_cached(UiTheme.lang_art("forge/bg_%s" % ("lit" if open_ else "cold")))     # 铸过：炉熄
	UiTheme.label(_preview, PREVIEW_SIZE, UiTheme.INK)
	if not open_:
		_forge_btn.tooltip_text = UiText.t("forge.used")
		_preview.text = UiText.t("forge.used") if _out.item_count() == 0 else UiText.t("forge.ready")
	elif ench.is_empty():
		var missing: Array[String] = []
		for i in _slots.size():
			if _slots[i].item_count() == 0:
				missing.append(UiText.t("forge.slot_bracket") % Forge.slot_name(ForgeTable.SLOTS[i]))
		_preview.text = UiText.t("forge.missing") % UiText.t("forge.missing_sep").join(missing)
		UiTheme.label(_preview, PREVIEW_SIZE, UiTheme.INK_WARN)     # 还差：墨红
		var guessed := guess_text()
		_forge_btn.tooltip_text = _preview.text + ("\n" + guessed if guessed != "" else "")
	else:
		_preview.text = UiText.t("forge.preview") % [Forge.prefix(ench), Glossary.strip_bbcode(Forge.sentence(ench))]
		_forge_btn.tooltip_text = UiText.t("forge.forge_btn")
	_text_note.reset_size.call_deferred()     # 字换了行数，便条跟着收放


## 「铸牌」键只认盾牌本身：亮的那张外圈的光是半透明的，不算可点（不透明度 > 0.5 才算）
static func _click_mask(tex: Texture2D) -> BitMap:
	if tex == null:
		return null
	var img := tex.get_image()
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	var mask := BitMap.new()
	mask.create_from_image_alpha(img, 0.5)
	return mask


## 「铸牌」键现在是哪一张（ready / idle / off；测试看）
## 236 第五项：离开铸炉放掉整屏的炉台底图（亮 / 熄、中 / 英各一张，9 MB 一张）
func _exit_tree() -> void:
	UiTheme.release_art("forge/bg_")


func forge_btn_state() -> StringName:
	if not _forge_open():
		return &"off"
	return &"idle" if _forge_btn.disabled else &"ready"


## 底图现在是哪一张（lit / cold；测试看）
func backdrop_state() -> StringName:
	return &"lit" if _forge_open() else &"cold"


## 摆在底图上的一块现在在屏上的矩形（测试看）：slot0..2 / output / bag / text / slate / forge_btn
func spot_rect(which: String) -> Rect2:
	match which:
		"output":
			return _out_host.get_rect()
		"bag":
			return _bag_host.get_rect()
		"text":
			return _text_note.get_rect()
		"slate":
			return _slate.get_rect()
		"forge_btn":
			return _forge_btn.get_rect()
	if which.begins_with("slot"):
		return _slot_hosts[int(which.substr(4))].get_rect()
	return Rect2()


func slot_view(i: int) -> InventoryView:
	return _slot_views[i]


## 194 §2：三行小字 —— 字走 dim、数字走 val
static func _summary_bbcode(lines: Array[String]) -> String:
	var p := TextTemplate.STYLE_PREFIX
	var re := RegEx.create_from_string("(×?\\d+(?:\\.\\d+)?)")
	var out: Array[String] = []
	for line in lines:
		out.append("[color=%sdim]%s[/color]" % [p, re.sub(line, "[color=%sval]$1[/color]" % p, true)])
	return "\n".join(out)
