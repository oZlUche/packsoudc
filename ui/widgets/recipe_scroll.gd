## 251 补充一 §10.2：铁匠铺点一格配方后，下方弹出的打造界面。补充二 §12.2（作者 10-25 14:21「铁匠铺的合成界面应该是铁砧配色的」）：
## 底是整块铁砧剪影 `smithy/anvil_plate.png`（深底 → 浅字 [constant UiPalette.ANVIL_INK]），
## 内容摆在砧面上（`smithy/layout.json` 的 `face` 相对 `scroll` 的那块），整页缩放时 [method fit] 跟着缩；砧顶一个小尖 `anvil_pointer` 对准选中的格子（[member pointer_x]）。
## 一行：产物（带框小棋盘）｜产物名 +「需要材料」+ 每样素材「小图 + 有几 / 要几」（不够的暖红 [constant UiPalette.WARN_ON_DARK]）｜「工钱」金币 + 数字、
## 补图（UI替换美术 10-25 15:14 C）：素材摆在一条深色凹槽里，每样一格（照格子区缩小：道具图 + 下面「有几 / 要几」数牌，格与格之间一道格线）；
## 「打造」键 —— 烧红四态图 `smithy/forge_key*.png`（[method IconButton.make_art]，字由代码写：`forge_key.json` 的键面里、粗体浅字深红描边）
class_name RecipeScroll
extends PanelContainer

const KEY_DIR := "res://assets/ui/smithy/"
const KEY_ID := "forge_key"
const KEY_META := "smithy/forge_key"
const LAYOUT := "smithy/layout"
const PLATE := "smithy/anvil_plate"
const POINTER := "smithy/anvil_pointer"
## 凹槽里一格素材多大（原尺寸）：格宽、图边长、数牌高
const MAT_W := 76.0
const MAT_ICON := 44.0
const MAT_PLATE_H := 22.0
const MAT_TEXT := 15
const GROOVE := Color("1d1b19")
const GROOVE_SHADE := Color("0e0d0c")
const MAT_PLATE := Color("2c2926")
const MAT_LINE := Color("4a4540")
## 原尺寸时各处字号（[method fit] 按整页缩放乘）
const NAME_SIZE := 28
const TEXT_SIZE := 18
const PRODUCT_BOX := 120.0
const PRODUCT_CELL_MAX := 36.0
const KEY_INK := Color("fff6e2")
const KEY_OUTLINE := Color("6a1a0c")
const KEY_OFF_INK := Color("cfc8bc")

var forge_key: IconButton = null
## P05-3 标准制作：选做法 —— 补缺（原来的「仅补缺料」，空串）/ 尘制 / 真料 / 混料，两边分开报价。清单外的配方不显示这一行
signal mode_picked(mode: String)
## FACTION-03：点了【拼单】
signal share_toggled(on: bool)
## TECH-TREE-03：点了【现炼】/【并排】
signal smelt_toggled(on: bool)
signal compare_toggled(on: bool)
## TECH-LAB-01：点了【备料】/ 某一样的【抵】
signal prep_toggled(on: bool)
signal swap_toggled(key: String, on: bool)
const MODE_FILL := Color("2c2926")
const MODE_ON := Color("6a3a1c")
const MODE_LINE := Color("4a4540")
const MODE_HOVER := Color("cfa36a")
const MODE_SIZE := Vector2(76, 30)
var _mode_row: HBoxContainer = null
var _share: Button = null
var _cut := 0
var _smelt: Button = null
var _compare: Button = null
var _prep: Button = null
## 至多两颗：现在能抵的那几样
var _swaps: Array[Button] = []
## 现炼那几块要的钱（开着才算进工钱）
var _smelt_funds := 0
var _mode_keys: Dictionary = {}     # 做法 → Button
var _notice: Label = null
## 小尖横向对准哪里（自己坐标；< 0 = 不画）
var pointer_x := -1.0:
	set(v):
		pointer_x = v
		queue_redraw()
var _k := 1.0
var _product: CenterContainer = null
var _name: Label = null
var _need: Label = null
var _wage_label: Label = null
var _groove: PanelContainer = null
var _mats: HBoxContainer = null
var _wage: CoinLabel = null
## 354：这次要花的万物之尘（尘图 + 数，用尘补了才露）
var _dust_row: HBoxContainer = null
var _dust_icon: TextureRect = null
var _dust_label: Label = null
## 354：点一样素材切换「用尘补」（参数是那一项的键，同 [method Smithy.have]）
var on_dust_toggle: Callable = Callable()
var _font: Font = null
var _ink := UiPalette.ANVIL_INK
var _short := UiPalette.WARN_ON_DARK
var _last: Array = []

static var _theme: Theme = null


static func make(font: Font, on_forge: Callable) -> RecipeScroll:
	var s := RecipeScroll.new()
	s._font = font
	s._build(on_forge)
	return s


## 铁砧上的字色：深底浅字（外面中列的粗布是浅底、挂着墨字小主题 —— 这份把 Label 改回浅色）
static func anvil_theme() -> Theme:
	if _theme == null:
		_theme = UiTheme.bright_text_theme().duplicate() as Theme
		_theme.set_color("font_color", "Label", UiPalette.ANVIL_INK)
		_theme.set_type_variation(UiTheme.LABEL_NOTE_TITLE, "Label")
		_theme.set_color("font_color", UiTheme.LABEL_NOTE_TITLE, UiPalette.ANVIL_INK)
	return _theme


func _build(on_forge: Callable) -> void:
	var lay := UiTheme.art_meta(LAYOUT)
	_ink = Color(String(lay.get("text_light", UiPalette.ANVIL_INK.to_html(false))))
	_short = Color(String(lay.get("text_missing", UiPalette.WARN_ON_DARK.to_html(false))))
	UiTheme.set_tone(self, UiTheme.TONE_DARK)
	theme = anvil_theme()
	var row := UiTheme.hbox(18)
	add_child(row)
	_product = CenterContainer.new()
	row.add_child(_product)
	var info := UiTheme.vbox(4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	var name_row := UiTheme.hbox(12)     # P05-3：名字右边跟标准制作的说明一行（砧面高度不加）
	info.add_child(name_row)
	_name = Label.new()
	_name.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
	name_row.add_child(_name)
	_notice = Label.new()
	_notice.name = "CraftNotice"
	_notice.visible = false
	_notice.size_flags_vertical = Control.SIZE_SHRINK_END
	_notice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notice.clip_text = true     # P05-3c：说明再长也不把砧面撑宽（右边工钱、打造键不出屏）；放不下的收成省略号，悬停看全文
	_notice.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_notice.mouse_filter = Control.MOUSE_FILTER_PASS
	name_row.add_child(_notice)
	var need_row := UiTheme.hbox(14)     # P05-3：「需要材料」右边是做法键
	info.add_child(need_row)
	_need = Label.new()
	_need.text = UiText.t("smithy.materials")
	need_row.add_child(_need)
	_mode_row = UiTheme.hbox(4)
	_mode_row.name = "CraftModes"
	_mode_row.visible = false
	need_row.add_child(_mode_row)
	for m in [""] + StandardCraft.MODES:
		var key := _toggle_key(UiText.t("craft.mode_" + (m if m != "" else "patch")))
		key.pressed.connect(func() -> void: mode_picked.emit(m))
		_mode_keys[m] = key
		_mode_row.add_child(key)
	_share = _toggle_key("")     # FACTION-03
	_share.name = "ShareOrder"
	_share.visible = false
	_share.toggled.connect(func(on: bool) -> void: share_toggled.emit(on))
	need_row.add_child(_share)
	_smelt = _toggle_key("")     # TECH-TREE-03
	_smelt.name = "SmeltShort"
	_smelt.visible = false
	_smelt.toggled.connect(func(on: bool) -> void: smelt_toggled.emit(on))
	need_row.add_child(_smelt)
	_compare = _toggle_key(UiText.t("compare.key"))
	_compare.name = "Compare"
	_compare.visible = false
	_compare.tooltip_text = UiText.t("compare.tip")
	_compare.toggled.connect(func(on: bool) -> void: compare_toggled.emit(on))
	need_row.add_child(_compare)
	_prep = _toggle_key(UiText.t("prep.key"))     # TECH-LAB-01
	_prep.name = "PrepList"
	_prep.visible = false
	_prep.toggled.connect(func(on: bool) -> void: prep_toggled.emit(on))
	var lab := HFlowContainer.new()     # 摆在料槽右边：做法那一行放不下英文
	lab.name = "LabKeys"
	lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lab.add_child(_prep)
	for i in 2:
		var sk := _toggle_key("")
		sk.name = "Swap%d" % i
		sk.visible = false
		sk.toggled.connect(func(on: bool) -> void: swap_toggled.emit(String(sk.get_meta(&"line", "")), on))
		lab.add_child(sk)
		_swaps.append(sk)
	_groove = PanelContainer.new()
	_groove.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var groove_row := UiTheme.hbox(14)
	info.add_child(groove_row)
	groove_row.add_child(_groove)
	groove_row.add_child(lab)
	_mats = HBoxContainer.new()
	_mats.add_theme_constant_override("separation", 0)
	_groove.add_child(_mats)
	var side := UiTheme.vbox(6)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(side)
	var wage_row := UiTheme.hbox(8)
	wage_row.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_child(wage_row)
	_wage_label = Label.new()
	_wage_label.text = UiText.t("smithy.wage")
	wage_row.add_child(_wage_label)
	_wage = CoinLabel.make(0, TEXT_SIZE, _ink)
	wage_row.add_child(_wage)
	_dust_row = UiTheme.hbox(4)     # 354：工钱下面一行「尘 N」
	_dust_row.name = "DustCost"
	_dust_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_dust_icon = TextureRect.new()
	_dust_icon.texture = UiTheme.art("alchemy/dust")
	_dust_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dust_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dust_icon.tooltip_text = UiText.t("alchemy.dust")
	_dust_row.add_child(_dust_icon)
	_dust_label = Label.new()
	_dust_row.add_child(_dust_label)
	_dust_row.visible = false
	side.add_child(_dust_row)
	forge_key = IconButton.make_art(KEY_DIR, KEY_ID, UiText.t("smithy.forge"), "", on_forge)
	var km := UiTheme.art_meta(KEY_META)
	var kr: Dictionary = km.get("key_rect", {})
	forge_key.art_label = UiText.t("smithy.forge")     # 图上不带字（中英文）
	forge_key.art_label_rect = Rect2(float(kr.get("x", 0)), float(kr.get("y", 0)), float(kr.get("w", 0)), float(kr.get("h", 0)))
	forge_key.art_label_color = KEY_INK
	forge_key.art_label_outline = KEY_OUTLINE
	forge_key.art_label_disabled_color = KEY_OFF_INK
	forge_key.art_label_drop = 1.0
	forge_key.set_meta(&"art_size", forge_key.custom_minimum_size)
	forge_key.set_meta(&"label_size", int(km.get("font_size", 30)))
	side.add_child(forge_key)
	fit(1.0)


## 砧面上的一颗开关键（做法、拼单）
func _toggle_key(text: String) -> Button:
	var key := UiTheme.flat_key(text, MODE_FILL, MODE_LINE, MODE_HOVER, _ink, MODE_SIZE, 15)
	key.toggle_mode = true
	for st in ["pressed", "hover_pressed"]:
		var on := (key.get_theme_stylebox(st) as StyleBoxFlat).duplicate() as StyleBoxFlat
		on.bg_color = MODE_ON
		on.border_color = MODE_HOVER
		key.add_theme_stylebox_override(st, on)
	return key


## 小键跟着整页缩放，宽度按键上的字
func _fit_key(b: Button) -> void:
	var ks := maxi(UiTheme.sz(13), roundi(UiTheme.sz(15) * _k))
	b.add_theme_font_size_override("font_size", ks)
	var tw := b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, ks).x
	b.custom_minimum_size = Vector2(maxf(MODE_SIZE.x * _k, tw + 14.0 * _k), maxf(MODE_SIZE.y * _k, ks * 1.5)).floor()


## 整页缩放 [param k]：底板贴满自己的矩形（铁砧原图按同一比例缩，不变形），内容缩进砧面那块，字号、打造键跟着缩
func fit(k: float) -> void:
	_k = maxf(0.3, k)
	var lay := UiTheme.art_meta(LAYOUT)
	var sr: Dictionary = lay.get("scroll", {})
	var fr: Dictionary = lay.get("face", {})
	var sw := float(sr.get("w", 1228))
	var sh := float(sr.get("h", 348))
	var face := Rect2(float(fr.get("x", 188)) - float(sr.get("x", 45)), float(fr.get("y", 592)) - float(sr.get("y", 578)), float(fr.get("w", 1060)), float(fr.get("h", 178)))
	if lay.is_empty():
		face = Rect2(143, 14, 1060, 178)
	var box := StyleBoxTexture.new()
	box.texture = UiTheme.art_cached(PLATE)     # 不切九宫格：底板矩形 = 原图 × k，整张等比缩
	box.content_margin_left = face.position.x * _k
	box.content_margin_top = face.position.y * _k
	box.content_margin_right = (sw - face.end.x) * _k
	box.content_margin_bottom = (sh - face.end.y) * _k
	add_theme_stylebox_override("panel", box)
	var ts := maxi(UiTheme.sz(20), roundi(UiTheme.sz(TEXT_SIZE) * _k))     # 258：按字号档
	_dust_icon.custom_minimum_size = Vector2(ts, ts) * 1.3
	for l in [_need, _wage_label, _dust_label]:
		(l as Label).add_theme_font_size_override("font_size", ts)
	var ks := maxi(UiTheme.sz(13), roundi(UiTheme.sz(15) * _k))
	_notice.add_theme_font_size_override("font_size", ks)
	for key in _mode_keys.values() + [_share, _smelt, _compare, _prep] + _swaps:
		_fit_key(key)
	_name.add_theme_font_size_override("font_size", maxi(UiTheme.sz(22), roundi(UiTheme.sz(NAME_SIZE) * _k)))
	_wage.font_size = ts
	var g := StyleBoxFlat.new()     # 凹槽：深底、上沿和左沿压暗
	g.bg_color = GROOVE
	g.border_color = GROOVE_SHADE
	g.border_width_top = maxi(1, roundi(3 * _k))
	g.border_width_left = maxi(1, roundi(2 * _k))
	g.border_width_right = 1
	g.set_corner_radius_all(maxi(2, roundi(5 * _k)))
	g.set_content_margin_all(maxf(3.0, 6.0 * _k))
	_groove.add_theme_stylebox_override("panel", g)
	var a: Vector2 = forge_key.get_meta(&"art_size")
	forge_key.custom_minimum_size = (a * _k).floor()
	forge_key.art_label_size = maxi(12, roundi(int(forge_key.get_meta(&"label_size")) * _k))
	forge_key.hit_rect = Rect2(forge_key.art_label_rect.position * _k, forge_key.art_label_rect.size * _k)
	if not _last.is_empty():
		callv("show_recipe", _last)


## 换成这一张：产物、名字、每样素材有几 / 要几、工钱；[param why] 空 = 能打（打造键亮）
## 279：材料格画 [param shown] 里给的那件（仓库里会被扣的那件；310：格序号 → ItemDef）；没给就画这格最便宜的一件。
## 354：[param dust] = 能用尘补的几项：键 → {"cost": 每件几点尘, "n": 现在补几件（0 = 没补）}；[param dust_total] = 一共花几点尘
func show_recipe(r: SmithRecipeDef, items: ItemDatabase, got: Dictionary, why: String, shown: Dictionary = {}, dust: Dictionary = {}, dust_total: int = 0) -> void:
	_last = [r, items, got, why, shown, dust, dust_total]
	UiTheme.clear_children(_product)
	var def := items.get_def(r.output)
	var size_ := def.shape.size_rotated(0) if def != null and def.shape != null else Vector2i.ONE
	var box := PRODUCT_BOX * _k
	var cell := floorf(minf(PRODUCT_CELL_MAX * _k, minf(box / size_.x, box / size_.y)))
	var grid := GridInventory.new(BoardFrame.padded_size(size_, cell), 0, false)
	if def != null:
		grid.place(ItemInstance.create(def, 0), Vector2i.ZERO, 0)
	var view := InventoryView.make(grid, _font)
	view.cell_px = cell
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_product.add_child(view)
	BoardFrame.wrap(view, "plain")
	_name.text = r.shown_name(def)
	UiTheme.clear_children(_mats)
	var keys: Array = r.inputs.keys()
	keys.sort()
	for key in keys:
		var d := items.get_def(StringName(String(key)))
		_mats.add_child(_mat(d, int(got.get(String(key), 0)), int(r.inputs[key]), String(key), dust))
	var slots := r.slots()
	for i in slots.size():
		var md: ItemDef = shown.get(i) if shown.get(i) != null else SmithRecipeDef.slot_sample(slots[i], items)
		_mats.add_child(_mat(md, int(got.get(Smithy.SLOT_KEY % i, 0)), int(slots[i]["count"]), Smithy.SLOT_KEY % i, dust))
	var n := _mats.get_child_count()
	for i in n:
		(_mats.get_child(i) as MatSlot).line_right = i < n - 1
	_wage.amount = r.funds - (_cut if _share.button_pressed else 0) + (_smelt_funds if _smelt.button_pressed else 0)
	_wage.short = CoinShort.has(why)     # 「金币不够」：工钱那枚金币变红、斜划一道，不写字
	_dust_row.visible = dust_total > 0
	_dust_label.text = str(dust_total)
	forge_key.disabled = why != ""
	forge_key.tooltip_text = CoinShort.strip(why)
	forge_key.sync_art()


## FACTION-03【拼单】：这一张能省 [param cut] 金（0 = 用不上，不露）；[param on] = 开着。在 [method show_recipe] 之前调
func show_share(cut: int, on: bool) -> void:
	_cut = cut
	_share.visible = cut > 0
	_share.set_pressed_no_signal(on and cut > 0)
	_share.text = UiText.t("deal.share") % cut
	_share.tooltip_text = UiText.t("deal.share_tip") % cut


## TECH-TREE-03【现炼】：[param q] 见 [method GameFlow.smelt_quote]，n = 0 不露；炼不成（缺银锭、钱不够）灰着写原因。在 [method show_recipe] 之前调
func show_smelt(q: Dictionary, on: bool) -> void:
	var n := int(q.get("n", 0))
	_smelt_funds = int(q.get("funds", 0))
	_smelt.visible = n > 0
	_smelt.disabled = String(q.get("smelt_why", "")) != ""
	_smelt.set_pressed_no_signal(on and n > 0 and not _smelt.disabled)
	_smelt.text = UiText.t("smelt.key") % [n, _smelt_funds]
	_fit_key(_smelt)
	_smelt.tooltip_text = UiText.t("smelt.tip") % [int(q.get("silver", 0)), _smelt_funds]
	if _smelt.disabled:
		_smelt.tooltip_text += "\n" + String(q["smelt_why"])


func show_compare(shown: bool, on: bool) -> void:
	_compare.visible = shown
	_compare.set_pressed_no_signal(on)


func smelt_key() -> Button:
	return _smelt


## TECH-LAB-01【备料】：[param on] = 正给这一张留着；[param note] = 还差什么（没有别的说明时写在名字右边）
func show_prep(shown: bool, on: bool = false, tip: String = "", note: String = "") -> void:
	_prep.visible = shown
	_prep.set_pressed_no_signal(on)
	_prep.tooltip_text = tip
	if on and note != "" and not _notice.visible:
		_notice.visible = true
		_notice.text = note
		_notice.tooltip_text = note


## TECH-LAB-01【抵】：[param rows] 见 [method CraftSwap.options]，多带一个 name；[param on] = 开着的几样
func show_swaps(rows: Array[Dictionary], on: Array[String]) -> void:
	for i in _swaps.size():
		var b := _swaps[i]
		b.visible = i < rows.size()
		if not b.visible:
			continue
		var r := rows[i]
		b.set_meta(&"line", r["key"])
		b.text = UiText.t("swap.key") % r["name"]
		b.tooltip_text = r["tip"] + ("\n" + String(r["why"]) if String(r["why"]) != "" else "")
		b.disabled = String(r["why"]) != ""
		b.set_pressed_no_signal(on.has(String(r["key"])))
		_fit_key(b)


func prep_key() -> Button:
	return _prep


func swap_keys() -> Array[Button]:
	return _swaps.filter(func(b: Button) -> bool: return b.visible)


func compare_key() -> Button:
	return _compare


func share_key() -> Button:
	return _share


## P05-3 标准制作那一行：[param listed] 假 = 这张不在清单里，整行藏起来；[param mode] = 现在选的做法（空 = 补缺）；
## [param notice] = 标准制作的报价说明或不能做的理由（补缺不写）
func show_standard(listed: bool, mode: String = "", notice: String = "") -> void:
	_mode_row.visible = listed
	for m in _mode_keys:
		(_mode_keys[m] as Button).set_pressed_no_signal(m == mode)
	_notice.visible = listed and mode != "" and notice != ""
	_notice.text = notice
	_notice.tooltip_text = notice


## 测试看：标准制作的做法键、说明一行
func mode_key(mode: String) -> Button:
	return _mode_keys.get(mode, null)


func notice_label() -> Label:
	return _notice


## 一样素材：凹槽里一格（图 + 「有几 / 要几」数牌，不够的暖红）。354：能用尘补的左上角一小堆尘（没补淡着），补了写「有几+补几 / 要几」
func _mat(d: ItemDef, have: int, need: int, key: String = "", dust: Dictionary = {}) -> Control:
	var slot := MatSlot.new()
	slot.def = d
	var line: Dictionary = dust.get(key, {})
	var n := int(line.get("n", 0))
	slot.text = "%d+%d / %d" % [have, n, need] if n > 0 else "%d / %d" % [have, need]
	slot.color = _ink if have + n >= need else _short
	if not line.is_empty():
		slot.key = key
		slot.dust_n = n
		slot.on_toggle = on_dust_toggle
		slot.dust_tip = UiText.t("smithy.dust_on_tip") % n if n > 0 else UiText.t("smithy.dust_tip") % int(line.get("cost", 0))
	slot.k = _k
	var number_size := UiTheme.sz(20)
	slot.custom_minimum_size = Vector2(maxf(MAT_W * _k, UiPalette.cjk_font_bold().get_string_size(slot.text, HORIZONTAL_ALIGNMENT_LEFT, -1, number_size).x + 12.0), MAT_ICON * _k + number_size + 18.0)
	slot.mouse_filter = Control.MOUSE_FILTER_STOP     # 265：停上去出这一种道具的悬浮窗（[method MatSlot.hover]），可收藏
	return slot


## 砧顶的小尖：底边贴着砧顶、横向对准选中格（[member pointer_x]）
func _draw() -> void:
	if pointer_x < 0.0:
		return
	var p: Dictionary = UiTheme.art_meta(LAYOUT).get("pointer", {})
	var w := float(p.get("w", 40)) * _k
	var h := float(p.get("h", 28)) * _k
	var r := Rect2(Vector2(pointer_x - w * 0.5, -float(p.get("dy", 24)) * _k), Vector2(w, h))
	var tex := UiTheme.art_cached(POINTER)
	if tex != null:
		draw_texture_rect(tex, r, false)


## 测试看：现在写的产物名、素材那几行的字、工钱、浅字色
func title() -> String:
	return _name.text


func title_label() -> Label:
	return _name


func material_lines() -> Array[String]:
	var out: Array[String] = []
	for slot in _mats.get_children():
		out.append((slot as MatSlot).text)
	return out


## 素材那几行的字色（不够的暖红）
func material_colors() -> Array[Color]:
	var out: Array[Color] = []
	for slot in _mats.get_children():
		out.append((slot as MatSlot).color)
	return out


func wage() -> int:
	return _wage.amount


## 凹槽里的一格素材：上面道具图（没图画本色块），下面一块深色数牌写「有几 / 要几」，右边一道格线（最后一格不画）。
## 265（作者 16:43「在铁匠铺的材料栏里面，材料也要可以显示悬浮窗并被收藏」）：停上去出这一种的道具窗（[method HoverTip.show_kind]，右上角收藏丝带），收藏了图右上角一枚星
class MatSlot extends Control:
	var def: ItemDef = null
	var text := ""
	var color := Color.WHITE
	var k := 1.0
	var line_right := true
	## 354：能用尘补的这一项的键（空 = 不能补）、补了几件、点一下切换、悬停多写的一句
	var key := ""
	var dust_n := 0
	var on_toggle: Callable = Callable()
	var dust_tip := ""

	func _gui_input(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if key != "" and on_toggle.is_valid() and mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			on_toggle.call(key)
			accept_event()

	func _ready() -> void:
		if key != "":
			tooltip_text = dust_tip
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		add_to_group(ItemFavorites.GROUP)
		mouse_entered.connect(hover)
		mouse_exited.connect(unhover)

	func hover() -> void:
		var tip := HoverTip.host_for(self)
		if tip != null and def != null:
			tip.show_kind(def, global_position + Vector2(size.x, 0), get_global_rect())

	func unhover() -> void:
		var tip := HoverTip.host_for(self)
		if tip != null:
			tip.release()

	## 道具图画在哪（格内坐标）
	func icon_rect() -> Rect2:
		var icon := MAT_ICON * k
		return Rect2(Vector2((size.x - icon) * 0.5, 5.0 * k), Vector2(icon, icon))

	func _draw() -> void:
		var pad := 5.0 * k
		var plate_h := maxf(MAT_PLATE_H * k, UiTheme.sz(20) + 8.0)
		var icon := MAT_ICON * k
		if line_right:
			draw_line(Vector2(size.x - 0.5, pad), Vector2(size.x - 0.5, size.y - pad), MAT_LINE, 1.0)
		var ir := icon_rect()
		var tex := ItemPainter.art_of(def) if def != null else null
		if tex != null:
			var ts := tex.get_size()
			var f := minf(ir.size.x / ts.x, ir.size.y / ts.y)
			var r := Rect2(Vector2.ZERO, ts * f)
			r.position = ir.get_center() - r.size * 0.5
			draw_texture_rect(tex, r, false)
		else:
			draw_rect(ir.grow(-icon * 0.15), ItemPainter.body_color(def) if def != null else Color.GRAY)
		if key != "":     # 354：左上角一小堆尘（没补淡着）
			var dt := UiTheme.art_cached("alchemy/dust")
			if dt != null:
				var ds := 20.0 * k
				draw_texture_rect(dt, Rect2(Vector2(pad, pad), Vector2(ds, ds)), false, Color(1, 1, 1, 1.0 if dust_n > 0 else 0.45))
		if def != null and ItemFavorites.has(def.id):
			var side := ItemPainter.LOCK_SIDE * k
			ItemPainter.draw_favorite_badge(self, Rect2(Vector2(ir.end.x - side, ir.position.y), Vector2(side, side)))
		var pr := Rect2(Vector2(pad, size.y - pad - plate_h), Vector2(size.x - pad * 2.0, plate_h))
		draw_rect(pr, MAT_PLATE)
		draw_rect(pr.grow(-0.5), MAT_LINE, false, 1.0)
		var font := UiPalette.cjk_font_bold()
		var fs := UiTheme.sz(20)
		var y := pr.get_center().y + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5
		draw_string(font, Vector2(pr.position.x, y), text, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, fs, color)
