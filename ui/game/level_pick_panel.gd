## 372：升级选牌 —— 地图屏上叠一层（不是单独一屏）：三张牌挑一张，下面「重选」「禁用」（396 起万神院还给「跳过」）几个键写着还剩几次。
## 挑完还有待选（一次升了几级、无信者多给的一次）就接着出下一批；都挑完自己收起。
## 作者 12-25（草图 level.html，只摆牌）：顶上一排等级（[LevelSteps]），中间是牌，那排键固定在底下；整页大小不变
## 牌面是作者定的 A 羊皮纸（`assets/ui/level/`）：上沿正中压一条类别条，圆章里放牌的图标，下面牌名、效果，底部写拿了是第几层
class_name LevelPickPanel
extends VBoxContainer

signal done()
## 换了背景（[member look]、[member grand]）
signal dressed()
signal relief_changed(count: int)
## 几块石碑、牌正好嵌在碑里；0 = 牌不照石碑摆
var carved := 0

## P07-1R：「用背包试摆」那一行的字（局部双语）
const LAYOUT_TEXT := {
	"key": {"zh": "用背包试摆", "en": "Try with my pack"},
	"note": {"zh": "试摆不会选牌或移动本局物品", "en": "Trying won't pick a card or move your items"},
	"stale": {"zh": "牌或物品有变化，请重新试摆", "en": "Cards or items changed. Try the layout again."},
}

## 整页里面多大：平时三选一是一块石板；质变铺满全屏（[PickBackdrop]），里面高 [constant LOOK_H]
const PAGE_ROW := Vector2(1120, 610)
const LOOK_H := 850.0
## 牌只有两种大小（作者 12-27：「没有上下对齐也没有统一每张牌的尺寸大小」）：平常一种，开局摊开五张以上用小的。
## 牌面只有图和名字（作者 12-28），停在牌上才在旁边弹出说明（[PickSheet]）
const CARD_W := 332.0
const CARD_H := 440.0
const CARD_GAP := 26.0
const TILE_W := 262.0
const TILE_H := 330.0
const TILE_GAP := 22.0
## 摊开超过这么多张：牌窄一档，照样两行摆下（【技艺】之神有十二张）
const TILES_MANY := 10
const TILE_TIGHT_W := 230.0
const TILE_TIGHT_GAP := 12.0
## 神殿的牌之间立着柱子，隔开一点
const PILLAR_GAP := 58.0
## 到这么多张还用平常大小
const CARDS_FEW := 4
## 平常摆这么多张
const CARDS_USUAL := 3
const ART_CARD := "level/card_parchment"
const ART_CARD_GOD := "level/card_parchment_god"
const ART_MEDALLION := "level/medallion"
## 类别条，往上探出牌面
const RIBBON := Vector2(108, 34)
const RIBBON_OUT := 17.0
## 牌四周镶边、发亮伸出去多少
const EDGE := 14
## 图离牌边多远
const CARD_PAD := 13.0
## 牌名压在图的下沿（作者 12-28：「让牌名放在半透明黑色遮罩上，盖住卡面的底部」）
## 遮罩从上往下由浅到深（作者 12-28），比牌名那条高出一截，淡进图里
const BAND := Color(0.0, 0.0, 0.0, 0.85)
const BAND_FADE := 1.8
const BAND_INK := Color("fff6df")
const BAND_H := 72.0
const TILE_BAND_H := 56.0
const NAME_SIZE := 32
const TILE_NAME := 26
const NAME_PAD := 8.0
const NAME_MIN := 14
const TAG_SIZE := 19
const LAYER_SIZE := 17
## 弹出来的说明离牌、离屏幕边多远，里面留多宽的边
const TIP_GAP := 10.0
const TIP_EDGE := 14.0
const TIP_PAD := 24
## 说明的字号；放不下就一号一号缩，最小 [constant BODY_MIN]
const BODY_SIZE := 23
const BODY_MIN := 12
const BREAK_TRIES := 4     # 为了不让引擎自己断行，最多缩几号
## 437：折行时每行比说明栏窄这么多，量出来的宽和排出来的宽差一点也不会被自动折行再拆一次
const WRAP_SLACK := 4.0
## 大数字式排版（作者 12-25）：句子里的数字比量的时候大一点，再多留些
const FACE_SLACK := 12.0
## 普通选牌、二级选项都排成一行
const ROW := 99
const ADVANCE_PARALLEL := &"card_mechanist_parallel"
const ADVANCE_SERIES := &"card_mechanist_series"
const ADVANCE_TRAIN := &"card_mechanist_train"
const SCAVENGER_LAUNCHER := &"card_scavenger_launcher"
const SCAVENGER_SALVO := &"card_scavenger_salvo"
const SCAVENGER_GUARD := &"card_scavenger_guard"
const LAYER_INK := Color("7a5a30")
## 408（作者 12-12）：磐石牌面底部按现在的背包算出的那一行（开场护甲、负重）
const PREVIEW_BIG := 20
## 作者 12-25：「现在有多少」单独放在底部一块深色牌子上
const NOW_BG := Color("4a3a28")
const NOW_INK := Color("f6ead0")
const NOW_SIZE := 17
const NOW_PAD := 8
const KEY_SIZE := Vector2(150, 48)
const KEY_FONT := 18
const KEY_LINE := Color("b89a6a")
const KEY_HOVER := Color("7a5a30")

var level: LevelModule = null
## 点了「删除」，等玩家点一张
var removing := false
var _advance_back: Button
var _advance_dirs: Array[int] = []
var _advance_entry := -1
var _advance_kind := &""
var _advance_open := false

var steps: LevelSteps
var journal := false
var counter := false
var _bower := false
var _material_tip: HoverTip
var _title: Label
var _cards: CardRows
## 停在牌上弹出的说明，每张牌一页，只露出指着的那张（[method _point]）。不接鼠标，盖住的牌照样点得到
var _side: BoxContainer
var _pointed: Control = null
var _dwell := 0.0
var _away := 0.0
var _pinned := false
var _hovered: Control
## 这一批用小牌（开局摊开五张以上）
var _small := false
var _tight := false
## 铺满全屏的背景（作者 12-27）：信仰的质变 [constant PickBackdrop.TEMPLE]，角色的质变 [constant PickBackdrop.STARS]，平时空着用石板
var look := &""
## 开局那一次摊开选，背景用更大的一版
var grand := false
var _head_room: Control
var _middle: ScrollContainer
var _row_layout: VBoxContainer
var _reroll: Button
var _keys: HBoxContainer     # 434：三个键都没摆时整行藏起来
var _remove: Button
var _skip: Button
## KIT-02 抄经夹：点了「夹住」键、等玩家点一张
var _folder: Button
var folding := false
## FACTION-05【静思】：点了键、等玩家点一张；复诵（改成隔一次）/ 放弃 那颗键
var _still: Button
var stilling := false
var _late: Button
var _note: Label
## P07-1R：试摆用的本局（选牌宿主填；null = 不给入口）、那颗键、开着的试摆窗（null = 没开）
var layout_run: RunState = null
var layout_key: Button = null
var layout_window: P07EarthLayoutWindow = null
## P07-L1-16：普通牌下面那一排角色牌（没有可选的就藏着）
var role_box: P07EncounterActionsCards = null
var _layout_row: HBoxContainer
var _layout_note: Label
## 上一次因为本局有变化关掉了试摆：这一行写「请重新试摆」（下一次开窗或换批就清掉）
var _layout_stale := false


func _init(p_level: LevelModule) -> void:
	level = p_level
	add_theme_constant_override("separation", 14)
	custom_minimum_size = PAGE_ROW
	_head_room = Control.new()
	_head_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head_room.visible = false
	add_child(_head_room)
	steps = LevelSteps.new()
	add_child(steps)
	_title = UiTheme.make_label("", 22)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_plate(_title))
	_note = UiTheme.make_label("", 15, UiTheme.INK_SOFT)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_plate(_note))
	var scroll := UiTheme.vscroll()     # 角色牌、进化的几十种选法放不下时才滚
	scroll.name = "Middle"
	_middle = scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	var middle := UiTheme.vbox(14)
	_row_layout = middle
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pad := UiTheme.margins(MarginContainer.new(), EDGE, int(RIBBON_OUT), EDGE, EDGE)     # 类别条往上探出来的那一截不被滚动框裁掉，四边的光和菱形角也一样
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_child(middle)
	scroll.add_child(pad)
	_cards = CardRows.new()
	_cards.draw.connect(_draw_counter)
	_cards.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_cards.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	middle.add_child(_cards)
	_side = BoxContainer.new()
	_side.name = "Side"
	_side.top_level = true
	_side.z_index = 50
	_side.visible = false
	_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side.resized.connect(_place_side)
	add_child(_side)
	role_box = P07EncounterActionsCards.new(self)     # P07-L1-16：角色牌（「留一手」）在普通牌下面，可展开，和普通牌合选一张
	middle.add_child(role_box)
	_keys = UiTheme.hbox(16)
	_keys.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_keys)
	_reroll = _key(reroll)
	_reroll.name = "Reroll"
	KeyWalk.risky(_reroll)
	_keys.add_child(_reroll)
	_remove = _key(toggle_remove)
	_remove.name = "Remove"
	_keys.add_child(_remove)
	_skip = _key(skip)     # 396：万神院 60 起才有
	_skip.name = "Skip"
	KeyWalk.risky(_skip)
	_keys.add_child(_skip)
	_folder = _key(toggle_folder)
	_folder.name = "Folder"
	_keys.add_child(_folder)
	_still = _key(toggle_still)
	_still.name = "Still"
	_keys.add_child(_still)
	_late = _key(toggle_late)
	_late.name = "StillLate"
	_keys.add_child(_late)
	_advance_back = _key(_close_advance)
	_advance_back.name = "AdvanceBack"
	_keys.add_child(_advance_back)
	_layout_row = UiTheme.hbox(12)     # P07-1R：单列一行，和上面重选等键隔开
	_layout_row.name = "LayoutRow"
	_layout_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_layout_row.visible = false
	add_child(_layout_row)
	layout_key = UiTheme.flat_key(layout_tx("key"), UiTheme.PAPER, KEY_LINE, KEY_HOVER, UiTheme.INK, Vector2(220, KEY_SIZE.y), KEY_FONT)
	layout_key.name = "LayoutTry"
	layout_key.pressed.connect(func(): open_layout())
	_layout_row.add_child(layout_key)
	_layout_note = UiTheme.make_label(layout_tx("note"), 14, UiTheme.INK_SOFT)
	_layout_row.add_child(_layout_note)
	var board := _board()
	if board != null:
		board.changed.connect(refresh_previews)     # 408：背包里挪了东西，磐石那一行跟着变
	rebuild()


func _board() -> GridInventory:
	return level.run_state().board if level != null and level.run_state() != null else null


## 388：标题和提示坐在浅石小格上（不是裸字，报告 385 的石刻）；字藏了格跟着藏
static func _plate(label: Label) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = UiTheme.PANEL_HUD_WELL
	UiTheme.apply_tone(p, UiTheme.PANEL_HUD_WELL)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(label)
	label.visibility_changed.connect(func(): p.visible = label.visible)
	return p


func rebuild() -> void:
	_keys.show()
	_drop_cards()
	if level == null or level.pending() <= 0:
		_advance_dirs.clear()
		_advance_entry = -1
		_advance_kind = &""
		_advance_open = false
		return
	var cur := level.current_pick()
	var ids := level.offer()
	_resolve_advance(ids)
	var lv := int(cur.get("level", level.level()))
	var qual := bool(cur.get("qual", false))
	var seed_pick := bool(cur.get("seed", false))
	var converting := bool(cur.get("convert", false))
	journal = not qual and not converting
	# 甄选沿用便条。若材料不足三件，回到可变张数的记录册。
	_bower = seed_pick and ids == [NatureCyclePerk.SEED_KEEP, NatureCyclePerk.SEED_PICK]
	counter = _bower or (bool(cur.get("earth_select", false)) and ids.size() == 3)
	steps.visible = qual and not converting and not seed_pick
	if steps.visible:
		steps.show_level(lv, level.level(), level.rules().qual_levels, level.rules().level_cap, qual and lv <= 1)
	if converting:     # 396【改信】：连着弹的是换神后的重选
		_title.text = UiText.t("level.convert_pick") % level.repicks_left()
	elif seed_pick:     # 388 自然【初种】长了一阶：继续培育还是采摘
		_title.text = UiText.t("level.earth_select") if bool(cur.get("earth_select", false)) else UiText.t("level.seed_choice")
	_title.visible = converting or (seed_pick and not counter)
	var notes: Array[String] = []
	var own := level.run_state() != null and bool(P07FaithlessRun.slot(level.run_state())["open"])     # P07-L1-04：无信者的专属牌
	var special := qual and (own or not bool(cur.get("generic", false)))     # 真有质变牌可选；改发通用牌的那次照平时
	grand = special and level.opening_spread()
	_small = (journal or special and not own) and ids.size() > CARDS_FEW     # 记录册一行摆五张大牌会出屏（CHK-1225-102）
	_tight = _small and ids.size() > TILES_MANY
	_dress((PickBackdrop.STARS if level.god() == &"" else PickBackdrop.TEMPLE) if special else &"")
	if not own and bool(cur.get("generic", false)):
		notes.append(UiText.t("level.qual_faithless") if level.is_humanist() else UiText.t("level.qual_none"))
	var train_hint := train_upgrade_hint(level, lv, ids)
	if train_hint != "":
		notes.append(train_hint)
	if removing:
		notes.append(UiText.t("level.defer_tip") % LevelDefer.ROUNDS if level.defers() else UiText.t("level.remove_tip"))
	if folding:
		notes.append(UiText.t("kit.folder_tip"))
	if stilling:
		notes.append(UiText.t("still.tip"))
	if StillPick.can_drop(level):
		notes.append(UiText.t("still.wait") % _card_name(StringName(StillPick.card(level))))
	_note.text = UiText.t("tip.gap").join(notes)
	_note.visible = not notes.is_empty()
	var avoid := P07EarthAvoid.note(level)     # P07-L1-01：这一批按本趟暂避判过：避开 / 本批暂不避开 / 本批原本就不可选
	if avoid != "":
		notes.append(avoid)
		_note.text = UiText.t("tip.gap").join(notes)
		_note.visible = true
	if _advance_open:
		if _advance_kind == &"scavenger":
			_title.text = UiText.pick({"zh":"废料投射进阶 · 散装齐射 / 护身弹", "en":"Scrap Projectile Upgrade · Salvo / Guard"})
		else:
			_title.text = UiText.pick({"zh":"传动进阶 · 并联 / 串联", "en":"Transmission Upgrade · Parallel / Series"})
		_title.visible = true
		for idx in _advance_dirs:
			_cards.add_child(_card(idx, ids[idx]))
		_reroll.visible = false
		_remove.visible = false
		_skip.visible = false
		_folder.visible = false
		_still.visible = false
		_late.visible = false
		_advance_back.text = UiText.pick({"zh":"返回", "en":"Back"})
		_advance_back.disabled = false
		_advance_back.visible = true
		_keys.visible = true
		_lay_cards()
		return
	var ordinary: Array[int] = []
	for i in ids.size():
		if _advance_entry < 0 or i == _advance_entry or not _advance_dirs.has(i):
			ordinary.append(i)
	if special and not own:
		ordinary.sort_custom(func(a: int, b: int) -> bool: return String(ids[a]) < String(ids[b]))     # 位置固定，不随种子变
	if own:     # 无信者安德烈乌斯：这一位只出他的专属牌
		ordinary.clear()
		for cid in P07FaithlessRun.shown(level.run_state()):
			_cards.add_child(P07FaithlessRunCards.make(self, cid, choose_own.bind(cid)))
	for i in ordinary:
		_cards.add_child(_advance_card(i, ids) if i == _advance_entry else _card(i, ids[i]))
	var evolve: Button = null
	if not removing and MechanistCase.can_evolve(level):
		var below := ordinary.size() > CARDS_USUAL     # 多摆了牌，右边放不下：挪到下面那排键里（CHK-1225-104）
		var button := _key(_evolve_menu) if below else Button.new()
		button.name = "Evolve"
		var stage := MechanistCase.stage(level.run_state())
		var caption: String = UiText.t("evolve.stage_%d" % mini(stage, 3))
		button.text = UiText.t("evolve.key") % [caption, floori(float(level.current_pick().level) / 5.0) - stage]
		if below:
			button.text = button.text.replace("\n", UiText.t("tip.gap"))
			button.ready.connect(func(): button.custom_minimum_size.x = button.get_minimum_size().x + 32.0)     # 字长，两头留边
			_keys.add_child(button)
			_keys.move_child(button, 0)
			evolve = button
		else:
			button.pressed.connect(_evolve_menu)
			_cards.add_child(button)
	_lay_cards()
	if role_box != null:
		role_box.refresh()
	_reroll.visible = level.rerolls_total() > 0     # 434：万神院没开【重选】就不摆
	_reroll.text = UiText.t("level.reroll") % level.rerolls_left()
	_reroll.disabled = level.rerolls_left() <= 0 or seed_pick or ordinary.is_empty()
	if own or qual and level.opening_spread():
		_reroll.visible = false     # 全摆出来了，没有可换的
	_reroll.tooltip_text = UiText.t("level.reroll_tip") if level.rerolls_left() > 0 else UiText.t("level.none_left")
	_remove.visible = level.removals_total() > 0     # 434：没点科技【禁用】就不摆
	var hold := level.defers()     # TECH-TREE-03：科技换成了【暂缓】
	_remove.text = UiText.t("level.defer" if hold else "level.remove") % level.removals_left()
	_remove.disabled = level.removals_left() <= 0 or seed_pick
	_remove.tooltip_text = (UiText.t("level.defer_tip") % LevelDefer.ROUNDS if hold else UiText.t("level.remove_tip")) if level.removals_left() > 0 else UiText.t("level.none_left")
	_remove.modulate = Color(1.0, 0.86, 0.7) if removing else Color.WHITE     # 等着点一张：键染暖色
	_skip.visible = level.skips_total() > 0
	_skip.text = UiText.t("level.skip") % level.skips_left()
	_skip.disabled = level.skips_left() <= 0 or seed_pick
	_skip.tooltip_text = UiText.t("level.skip_tip") if level.skips_left() > 0 else UiText.t("level.none_left")
	_folder.visible = _tools() != null and _tools().folder_open(level)
	folding = folding and _folder.visible
	_folder.text = UiText.t("kit.folder")
	_folder.tooltip_text = UiText.t("kit.folder_tip")
	_folder.modulate = Color(1.0, 0.86, 0.7) if folding else Color.WHITE
	_advance_back.visible = false
	_still.visible = StillPick.open(level)     # FACTION-05：没有【跳过】就不摆
	stilling = stilling and _still.visible
	_still.text = UiText.t("still.key")
	_still.tooltip_text = UiText.t("still.tip")
	_still.modulate = Color(1.0, 0.86, 0.7) if stilling or StillPick.marking(level) else Color.WHITE
	var dropping := StillPick.can_drop(level)
	_late.visible = (dropping or StillPick.late_open(level))
	_late.text = UiText.t("still.drop" if dropping else "still.late")
	_late.tooltip_text = UiText.t("still.drop_tip" if dropping else "still.late_tip")
	_late.modulate = Color(1.0, 0.86, 0.7) if not dropping and bool(level.still.get(StillPick.LATE, false)) else Color.WHITE
	_keys.visible = _reroll.visible or _remove.visible or _skip.visible or _still.visible or _late.visible or evolve != null
	_refresh_layout()


## 牌面说明的富文本：居中，数字上色
static func body_bbcode(text: String, terms: Array = []) -> String:
	return "[center]%s[/center]" % Glossary.mark_rich(Glossary.bonus_numbers(text), terms)     # 作者 12-05：关键词标出来（下划线 + 词条色）


## 437：按这块富文本现在的字体字号，把说明按分句折好（「，」「；」后断，数和单位不拆，几行长短接近）
static func wrap_body(body: RichTextLabel, text: String, font_px: int = 0) -> String:
	if text.contains("["):
		return text     # 自带标签的（图标等）不量，交给自动折行
	var font := body.get_theme_font(&"normal_font")
	var px := UiTheme.sz(font_px) if font_px > 0 else body.get_theme_font_size(&"normal_font_size")
	if font == null:
		return text
	var measure := func(s: String) -> float: return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return ClauseWrap.wrap(text, (body.custom_minimum_size.x) - (FACE_SLACK if font_px > 0 else WRAP_SLACK), measure)


## 牌面说明按大数字式排好（作者 12-25）；[param px] = 说明字号。数字能单独拿出来的（[method CardFaceText.build]）放进 [param value]，不随说明缩小
static func lay_body(body: RichTextLabel, px: int, value: RichTextLabel = null, value_px: int = 0) -> void:
	var raw := String(body.get_meta(&"card_text", ""))
	if raw == "":
		return
	var fold := func(text: String, font_px: int) -> String: return wrap_body(body, text, font_px)
	var make := func(at: int) -> PackedStringArray:
		return CardFaceText.build(raw, body.get_meta(&"card_terms", []), at, int(body.get_meta(&"card_step", 0)), int(body.get_meta(&"card_most", 0)), body.custom_minimum_size.x, fold)
	UiTheme.rich_size(body, px)
	if body.has_meta(&"journal_slip"):
		var slip := preload("res://ui/game/journal/slip.gd").paragraph(raw, body.get_meta(&"card_terms", []),
				int(body.get_meta(&"card_step", 0)), int(body.get_meta(&"card_most", 0)), fold, px)
		UiTheme.set_rich(body, slip)
		return
	UiTheme.set_rich(body, make.call(px)[0])
	if value != null:
		UiTheme.rich_size(value, value_px)
		UiTheme.set_rich(value, make.call(value_px)[1])


#region 几张牌对齐（作者 12-27）
## 按这一批摆几张定每行几张：平常一行；小牌五张以内一行，再多分两行，上多下少，各行居中
func _lay_cards() -> void:
	var n := _cards.get_child_count()
	_cards.per_row = ROW if not _small or n <= 5 else ceili(n / 2.0)
	_cards.gap = TILE_TIGHT_GAP if _tight else TILE_GAP if _small else PILLAR_GAP if look == PickBackdrop.TEMPLE else CARD_GAP
	if counter:
		_cards.gap = 8.0
	elif journal:
		_cards.gap = TILE_GAP if _small else 29.0
	var trio := look == PickBackdrop.STARS and n >= 1 and n <= 3 and not _small     # 一到三张各有一块石碑（CHK-1225-103）
	_row_layout.alignment = BoxContainer.ALIGNMENT_BEGIN if trio else BoxContainer.ALIGNMENT_CENTER
	_put_note(trio)
	if trio:
		_head_room.show()
		_head_room.custom_minimum_size.y = 90
		if _title.visible:     # 传动进阶那一页有标题：占顶上空着的那一截，牌还在碑里
			var plate := _title.get_parent() as Control
			move_child(plate, 0)
			_head_room.custom_minimum_size.y = maxf(0.0, 90.0 - plate.get_combined_minimum_size().y - get_theme_constant("separation"))
		_cards.gap = 160
	carved = n if trio else 0
	if trio:
		for btn in _cards.get_children():
			if not btn.has_node("StoneFace"):
				carved = 0
				break
	if carved > 0:
		for btn in _cards.get_children():
			btn.get_node("StoneFace").use_carved_frame()
	relief_changed.emit(carved)
	_align.call_deferred()


## 提示平常在牌上面。三块石碑的凹槽位置固定，提示会把牌推下去，挪到牌和键中间（CHK-1225-99）
func _put_note(below: bool) -> void:
	var head := _title.get_parent()     # 进阶那一页把标题提到了最上面，先放回等级条下面
	move_child(head, 0)
	move_child(head, steps.get_index())
	var plate := _note.get_parent()
	move_child(plate, head.get_index() + 1)
	if below:
		move_child(plate, _middle.get_index())


## 每一页定好字号
func _align() -> void:
	if not is_inside_tree():
		return
	for sheet in _side.get_children():
		(sheet as PickSheet).fit(get_viewport_rect().size.y - TIP_EDGE * 2.0)
	if not get_tree().process_frame.is_connected(_look_under_mouse):
		get_tree().process_frame.connect(_look_under_mouse, CONNECT_ONE_SHOT)


## 换了一批牌、鼠标没动（键盘走着时框就是鼠标）：新牌收不到进入，牌排好以后让引擎按现在的位置重新认一次
func _look_under_mouse() -> void:
	if is_inside_tree():
		get_viewport().update_mouse_cursor_state()


## 这张牌的那一页；没有（机关匣进化那颗键）= null
static func sheet_of(card: Control) -> PickSheet:
	return card.get_meta(&"sheet") as PickSheet if card != null and card.has_meta(&"sheet") else null


## 停在一张牌上：它亮着，旁边弹出它的说明；null = 离开了，收起来
func _point(card: Control) -> void:
	_hovered = card
	if _pinned:
		return
	if _pointed != card:
		_dwell = 0.0
		_away = 0.0
		if journal and sheet_of(card) != null:
			sheet_of(card).pin_terms(false)
	_pointed = card
	for c in _cards.get_children():
		var trim := c.get_node_or_null("Trim") as PickCardTrim
		if _bower and c.has_node("Title"):
			var tag := c.get_node("Title") as Label
			tag.scale = Vector2.ONE * (1.1 if c == card else 1.0)
			UiTheme.fixed_color(tag, Color("266032") if c == card else Color("482712"))
		elif counter and c.has_node("Art"):
			var pic := c.get_node("Art") as Control
			pic.scale = Vector2.ONE * (1.09 if c == card else 1.0)
			pic.modulate = Color(1.12, 1.12, 1.12) if c == card else Color.WHITE
		if trim != null:
			trim.light(c == card)
		if sheet_of(c) != null:
			sheet_of(c).visible = c == card
	_side.visible = sheet_of(card) != null
	_place_side()


func _unpoint(card: Control) -> void:
	if _hovered == card:
		_point(null)


## 便签不截获点击。固定后允许鼠标越过相邻卡牌移到说明上。
func _process(delta: float) -> void:
	if not journal or not _side.visible or not is_visible_in_tree() or not is_instance_valid(_pointed):
		return
	var sheet := sheet_of(_pointed)
	if sheet == null or not sheet.has_terms():
		return
	if _pinned:
		if _hovered == _pointed or _side.get_global_rect().has_point(get_global_mouse_position()):
			_away = 0.0
		else:
			_away += delta
			if _away >= HoverTip.AWAY_SEC:
				_pinned = false
				_point(_hovered)
		return
	_dwell += delta
	var progress := HoverTip.pin_progress(_dwell)
	if progress > 0.0:
		sheet.pin_progress(progress)
	if progress >= 1.0:
		_pinned = true
		sheet.pin_terms(true)
		_place_side()


func _input(event: InputEvent) -> void:
	if _pinned and event.is_action_pressed(&"ui_cancel") and is_visible_in_tree():
		_pinned = false
		_point(null)
		get_viewport().set_input_as_handled()


## 优先放在整组牌外。窄屏比较遮住的面积，先保住正在看的牌，再保住邻牌。
func _place_side() -> void:
	if not _side.visible or not is_instance_valid(_pointed) or not is_inside_tree():
		return
	_side.reset_size()
	var at := _pointed.get_global_rect()
	var group := _cards.get_global_rect()
	var room := get_viewport_rect().grow(-TIP_EDGE)
	var extent := _side.size
	var limit := (room.end - extent).max(room.position)
	# 两侧不足时贴角放，给中间的等级条、试摆键和顶栏留空。
	var top := maxf(84.0, group.position.y - TIP_GAP - extent.y)
	var bottom := group.end.y + TIP_GAP
	var left := group.position.x - TIP_GAP - extent.x
	var right := group.end.x + TIP_GAP
	var side_y := at.get_center().y - extent.y * 0.5 if journal else at.position.y
	var prefer_left := at.get_center().x > group.get_center().x
	var best := INF
	for pos: Vector2 in [
		Vector2(left if prefer_left else right, side_y),
		Vector2(right if prefer_left else left, side_y),
		Vector2(room.position.x if prefer_left else limit.x, top),
		Vector2(limit.x if prefer_left else room.position.x, top),
		Vector2(room.position.x, bottom), Vector2(limit.x, bottom)]:
		var box := Rect2(pos.clamp(room.position, limit), extent)
		var cost := box.intersection(group).get_area()
		if box.intersects(at):
			cost += extent.x * extent.y + box.intersection(at).get_area()
		if cost < best:
			best = cost
			_side.position = box.position
			if is_zero_approx(cost):
				break


func _drop_cards() -> void:
	if _material_tip != null:
		_material_tip.hide_tip()
	_pinned = false
	_hovered = null
	_pointed = null
	_side.visible = false
	for box: Control in [_cards, _side]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	var evolve := _keys.get_node_or_null("Evolve")
	if evolve != null:
		_keys.remove_child(evolve)
		evolve.queue_free()


## 质变和记录册都隐藏等级排。
func _dress(p_look: StringName) -> void:
	look = p_look
	steps.night = look == PickBackdrop.STARS
	if look != &"":
		steps.hide()
	_head_room.visible = look != &"" and not grand
	_head_room.custom_minimum_size.y = PickBackdrop.GABLE if look == PickBackdrop.TEMPLE else PickBackdrop.SKY
	custom_minimum_size = PAGE_ROW if look == &"" else Vector2(PAGE_ROW.x, LOOK_H)
	var pad := _row_layout.get_parent() as MarginContainer
	var heading := _title.get_parent() as PanelContainer
	if journal:
		var paper := StyleBoxEmpty.new()
		paper.content_margin_top = 12
		UiTheme.box_panel(heading, paper)
	else:
		heading.remove_theme_stylebox_override("panel")
	# 有重选等操作栏时，仍给完整的第一排和探出牌面的织带留足高度。
	_middle.custom_minimum_size.y = (TILE_H if _small else CARD_H) + 60.0 if journal else 0.0
	_cards.queue_redraw()
	if _bower:
		custom_minimum_size = Vector2(980, 588)
		_middle.custom_minimum_size.y = 588
		UiTheme.margins(pad, 0, 110, 0, 12)
	elif counter:
		custom_minimum_size = Vector2(1220, 480)
		_middle.custom_minimum_size.y = 480
		UiTheme.margins(pad, 0, 100, 0, 50)
	elif journal:
		custom_minimum_size = Vector2(1090, 520)
		# 特殊选牌回到记录册时多一行题头，牌底给书页下缘的装饰线留白。
		var extra := 40 if _title.visible else 0
		_middle.custom_minimum_size.y += extra
		UiTheme.margins(pad, EDGE, 30, EDGE, 30 + extra)
	else:
		UiTheme.margins(pad, EDGE, int(RIBBON_OUT), EDGE, EDGE)
	dressed.emit()


## 牌下面还有没有东西：那排键、试用的那几块、「先试摆」。悬浮说明（[member _side]、材料窗）不占页面，不算：算进去书会跟着它变高变矮
func has_foot() -> bool:
	for i in range(_middle.get_index() + 1, get_child_count()):
		var c := get_child(i) as Control
		if c != null and not c.top_level and c.visible:
			return true
	return false


## [PickBackdrop] 照着画的地方（全局坐标）：门头、每张牌、中间那一格
func stage_rects() -> Dictionary:
	var cards: Array[Rect2] = []
	for c in _cards.get_children():
		cards.append((c as Control).get_global_rect())
	return {"head": _head_room.get_global_rect() if _head_room.visible else Rect2(), "cards": cards, "middle": _middle.get_global_rect()}
#endregion


## 「现在有多少」那块牌子；这张牌没有这句 = null。[param terms] 是整张牌认得的关键词，牌子上一样能停
func _now_plate(cid: StringName, terms: Array) -> PanelContainer:
	var text := level.card_now(cid)
	if text == "":
		return null
	var plate := PanelContainer.new()
	plate.name = "Now"
	var box := StyleBoxFlat.new()
	box.bg_color = NOW_BG
	box.set_content_margin_all(NOW_PAD)
	UiTheme.box_panel(plate, box)
	UiTheme.set_tone(plate, UiTheme.TONE_DARK)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := UiTheme.rich_block((PickSheet.SLIP_WIDTH if journal else PickSheet.WIDTH) - NOW_PAD * 2.0, NOW_SIZE, "")
	line.name = "NowText"
	plate.add_child(line)
	line.set_meta(&"card", cid)
	set_now(line, text)
	line.set_meta(&"card_terms", terms)
	line.ready.connect(lay_now.bind(line, NOW_SIZE))
	return plate


func _resolve_advance(ids: Array[StringName]) -> void:
	_advance_dirs.clear()
	_advance_entry = -1
	_advance_kind = &""
	var pi := ids.find(ADVANCE_PARALLEL)
	var si := ids.find(ADVANCE_SERIES)
	if pi >= 0 and si >= 0:
		_advance_dirs.append(pi)
		_advance_dirs.append(si)
		_advance_entry = mini(pi, si)
		_advance_kind = &"mechanist"
		return
	var vi := ids.find(SCAVENGER_SALVO)
	var gi := ids.find(SCAVENGER_GUARD)
	if vi >= 0 and gi >= 0 and level != null and level.count_of(SCAVENGER_LAUNCHER) > 0 and level.count_of(SCAVENGER_SALVO) == 0 and level.count_of(SCAVENGER_GUARD) == 0:
		_advance_dirs.append(vi)
		_advance_dirs.append(gi)
		_advance_entry = mini(vi, gi)
		_advance_kind = &"scavenger"
		return
	_advance_open = false


## 30 级才首次拿传动：本趟后面没有质变位可再选进阶
static func train_upgrade_hint(p_level: LevelModule, pick_level: int, ids: Array[StringName]) -> String:
	if p_level == null or pick_level < 30 or not ids.has(ADVANCE_TRAIN):
		return ""
	if p_level.count_of(ADVANCE_TRAIN) > 0:
		return ""
	return UiText.pick({"zh":"30 级首次取得传动：本趟已无后续升级位。", "en":"First Transmission at level 30: no later upgrade slot remains this run."})


func _advance_card(entry_index: int, ids: Array[StringName]) -> Control:
	var scavenger := _advance_kind == &"scavenger"
	var cid := ids[_advance_dirs[0]]
	var title := UiText.pick({"zh":"废料投射进阶", "en":"Scrap Projectile Upgrade"}) if scavenger else UiText.pick({"zh":"传动进阶", "en":"Transmission Upgrade"})
	var art := PickArt.new("advance_" + String(_advance_kind), _icon_of(cid), UiTheme.INK, look)
	var btn := make_card("AdvanceEntry", _open_advance, title, art)
	btn.set_meta(&"offer_index", entry_index)
	btn.set_meta(&"advance_indices", _advance_dirs.duplicate())
	if not _small:
		btn.add_child(_ribbon(cid))
	if look == PickBackdrop.STARS:
		preload("res://ui/game/carve/card.gd").new(btn, cid, level.rules().card(cid).get("character", ""), ribbon_text(level, cid))
	var raw := UiText.pick({"zh":"点开并排预览【散装齐射】与【护身弹】两个方向；确认所选方向才占用这次质变机会。", "en":"Open a side-by-side preview of Salvo and Guard. Only the chosen direction uses this mutation."})
	if not scavenger:
		raw = UiText.pick({"zh":"点开并排预览【并联】与【串联】两个方向；确认所选方向才占用这次质变机会。", "en":"Open a side-by-side preview of Parallel and Series. Only the chosen direction uses this mutation."})
	# 入口只负责打开选择，不继承任一方向的细则、关键词或当前值。
	var sheet := add_sheet(btn, title, plain_body(raw), UiText.pick({"zh":"点开预览", "en":"Open preview"}), cid)
	sheet.finish("", {})
	var ribbon := btn.get_node_or_null("Ribbon") as Control
	if ribbon != null and ribbon.get_child_count() > 0:
		var tag := ribbon.get_child(0) as Label
		if tag != null:
			if scavenger:
				tag.text = UiText.pick({"zh":"投射进阶", "en":"Projectile"})
			else:
				tag.text = UiText.pick({"zh":"传动进阶", "en":"Advance"})
	return btn


func _open_advance() -> void:
	if _advance_dirs.size() < 2:
		return
	_advance_open = true
	rebuild()


func _close_advance() -> void:
	if not _advance_open:
		return
	_advance_open = false
	rebuild()


## 一张牌的说明：认得的关键词跟着写在下面
func _body(cid: StringName, raw: String) -> RichTextLabel:
	var body := plain_body(raw)     # 437：进树量得到字宽后按分句重折（[method _align]）
	body.set_meta(&"card_terms", CardTerms.found_in(level.card_text(cid), level, cid))     # 连「现在」那句里的一起认
	body.set_meta(&"card_step", level.count_of(cid) + 1)
	body.set_meta(&"card_most", int(level.rules().card(cid).get("max", 0)))
	return body


## 不认关键词的说明（安德烈乌斯的专属牌）
func plain_body(raw: String) -> RichTextLabel:
	var body := UiTheme.rich_block(PickSheet.WIDTH, BODY_SIZE, "")
	body.name = "Body"
	body.set_meta(&"card_text", raw)
	body.set_meta(&"card_terms", [])
	return body


static func set_now(line: RichTextLabel, text: String) -> void:
	line.set_meta(&"now_text", text.trim_suffix("。").trim_suffix("."))


static func lay_now(line: RichTextLabel, px: int) -> void:
	UiTheme.rich_size(line, px)
	var font := line.get_theme_font(&"normal_font")
	var measure := func(s: String) -> float: return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.sz(px)).x
	var said := ClauseWrap.wrap(String(line.get_meta(&"now_text")), line.custom_minimum_size.x - WRAP_SLACK, measure)
	UiTheme.set_rich(line, "[center][color=#%s]%s[/color][/center]" % [NOW_INK.to_html(false), Glossary.mark_rich(said, line.get_meta(&"card_terms"))])


func _layer_text(cid: StringName) -> String:
	var held := _held_text(cid)
	if held != "":
		return held
	if journal:
		return TextTemplate.roman_letters(level.count_of(cid) + 1)
	var layer_text := UiText.t("level.layer") % (level.count_of(cid) + 1)
	var most := int(level.rules().card(cid).get("max", 0))
	if most > 0:
		layer_text = UiText.t("level.layer_of") % [mini(level.count_of(cid) + 1, most), most]     # 作者 12-25：上限写在角标上，不进正文
	if level.rules().is_qual(cid):
		layer_text = UiText.t("level.upgrade") if String(level.rules().card(cid).get("upgrade_of", "")) != "" else ""
	return layer_text


## 这张牌被夹住、留着：写在牌面上，不用指着才看见；没有 = 空
func _held_text(cid: StringName) -> String:
	if StillPick.marking(level) and StillPick.card(level) == String(cid):
		return UiText.t("still.held_late" if bool(level.still.get(StillPick.LATE, false)) else "still.held")
	if _tools() != null and _tools().kept(level) == String(cid):
		return UiText.t("kit.folder_held")
	return ""


func _card(i: int, cid: StringName, handler: Callable = Callable()) -> Control:
	var press := func():
		if handler.is_valid():
			handler.call()
		else:
			choose(i)
	var tex := _icon_of(cid)
	var ink := Color.WHITE if tex == null or _colored(tex) else UiTheme.INK     # 神徽是彩色的，不染墨
	var base_card := String(level.rules().card(cid).get("upgrade_of", ""))
	var art := PickArt.new(String(cid), tex, ink, look, base_card) if not _bower else null
	var card_title := level.title_of(cid)
	var item: ItemDef
	if EarthHeavenPerk.SELECT_SLOTS.has(cid):
		item = EarthHeavenPerk.select_item(level, cid)
	if item != null:
		art.item_face = ShelfView.item_art(item)
		card_title = Names.of(item)
	var btn := make_card("Card%d" % i, press, card_title, art)
	if not counter and (journal or not _small):
		btn.add_child(_ribbon(cid))
	if item != null:
		# 甄选展示的是待领取的材料，木台和不足三件时的记录册都用道具窗。
		if _material_tip == null:
			_material_tip = HoverTip.new()
			_material_tip.top_level = true
			add_child(_material_tip)
		# 窗摆在整排外面、靠这一格的那一边：贴着这一格摆会盖住旁边还没看的材料，鼠标也移不过去
		btn.mouse_entered.connect(func():
			_material_tip.hide_tip()     # 上一件的窗钉住了也换
			var at := get_global_mouse_position()
			at.x = get_viewport_rect().size.x - at.x
			_material_tip.show_kind(item, at, _cards.get_global_rect()))
		btn.mouse_exited.connect(_material_tip.release)
		return btn
	if look == PickBackdrop.STARS:
		preload("res://ui/game/carve/card.gd").new(btn, cid, level.rules().card(cid).get("character", ""), ribbon_text(level, cid))
	var held := _held_text(cid)
	if held != "":
		_hold_mark(btn, held)
	var body := _body(cid, level.card_face(cid))
	var sheet := add_sheet(btn, card_title, body, _layer_text(cid), cid)
	var replaces_now := false
	var replaces_preview := false
	if journal:
		var rows := preload("res://ui/game/journal/effects.gd").new(level, cid, body, PickSheet.SLIP_WIDTH)
		if rows.get_child_count() > 0:
			sheet.add_effects(rows)
			replaces_now = rows.replaces_now
			replaces_preview = cid == &"card_scavenger_sort"
		else:
			rows.free()
	var now := null if replaces_now else _now_plate(cid, body.get_meta(&"card_terms"))
	if now != null:
		sheet.add_plate(now)
	var pv_text := "" if replaces_preview else preview_text(level, cid)
	if pv_text != "":
		var pv := UiTheme.rich_block(PickSheet.SLIP_WIDTH if journal else PickSheet.WIDTH, PREVIEW_BIG, body_bbcode(pv_text))
		pv.name = "Preview"
		pv.set_meta(&"card", cid)
		pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiTheme.set_tone(pv, UiTheme.TONE_DARK if journal else UiTheme.TONE_LIGHT)
		sheet.preview = pv
		sheet.add_plate(pv)
	sheet.finish(level.card_fine(cid), CardTerms.dict(body.get_meta(&"card_terms")))
	return btn


## 一张牌的牌面：底、镶边、图、压在图上的牌名（作者 12-28：牌上只有名字，图的位置先占着）。安德烈乌斯的专属牌也用它
func make_card(p_name: String, press: Callable, title_text: String, art: PickArt) -> Button:
	var btn := Button.new()
	btn.name = p_name
	KeyWalk.home(btn, 1)
	btn.custom_minimum_size = Vector2(TILE_TIGHT_W if _tight else TILE_W, TILE_H) if _small else Vector2(CARD_W, CARD_H)
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(press)
	btn.mouse_entered.connect(_point.bind(btn))
	btn.mouse_exited.connect(_unpoint.bind(btn))
	if counter:
		_counter_choice(btn, art, title_text)
		return btn
	btn.add_child(PickCardTrim.new(look, level.god() if look == PickBackdrop.TEMPLE else &""))
	var box := btn.custom_minimum_size
	art.position = Vector2.ONE * CARD_PAD
	art.size = box - art.position * 2.0
	btn.add_child(art)
	var band := TextureRect.new()
	band.name = "Band"
	band.texture = band_shade()
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	band.stretch_mode = TextureRect.STRETCH_SCALE
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var strip := Rect2(CARD_PAD, 0.0, art.size.x, TILE_BAND_H if _small else BAND_H)     # 牌名占的那条
	strip.position.y = art.position.y + art.size.y - strip.size.y
	art.covered = strip.size.y
	band.size = Vector2(strip.size.x, strip.size.y * BAND_FADE)
	band.position = art.position + Vector2(0.0, art.size.y - band.size.y)
	btn.add_child(band)
	var title := UiTheme.fixed_color(UiTheme.make_display(title_text, TILE_NAME if _small else NAME_SIZE), BAND_INK)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.clip_text = true
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(title)
	title.ready.connect(func():     # 进树后主题的字体才定
		fit_name(title, band.size.x - NAME_PAD * 2.0)
		title.size = Vector2(band.size.x - NAME_PAD * 2.0, 0.0)
		title.position = strip.get_center() - title.size * 0.5)
	return btn


# 按六成显示，育苗台两块木签相距 402，甄选三个篮心相距 316。
func _draw_counter() -> void:
	if not counter:
		return
	var surface := preload("res://assets/ui/level/nature_bower.png") if _bower else preload("res://assets/ui/level/earth_counter.png")
	var center := _cards.size.x * 0.5
	var origin := Vector2(center - 486, -110) if _bower else Vector2(center - 604, -93)
	_cards.draw_texture_rect(surface, Rect2(origin, surface.get_size() * 0.6), false)
	var font := _title.get_theme_font(&"font")
	const ROOM := 410.0     # 牌子两颗铜钉之间放得下的宽
	var px := 32
	while px > 16 and font.get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > ROOM:
		px -= 1
	_cards.draw_string(font, Vector2(center - ROOM * 0.5, (-50 if _bower else -45) + (font.get_ascent(px) - font.get_descent(px)) * 0.5), _title.text, HORIZONTAL_ALIGNMENT_CENTER, ROOM, px, Color("ffe6af"))


func _counter_choice(btn: Button, art: PickArt, caption: String) -> void:
	btn.custom_minimum_size = Vector2(394, 466) if _bower else Vector2(308, 330)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.theme_type_variation = UiTheme.BUTTON_ART
	# 育苗台的盆栽和果篮已经画在背景中，甄选才需叠加动态材料。
	if not _bower:
		art.place_in_basket()
		btn.add_child(art)
	var width := 182 if _bower else 146
	var tag_center := Vector2(197, 410) if _bower else Vector2(154, 294)
	var tag := UiTheme.fixed_color(UiTheme.make_display(caption, 30), Color("482712"))
	tag.name = "Title"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.clip_text = true
	btn.add_child(tag)
	tag.ready.connect(func():
		fit_name(tag, width, 30)
		tag.size = Vector2(width, 54)
		tag.pivot_offset = tag.size * 0.5
		tag.position = tag_center - tag.pivot_offset)


static var _shade: GradientTexture2D


## 牌名底下那层：顶上全透，匀着加深到 [constant BAND]
static func band_shade() -> GradientTexture2D:
	if _shade == null:
		var g := Gradient.new()
		g.set_color(0, Color(BAND, 0.0))
		g.set_color(1, BAND)
		_shade = GradientTexture2D.new()
		_shade.gradient = g
		_shade.width = 4
		_shade.height = 128
		_shade.fill_to = Vector2(0.0, 1.0)
	return _shade


## 给 [param card] 备一页说明
func add_sheet(card: Control, title_text: String, body: RichTextLabel, layer_text: String, cid: StringName = &"") -> PickSheet:
	var ribbon := _ribbon_of(String(level.rules().kind_of(cid))) if journal and cid != &"" else "attr"
	var sheet := PickSheet.new(title_text, body, layer_text, journal, ribbon)
	sheet.visible = false
	card.set_meta(&"sheet", sheet)
	_side.add_child(sheet)
	return sheet


## 夹住、留着的那张：牌名上面压一条深底的字
func _hold_mark(btn: Control, text: String) -> void:
	var art := btn.get_node("Art") as PickArt
	var plate := PanelContainer.new()
	plate.name = "Held"
	var box := StyleBoxFlat.new()
	box.bg_color = NOW_BG
	box.set_content_margin_all(NOW_PAD * 0.5)
	UiTheme.box_panel(plate, box)
	UiTheme.set_tone(plate, UiTheme.TONE_DARK)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := UiTheme.make_label(text, LAYER_SIZE, NOW_INK)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_child(line)
	btn.add_child(plate)
	plate.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	plate.custom_minimum_size.x = art.size.x
	plate.position = art.position + Vector2(0.0, art.size.y - art.covered - 36.0)


## 牌名只占一行：太长（英文、大字号）就缩小，几张牌的分隔线才对得上
static func fit_name(title: Label, room: float, most: int = 999) -> void:
	title.remove_theme_font_size_override("font_size")
	var font := title.get_theme_font(&"font")
	var px := mini(title.get_theme_font_size(&"font_size"), most)
	while px > NAME_MIN and font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	title.add_theme_font_size_override("font_size", px)


## 类别条：压在上沿正中，往上探出
func _ribbon(cid: StringName) -> PanelContainer:
	if journal:
		return _journal_ribbon(_ribbon_of(String(level.rules().kind_of(cid))), ribbon_text(level, cid), TILE_W if _small else CARD_W)
	var strip: StyleBox = PickCardTrim.ribbon_box(look)
	if look == &"":
		strip = UiTheme.art_box("level/ribbon_" + _ribbon_of(String(level.rules().kind_of(cid))))
	return make_ribbon(strip, ribbon_text(level, cid))


## 短签用原宽。译名和大字号撑宽织带，保留两端燕尾、菱形与原有标签节点。
static func _journal_ribbon(kind: String, caption: String, wide: float) -> PanelContainer:
	var style := StyleBoxTexture.new()
	style.texture = load("res://assets/ui/level/journal/%s.png" % kind)
	for edge in [SIDE_LEFT, SIDE_RIGHT]:
		style.set_texture_margin(edge, 70)
		style.set_content_margin(edge, 70)
	style.set_content_margin(SIDE_TOP, 0)
	style.set_content_margin(SIDE_BOTTOM, 12)
	var ribbon := make_ribbon(style, caption, wide)
	ribbon.custom_minimum_size = Vector2(200, 64)
	ribbon.position.y = -34
	var label := ribbon.get_child(0) as Label
	UiTheme.typeface(label, UiPalette.cjk_font_bold(), 23)
	UiTheme.ribbon_ink(label)
	ribbon.reset_size()
	ribbon.position.x = (wide - ribbon.size.x) / 2.0
	return ribbon


static func make_ribbon(strip: StyleBox, text: String, wide := CARD_W) -> PanelContainer:
	var ribbon := PanelContainer.new()
	ribbon.name = "Ribbon"
	UiTheme.box_panel(ribbon, strip)
	ribbon.position = Vector2((wide - RIBBON.x) / 2.0, -RIBBON_OUT)
	ribbon.custom_minimum_size = RIBBON
	ribbon.size = RIBBON
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tag := UiTheme.make_label(text, TAG_SIZE, Color.WHITE)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if tag.has_meta(&"dark_color"):
		tag.remove_meta(&"dark_color")     # 类别条是深底：白字，不跟选牌窗的浅底换墨色
	tag.add_theme_color_override("font_color", Color.WHITE)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.add_child(tag)
	ribbon.resized.connect(func(): ribbon.position.x = (wide - ribbon.size.x) / 2.0)     # 复测 v7.90：英文大字号的字比 72 宽，条撑宽后仍居中
	return ribbon


#region 408（作者 12-12）：磐石按现在的背包预览
## 说明板上那一行；不是磐石返回空
static func preview_text(p_level: LevelModule, cid: StringName) -> String:
	if p_level == null:
		return ""
	if cid == &"card_scavenger_sort":
		var rows := preload("res://core/run/scavenger_bundle.gd").sort_preview(p_level.run_state())
		if rows.is_empty():
			return ""
		var names := UiText.t("log.floor_colors").split("|")
		var changes: Array[String] = []
		for row: Dictionary in rows:
			changes.append("%s %d → %d" % [names[int(row.rarity)], row.before, row.after])
		return UiText.pick({"zh": "每摞上限", "en": "Per-stack limit"}) + "\n" + "\n".join(changes)     # 一档一行，数字不会被拆到下一行
	if not EarthHeavenPerk.is_rock(cid):
		return ""
	var got := EarthHeavenPerk.rock_preview(p_level, cid)
	return UiText.t("level.rock_preview") % [int(got["armor"]), int(got["weight"])]


## 背包变了：只换磐石那一行和「现在……」那一行的字，不重排
func refresh_previews() -> void:
	for sheet: PickSheet in _side.get_children():
		var now := sheet.find_child("NowText", true, false) as RichTextLabel
		if now != null:
			set_now(now, level.card_now(now.get_meta(&"card")))
			lay_now(now, NOW_SIZE)
		var pv := sheet.preview
		if pv != null:
			var text := preview_text(level, StringName(pv.get_meta(&"card", &"")))
			UiTheme.set_rich(pv, body_bbcode(text))
#endregion


#region 作者 12-05：关键词的说明，跟着牌的说明一起弹出
## 这张牌牌面上认得的关键词（`{id: {"name", "text"}}`，给说明窗）
static func card_terms(card: Control) -> Dictionary:
	var body := sheet_of(card).body if sheet_of(card) != null else null
	return CardTerms.dict(body.get_meta(&"card_terms", [])) if body != null else {}
#endregion


## 类别条上的字：通用牌写类别；388 神的基础牌写神名，质变牌写「质变」
static func ribbon_text(p_level: LevelModule, cid: StringName) -> String:
	var r := p_level.rules()
	if r.card(cid).has("character"):
		return UiText.pick({"zh":"专属质变" if r.is_qual(cid) else "角色专属", "en":"Transformation" if r.is_qual(cid) else "Character"})
	if r.is_qual(cid):
		return UiText.t("level.kind_qual")
	var g := r.god_of(cid)
	if g != &"":
		var fd: FaithDef = p_level.run_state().faith_defs.get(g, null) if p_level.run_state() != null else null
		return Names.of(fd) if fd != null else String(g)
	return UiText.t("level.kind_" + String(r.kind_of(cid)))


## 类别 → 类别条图（属性 / 武器 / 探索）
static func _ribbon_of(kind: String) -> String:
	match kind:
		"weapon":
			return "weapon"
		"explore":
			return "explore"
	return "attr"


## 牌的图标：先找这张牌自己的图（`level/card_<id>`，美术出），再退回它第一条属性加成的那根轴的图（`effects/axis_<stat>_pos`）；都没有就空着，圆章照画
static func icon_of_def(def: RunBuffDef) -> Texture2D:
	if def == null:
		return null
	var own := "level/" + String(def.id)
	if UiTheme.has_art(own):
		return UiTheme.art_cached(own)
	for e in def.effects:
		var stat := &""
		if e is StatBonus:
			stat = (e as StatBonus).stat
		elif e is TagMods and not (e as TagMods).mods.is_empty():
			stat = ((e as TagMods).mods[0] as StatModifier).stat     # 372 补：精准 / 狠辣按标签挂暴击
		var path := "effects/axis_%s_pos" % String(stat)
		if stat != &"" and UiTheme.has_art(path):
			return UiTheme.art_cached(path)
	return null


func _icon_of(cid: StringName) -> Texture2D:
	return card_icon(level, cid)


## 388：一张牌的图标（神恩区、顶端栏小图标也用）—— 自己的图 / 属性轴的图；神的牌都没有就用这位神的徽记（`faith/<神>`）
static func role_icon(role: String) -> Texture2D:
	var art := RoleRun.by_id(StringName(role)).card_art()
	return UiTheme.art_cached(art) if art != "" else null


## 彩色的图不染墨：神徽、赌徒先用着的钱币（染了就糊成一团黑）
static func _colored(tex: Texture2D) -> bool:
	return tex.resource_path.contains("/faith/") or tex.resource_path.contains("cost_money")


static func card_icon(p_level: LevelModule, cid: StringName) -> Texture2D:
	var run := p_level.run_state() if p_level != null else null
	var tex := icon_of_def(run.buff_defs.get(cid, null) if run != null else null)
	if tex == null and p_level != null:
		var role := String(p_level.rules().card(cid).get("character", ""))
		if role != "":
			return role_icon(role)
		var g := p_level.rules().god_of(cid)
		if g != &"" and UiTheme.has_art("faith/" + String(g)):
			tex = UiTheme.art_cached("faith/" + String(g))
	return tex


## 平的浅底按钮（作者 21:17：刷新、删除两个键用平的浅底）
func _key(handler: Callable) -> Button:
	var b := UiTheme.flat_key("", UiTheme.PAPER, KEY_LINE, KEY_HOVER, UiTheme.INK, KEY_SIZE, KEY_FONT)
	var off := StyleBoxFlat.new()
	off.bg_color = UiTheme.PAPER.darkened(0.12)
	off.border_color = KEY_LINE
	off.set_border_width_all(1)
	off.set_corner_radius_all(3)
	b.add_theme_stylebox_override("disabled", off)
	b.add_theme_color_override("font_disabled_color", UiTheme.INK_SOFT)
	b.pressed.connect(handler)
	return b


## 点第 [param i] 张：删除模式下删掉它，否则拿它
## 换成二级选项：牌收掉，回到一行
func _clear_cards() -> void:
	_drop_cards()
	_small = false
	_tight = false
	grand = false
	_cards.per_row = ROW
	_cards.gap = CARD_GAP
	_row_layout.alignment = BoxContainer.ALIGNMENT_CENTER     # 三块石碑靠上摆，小页居中（CHK-1225-97）
	_put_note(false)
	_title.visible = true     # CHK-1225-64：这几页的标题、说明平时藏着，要露出来
	_note.visible = true
	journal = false
	counter = false
	_bower = false
	_dress(&"")     # 二级选项是字和小棋盘，回到石板上看得清


func _evolve_menu() -> void:
	if not MechanistCase.can_evolve(level):
		rebuild()
		return
	_clear_cards()
	_keys.hide()
	if MechanistCase.stage(level.run_state()) > 0:
		_upgrade_menu()
		return
	_title.text = UiText.t("evolve.first")
	_note.text = UiText.t("evolve.first_note")
	for idx in 2:
		var cid: StringName = MechanistCase.EXPANSIONS[idx]
		var button := Button.new()
		button.text = UiText.t("evolve.active") if idx == 0 else UiText.t("evolve.driven")
		button.name = "Active" if idx == 0 else "Driven"
		button.disabled = MechanistCase.expansion_plan(level.run_state(), cid, false).is_empty() and MechanistCase.expansion_plan(level.run_state(), cid, true).is_empty()
		button.pressed.connect(_expand_options.bind(-1, cid))
		_cards.add_child(button)
	var only := Button.new()
	only.text = UiText.t("evolve.only")
	only.pressed.connect(_finish_evolve.bind(-1))
	_cards.add_child(only)
	var back := Button.new()
	back.name = "CancelEvolution"
	back.text = UiText.t("evolve.back")
	back.pressed.connect(rebuild)
	_cards.add_child(back)


func _finish_evolve(choice: int) -> void:
	if not MechanistCase.evolve(level, choice):
		rebuild()
		return
	_keys.show()
	_after()


func _expand_options(i: int, cid: StringName) -> void:
	_clear_cards()
	_keys.hide()
	_title.text = UiText.t("evolve.way_now") if i >= 0 else UiText.t("evolve.way_first")
	_note.text = UiText.t("evolve.legend")
	for tall in [false, true]:
		var column := VBoxContainer.new()
		_cards.add_child(column)
		var button := Button.new()
		button.name = "Vertical" if tall else "Horizontal"
		button.text = UiText.t("evolve.row") if tall else UiText.t("evolve.column")
		column.add_child(button)
		var plan := MechanistCase.expansion_plan(level.run_state(), cid, tall)
		button.disabled = plan.is_empty()
		if button.disabled:
			column.add_child(UiTheme.make_label(UiText.t("evolve.no_room"), 16))
			continue
		_preview(column, cid, tall, plan)
		button.pressed.connect(_confirm_expand.bind(i, cid, tall, plan))
	var back := Button.new()
	back.text = UiText.t("evolve.back")
	back.pressed.connect(rebuild)
	_cards.add_child(back)


## GARDENER-02【复种】：两种方式各一颗键，选了整趟不变
func _resow_ways(i: int) -> void:
	_clear_cards()
	_keys.hide()
	_title.text = UiText.t("garden.pick_way")
	_note.visible = false
	for way in [GardenerField.STAY, GardenerField.CARRY_ON]:
		var column := UiTheme.vbox(10)
		column.custom_minimum_size.x = 300
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		_cards.add_child(column)
		var button := UiTheme.make_button(UiText.t("garden." + way), _pick_way.bind(i, int(way == GardenerField.CARRY_ON)), UiPalette.Tier.SECONDARY, 18)
		button.name = "Resow_" + String(way)
		column.add_child(button)
		var word := UiTheme.make_wrapped(UiText.t("garden.%s_tip" % way), 16, UiTheme.INK, 300)
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(word)
	var back := UiTheme.make_button(UiText.t("role.cancel"), rebuild, UiPalette.Tier.MINOR, 14)
	back.name = "Back"
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cards.add_child(back)


func _pick_way(i: int, direction: int) -> void:
	if i >= level.offer().size() or level.offer()[i] != GardenModule.RESOW_CARD:
		rebuild()
		return
	level.pick(i, direction)
	_keys.show()
	_after()


func _preview(column: VBoxContainer, cid: StringName, tall: bool, plan: Dictionary) -> void:
	var run := level.run_state()
	var board := run.board
	var box := MechanistCase.Roles.bag(run, &"gear_case").layout_copy()
	box.container_id = 0
	var geometry := preload("res://core/inventory/bag_geometry.gd")
	var old := geometry.dims(box)
	var filled := 0
	for y in old.w:
		for x in range(old.x, old.x + old.z):
			if board.cell_uid(box.origin + box.def.shape.transform_point(Vector2i(x, y), box.rotation)) != GridInventory.EMPTY_UID:
				filled += 1
	var dims: Vector4i = plan.get("dims", geometry.expanded(box, cid == MechanistCase.EXPANSIONS[1], tall))
	geometry.apply(box, dims)
	column.add_child(UiTheme.make_label(UiText.t("evolve.size") % [dims.x,dims.y,dims.z,dims.w], 15))
	column.add_child(UiTheme.make_label(UiText.t("evolve.fill") % [0.6 + 0.8 * filled / (old.z * old.w), 0.6 + 0.8 * filled / (dims.z * dims.w)], 15))
	var cells := box.def.cells_rotated(box.rotation)
	var grid := GridContainer.new()
	grid.columns = board.size.x
	column.add_child(grid)
	for y in board.size.y:
		for x in board.size.x:
			var p := Vector2i(x, y)
			var tile := ColorRect.new()
			tile.custom_minimum_size = Vector2.ONE * 16
			tile.color = Color("4086ad") if p - plan.origin in cells else Color("313440")
			if board.bag_at(p) in plan.drops or board.cell_uid(p) in plan.drops:
				tile.color = Color("ed8643")
			grid.add_child(tile)
	var names := PackedStringArray()
	for uid in plan.drops:
		names.append(Names.of(board.get_item(uid).def))
	var label := UiTheme.make_label(UiText.t("evolve.no_drop") if names.is_empty() else UiText.t("evolve.drops") + UiText.t("role.worth_join").join(names), 16)
	label.custom_minimum_size.x = 220
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(label)


func _confirm_expand(i: int, cid: StringName, tall: bool, plan: Dictionary) -> void:
	if i == -1:
		if MechanistCase.expansion_plan(level.run_state(), cid, tall) != plan:
			rebuild()
			return
		_finish_evolve(2 * MechanistCase.EXPANSIONS.find(cid) + int(tall))
		return
	if i >= level.offer().size() or level.offer()[i] != cid or MechanistCase.expansion_plan(level.run_state(), cid, tall) != plan:
		rebuild()
		return
	level.pick(i, int(tall))
	_keys.show()
	_after()


func choose(i: int) -> void:
	if level == null or layout_open():
		return
	_advance_open = false
	if folding:
		folding = false
		if i >= 0 and i < level.offer().size():
			_tools().keep(level, String(level.offer()[i]))
		rebuild()
		return
	if stilling:
		stilling = false
		if i >= 0 and i < level.offer().size():
			StillPick.mark(level, String(level.offer()[i]))
		rebuild()
		return
	if removing:
		removing = false
		if level.defers():
			var why := level.defer_card(i)
			if why != "":
				NoticeLayer.post(self, why)
		else:
			level.remove(i)
	elif i >= 0 and i < level.offer().size() and level.offer()[i] in MechanistCase.EXPANSIONS:
		_expand_options(i, level.offer()[i])
		return
	elif i >= 0 and i < level.offer().size() and level.offer()[i] == GardenModule.RESOW_CARD and GardenModule.of(level.run_state()).resow == "":
		_resow_ways(i)     # GARDENER-02：头一次拿【复种】先选方式
		return
	else:
		P07EncounterActions.note_generic(level, i)     # P07-L1-16：开着角色牌的这一次记下选了哪张普通牌
		P07FaithlessRun.pick_generic(level, i)     # P07-L1-04：专属牌位上选通用牌记一笔，别处同 level.pick
	_after()


## P07-L1-16：拿角色牌 [param card]（占这一次普通选牌，不发普通牌）。页面认的那一次选牌已经过去了就不拿
func choose_role(card: String) -> void:
	if level == null or removing or layout_open() or role_box == null:
		return
	if P07EncounterActions.take(level, role_box.up, card) == "":
		_after()


## P07-L1-04：拿安德烈乌斯的专属牌 [param cid]（占这一个质变位）
func choose_own(cid: String) -> void:
	if level == null or removing or layout_open():     # P07-L1-06：同 1R，试摆窗开着不选牌
		return
	if P07FaithlessRun.take(level.run_state(), cid) == "":
		_after()


func reroll() -> void:
	if layout_open():
		return
	if level != null and level.reroll():
		_advance_open = false
		removing = false
		_after()


func skip() -> void:
	if layout_open():
		return
	var up := P07EncounterActions.up_id(level)     # P07-L1-16：跳过成了，角色牌那边记这一次跳过（下次照常判定）
	if level != null and P07FaithlessRun.skip(level):
		_advance_open = false
		P07EncounterActions.note_skip(level.run_state(), up)
		removing = false
		_after()


func toggle_remove() -> void:
	if level == null or level.removals_left() <= 0 or layout_open():
		return
	removing = not removing
	folding = false
	stilling = false
	rebuild()


## KIT-02：背包里有抄经夹时，先点这个键、再点一张牌夹住；再夹同一张 = 松开
func toggle_folder() -> void:
	if level == null or layout_open() or _tools() == null or not _tools().folder_open(level):
		return
	folding = not folding
	removing = false
	stilling = false
	rebuild()


## FACTION-05【静思】：先点这个键、再点一张牌留着；再点同一张 = 松开，退回跳过
func toggle_still() -> void:
	if level == null or layout_open() or not StillPick.open(level):
		return
	stilling = not stilling
	removing = false
	folding = false
	rebuild()


## 【复诵】：存着的那张改成隔一次再出现；等的那一次里这颗键是【放弃静思】
func toggle_late() -> void:
	if level == null or layout_open():
		return
	if StillPick.can_drop(level):
		StillPick.drop(level)
	else:
		StillPick.set_late(level, not bool(level.still.get(StillPick.LATE, false)))
	rebuild()


func _card_name(cid: StringName) -> String:
	var def: RunBuffDef = level.run_state().buff_defs.get(cid, null) if level.run_state() != null else null
	return Names.of(def) if def != null else String(cid)


func _tools() -> KitTools:
	var kits := KitModule.of(level.run_state()) if level != null else null
	return kits.tools if kits != null and not kits.paused else null


func _after() -> void:
	if level.pending() <= 0:
		done.emit()
		return
	rebuild()


## 测试读：现在摆着的几张
## 377：教练层指的地方（全局坐标）：`cards` 三张牌、`reroll` 换牌、`remove` 禁用；别的空矩形
func coach_rect(id: StringName) -> Rect2:
	match id:
		&"cards":
			return _cards.get_global_rect()
		&"reroll":
			return _reroll.get_global_rect() if _reroll.visible else Rect2()
		&"remove":
			return _remove.get_global_rect() if _remove.visible else Rect2()
	return Rect2()


## 434：键没摆出来（没次数）的讲解步骤不讲
func coach_shown(id: StringName) -> bool:
	match id:
		&"reroll":
			return _reroll.visible
		&"remove":
			return _remove.visible
	return true


func offered() -> Array[StringName]:
	return level.offer() if level != null else ([] as Array[StringName])


func _upgrade_menu() -> void:
	var stage := MechanistCase.stage(level.run_state())
	_title.text = UiText.t("evolve.title_%d" % mini(stage, 3))
	_note.text = UiText.t("evolve.next_note")
	var choices := VBoxContainer.new()
	var preview := VBoxContainer.new()
	_cards.add_child(choices)
	_cards.add_child(preview)
	for choice in range(-1, 14):
		var plan := MechanistCase.evolution_plan(level, choice)
		if plan.is_empty():
			continue
		var button := Button.new()
		button.name = "Option%d" % choice
		button.text = UiText.t("evolve.only" if choice < 0 else "evolve.plan_%d" % choice)
		button.pressed.connect(_upgrade_preview.bind(preview, choice, plan, button.text))
		choices.add_child(button)
	var back := Button.new()
	back.text = UiText.t("evolve.back")
	back.pressed.connect(rebuild)
	choices.add_child(back)


func _upgrade_preview(column: VBoxContainer, choice: int, plan: Dictionary, caption: String) -> void:
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()
	if choice == 13 and MechanistCase.Roles.rank(level.run_state(), "train") == 0:
		column.add_child(UiTheme.make_label(UiText.t("evolve.no_train"), 16))
	if choice >= 0 and choice < 12:
		_preview(column, &"", false, plan)
	var confirm := Button.new()
	confirm.name = "ConfirmUpgrade"
	confirm.text = UiText.t("evolve.confirm") + caption
	confirm.pressed.connect(func():
		if MechanistCase.evolution_plan(level, choice) == plan:
			_finish_evolve(choice)
		else:
			rebuild())
	column.add_child(confirm)


#region P07-1R 质变选牌时拿自己的背包试摆
static func layout_tx(key: String) -> String:
	return UiText.pick(LAYOUT_TEXT.get(key, null), key)


## 现在能不能给入口（"" = 能）：这一局出发时开着背包试摆、真奉大地、这一批大地质变牌已经发出（1M 的判断，不抽牌）
func layout_why() -> String:
	if not P07EarthTrial.tool_open(layout_run, P07EarthTrial.TOOL_LAYOUT):
		return "layout.off"
	if LevelModule.of(layout_run) != level:
		return P07EarthLayout.R_STALE
	return P07EarthLayout.why_not(layout_run)


func layout_open() -> bool:
	return layout_window != null and is_instance_valid(layout_window) and not layout_window.is_closed()


func _refresh_layout() -> void:
	if _layout_row == null:
		return
	var can_open := layout_why() == ""
	_layout_row.visible = can_open or layout_open()
	layout_key.disabled = layout_open()
	_layout_note.text = layout_tx("stale" if _layout_stale and can_open else "note")
	_layout_note.visible = _layout_stale and can_open     # 平常不写：点开就看得出是试摆


## 按「用背包试摆」：开 1M 的试摆窗（模态，挂在这一页上，页面离开它跟着关）。开着就返回它；不能开返回 null，页面照旧
func open_layout() -> P07EarthLayoutWindow:
	if layout_open():
		return layout_window
	if not is_inside_tree() or is_queued_for_deletion() or layout_why() != "":
		_refresh_layout()
		return null
	removing = false
	var holder: Array = []     # 回调认窗：开窗时还没有这扇窗，先占个位
	var w := P07EarthLayoutWindow.open(self, layout_run, func(reason: String): _layout_back(holder[0] if not holder.is_empty() else null, reason))
	holder.append(w)
	layout_window = w
	_layout_stale = false
	_refresh_layout()
	return w


## 试摆窗走了（只回一次）：返回 = 照旧；本局有变化 = 等这一帧收尾再看页面还在不在
func _layout_back(from: P07EarthLayoutWindow, reason: String) -> void:
	if from != layout_window:
		return     # 不是现在这扇的回调
	layout_window = null
	if reason == P07EarthLayout.R_STALE:
		_layout_stale_check.call_deferred(layout_run)
		return
	_refresh_layout()


## 本局有变化关掉了试摆：还在同一选牌页（同一局、还奉大地）就按现在的数据刷新，写一句「请重新试摆」；
## 页面已经走了（选完、收起、换局、换槽）这个调用随页面作废；离开了大地就静默
func _layout_stale_check(run: RunState) -> void:
	if not is_inside_tree() or is_queued_for_deletion() or run != layout_run or level == null or level.pending() <= 0:
		return
	if LevelModule.of(layout_run) != level or level.god() != EarthPool.GOD:
		_refresh_layout()
		return
	_layout_stale = true
	rebuild()
#endregion
