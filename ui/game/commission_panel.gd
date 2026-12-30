## 336 W1（阵营与委托，报告 335 第五节）：基地「委托」页。
## 委托稿（docs/plans/2026-12-21-navigation/commission.html，作者 12-21 暂定）：上面一排子页键，右头【委托记录】；默认剧情，记住上次看的（当前那颗钉金钉）。
## - 剧情：各方的剧情单一起钉在板上，三列、首屏三行：左上阵营、右上去哪办，名字、做什么，下沿报酬和那颗键；能办的排最前、纸色不同；
## - 常规：告示栏六个钉位、下面手头三只托盘（报告 350）；没开的那方一张短纸条写差什么；
## - 声望：每方一行 —— 一条等宽进度条，刻度是各档门槛，右边写下一样开放什么；停上去看这一方全部效果；有赠礼可领才有【赠礼】；
## - 委托记录：办成了哪几份、各处设施是哪份开的。
##
## 美术（UI设计，作者 2026-11-20 选 A 告示板，`assets/ui/commission/`）：深木板 + 纸卡 + 图钉、纹章、菱点、锁、沙漏
extends VBoxContainer

signal changed()
## 342 B2：声望页上点了一个已开放的设施（`smithy` / `tech` / `market`）
signal facility_requested(facility: StringName)
## 342 B2：【办理】办成了一份（[method Commissions.credit] 的结果，`got` 里有声望与开放的设施）
signal reported(got: Dictionary)
## 389 第七节：点了某一方的【赠礼】（营地弹窗列出这一份里有什么、【领取】【关闭】）
signal gift_requested(faction_id: StringName)
## 作者 2026-11-27：点【交货】—— 营地页弹交货窗，玩家自己挑交哪几件（[method report] 带 uids）
signal hand_in_requested(id: StringName)
## GUILD-01：营地里挑一样（比对伤痕、选猎物）—— 营地页弹窗
signal choice_requested(id: StringName)
## ENVOY-01：营地里核对两份材料 —— 营地页弹窗
signal case_requested(id: StringName)
## ENVOY-02：点了借展厅
signal exhibit_requested()
## DAILY-01：看【今天的路】【这周的路】
signal road_requested(kind: StringName)
## 作者 2026-11-28：翻了子页（左列那三颗小键跟着按下）
signal sub_changed(key: String)

const KEY_SIZE := Vector2(182, 46)
const KEY_FONT := 18
const KEYS_GAP := 20.0
const CARD_W := 640.0
## 纸卡至少这么宽、字按这么宽折行（一排三张，平分整块板）
const STORY_W := 420.0
## 剧情、告示的纸卡至少这么高：首屏放得下三行
const CARD_H := 224.0
## 剩几局时沙漏那句标红
const RED := Color("9a2f22")
const ART := "commission/"
const PAD_X := 26
const PAD_Y := 14
const INK := Color("2e2219")
const INK_DIM := Color("5a4a3a")
## 深木板上的浅字（UI设计 v6.77 复看）
const LIGHT := Color("f1e3c2")
## 钉子：图 18×22，钉子中心落在纸上沿往下 PIN_DIP 处，盖住纸边
const PIN_SIZE := Vector2(18, 22)
const PIN_DIP := 8.0
## 作者 2026-12-03 选 A：直边纸卡之间留缝
const CARD_GAP := 16
## 报告 350 C 托盘：告示栏三列；空钉位格子高；托盘高、间距、九宫格边（左、上、右、下，下沿是托盘口）
const BOARD_COLS := 3
const EMPTY_PIN_H := 120.0
const TRAY_H := 150.0
const TRAY_GAP := 16
const TRAY_EDGES := [12, 12, 12, 18]
## 回执最多列几条
const RECEIPTS_SHOWN := 20
## 389 定稿：声望页每行高、【赠礼】键大小
const ROW_H := 112.0
## 刻度条、下一档都只定最小宽，剩下的按比例分：窄窗口和英文也排得进一屏
const REP_BAR := Vector2(160, 14)
## 悬浮窗出在这一行左边起多远
const REP_TIP_X := 430.0
const NEXT_W := 320.0
const NEXT_SHARE := 1.5
const GIFT_KEY := Vector2(100, 56)
## 342 B2：三个子页（键、字表键）
const SUBS := [["story", "commission.sub_story"], ["regular", "commission.sub_regular"], ["cargo", "commission.sub_cargo"], ["reputation", "commission.sub_reputation"]]
## 设施 → 字表键
const FACILITY_TEXT := {&"smithy": "smithy.title", &"tech": "meta.tab_tech", &"market": "market.title", &"bias": "bias.title", &"nursery": "nursery.title", &"alchemy": "alchemy.title", &"canteen": "canteen.title"}

## 上次看的子页（这一趟游戏里记着）
static var last_sub := "story"

var flow: GameFlow = null
var _keys: VBoxContainer = null
var _cards: VBoxContainer = null
var _key_btns: Dictionary = {}
var _sub_btns: Dictionary = {}
var _sub_pins: Dictionary = {}
var _faction: StringName = &""
## 正看着委托记录
var _log := false
var _log_key: Button = null
var _sub := "story"
## 委托 id → 选中的配方（配方实验）
var _picks: Dictionary = {}


func setup(p_flow: GameFlow) -> void:
	flow = p_flow
	name = "CommissionPanel"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var board := MarginContainer.new()     # 深木板垫底，内容叠在上面（121 棘轮：边距用空块）
	board.name = "Board"
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiTheme.set_tone(board, UiTheme.TONE_DARK)
	add_child(board)
	var wood := UiTheme.art(ART + "board_dark")
	if wood != null:
		board.add_child(UiTheme.nine_rect(wood, 14))
	var outer := UiTheme.hbox(0)
	board.add_child(outer)
	outer.add_child(_gap(Vector2(18, 0)))
	var inner := UiTheme.vbox(10)
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_child(inner)
	outer.add_child(_gap(Vector2(18, 0)))
	inner.add_child(_gap(Vector2(0, 6)))
	var subs := UiTheme.hbox(10)
	inner.add_child(subs)
	for pair in SUBS:
		var key: String = pair[0]
		if key == "cargo" and not Pace.open(flow.meta, "cargo"):
			continue     # PACE-01
		var b := UiTheme.make_stone_button(UiText.t(pair[1]), func(): show_sub(key), false, KEY_SIZE, KEY_FONT)
		b.toggle_mode = true
		b.name = "Sub_" + key
		KeyWalk.aside(b)
		_sub_btns[key] = b
		var tag := _pinned(b, "pin_empty")
		_sub_pins[key] = tag.pin
		subs.add_child(tag)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subs.add_child(gap)
	_log_key = UiTheme.make_stone_button(UiText.t("commission.log"), func(): show_log(not _log), false, Vector2(150, 46), KEY_FONT)
	_log_key.name = "LogKey"
	_log_key.toggle_mode = true
	_log_key.size_flags_vertical = Control.SIZE_SHRINK_END
	KeyWalk.aside(_log_key)
	subs.add_child(_log_key)
	_keys = UiTheme.vbox(8)     # 342 B2 A 告示板：阵营列表去掉，留一个空列给旧引用
	_keys.visible = false
	inner.add_child(_keys)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(scroll)
	inner.add_child(_gap(Vector2(0, 10)))
	_cards = UiTheme.vbox(12)
	_cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_cards)
	var listed := Commissions.listed_factions()
	_faction = listed[0].id if not listed.is_empty() else &""
	_sub = last_sub if _sub_btns.has(last_sub) else "story"
	flow.meta.changed.connect(rebuild)
	rebuild()


## 作者 2026-12-03 选 A：委托纸换成直边纸卡（羊皮纸 + 细墨双线框），配网格排布；图不在就留旧的毛边纸
static func card_paper(p: PanelContainer, pad_x: int, pad_y: int) -> void:
	if not UiTheme.stone(p, ART + "paper_card"):
		return
	var sb := p.get_theme_stylebox("panel")
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y


static func _gap(sz: Vector2) -> Control:
	var g := Control.new()
	g.custom_minimum_size = sz
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


## 一张小图（找不到就是空块，尺寸照留）
static func _pic(name_: String, sz: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = UiTheme.art(ART + name_)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = sz
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func emblem(faction_id: StringName, side: float) -> TextureRect:
	var r := _pic("emblem_" + String(faction_id), Vector2(side, side))
	r.name = "Emblem"
	r.visible = r.texture != null     # 纹章还没画（北境猎盟）：不占位置
	return r


## 纸条上的纹章；JOINT-01：联合的两方并排，一样大
static func _emblems(row: Container, d: CommissionDef, side: float) -> void:
	row.add_child(emblem(d.faction, side))
	if d.partner != &"":
		var other := emblem(d.partner, side)
		other.name = "Emblem2"
		row.add_child(other)


static func rep_text(d: CommissionDef) -> String:
	return UiText.t("commission.reward_rep" if d.partner == &"" else "commission.reward_both") % Commissions.reputation_of(d)


## 钉在纸条上沿正中：钉子盖住纸边（纸条名字照旧，测试按它找）
static func _pinned(paper: Control, pin: String) -> PinBox:
	var v := PinBox.new()
	v.name = "Pinned_" + String(paper.name)
	v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(paper)
	v.pin = _pic(pin, PIN_SIZE)
	v.add_child(v.pin)
	return v


## 纸条在下、钉子叠在纸上沿正中（钉子最后加，画在纸上面）
class PinBox extends Container:
	var pin: TextureRect = null

	func _top() -> float:
		return maxf(0.0, PIN_SIZE.y * 0.5 - PIN_DIP)

	func _paper() -> Control:
		for c in get_children():
			if c != pin and c is Control and (c as Control).visible:
				return c as Control
		return null

	func _get_minimum_size() -> Vector2:
		var p := _paper()
		var m := p.get_combined_minimum_size() if p != null else Vector2.ZERO
		return Vector2(maxf(m.x, PIN_SIZE.x), m.y + _top())

	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN:
			return
		var top := _top()
		var p := _paper()
		if p != null:
			fit_child_in_rect(p, Rect2(0, top, size.x, size.y - top))
		if pin != null:
			fit_child_in_rect(pin, Rect2((size.x - PIN_SIZE.x) * 0.5, top + PIN_DIP - PIN_SIZE.y * 0.5, PIN_SIZE.x, PIN_SIZE.y))


func show_faction(id: StringName) -> void:
	_faction = id
	rebuild()


func faction() -> StringName:
	return _faction


## 342 B2：切子页（"story" / "regular" / "reputation"）
func show_sub(key: String) -> void:
	if not _sub_btns.has(key):
		return
	_sub = key
	_log = false
	last_sub = key
	rebuild()
	sub_changed.emit(key)


## 开 / 合委托记录
func show_log(on: bool) -> void:
	_log = on
	rebuild()


func sub() -> String:
	return _sub


## USE-01：翻到这一张纸条
func reveal(id: StringName) -> void:
	var card := find_child("Card_" + String(id), true, false) as Control
	var up: Node = card
	while up != null and not up is ScrollContainer:
		up = up.get_parent()
	if up != null:
		UiTheme.scroll_to.call_deferred(up, card)


## 342 B2：直接翻到某一方的剧情（声望页、没开放设施的说明板上的键）
func show_story(faction_id: StringName) -> void:
	_faction = faction_id
	show_sub("story")


func rebuild() -> void:
	if _cards == null or not is_instance_valid(_cards):
		return
	for k in _sub_btns:
		var at: bool = k == _sub and not _log
		(_sub_btns[k] as Button).set_pressed_no_signal(at)
		(_sub_pins[k] as TextureRect).texture = UiTheme.art(ART + ("pin_gold" if at else "pin_empty"))
	_log_key.set_pressed_no_signal(_log)
	for k in _key_btns:
		(_key_btns[k] as Button).set_pressed_no_signal(k == _faction)
	for c in _cards.get_children():
		_cards.remove_child(c)
		c.queue_free()
	if _sub_btns.has("reputation"):     # 389 定稿：「声望」页签右上红点 = 各方可领赠礼合计
		RedDot.attach(_sub_btns["reputation"] as Button, Commissions.gifts_due_total(flow.meta))
	for pair in [["story", 1], ["regular", 0]]:     # 作者 2026-12-05：页里的「剧情」「告示栏」页签也挂「可完成」小图
		if _sub_btns.has(pair[0]):
			ReadyMark.attach(_sub_btns[pair[0]] as Button, Commissions.finishable_count(flow.meta.commissions, int(pair[1])) > 0, 20.0, ReadyMark.DONE_ART, UiText.t("commission.done_mark"))
	if _log:
		_build_log()
		return
	match _sub:
		"regular":
			_build_regular()
		"cargo":
			_build_cargo()
		"reputation":
			_build_reputation()
		_:
			_build_story()


func _build_story() -> void:
	var grid := UiTheme.grid(BOARD_COLS, CARD_GAP)     # 各方的剧情单一起钉在板上，一排三张
	grid.name = "StoryGrid"
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards.add_child(grid)
	var ds: Array = []
	for f in Commissions.story_factions():     # 396 第九节：还没来的万神院，接应它的剧情委托也钉在这里
		for d in Commissions.of_faction(f.id):
			if Commissions.is_story(d) and shown(d) and not (flow.meta.commissions.is_done(d.id) and flow.meta.commissions.state_of(d.id) != CommissionBook.TAKEN):
				ds.append(d)
	for d in by_status(ds):     # 作者 2026-12-03：能【完成】的排最前，再是接着的，最后没接的
		grid.add_child(_card(d, STORY_W))
	var more := UiTheme.hflow(CARD_GAP)     # 各方开了才有的：猎饵屋、同一条路、旧地图册
	more.name = "StoryMore"
	if GuildPerks.has(flow.meta, GuildPerks.HOUSE):
		more.add_child(_bait_house())
	if flow.road_open():
		more.add_child(_road_board())
	if MapRubbing.open(flow.meta):
		more.add_child(_atlas_book())
	if more.get_child_count() > 0:
		_cards.add_child(more)
	else:
		more.free()


## 委托记录：各处设施是哪份开的，再是最近办成的
func _build_log() -> void:
	var fac := _facilities()
	if fac != null:
		_cards.add_child(fac)
	var rc := _receipts()
	if rc != null:
		_cards.add_child(rc)


## 389 定稿：设施那几行（开了【去看看】；没开写办成哪份开、【去办】）一张纸列各方的，收在委托记录里
func _facilities() -> PanelContainer:
	var rows: Array = []
	for f in Commissions.listed_factions():
		var facs: Array = f.facilities.keys()
		facs.sort()
		for fac in facs:
			rows.append([f, StringName(String(fac))])
	if rows.is_empty():
		return null
	var p := _paper()
	p.name = "Facilities"
	var col := UiTheme.vbox(6)
	p.add_child(col)
	for pair in rows:
		var f: FactionDef = pair[0]
		var key: StringName = pair[1]
		var row := UiTheme.hbox(8)
		col.add_child(row)
		row.add_child(emblem(f.id, 28))
		var fname := UiText.t(String(FACILITY_TEXT.get(key, String(key))))
		if flow.facility_open(key):
			row.add_child(UiTheme.make_label(UiText.t("commission.facility_open") % fname, 16, INK))
			var b := ScrollKey.make(UiText.t("commission.go_facility"), func(): facility_requested.emit(key))
			b.name = "Go_" + String(key)
			row.add_child(b)
		else:
			row.add_child(_pic("lock", Vector2(20, 20)))
			var d := Commissions.def(StringName(String(f.facilities[key])))
			row.add_child(UiTheme.make_wrapped(UiText.t("commission.facility_locked") % [fname, Names.of(d) if d != null else ""], 16, INK_DIM, CARD_W - 2.0 * PAD_X - 180.0))
			var fid := f.id
			var b := ScrollKey.make(UiText.t("commission.go_story"), func(): show_story(fid))
			b.name = "Story_" + String(key)
			row.add_child(b)
	return p


## GUILD-02：猎饵屋没有自己的页，在剧情下面买
func _bait_house() -> PanelContainer:
	var p := _paper()
	p.name = "BaitHouse"
	var row := UiTheme.hbox(8)
	p.add_child(row)
	row.add_child(emblem(GuildPerks.FACTION, 28))
	var name_ := UiTheme.make_label(UiText.t("bait.house"), 16, INK)
	name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_)
	var why := GuildPerks.buy_why(flow.meta, flow.items)
	var b := ScrollKey.make(UiText.t("bait.buy") % GuildPerks.PRICE, func(): buy_bait())
	b.name = "BuyBait"
	b.disabled = why != ""
	b.tooltip_text = why
	row.add_child(b)
	return p


## 买一份猎饵；返回没买成的原因
func buy_bait() -> String:
	var why := flow.buy_bait()
	_do(why == "")
	return why


## DAILY-01：地图协会的木牌，两块：今天的、这周的，各写自己眼下最好的分
func _road_board() -> PanelContainer:
	var p := _paper()
	p.name = "RoadBoard"
	var row := UiTheme.hbox(18)
	p.add_child(row)
	row.add_child(emblem(AtlasPerks.FACTION, 28))
	for kind in SameRoad.KINDS:
		var best := SameRoad.best(flow.meta, kind, SameRoad.key_of(kind, SameRoad.today()))
		var text := UiText.t("road.name_" + String(kind))
		if not best.is_empty():
			text += "　" + UiText.t("road.best") % int(best["total"])
		row.add_child(UiTheme.make_label(text, 16, INK))
		var b := ScrollKey.make(UiText.t("road.look"), func(): road_requested.emit(kind))
		b.name = "Road_" + String(kind)
		row.add_child(b)
	return p


#region RUBBING-01 旧地图册
var _rub_ask := false


## 刚走过的路拓不拓、册子里有哪几张。盖旧的之前问一声
func _atlas_book() -> PanelContainer:
	var p := _paper()
	p.name = "AtlasBook"
	var col := UiTheme.vbox(6)
	p.add_child(col)
	var head := UiTheme.hbox(8)
	col.add_child(head)
	head.add_child(emblem(MapRubbing.FACTION, 28))
	head.add_child(UiTheme.make_label(UiText.t("rub.title"), 16, INK))
	var got := MapRubbing.offer(flow.meta)
	var book: Dictionary = flow.meta.commissions.perks.get(MapRubbing.BOOK, {})
	var row := UiTheme.hbox(8)
	col.add_child(row)
	if got.is_empty():
		row.add_child(UiTheme.make_wrapped(UiText.t("rub.empty"), 16, INK_DIM, CARD_W - 2.0 * PAD_X))
	else:
		var old: bool = book.has(got["chapter"])
		row.add_child(UiTheme.make_wrapped(UiText.t("rub.replace") if _rub_ask else UiText.t("rub.offer") % rub_name(got), 16, INK, CARD_W - 2.0 * PAD_X - 260.0))
		var b := ScrollKey.make(UiText.t("rub.replace_yes") if _rub_ask else UiText.t("rub.take") % MapRubbing.COST, func(): take_rubbing())
		b.name = "TakeRubbing"
		b.disabled = flow.meta.funds < MapRubbing.COST
		row.add_child(b)
		if _rub_ask and old:
			var keep := ScrollKey.make(UiText.t("rub.replace_no"), func():
				_rub_ask = false
				rebuild())
			keep.name = "KeepRubbing"
			row.add_child(keep)
	for id in book:
		col.add_child(UiTheme.make_wrapped(UiText.t("rub.held") % rub_name(book[id]), 16, INK_DIM, CARD_W - 2.0 * PAD_X))
	return p


func rub_name(rub: Dictionary) -> String:
	var bits: Array[String] = []
	for c in flow.chapters:
		if c.id == StringName(String(rub["chapter"])):
			bits.append(Names.of(c))
			for o in c.map_source.scale_options():
				if String(o["id"]) == String(rub["scale"]):
					bits.append(String(o["display_name"]))
	for d in flow.difficulties:
		if d.id == StringName(String(rub["difficulty"])):
			bits.append(Names.of(d))
	return " · ".join(bits)


func take_rubbing() -> void:
	var got := MapRubbing.offer(flow.meta)
	if got.is_empty():
		return
	if not _rub_ask and (flow.meta.commissions.perks.get(MapRubbing.BOOK, {}) as Dictionary).has(got["chapter"]):
		_rub_ask = true
	else:
		_rub_ask = false
		flow.buy_rubbing()
	rebuild()
#endregion


## 剧情卡露不露：接着的、办成过的、现在就能接的（要先选配方的那种）才露；还够不着的不露
func shown(d: CommissionDef) -> bool:
	var book := flow.meta.commissions
	var st := book.state_of(d.id)
	if st != "" or book.is_done(d.id):
		return true
	var why := Commissions.why_not(book, d)
	return why == "" or why == Commissions.WHY_PICK


#region CARGO-01 捎货
## 这一趟能捎的那件：谁托的、什么脾气、送到哪张图、给什么
func _build_cargo() -> void:
	var got := flow.cargo_offer()
	var def := flow.items.get_def(StringName(String(got["id"]))) if not got.is_empty() else null
	var chapter := flow.chapter_of(StringName(String(got["chapter"]))) if not got.is_empty() else null
	if def == null or chapter == null:
		_cards.add_child(UiTheme.make_label(UiText.t("cargo.none"), 16, LIGHT))
		return
	var on := Cargo.taken(flow.meta)
	var fid := Cargo.faction_of(def.id)
	var p := _paper()
	p.name = "Cargo"
	tint(p, Status.TAKEN if on else Status.OPEN)
	var col := UiTheme.vbox(8)
	p.add_child(col)
	var top := UiTheme.hbox(8)
	top.add_child(emblem(fid, 40))
	var title := UiTheme.make_label(Names.of(def), 22, INK)
	title.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
	top.add_child(title)
	col.add_child(top)
	_row(col, "commission.client", Names.of(Commissions.faction(fid)))
	_row(col, "cargo.where", Names.of(chapter))
	_row(col, "cargo.temper", Cargo.temper_of(def.id))
	var box := def.shape.size_rotated(0)
	col.add_child(UiTheme.make_label(UiText.t("cargo.size") % [box.x, box.y, def.weight], 16, INK))
	var reward := UiTheme.hbox(10)
	reward.add_child(UiTheme.make_label(UiText.t("commission.reward") + "：", 16, INK))
	var grade := Cargo.grade_of(flow.meta, fid)
	reward.add_child(CoinLabel.make(Cargo.PAYS[grade], 16, INK))
	reward.add_child(UiTheme.make_label(UiText.t("commission.reward_rep") % Cargo.REPS[grade], 16, INK))
	reward.add_child(UiTheme.make_label(UiText.t("cargo.reward_pick"), 16, INK))
	col.add_child(reward)
	var up := UiText.t("cargo.grade") % TextTemplate.roman(grade + 1)
	if grade + 1 < Cargo.GRADES.size():
		up += UiText.t("cargo.grade_next") % Cargo.GRADES[grade + 1]
	var grade_l := UiTheme.make_label(up, 16, INK)
	grade_l.name = "Grade"
	col.add_child(grade_l)
	var keys := UiTheme.hbox(10)
	col.add_child(keys)
	if on:
		var go := ScrollKey.make(UiText.t("commission.go"), func():
			flow.wanted_chapter = chapter.id
			facility_requested.emit(&"expedition"))
		go.name = "CargoGo"
		keys.add_child(go)
		var drop := ScrollKey.make(UiText.t("cargo.drop"), func(): _do(flow.drop_cargo()))
		drop.name = "CargoDrop"
		keys.add_child(drop)
	else:
		var take_ := ScrollKey.make(UiText.t("commission.take"), func(): _do(flow.take_cargo()))
		take_.name = "CargoTake"
		keys.add_child(take_)
	var pin := "pin_" + String(fid)
	_cards.add_child(_pinned(p, pin if UiTheme.art(ART + pin) != null else "pin_empty"))
	if not on and is_visible_in_tree():
		FirstMetNote.offer(_screen(), flow, [[CodexMet.CARGO, FirstMetNote.rect_of.bind(p)]])     # HINT-01


## 这块面板在哪一屏上
func _screen() -> Control:
	var c: Node = self
	while c.get_parent() is Control:
		c = c.get_parent()
		if c is GameScreen:
			break
	return c as Control
#endregion


## 报告 350 常规页（作者 2026-11-21 选 C 托盘）：上面告示栏 6 个钉位排两行三列（空钉位只留钉孔）；
## 下面一块浅木牌「手头 n / 3」，牌下横排三只木托盘，手头的纸条放进托盘
func _build_regular() -> void:
	var book := flow.meta.commissions
	var pins := UiTheme.grid(BOARD_COLS, CARD_GAP)
	pins.name = "BoardRow"
	pins.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards.add_child(pins)
	for f in Commissions.listed_factions():
		if Commissions.regular_open(book, f):
			continue
		var p := _wide(_paper(STORY_W)) as PanelContainer     # 没开的那方：纹章、名字、锁、差什么、五菱点
		p.name = "Regular_" + String(f.id)
		var col := UiTheme.vbox(4)
		p.add_child(col)
		var top := UiTheme.hbox(8)
		top.add_child(emblem(f.id, 40))
		var title := UiTheme.make_label(Names.of(f), 20, INK)
		title.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
		top.add_child(title)
		col.add_child(top)
		var lock_row := UiTheme.hbox(6)
		lock_row.add_child(_pic("lock", Vector2(20, 20)))
		var permit := Commissions.def(f.permit)
		var rep := Commissions.effect_rep(f, Commissions.EFFECT_FINALE, Commissions.FINALE_REP)
		lock_row.add_child(UiTheme.make_wrapped(UiText.t("commission.regular_locked") % [rep, Names.of(permit)] if permit != null else UiText.t("commission.regular_locked_rep") % rep,
			16, INK_DIM, STORY_W - 2.0 * PAD_X - 26.0))
		col.add_child(lock_row)
		col.add_child(UiTheme.make_label(UiText.t("commission.rep") % book.rep_of(f.id), 16, INK))
		pins.add_child(_wide(_pinned(p, "pin_empty")))
	var notes := NoticeBoard.posted(book)
	for nid in notes:     # 栏上没接的纸条
		var d := Commissions.def(StringName(nid))
		if d != null:
			pins.add_child(_card(d, STORY_W))
	var k := 0
	while pins.get_child_count() < NoticeBoard.PINS:     # 空钉位：只一个钉孔
		var hole := _pic("pin_empty", PIN_SIZE)
		var cell := CenterContainer.new()
		cell.name = "EmptyPin_%d" % k
		cell.use_top_left = false
		cell.custom_minimum_size = Vector2(STORY_W, EMPTY_PIN_H)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(hole)
		pins.add_child(cell)
		k += 1
	if notes.is_empty() and not NoticeBoard.open_factions(book).is_empty():
		_cards.add_child(UiTheme.make_label(UiText.t("commission.regular_soon"), 16, LIGHT))
	var hand_defs: Array = []
	for id in book.in_hand():
		if NoticeBoard.is_note(id) and Commissions.def(id) != null:
			hand_defs.append(Commissions.def(id))
	var hand: Array = by_status(hand_defs).map(func(d: CommissionDef) -> StringName: return d.id)
	var plank := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_HOME_PLAQUE_SMALL, 28, 10, 28, 10)
	plank.name = "HandPlank"
	plank.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	UiTheme.set_tone(plank, UiTheme.TONE_LIGHT)
	var head := UiTheme.make_label(UiText.t("commission.hand") % [hand.size(), Commissions.SLOTS], 18, INK)
	head.name = "Hand"
	plank.add_child(head)
	_cards.add_child(plank)
	var trays := UiTheme.hbox(TRAY_GAP)
	trays.name = "HandRow"
	_cards.add_child(trays)
	for i in Commissions.SLOTS:
		var d: CommissionDef = Commissions.def(hand[i]) if i < hand.size() else null
		trays.add_child(_tray(i, d))


## 一只木托盘（九宫格，下沿是托盘口）；有纸条就放进去，空的只画托盘
func _tray(i: int, d: CommissionDef) -> Control:
	var tray := MarginContainer.new()
	tray.name = "Tray_%d" % i
	tray.custom_minimum_size = Vector2(STORY_W, TRAY_H)
	tray.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.set_tone(tray, UiTheme.TONE_DARK)
	var art := UiTheme.art(ART + "hand_tray")
	if art != null:
		tray.add_child(UiTheme.nine_rect(art, TRAY_EDGES))
	if d == null:
		return tray
	var v := UiTheme.vbox(0)
	tray.add_child(v)
	v.add_child(_gap(Vector2(0, TRAY_EDGES[1])))
	var h := UiTheme.hbox(0)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	h.add_child(_gap(Vector2(TRAY_EDGES[0], 0)))
	var slip := _slip(d, STORY_W - TRAY_EDGES[0] - TRAY_EDGES[2])
	slip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(slip)
	h.add_child(_gap(Vector2(TRAY_EDGES[2], 0)))
	v.add_child(_gap(Vector2(0, TRAY_EDGES[3])))
	return tray


## 托盘里的纸条：纹章、名字；要做的事 + 进度方框；金币、声望、【交货】/【放弃】
func _slip(d: CommissionDef, w: float) -> PanelContainer:
	var book := flow.meta.commissions
	var p := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 16, 10, 16, 10)
	UiTheme.set_tone(p, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	card_paper(p, 16, 10)
	p.name = "Card_" + String(d.id)
	tint(p, status_of(d))
	var col := UiTheme.vbox(4)
	p.add_child(col)
	var top := UiTheme.hbox(8)
	_emblems(top, d, 32)
	var title := UiTheme.make_label(Names.of(d), 18, INK)
	title.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
	top.add_child(title)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_cart(top, d)     # 放在名字右边：下面一行已经有两颗键，再加就把托盘撑宽
	col.add_child(top)
	var s := Commissions.current_stage(book, d.id)
	var need := maxi(1, d.stages[s].count) if s >= 0 and s < d.stages.size() else 1
	var got := int(book.entry(d.id).get("progress", 0))
	var task := UiTheme.hbox(8)
	task.add_child(UiTheme.make_wrapped(task_text(d), 16, INK, w - 32.0 - Ticks.side_for(need)))
	if need <= Ticks.MAX_BOXES:
		task.add_child(Ticks.make(got, need))
	else:
		task.add_child(UiTheme.make_label(UiText.t("commission.progress") % [got, need], 16, INK))
	col.add_child(task)
	var row: Container = UiTheme.hbox(10)
	if d.partner != &"":
		row = HFlowContainer.new()     # NOTE-03：两方的声望写得长，大字时键落到下一行，不撑宽托盘
	col.add_child(row)
	if d.funds > 0:
		row.add_child(CoinLabel.make(d.funds, 16, INK))
	row.add_child(UiTheme.make_label(rep_text(d), 16, INK))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(fill)
	var stuck := flow.can_swap_commission(d.id)
	if not stuck:     # NOTE-02：办不成的没有【前往】
		_add_action(row, d)
	if stuck:     # JOINT-01：换了还能再放弃，两个键不并排摆
		var sb := ScrollKey.make(UiText.t("commission.swap"), func(): _do(flow.swap_commission(d.id)))
		sb.name = "Swap_" + String(d.id)
		sb.tooltip_text = UiText.t("commission.swap_tip" if JointNotes.can_swap(book, d.id) else "commission.swap_back_tip")
		row.add_child(sb)
	elif not Commissions.is_ready(book, d.id):
		var ab := ScrollKey.make(UiText.t("commission.abandon"), func(): _do(flow.abandon_commission(d.id)))
		ab.name = "Abandon_" + String(d.id)
		row.add_child(ab)
	return p


## FACTION-03 回程车：后勤纸条改成运输单
func _add_cart(row: Container, d: CommissionDef) -> void:
	if not LogisticsDeals.can_cart(flow.meta, d.id):
		return
	var b := ScrollKey.make(UiText.t("deal.cart"), func(): _do(flow.cart_commission(d.id)))
	b.name = "Cart_" + String(d.id)
	b.tooltip_text = UiText.t("deal.cart_tip")
	row.add_child(b)


## 进度方框：做到几个就勾几个（墨线小方框，勾用朱褐）
class Ticks extends Control:
	const MAX_BOXES := 6
	const SIDE := 13.0
	const GAP := 4.0
	var got := 0
	var need := 1

	static func side_for(n: int) -> float:
		return mini(n, MAX_BOXES) * (SIDE + GAP)

	static func make(p_got: int, p_need: int) -> Ticks:
		var t := Ticks.new()
		t.name = "Ticks"
		t.got = p_got
		t.need = p_need
		t.custom_minimum_size = Vector2(side_for(p_need), SIDE + 4.0)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return t

	func _draw() -> void:
		for i in need:
			var r := Rect2(i * (SIDE + GAP), 2.0, SIDE, SIDE)
			draw_rect(r, INK, false, 1.5)
			if i < got:
				var a := r.position + Vector2(2.5, SIDE * 0.55)
				var b := r.position + Vector2(SIDE * 0.42, SIDE - 2.5)
				var c := r.position + Vector2(SIDE - 2.0, 2.5)
				draw_polyline(PackedVector2Array([a, b, c]), RED, 2.0)


## 389 定稿（作者 11-24 15:43 选 A）：每个阵营占一整行深石板：左边纹章 72、名字、「声望 N」。
## 委托稿第四轮：中间一条等宽进度条（[RepBar]，按这一方最后一档归一，细刻度 = 各档门槛），右边只写下一样开放什么；
## 整行停上去看实际声望、还差几点、每一档的效果；【赠礼】有可领的才摆，没有的留空
func _build_reputation() -> void:
	var col := UiTheme.vbox(8)
	col.name = "RepRow"
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards.add_child(col)
	for f in Commissions.listed_factions():
		col.add_child(rep_row(f))


func rep_row(f: FactionDef) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "Rep_" + String(f.id)
	UiTheme.stone(p, UiTheme.ART_STONE_SLATE, 12)
	p.custom_minimum_size.y = ROW_H
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := UiTheme.hbox(16)
	p.add_child(row)
	row.add_child(_gap(Vector2(8, 0)))
	var em := emblem(f.id, 72)
	em.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	em.visible = true     # 各方的名字、刻度要对齐：没有纹章也留着这一格
	row.add_child(em)
	var left := UiTheme.vbox(4)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.custom_minimum_size.x = 264 if UiText.lang == "zh" else 344     # 最长的那个名字也放得下，各行对齐
	row.add_child(left)
	var title := UiTheme.make_label(Names.of(f), 28, LIGHT)
	title.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
	UiTheme.fixed_color(title, LIGHT)
	left.add_child(title)
	var rep_line := UiTheme.hbox(6)
	left.add_child(rep_line)
	rep_line.add_child(UiTheme.make_label(UiText.t("commission.rep_word"), 18, LIGHT))
	var num := UiTheme.make_label(str(flow.meta.commissions.rep_of(f.id)), 28, UiTheme.STONE_GOLD)
	num.name = "Rep"
	UiTheme.fixed_color(num, UiTheme.STONE_GOLD)
	rep_line.add_child(num)
	var bar := RepBar.new()
	bar.name = "RepBar"
	bar.setup(flow.meta.commissions, f, REP_BAR)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(bar)
	row.add_child(_gap(Vector2(24, 0)))
	row.add_child(_rep_next(f))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_entered.connect(func():     # 作者 2026-11-28：石刻悬浮窗，不用系统小黄条
		var host := HoverTip.host_for(p)
		if host != null:
			var lines := rep_tip(f).split("\n")
			host.show_status({"head": lines[0], "body": "\n".join(lines.slice(1))}, p.global_position + Vector2(REP_TIP_X, p.size.y + 4.0)))
	p.mouse_exited.connect(func():
		var host := HoverTip.host_for(p)
		if host != null:
			host.release())
	if f.id == ExhibitHall.FACTION and ExhibitHall.open(flow.meta):
		var hall := UiTheme.make_stone_button(UiText.t("exhibit.key"), func(): exhibit_requested.emit(), false, GIFT_KEY, 18)
		hall.name = "ExhibitKey"
		hall.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(hall)
	if Commissions.gifts_due(flow.meta, f) > 0:
		var gk := gift_key(f)
		gk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(gk)
	else:     # 没有可领的：留同样宽的空位，各行对齐
		var hole := _gap(GIFT_KEY)
		hole.name = "GiftHole"
		row.add_child(hole)
	row.add_child(_gap(Vector2(8, 0)))
	return p


## 停在一行上：声望、下一份赠礼，再是每一档的效果（到了的打 ✓）
func rep_tip(f: FactionDef) -> String:
	var book := flow.meta.commissions
	var lines: Array[String] = ["%s　%s" % [Names.of(f), UiText.t("commission.rep") % book.rep_of(f.id)]]
	if Commissions.gift_every(f) > 0:
		lines.append(UiText.t("gift.tip_next") % Commissions.rep_to_next_gift(flow.meta, f))
	for n in Commissions.nodes_of(f):
		lines.append("%s %d　%s" % ["✓" if Commissions.reached(book, f, n) else "　", int(n.get("rep", 0)), Commissions.node_text(n, flow.faith_defs, book, f)])
	return "\n".join(lines)


## FAVOR-01：下一样会开放什么、还差几点；全都开了就空着
func _rep_next(f: FactionDef) -> Control:
	var col := UiTheme.vbox(4)
	col.name = "RepNext"
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.custom_minimum_size.x = NEXT_W
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_stretch_ratio = NEXT_SHARE
	var book := flow.meta.commissions
	var n := Commissions.next_perk(book, f)
	if n.is_empty():
		return col
	var top := UiTheme.hbox(12)
	col.add_child(top)
	var medal := RepMedal.make(n, false, flow.faith_defs)
	medal.tip = RepMedal.tip_of(n, flow.faith_defs, book, f)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(medal)
	var words := UiTheme.vbox(2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(words)
	var what := UiTheme.make_label(Commissions.node_text(n, flow.faith_defs, book, f), 18, LIGHT)
	what.name = "What"
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.fixed_color(what, LIGHT)
	words.add_child(what)
	var left := UiTheme.make_label(UiText.t("node.need") % (int(n.get("rep", 0)) - book.rep_of(f.id)), 16, UiTheme.STONE_GOLD)
	left.name = "Need"
	UiTheme.fixed_color(left, UiTheme.STONE_GOLD)
	words.add_child(left)
	return col


## 389 第七节：这一方的【赠礼】键（约 100×56）：有可领的是主键（深底黄铜边金字）、右上红点（多于一份写份数）；没有的灰着，照样能悬停
func gift_key(f: FactionDef) -> Button:
	var due := Commissions.gifts_due(flow.meta, f)
	var fid := f.id
	var b := UiTheme.make_stone_button(UiText.t("gift.key"), func(): gift_requested.emit(fid), due > 0, GIFT_KEY, 18)
	b.name = "Gift_" + String(f.id)
	b.disabled = due <= 0
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.tooltip_text = "\n".join([UiText.t("gift.tip_due") % due, UiText.t("gift.tip_every") % Commissions.gift_every(f),
		UiText.t("gift.tip_next") % Commissions.rep_to_next_gift(flow.meta, f)])
	RedDot.attach(b, due)
	return b


func _paper(w: float = CARD_W) -> PanelContainer:
	var p := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, PAD_X, PAD_Y, PAD_X, PAD_Y)
	UiTheme.set_tone(p, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	card_paper(p, PAD_X, PAD_Y)
	p.custom_minimum_size.x = w
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return p


## 和同一排的平分整块板
static func _wide(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


## 按 [param w] 折行，板宽了跟着宽
static func _text(text: String, font: int, ink: Color, w: float) -> Label:
	var l := UiTheme.make_wrapped(text, font, ink, w)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _row(col: VBoxContainer, label_key: String, text: String, w: float = CARD_W) -> void:
	if text == "":
		return
	col.add_child(UiTheme.make_wrapped("%s：%s" % [UiText.t(label_key), text], 16, INK, w - 2.0 * PAD_X))


static func where_text(d: CommissionDef) -> String:
	var parts: PackedStringArray = []
	for s in d.stages:
		var t := UiText.t("commission.where_" + (String(s.where) if d.report.is_empty() else "report"))     # 有回营报告的，路上记完还得回营答
		if not parts.has(t):
			parts.append(t)
	return ("；" if UiText.lang == "zh" else ". ").join(parts)


## [param pick] = 前面挑定的那一样（GUILD-01：猎物）
static func task_text(d: CommissionDef, pick: String = "") -> String:
	var parts: PackedStringArray = []
	for i in d.stages.size():
		parts.append(Commissions.stage_text(d, i, pick))
	return ("；" if UiText.lang == "zh" else ". ").join(parts)


## 一张任务卡（钉着这一方颜色的钉子）
func _card(d: CommissionDef, w: float = CARD_W) -> Control:
	var book := flow.meta.commissions
	var p := _paper(w)
	p.name = "Card_" + String(d.id)
	tint(p, status_of(d))
	p.custom_minimum_size.y = CARD_H
	_wide(p)
	var inner := w - 2.0 * PAD_X
	var note := NoticeBoard.is_note(d.id)
	var col := UiTheme.vbox(6)
	p.add_child(col)
	var top := UiTheme.hflow(8)     # 左上谁的，右上去哪办 / 还剩几局。英文大字一行放不下就折行，不把一排三张顶出屏幕（清单 177）
	top.alignment = FlowContainer.ALIGNMENT_END
	top.name = "Top"
	_emblems(top, d, 28)
	var who := UiTheme.make_label(Names.of(Commissions.faction(d.faction)), 15, INK_DIM)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(who)
	if not note:
		var where := UiTheme.make_label(where_text(d), 15, INK_DIM)
		where.name = "Where"
		top.add_child(where)
	col.add_child(top)
	var title := _text(Names.of(d), 20, INK, inner)
	title.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
	col.add_child(title)
	var quote := d.reply(String(book.entry(d.id).get("pick", ""))) if book.state_of(d.id) == CommissionBook.READY else ""     # GUILD-01：办成了的写回话
	if quote != "":
		col.add_child(_text("「%s」" % quote, 16, INK_DIM, inner))
	else:
		quote = Names.pick(d.quotes, d.quote)
	if not note:     # 谁托的、怎么说的：停上去看
		p.tooltip_text = "\n".join([Names.pick(d.clients, d.client), "「%s」" % quote if quote != "" else ""].filter(func(t: String) -> bool: return t != ""))
	col.add_child(_text(task_text(d, String(book.entry(d.id).get("pick", ""))), 16, INK, inner))
	var reward := HFlowContainer.new()
	reward.name = "Reward"
	reward.add_theme_constant_override("h_separation", 10)
	reward.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reward.size_flags_vertical = Control.SIZE_SHRINK_END
	if d.funds > 0:
		reward.add_child(CoinLabel.make(d.funds, 16, INK))
	for id: Variant in d.items:     # COMM-03：给东西的也写明给什么
		reward.add_child(UiTheme.make_label(UiText.t("gift.item") % [Names.of(flow.items.get_def(StringName(String(id)))), int(d.items[id])], 16, INK))
	reward.add_child(UiTheme.make_label(rep_text(d), 16, INK))
	var opens := opens_of(d)
	if opens != &"":
		reward.add_child(UiTheme.make_label(UiText.t("commission.opens") % UiText.t(String(FACILITY_TEXT.get(opens, String(opens)))), 16, INK))
	var st := book.state_of(d.id)
	if st == CommissionBook.TAKEN and Commissions.needs_pick(d):     # 作者 2026-11-21 选 A：接下以后写明照哪张配方、现在还差什么
		_pick_line(col, d, w)
	if st == CommissionBook.TAKEN:     # COMM-01：要去的图还没开放，写明先打通哪一张
		var locked := flow.commission_locked(d)
		if not locked.is_empty():
			var lock := UiTheme.make_wrapped(UiText.t("commission.map_locked") % [Names.of(locked[0]), Names.of(locked[1])], 16, INK_DIM, w - 2.0 * PAD_X)
			lock.name = "MapLocked"
			col.add_child(lock)
	var push := Control.new()     # 作者 2026-12-03：键贴纸条下沿，一排卡的键齐平
	push.name = "Push"
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	push.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(push)
	var foot := UiTheme.hflow(10)     # 左下报酬，右下那颗键；放不下时键落到下一行靠右（清单 177）
	foot.alignment = FlowContainer.ALIGNMENT_END
	col.add_child(foot)
	foot.add_child(reward)
	var keys := UiTheme.hbox(8)
	keys.name = "Keys"
	keys.size_flags_vertical = Control.SIZE_SHRINK_END
	foot.add_child(keys)
	match st:
		CommissionBook.TAKEN:
			var s := Commissions.current_stage(book, d.id)
			var need := maxi(1, d.stages[s].count) if s >= 0 and s < d.stages.size() else 1
			if need > 1 or not (_finish_now(d) or (s >= 0 and s < d.stages.size() and (GO_TO.has(d.stages[s].goal) or d.stages[s].goal == &"compare" or not Commissions.choice_of(book, d).is_empty() or _goes_out(d, s)))):     # 有【完成】/【前往】的单件不再写 0 / 1
				keys.add_child(UiTheme.make_label("%s　%s" % [UiText.t("commission.state_taken"), UiText.t("commission.progress") % [int(book.entry(d.id).get("progress", 0)), need]], 16, INK))
			_add_action(keys, d)
			if not Commissions.is_story(d):     # 342 B2：剧情常驻，不暂缓、不放弃；纸条全带进局，不暂缓
				if not NoticeBoard.is_note(d.id):
					keys.add_child(ScrollKey.make(UiText.t("commission.pause"), func(): _do(flow.pause_commission(d.id))))
				var ab := ScrollKey.make(UiText.t("commission.abandon"), func(): _do(flow.abandon_commission(d.id)))
				ab.name = "Abandon_" + String(d.id)
				keys.add_child(ab)
		CommissionBook.READY:
			_add_action(keys, d)
		CommissionBook.PAUSED:
			keys.add_child(UiTheme.make_label(UiText.t("commission.state_paused"), 16, INK))
			_add_take(keys, d, UiText.t("commission.resume"))
			keys.add_child(ScrollKey.make(UiText.t("commission.abandon"), func(): _do(flow.abandon_commission(d.id))))
		_:
			if book.is_done(d.id) and d.tier != CommissionDef.TEMPLATE:
				keys.add_child(UiTheme.make_label(UiText.t("commission.state_done"), 16, INK))
			else:
				if Commissions.needs_pick(d):
					_add_pick(keys, d)
				_add_take(keys, d, UiText.t("commission.take"))
				_add_cart(keys, d)
				if NoticeBoard.is_note(d.id):     # 沙漏 + 还剩几局，剩 1 局标红
					var left := int((book.notes.get(String(d.id), {}) as Dictionary).get("left", 0))
					var lrow := UiTheme.hbox(4)
					lrow.name = "Left"
					lrow.add_child(_pic("hourglass", Vector2(16, 20)))
					lrow.add_child(UiTheme.make_label(UiText.t("commission.left") % left, 16, INK_DIM))
					if left <= 1:
						lrow.modulate = RED
					top.add_child(lrow)
	var pin := "pin_" + String(d.faction) if d.partner == &"" else "pin_gold"
	return _wide(_pinned(p, pin if UiTheme.art(ART + pin) != null else "pin_empty"))


## 办成这一份开哪处设施（没有 = 空）
static func opens_of(d: CommissionDef) -> StringName:
	var f := Commissions.faction(d.faction)
	for fac in f.facilities if f != null else {}:
		if StringName(String(f.facilities[fac])) == d.id:
			return StringName(String(fac))
	return &""


## 作者 2026-12-03：卡的三种状态 —— 能【完成】的、接着在办的、栏上没接的；纸色分开，排序也按这个
enum Status { READY, TAKEN, OPEN }
## 纸条底色（只染纸，字和钉子不动）：能完成 = 淡青绿；接着 = 原来的羊皮纸色；没接 = 灰白的新纸
const TINTS := {Status.READY: Color(0.86, 0.98, 0.84), Status.TAKEN: Color(1, 1, 1), Status.OPEN: Color(1.12, 1.12, 1.2)}


func status_of(d: CommissionDef) -> Status:
	var st := flow.meta.commissions.state_of(d.id)
	if st == CommissionBook.READY or (st == CommissionBook.TAKEN and _finish_now(d)):
		return Status.READY
	if st == CommissionBook.TAKEN:
		return Status.TAKEN
	return Status.OPEN


static func tint(p: Control, s: Status) -> void:
	p.self_modulate = TINTS[s]


## 按状态排：能完成的在前，接着的其次，没接的最后；同一档里保持原来的顺序
func by_status(ds: Array) -> Array:
	var out: Array = []
	for s in [Status.READY, Status.TAKEN, Status.OPEN]:
		for d in ds:
			if status_of(d) == s:
				out.append(d)
	return out


## 作者 2026-11-21：在营地别处做的那一步 → 【前往】跳到哪一页
const GO_TO := {&"smith_forge": &"smithy", &"nursery_plant": &"nursery", &"nursery_harvest": &"nursery", &"sow_change": &"nursery", &"brew_open": &"canteen", &"compare_quotes": &"smithy", &"temple_visit": &"pantheon"}     # 396 第十节：拜访神殿去万神院页


## 当场就能【完成】：办成了等点的，或停在营地报到那一步的
func _finish_now(d: CommissionDef) -> bool:
	return Commissions.finishable(flow.meta.commissions, d)


## 作者 2026-11-21：卡上的那颗键 —— 办成了 / 营地报到：【完成】（发酬金，开了设施就跳过去）；交货：【交货】（交够直接结案）；
## 打造、种地这类在营地别处做的：【前往】那一页。在局里做的没有键，办成了才出【完成】
func _add_action(row: Container, d: CommissionDef) -> void:
	var book := flow.meta.commissions
	var choice := Commissions.choice_of(book, d)
	if not choice.is_empty():     # GUILD-01：有标准答案的叫【比对】，随你挑的叫【挑选】
		var cb := ScrollKey.make(UiText.t("commission.compare" if Commissions.is_judged(choice) else "commission.choose"), func(): choice_requested.emit(d.id))
		cb.name = "Choose_" + String(d.id)
		row.add_child(cb)
		return
	if _finish_now(d):
		var fb := ScrollKey.make(UiText.t("commission.finish"), func(): finish(d.id))
		fb.name = "Finish_" + String(d.id)
		row.add_child(fb)
		return
	var s := Commissions.current_stage(book, d.id)
	if s < 0 or s >= d.stages.size():
		return
	var goal := d.stages[s].goal
	if goal == &"hand_in" and Commissions.can_report(book, d, flow.meta):
		var rb := ScrollKey.make(UiText.t("commission.hand_over"), func(): hand_in_requested.emit(d.id))
		rb.name = "Report_" + String(d.id)
		row.add_child(rb)
	elif goal == &"compare":     # ENVOY-01
		var sb := ScrollKey.make(UiText.t("commission.compare"), func(): case_requested.emit(d.id))
		sb.name = "Compare_" + String(d.id)
		row.add_child(sb)
	elif GO_TO.has(goal):
		var dest: StringName = GO_TO[goal]
		var gb := ScrollKey.make(UiText.t("commission.go"), func(): facility_requested.emit(dest))
		gb.name = "GoTo_" + String(d.id)
		row.add_child(gb)
	elif _goes_out(d, s):
		var mb := ScrollKey.make(UiText.t("commission.go"), func(): go_map(d.id))     # COMM-01：指定了图的去出征页，那张图先挑好
		mb.name = "GoTo_" + String(d.id)
		row.add_child(mb)


## COMM-01：这一步要出征去办、现在就去得了
func _goes_out(d: CommissionDef, s: int) -> bool:
	return Commissions.is_story(d) and d.stages[s].where != CommissionStage.CAMP and (d.stages[s].goal == &"carry_kinds" or flow.commission_map(d) != null)


## COMM-01：去出征页，要去的那张图在开局屏先挑好
func go_map(id: StringName) -> void:
	var c := flow.commission_map(Commissions.def(id))
	flow.wanted_chapter = c.id if c != null else &""
	facility_requested.emit(&"expedition")


## 【完成】：办成了的领酬；停在营地报到的当场办掉。开了设施就跳到那一页（材料倾向在出征页）。返回结果
func finish(id: StringName) -> Dictionary:
	var got := flow.claim_commission(id) if Commissions.is_ready(flow.meta.commissions, id) else flow.report_commission(id)
	rebuild()
	if not bool(got.get("ok", false)):
		return got
	changed.emit()
	var fac := StringName(String((got.get("got", {}) as Dictionary).get("opens", "")))
	if fac != &"":
		facility_requested.emit(&"expedition" if fac == &"bias" else fac)
	reported.emit(got)     # 跳页会清告示：先跳再说「X 开放了」
	return got


func _add_take(row: Container, d: CommissionDef, text: String) -> void:
	var pick := StringName(String(_picks.get(d.id, "")))
	var why := Commissions.why_not(flow.meta.commissions, d, pick, flow.commission_picks())
	var b := ScrollKey.make(text, func(): take(d.id))
	b.name = "Take_" + String(d.id)
	b.disabled = why != ""
	if why != "":
		b.tooltip_text = UiText.t("commission.why_" + why)
	row.add_child(b)


## 配方实验接下以后：照哪张配方；现在打不出就写差什么（素材不够、钱不够……）
func _pick_line(col: VBoxContainer, d: CommissionDef, w: float) -> void:
	var r := SmithRecipeDef.find(flow.smith_recipes, StringName(String(flow.meta.commissions.entry(d.id).get("pick", ""))))
	if r == null:
		return
	var out := flow.items.get_def(r.output) if flow.items != null else null
	var line := UiText.t("commission.pick_for") % (Names.of(out) if out != null else String(r.id))
	var why := Smithy.can_forge(flow.meta, r, flow.items)
	if why != "":
		line += "　" + why
	var l := UiTheme.make_wrapped(line, 16, INK_DIM, w - 2.0 * PAD_X)
	l.name = "PickFor"
	col.add_child(l)


## 配方实验：学会了的铁匠配方下拉（没有就灰着写原因）
func _add_pick(row: Container, d: CommissionDef) -> void:
	var picks := flow.commission_picks()
	var opt := OptionButton.new()
	opt.name = "Pick_" + String(d.id)
	opt.add_item(UiText.t("commission.pick"))
	opt.set_item_disabled(0, true)
	for i in picks.size():
		var r := SmithRecipeDef.find(flow.smith_recipes, picks[i])
		opt.add_item(Names.of(flow.items.get_def(r.output)) if r != null and flow.items.get_def(r.output) != null else String(picks[i]))
		opt.set_item_metadata(i + 1, String(picks[i]))
	var cur := String(_picks.get(d.id, ""))
	opt.select(0)
	for i in range(1, opt.item_count):
		if String(opt.get_item_metadata(i)) == cur:
			opt.select(i)
	opt.disabled = picks.is_empty()
	if picks.is_empty():
		opt.tooltip_text = UiText.t("commission.no_pick")
	opt.item_selected.connect(func(i: int):
		_picks[d.id] = String(opt.get_item_metadata(i)) if i > 0 else ""
		rebuild())
	row.add_child(opt)


## 接下（配方实验用选中的那张）。返回空串 = 接了
func take(id: StringName) -> String:
	var why := flow.take_commission(id, StringName(String(_picks.get(id, ""))))
	if why == "":
		_picks.erase(id)
		changed.emit()
	rebuild()
	return why


## 342 B2：营地当场那一步（【交货】；营地报到走 [method finish]）。[param uids]：交货窗里挑的那几件（空 = 默认挑法）。
## 返回 [method GameFlow.report_commission] 的结果
func report(id: StringName, uids: Array = []) -> Dictionary:
	var got := flow.report_commission(id, uids)
	if bool(got.get("ok", false)):
		changed.emit()
		reported.emit(got)
	rebuild()
	return got


## GUILD-01：营地里挑了 [param pick]。返回 [method GameFlow.choose_commission] 的结果
func choose(id: StringName, pick: String) -> Dictionary:
	var got := flow.choose_commission(id, pick)
	if bool(got.get("ok", false)):
		changed.emit()
		reported.emit(got)
	rebuild()
	return got


## ENVOY-01：营地里核对，点第 [param line] 处。返回 [method GameFlow.compare_commission] 的结果（点错不刷新）
func compare(id: StringName, line: int) -> Dictionary:
	var got := flow.compare_commission(id, line)
	if bool(got.get("ok", false)):
		changed.emit()
		reported.emit(got)
		rebuild()
	return got


## 测试 / 键用：选一张配方
func set_pick(id: StringName, recipe: StringName) -> void:
	_picks[id] = String(recipe)
	rebuild()


func _do(ok: bool) -> void:
	if ok:
		changed.emit()
	rebuild()


## 回执：最近几条（谁收到了什么、哪一步要重做）
func _receipts() -> PanelContainer:
	var rows: Array = []
	for r in flow.meta.commissions.receipts:
		var d := Commissions.def(StringName(String(r.get("id", ""))))
		if d != null:
			rows.append(receipt_text(r))
		if rows.size() >= RECEIPTS_SHOWN:
			break
	if rows.is_empty():
		return null
	var p := _paper()
	p.name = "Receipts"
	var col := UiTheme.vbox(4)
	p.add_child(col)
	var head := UiTheme.make_label(UiText.t("commission.receipts"), 18, INK)
	head.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
	col.add_child(head)
	for t in rows:
		col.add_child(UiTheme.make_wrapped(String(t), 15, INK_DIM, CARD_W - 2.0 * PAD_X))
	return p


static func receipt_text(r: Dictionary) -> String:
	var d := Commissions.def(StringName(String(r.get("id", ""))))
	var line := UiText.t("commission.rcpt_" + String(r.get("kind", "done"))) % (Names.of(d) if d != null else String(r.get("name", "")))
	var reply := d.reply(String(r.get("pick", ""))) if d != null and String(r.get("kind", "done")) == "done" else ""     # GUILD-01：回话留在回执里
	return line if reply == "" else "%s　「%s」" % [line, reply]
