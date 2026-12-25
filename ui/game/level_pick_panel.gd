## 372：升级选牌 —— 地图屏上叠一层（不是单独一屏）：三张牌挑一张，下面「重选」「禁用」（396 起万神院还给「跳过」）几个键写着还剩几次。
## 挑完还有待选（一次升了几级、无信者多给的一次）就接着出下一批；都挑完自己收起。
## 作者 12-25（草图 level.html，只摆牌）：顶上一排等级（[LevelSteps]），中间是牌，那排键固定在底下；整页大小不变
## 牌面是作者定的 A 羊皮纸（`assets/ui/level/`）：上沿正中压一条类别条，圆章里放牌的图标，下面牌名、效果，底部写拿了是第几层
class_name LevelPickPanel
extends VBoxContainer

signal done()

## P07-1R：「用背包试摆」那一行的字（局部双语）
const LAYOUT_TEXT := {
	"key": {"zh": "用背包试摆", "en": "Try with my pack"},
	"note": {"zh": "试摆不会选牌或移动本局物品", "en": "Trying won't pick a card or move your items"},
	"stale": {"zh": "牌或物品有变化，请重新试摆", "en": "Cards or items changed. Try the layout again."},
}

## 整页里面多大：质变牌一屏摊开用大页；三选一用小页，牌和页一起收紧（作者 12-25：「三选一的牌太大了，加上稀少的文字内容，导致整个界面十分空洞」）
const PAGE := Vector2(1500, 800)
const PAGE_ROW := Vector2(1120, 610)
const CARD_W := 332.0
const CARD_H := 440.0
const CARD_GAP := 26
const ART_CARD := "level/card_parchment"
const ART_CARD_GOD := "level/card_parchment_god"
const ART_MEDALLION := "level/medallion"
## 类别条，往上探出牌面
const RIBBON := Vector2(108, 34)
const RIBBON_OUT := 17.0
const MEDALLION := 92.0
const MEDALLION_TOP := 26.0
const ICON := 62.0
## 牌名、说明离牌边多远
const CARD_PAD := 18.0
const NAME_SIZE := 32
const TAG_SIZE := 19
const LAYER_SIZE := 17
## 说明的字号；放不下时最小缩到 [constant BODY_MIN]，再放不下卡片往下长
const BODY_SIZE := 22
const BODY_MIN := 12
## 缩到这一号先不再缩，让卡片长高，最多 [constant GROW]；长这么高还放不下才接着缩
const BODY_GROW := 20
const GROW := 40.0
## 437：折行时每行比说明栏窄这么多，量出来的宽和排出来的宽差一点也不会被自动折行再拆一次
const WRAP_SLACK := 4.0
## 大数字式排版（作者 12-25）：句子里的数字比量的时候大一点，再多留些
const FACE_SLACK := 12.0
## 说明离底部那行层数至少这么远
const BODY_GAP := 6.0
const LAYER_BOTTOM := 14.0
const LAYER_H := 24.0
const FINE_W := 36.0
## 普通选牌、二级选项都排成一行
const ROW := 99
## 质变牌一屏摊开（作者 12-24）：图标、牌名一行，说明左对齐。不到 11 张每行 5 张，再多每行 6 张；同一行一样高，由这一行字最多的那张定（12-25：免得字少的那行空着半张）
const TILE_W := 284.0
const TILE_W_SLIM := 236.0
## 只有三四张（角色专属、随机三选一）时放宽、加高，字也大一号
const TILE_W_FEW := 356.0
const TILE_H_FEW := 440.0
const TILE_FEW := 4
const TILE_BODY_FEW := 23
const TILE_MIN_H := 200.0
const TILE_PAD := 14.0
const TILE_GAP := 14
const TILE_MEDAL := 52.0
const TILE_ICON := 36.0
const TILE_BODY := 18
## 「现在怎样」的牌子比说明小几号
const TILE_NOW_LESS := 2
## 牌一共最多占这么高，超了先缩字
const TILE_ROOM := 640.0
## 排版最多等几帧
const FIT_FRAMES := 6
const ADVANCE_PARALLEL := &"card_mechanist_parallel"
const ADVANCE_SERIES := &"card_mechanist_series"
const ADVANCE_TRAIN := &"card_mechanist_train"
const SCAVENGER_LAUNCHER := &"card_scavenger_launcher"
const SCAVENGER_SALVO := &"card_scavenger_salvo"
const SCAVENGER_GUARD := &"card_scavenger_guard"
const LAYER_INK := Color("7a5a30")
## 408（作者 12-12）：磐石牌面底部按现在的背包算出的那一行（开场护甲、负重）
const PREVIEW_H := 28.0
const PREVIEW_SIZE := 15
const PREVIEW_BIG := 20
## 作者 12-25：「现在有多少」单独放在底部一块深色牌子上
const NOW_BG := Color("4a3a28")
const NOW_INK := Color("f6ead0")
const NOW_SIZE := 16
const NOW_PAD := 8
const NOW_GAP := 8.0
## 开头是时机的牌，时机那行离牌名多远（几张牌的线对齐）；没有时机的整段居中
const WHEN_GAP := 8.0
const PROSE_GAP := 0.25     # 不以时机开头的：空出来的地方上面占几成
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
var _title: Label
var _cards: GridContainer
## 这一批照质变牌一屏摊开的样子摆
var _spread := false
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
## 作者 12-05：牌面上的关键词停一会儿开说明窗（[method HoverTip.show_term]）。地图屏开选牌时给一扇压在遮罩上的；没给就沿祖先找 / 造一扇
var tip: HoverTip = null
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
## 鼠标停着的牌面关键词（词条 id）、哪张牌、停了多久
var _hover_term := ""
var _term_click := false
var _hover_card: Control = null
var _hover_t := 0.0


func _init(p_level: LevelModule) -> void:
	level = p_level
	add_theme_constant_override("separation", 14)
	custom_minimum_size = PAGE_ROW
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
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	var middle := UiTheme.vbox(14)
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pad := UiTheme.margins(MarginContainer.new(), 0, int(RIBBON_OUT), 0, 4)     # 类别条往上探出来的那一截不被滚动框裁掉
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_child(middle)
	scroll.add_child(pad)
	_cards = UiTheme.grid(ROW, CARD_GAP)
	_cards.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	middle.add_child(_cards)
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
	_hover_term = ""
	_hover_card = null
	if tip != null and is_instance_valid(tip):
		tip.hide_tip()
	for c in _cards.get_children():
		_cards.remove_child(c)
		c.queue_free()
	_spread = false
	_lay_row()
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
	steps.visible = not converting and not seed_pick     # 这两种不是第几级欠的
	if steps.visible:
		steps.show_level(lv, level.level(), level.rules().qual_levels, level.rules().level_cap, qual and lv <= 1)
	if converting:     # 396【改信】：连着弹的是换神后的重选
		_title.text = UiText.t("level.convert_pick") % level.repicks_left()
	elif seed_pick:     # 388 自然【初种】长了一阶：继续培育还是采摘
		_title.text = UiText.t("level.earth_select") if bool(cur.get("earth_select", false)) else UiText.t("level.seed_choice")
	_spread = qual and not bool(cur.get("generic", false))
	_title.visible = converting or seed_pick     # 其余的看顶上那排等级
	var notes: Array[String] = []
	var own := level.run_state() != null and bool(P07FaithlessRun.slot(level.run_state())["open"])     # P07-L1-04：无信者的专属牌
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
		if _spread:
			_lay_spread()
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
		return
	var ordinary: Array[int] = []
	for i in ids.size():
		if _advance_entry < 0 or i == _advance_entry or not _advance_dirs.has(i):
			ordinary.append(i)
	if _spread:
		ordinary.sort_custom(func(a: int, b: int) -> bool: return String(ids[a]) < String(ids[b]))     # 位置固定，不随种子变
	if own:     # 无信者安德烈乌斯：这一位只出他的专属牌
		ordinary.clear()
		for cid in P07FaithlessRun.shown(level.run_state()):
			_cards.add_child(P07FaithlessRunCards.make(cid, choose_own.bind(cid)))
	for i in ordinary:
		_cards.add_child(_advance_card(i, ids) if i == _advance_entry else _card(i, ids[i]))
	if not removing and MechanistCase.can_evolve(level):
		var button := Button.new()
		button.name = "Evolve"
		var stage := MechanistCase.stage(level.run_state())
		var caption: String = UiText.t("evolve.stage_%d" % mini(stage, 3))
		button.text = UiText.t("evolve.key") % [caption, floori(float(level.current_pick().level) / 5.0) - stage]
		button.pressed.connect(_evolve_menu)
		_cards.add_child(button)
	if _spread:
		_lay_spread()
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
	_keys.visible = _reroll.visible or _remove.visible or _skip.visible or _still.visible or _late.visible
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
	return ClauseWrap.wrap(text, (minf(body.size.x, CARD_W - CARD_PAD * 2.0) if body.size.x > 0.0 else CARD_W - CARD_PAD * 2.0) - (FACE_SLACK if font_px > 0 else WRAP_SLACK), measure)


## 牌面说明按大数字式排好（作者 12-25）；[param px] = 正文字号，别的字号跟着它走
static func lay_body(body: RichTextLabel, px: int, tile: bool = false) -> void:
	var raw := String(body.get_meta(&"card_text", ""))
	if raw == "":
		return
	var fold := func(text: String, font_px: int) -> String: return wrap_body(body, text, font_px)
	UiTheme.set_rich(body, CardFaceText.build(raw, body.get_meta(&"card_terms", []), px, int(body.get_meta(&"card_step", 0)), int(body.get_meta(&"card_most", 0)), tile, Callable() if tile else fold))


## 说明放不下（英文、大字号）就一号一号缩小，直到不压到下沿的层数那一行；缩到最小还不够就把卡片加高（测试报告 v8.73）
## 437：每换一个字号都按分句重折一遍；放得下时在剩下的地方居中
func _fit_body(body: RichTextLabel, title: Control) -> void:
	if not is_instance_valid(body) or not body.is_inside_tree():
		return
	var btn := body.get_parent().get_parent() as Control
	var preview := btn.get_node_or_null("Preview") as Control if btn != null else null
	var now := btn.get_node_or_null("Now") as Control if btn != null else null
	var foot := PREVIEW_H if preview != null else 0.0
	if now != null:
		foot += now.get_combined_minimum_size().y + NOW_GAP * 2.0     # 牌子上下都留空
	var room := CARD_H - LAYER_BOTTOM - LAYER_H - (MEDALLION_TOP + MEDALLION + 8.0) - title.size.y - 6.0 - foot - BODY_GAP + _unused_foot(btn)
	var n := BODY_SIZE
	lay_body(body, n)
	while n > BODY_MIN and body.get_content_height() > room + (GROW if n <= BODY_GROW else 0.0):
		n -= 1
		UiTheme.rich_size(body, n)
		lay_body(body, n)
	if btn == null:
		return
	var over := body.get_content_height() - room
	btn.set_meta(&"spare", -over)     # 按 [constant CARD_H] 算还空多少；负数 = 要长高多少
	btn.custom_minimum_size.y = CARD_H + maxf(ceilf(over), 0.0)     # 一排里有一张长高，另外几张跟着一样高（[method _settle]）
	_settle(btn)


## 不写层数、也没有细则点的牌（质变牌）：下沿那一行让给说明和「现在」牌子
static func _unused_foot(btn: Control) -> float:
	var layer := btn.get_node_or_null("Layer") as Label if btn != null else null
	return LAYER_H if layer != null and layer.text == "" and btn.get_node_or_null("Fine") == null else 0.0


## 按卡片现在多高摆好：层数、细则点、「现在」牌子、预览贴着下沿，说明在中间空出来的地方偏上
func _settle(btn: Control) -> void:
	var tall := maxf(btn.size.y, btn.custom_minimum_size.y)
	var foot := tall - LAYER_BOTTOM - LAYER_H
	for key in ["Layer", "Fine"]:
		var line := btn.get_node_or_null(key) as Control
		if line != null:
			line.position.y = foot
	foot += _unused_foot(btn)
	var preview := btn.get_node_or_null("Preview") as Control
	if preview != null:
		foot -= PREVIEW_H
		preview.position.y = foot
	var now := btn.get_node_or_null("Now") as Control
	if now != null:
		now.position.y = foot - NOW_GAP - now.get_combined_minimum_size().y
	var gap := btn.find_child("Gap", true, false) as Control
	var body := btn.find_child("Body", true, false) as Control
	if gap == null or body == null or not btn.has_meta(&"spare"):
		return
	var spare := maxf(float(btn.get_meta(&"spare")) + tall - CARD_H, 0.0)
	var blocks := CardFace.parse(String(body.get_meta(&"card_text", "")))
	var timed: bool = not blocks.is_empty() and blocks[0].kind == "when"
	gap.custom_minimum_size.y = minf(WHEN_GAP, spare) if timed else floorf(spare * PROSE_GAP)


## 「现在有多少」那块牌子；这张牌没有这句 = null。[param terms] 是整张牌认得的关键词，牌子上一样能停
func _now_plate(btn: Control, cid: StringName, width: float, px: int, terms: Array) -> PanelContainer:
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
	var line := UiTheme.rich_block(width - NOW_PAD * 2.0, px, "")
	line.name = "NowText"
	_hook_terms(line, btn)
	plate.add_child(line)
	line.set_meta(&"now_text", text.trim_suffix("。").trim_suffix("."))
	line.set_meta(&"card_terms", terms)
	line.ready.connect(_lay_now.bind(line, px))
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
	var btn := _card(entry_index, ids[_advance_dirs[0]], _open_advance)
	btn.name = "AdvanceEntry"
	btn.set_meta(&"offer_index", entry_index)
	btn.set_meta(&"advance_indices", _advance_dirs.duplicate())
	if scavenger:
		btn.tooltip_text = UiText.pick({"zh":"点开并排预览散装齐射与护身弹两个方向", "en":"Open a side-by-side preview of Salvo and Guard"})
	else:
		btn.tooltip_text = UiText.pick({"zh":"点开并排预览并联与串联两个方向", "en":"Open a side-by-side preview of Parallel and Series"})
	var body := btn.find_child("Body", true, false) as RichTextLabel
	if body != null:
		var raw := UiText.pick({"zh":"点开并排预览【散装齐射】与【护身弹】两个方向；确认所选方向才占用这次质变机会。", "en":"Open a side-by-side preview of Salvo and Guard. Only the chosen direction uses this mutation."})
		if not scavenger:
			raw = UiText.pick({"zh":"点开并排预览【并联】与【串联】两个方向；确认所选方向才占用这次质变机会。", "en":"Open a side-by-side preview of Parallel and Series. Only the chosen direction uses this mutation."})
		body.set_meta(&"card_text", raw)
		body.set_meta(&"card_terms", [])
		lay_body(body, _tile_body() if _spread else BODY_SIZE, _spread)
		var now := btn.find_child("Now", true, false)     # 入口牌不是哪一张牌，不写「现在」
		if now != null:
			now.get_parent().remove_child(now)
			now.queue_free()
	var title := btn.find_child("Title", true, false) as Label
	if title != null:
		if scavenger:
			title.text = UiText.pick({"zh":"废料投射进阶", "en":"Scrap Projectile Upgrade"})
		else:
			title.text = UiText.pick({"zh":"传动进阶", "en":"Transmission Upgrade"})
	var ribbon := btn.get_node_or_null("Ribbon") as Control
	if ribbon != null and ribbon.get_child_count() > 0:
		var tag := ribbon.get_child(0) as Label
		if tag != null:
			if scavenger:
				tag.text = UiText.pick({"zh":"投射进阶", "en":"Projectile"})
			else:
				tag.text = UiText.pick({"zh":"传动进阶", "en":"Advance"})
	var layer := btn.find_child("Layer", true, false) as Label
	if layer != null:
		layer.visible = true
		layer.text = UiText.pick({"zh":"点开预览", "en":"Open preview"})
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


## 牌上的一块说明：认得关键词（停住开说明窗、点了钉住），普通文字的点击传给牌
func _body(btn: Control, cid: StringName, raw: String, width: float, font: int) -> RichTextLabel:
	var body := UiTheme.rich_block(width, font, "")
	body.name = "Body"
	body.set_meta(&"card_text", raw)     # 437：进树量得到字宽后按分句重折（[method _fit_body]）
	body.set_meta(&"card_terms", CardTerms.found_in(level.card_text(cid), level, cid))     # 连「现在」那句里的一起认
	body.set_meta(&"card_step", level.count_of(cid) + 1)
	body.set_meta(&"card_most", int(level.rules().card(cid).get("max", 0)))
	_hook_terms(body, btn)
	return body


static func _lay_now(line: RichTextLabel, px: int) -> void:
	UiTheme.rich_size(line, px)
	var font := line.get_theme_font(&"normal_font")
	var measure := func(s: String) -> float: return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.sz(px)).x
	var said := ClauseWrap.wrap(String(line.get_meta(&"now_text")), line.custom_minimum_size.x - WRAP_SLACK, measure)
	UiTheme.set_rich(line, "[center][color=#%s]%s[/color][/center]" % [NOW_INK.to_html(false), Glossary.mark_rich(said, line.get_meta(&"card_terms"))])


func _hook_terms(body: RichTextLabel, btn: Control) -> void:
	body.meta_underlined = false     # 下划线由 BBCode 自己写（[u]）
	body.meta_hover_started.connect(func(meta): _term_entered(String(meta), btn))
	body.meta_hover_ended.connect(func(_meta): _term_left())
	body.meta_clicked.connect(_term_clicked.bind(btn))
	body.mouse_filter = Control.MOUSE_FILTER_PASS


func _layer_text(cid: StringName) -> String:
	var layer_text := UiText.t("level.layer") % (level.count_of(cid) + 1)
	var most := int(level.rules().card(cid).get("max", 0))
	if most > 0:
		layer_text = UiText.t("level.layer_of") % [mini(level.count_of(cid) + 1, most), most]     # 作者 12-25：上限写在角标上，不进正文
	if level.rules().is_qual(cid):
		layer_text = UiText.t("level.upgrade") if String(level.rules().card(cid).get("upgrade_of", "")) != "" else ""
	if _tools() != null and _tools().kept(level) == String(cid):
		layer_text = UiText.t("kit.folder_held")
	if StillPick.marking(level) and StillPick.card(level) == String(cid):
		layer_text = UiText.t("still.held_late" if bool(level.still.get(StillPick.LATE, false)) else "still.held")
	return layer_text


#region 质变牌一屏摊开（作者 12-24）
func _lay_row() -> void:
	_cards.modulate.a = 1.0
	custom_minimum_size = PAGE_ROW
	_cards.columns = ROW
	UiTheme.grid_gap(_cards, CARD_GAP)


func _lay_spread() -> void:
	custom_minimum_size = PAGE if level.offer().size() > TILE_FEW else PAGE_ROW
	var n := _cards.get_child_count()
	_cards.columns = 5 if n <= 10 else 6
	UiTheme.grid_gap(_cards, TILE_GAP)
	_cards.modulate.a = 0.0     # 量好高度再露面，不闪一下
	_fit_tiles()


func _tile_w() -> float:
	var n := level.offer().size()
	return CARD_W if n <= 3 else TILE_W_FEW if n <= TILE_FEW else TILE_W if n <= 10 else TILE_W_SLIM


func _tile_h() -> float:
	return TILE_H_FEW if level.offer().size() <= TILE_FEW else TILE_MIN_H


func _tile_body() -> int:
	return TILE_BODY_FEW if level.offer().size() <= TILE_FEW else TILE_BODY


## 圆章只在这一批每张都有自己的图时才画（作者 12-24：没画好之前不摆，免得一排同一个图标）
func _tile_art() -> bool:
	return level.offer().all(func(c: StringName) -> bool: return UiTheme.has_art("level/" + String(c)))


func _fill_tile(btn: Button, cid: StringName) -> void:
	var w := _tile_w()
	btn.custom_minimum_size = Vector2(w, _tile_h())
	var face := PanelContainer.new()
	face.name = "Face"
	var box := UiTheme.art_box(ART_CARD).duplicate() as StyleBoxTexture
	box.set_content_margin_all(TILE_PAD)
	UiTheme.box_panel(face, box)
	UiTheme.set_tone(face, UiTheme.TONE_LIGHT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.add_child(face)
	var col := UiTheme.vbox(8)
	col.name = "Col"
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(col)
	var head := UiTheme.hbox(10)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	if _tile_art():
		var medal := TextureRect.new()
		medal.name = "Medallion"
		medal.texture = UiTheme.art_cached(ART_MEDALLION)
		medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		medal.custom_minimum_size = Vector2.ONE * TILE_MEDAL
		medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(medal)
		var icon := TextureRect.new()
		icon.texture = UiTheme.art_cached("level/" + String(cid))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.modulate = UiTheme.INK
		icon.position = Vector2.ONE * (TILE_MEDAL - TILE_ICON) / 2.0
		icon.size = Vector2.ONE * TILE_ICON
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		medal.add_child(icon)
	var title := UiTheme.make_display(level.title_of(cid), 30 if level.offer().size() <= TILE_FEW else 22)
	title.name = "Title"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(title)
	var layer := UiTheme.make_label(_layer_text(cid), 17 if level.offer().size() <= TILE_FEW else 13, LAYER_INK)
	layer.name = "Layer"
	layer.visible = layer.text != ""
	layer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(layer)
	var fine := _fine(btn, cid, Vector2.ZERO, 17 if level.offer().size() <= TILE_FEW else 13)
	if fine != null:
		btn.remove_child(fine)
		head.add_child(fine)
	var raw := level.card_face(cid)
	var body := _body(btn, cid, raw, w - TILE_PAD * 2.0, _tile_body())
	lay_body(body, _tile_body(), true)
	col.add_child(body)
	var now := _now_plate(btn, cid, w - TILE_PAD * 2.0, _tile_body() - TILE_NOW_LESS, body.get_meta(&"card_terms"))
	if now != null:
		col.add_child(now)
	var pv_text := preview_text(level, cid)
	if pv_text != "":
		var pv := UiTheme.rich_block(w - TILE_PAD * 2.0, PREVIEW_BIG if level.offer().size() <= TILE_FEW else PREVIEW_SIZE, tile_bbcode(pv_text))
		pv.name = "Preview"
		pv.set_meta(&"card", cid)
		pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(pv)


static func tile_bbcode(text: String, terms: Array = []) -> String:
	return Glossary.mark_rich(Glossary.bonus_numbers(text), terms)


## 排好版以后：整屏放不下（英文、大字号）就一号一号缩小，再让每张一样高
func _fit_tiles() -> void:
	if not is_inside_tree():
		await tree_entered
	var last := -1.0
	for _i in FIT_FRAMES:     # 牌名、说明折几行要等容器排好宽度才量得准：量到不再变为止
		await get_tree().process_frame
		if not is_inside_tree() or not _spread or _cards.get_child_count() == 0:
			return
		var now := _sum(_row_needs())
		if now == last:
			break
		last = now
	_cards.modulate.a = 1.0
	var need := _row_needs()
	var gaps := TILE_GAP * (need.size() - 1)
	for n in range(_tile_body() - 1, BODY_MIN - 1, -1):
		if _sum(need) + gaps <= TILE_ROOM:
			break
		for card in _cards.get_children():
			var body := card.find_child("Body", true, false) as RichTextLabel
			if body != null:
				UiTheme.rich_size(body, n)
				lay_body(body, n, true)
			var now := card.find_child("NowText", true, false) as RichTextLabel
			if now != null:
				_lay_now(now, maxi(n - TILE_NOW_LESS, BODY_MIN))
		need = _row_needs()
	for i in _cards.get_child_count():
		(_cards.get_child(i) as Control).custom_minimum_size.y = need[floori(float(i) / _cards.columns)]


## 每一行最高的那张要多高
func _row_needs() -> Array[float]:
	var out: Array[float] = []
	for i in _cards.get_child_count():
		if i % _cards.columns == 0:
			out.append(_tile_h())
		var face := _cards.get_child(i).get_node_or_null("Face") as Control
		if face != null:
			out[-1] = maxf(out[-1], ceilf(face.get_combined_minimum_size().y))
	return out


static func _sum(list: Array[float]) -> float:
	return list.reduce(func(a: float, b: float) -> float: return a + b, 0.0)
#endregion


func _card(i: int, cid: StringName, handler: Callable = Callable()) -> Control:
	var btn := Button.new()
	btn.name = "Card%d" % i
	KeyWalk.home(btn, 1)
	btn.custom_minimum_size = Vector2(CARD_W, CARD_H)
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	# 富文本在松开时先发 meta_clicked。让按钮也收到松开、恢复外观，只跳过这一次选牌。
	btn.button_down.connect(func(): _term_click = false)
	btn.pressed.connect(func():
		if not _term_click:
			if handler.is_valid():
				handler.call()
			else:
				choose(i)
	)
	if _spread:
		_fill_tile(btn, cid)
		return btn
	var godly := level.rules().god_of(cid) != &""
	var face := PanelContainer.new()
	face.name = "Face"
	UiTheme.box_panel(face, UiTheme.art_box(ART_CARD_GOD if godly and UiTheme.has_art(ART_CARD_GOD) else ART_CARD))     # 388：神的牌换神牌底
	UiTheme.set_tone(face, UiTheme.TONE_LIGHT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.add_child(face)
	var inner := Control.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(inner)
	# 圆章（图标放在里面）
	var medal := TextureRect.new()
	medal.name = "Medallion"
	medal.texture = UiTheme.art_cached(ART_MEDALLION)
	medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	medal.position = Vector2((CARD_W - MEDALLION) / 2.0, MEDALLION_TOP)
	medal.size = Vector2.ONE * MEDALLION
	btn.add_child(medal)
	var tex := _icon_of(cid)
	if tex != null:
		var icon := TextureRect.new()
		icon.texture = tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.modulate = Color.WHITE if _colored(tex) else UiTheme.INK     # 神徽是彩色的，不染墨
		icon.position = Vector2.ONE * (MEDALLION - ICON) / 2.0
		icon.size = Vector2.ONE * ICON
		medal.add_child(icon)
	# 牌名、效果
	var col := UiTheme.vbox(6)
	col.position = Vector2(CARD_PAD, MEDALLION_TOP + MEDALLION + 8)
	col.size = Vector2(CARD_W - CARD_PAD * 2.0, 0)
	btn.add_child(col)
	UiTheme.set_tone(col, UiTheme.TONE_LIGHT)
	var def: RunBuffDef = level.run_state().buff_defs.get(cid, null) if level.run_state() != null else null
	var title := UiTheme.make_display(Names.of(def) if def != null else String(cid), NAME_SIZE)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART     # 测试报告 v8.87：英文大字号的长牌名折行，不把这一栏撑出卡边
	title.custom_minimum_size.x = CARD_W - CARD_PAD * 2.0
	col.add_child(title)
	var gap := Control.new()
	gap.name = "Gap"
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	var raw := level.card_face(cid)
	var body := _body(btn, cid, raw, CARD_W - CARD_PAD * 2.0, BODY_SIZE)
	lay_body(body, BODY_SIZE)
	col.add_child(body)
	_fit_body.call_deferred(body, title)
	btn.resized.connect(_settle.bind(btn))
	_fine(btn, cid, Vector2(CARD_W - CARD_PAD - FINE_W, CARD_H - LAYER_BOTTOM - LAYER_H), LAYER_SIZE)
	var layer_text := _layer_text(cid)
	# 底部：拿了是第几层（388：质变牌只能拿一次，升级版写「升级」，原牌不写）
	var layer := UiTheme.make_label(layer_text, LAYER_SIZE, LAYER_INK)
	layer.name = "Layer"
	layer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.position = Vector2(0, CARD_H - LAYER_BOTTOM - LAYER_H)
	layer.size = Vector2(CARD_W, LAYER_H)
	btn.add_child(layer)
	var now := _now_plate(btn, cid, CARD_W - CARD_PAD * 2.0, NOW_SIZE, body.get_meta(&"card_terms"))
	if now != null:
		now.position = Vector2(CARD_PAD, CARD_H - LAYER_BOTTOM - LAYER_H - NOW_GAP - 44.0)
		btn.add_child(now)
	var pv_text := preview_text(level, cid)
	if pv_text != "":
		var pv := UiTheme.rich_block(CARD_W - CARD_PAD * 2.0, PREVIEW_BIG, body_bbcode(pv_text))
		pv.name = "Preview"
		pv.set_meta(&"card", cid)
		pv.position = Vector2(CARD_PAD, CARD_H - LAYER_BOTTOM - LAYER_H - PREVIEW_H)
		pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiTheme.set_tone(pv, UiTheme.TONE_LIGHT)
		btn.add_child(pv)
	# 类别条：压在上沿正中，往上探出
	var kind := String(level.rules().kind_of(cid))
	var ribbon := PanelContainer.new()
	ribbon.name = "Ribbon"
	UiTheme.box_panel(ribbon, UiTheme.art_box("level/ribbon_" + _ribbon_of(kind)))
	ribbon.position = Vector2((CARD_W - RIBBON.x) / 2.0, -RIBBON_OUT)
	ribbon.custom_minimum_size = RIBBON
	ribbon.size = RIBBON
	var tag := UiTheme.make_label(ribbon_text(level, cid), TAG_SIZE, Color.WHITE)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if tag.has_meta(&"dark_color"):
		tag.remove_meta(&"dark_color")     # 类别条是深底：白字，不跟选牌窗的浅底换墨色
	tag.add_theme_color_override("font_color", Color.WHITE)
	ribbon.add_child(tag)
	btn.add_child(ribbon)
	ribbon.resized.connect(func(): ribbon.position.x = (CARD_W - ribbon.size.x) / 2.0)     # 复测 v7.90：英文大字号的字比 72 宽，条撑宽后仍居中
	for c in [medal, col, layer, ribbon, tag, title]:
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.mouse_filter = Control.MOUSE_FILTER_PASS     # 作者 12-05：说明要认得鼠标停在哪个关键词上；普通文字点击传给牌（选牌）
	return btn


## 作者 12-25：牌面只留核心，细则停在牌上才出（[member Control.tooltip_text]）；有细则的牌角上点一个「…」
func _fine(btn: Control, cid: StringName, at: Vector2, px: int) -> Label:
	var text := level.card_fine(cid)
	if text == "":
		return null
	btn.tooltip_text = text
	var mark := UiTheme.make_label("…", px, LAYER_INK)
	mark.name = "Fine"
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mark.position = at
	mark.custom_minimum_size.x = FINE_W
	mark.size = Vector2(FINE_W, LAYER_H)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(mark)
	return mark


#region 408（作者 12-12）：磐石按现在的背包预览
## 牌面底部那一行；不是磐石返回空
static func preview_text(p_level: LevelModule, cid: StringName) -> String:
	if p_level == null or not EarthHeavenPerk.is_rock(cid):
		return ""
	var got := EarthHeavenPerk.rock_preview(p_level, cid)
	return UiText.t("level.rock_preview") % [int(got["armor"]), int(got["weight"])]


## 背包变了：只换磐石那一行的字，不重排三张牌
func refresh_previews() -> void:
	for card in _cards.get_children():
		var pv := (card as Node).find_child("Preview", true, false) as RichTextLabel
		if pv != null:
			var text := preview_text(level, StringName(pv.get_meta(&"card", &"")))
			UiTheme.set_rich(pv, tile_bbcode(text) if _spread else body_bbcode(text))
#endregion


#region 作者 12-05：牌面关键词的说明窗
## 这张牌牌面上认得的关键词（`{id: {"name", "text"}}`，给说明窗）
static func card_terms(card: Control) -> Dictionary:
	var body := card.find_child("Body", true, false) as RichTextLabel if card != null else null
	return CardTerms.dict(body.get_meta(&"card_terms", [])) if body != null else {}


func _term_entered(meta: String, card: Control) -> void:
	if not meta.begins_with("term:"):
		return
	_hover_term = meta.trim_prefix("term:")
	_hover_card = card
	_hover_t = 0.0


func _term_clicked(meta: Variant, card: Control) -> void:
	var link := String(meta)
	if not link.begins_with("term:"):
		return
	_term_click = true
	var t := _tip()
	if t == null or t.is_pinned():
		return
	var id := link.trim_prefix("term:")
	if t.showing_term() != id:
		t.show_term(card_terms(card), id, card.get_global_rect(), get_global_mouse_position())
	if t.showing_term() == id:
		t.pin(t.windows()[0])


func _term_left() -> void:
	_hover_term = ""
	_hover_card = null
	_hover_t = 0.0
	var t := _tip()
	if t != null and t.showing_term() != "":
		t.release()


func _tip() -> HoverTip:
	if tip == null or not is_instance_valid(tip):
		tip = HoverTip.host_for(self)
	return tip


func _process(delta: float) -> void:
	hover_tick(delta, get_global_mouse_position())


## 停在关键词上满 [constant HoverTip.TERM_SEC] 秒开说明窗（测试直接喂时间）
func hover_tick(delta: float, mouse: Vector2) -> void:
	if _hover_term == "" or not is_instance_valid(_hover_card):
		return
	_hover_t += delta
	var t := _tip()
	if t == null or _hover_t < HoverTip.TERM_SEC or t.showing_term() == _hover_term or t.is_pinned():
		return
	t.show_term(card_terms(_hover_card), _hover_term, _hover_card.get_global_rect(), mouse)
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
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	_spread = false
	_lay_row()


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
	_note.text = ""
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
