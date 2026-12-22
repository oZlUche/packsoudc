## 372：升级选牌 —— 地图屏上叠一层（不是单独一屏）：三张牌挑一张，下面「重选」「禁用」（396 起万神院还给「跳过」）几个键写着还剩几次。
## 挑完还有待选（一次升了几级、无信者多给的一次）就接着出下一批；都挑完自己收起。
## 牌面是作者定的 A 羊皮纸（`assets/ui/level/`）：上沿正中压一条类别条，圆章里放牌的图标，下面牌名、效果，底部写拿了是第几层
class_name LevelPickPanel
extends VBoxContainer

signal done()

const CARD_W := 220.0
const CARD_H := 240.0
const ART_CARD := "level/card_parchment"
const ART_CARD_GOD := "level/card_parchment_god"
const ART_MEDALLION := "level/medallion"
## 类别条 72 × 24，往上探出牌面 12
const RIBBON := Vector2(72, 24)
const RIBBON_OUT := 12.0
const MEDALLION := 72.0
const MEDALLION_TOP := 28.0
const ICON := 50.0
## 说明的字号；放不下时最小缩到 [constant BODY_MIN]，再放不下卡片往下长
const BODY_SIZE := 15
const BODY_MIN := 12
## 437：折行时每行比说明栏窄这么多，量出来的宽和排出来的宽差一点也不会被自动折行再拆一次
const WRAP_SLACK := 4.0
const LAYER_BOTTOM := 12.0
const LAYER_INK := Color("7a5a30")
const KEY_SIZE := Vector2(120, 40)
const KEY_LINE := Color("b89a6a")
const KEY_HOVER := Color("7a5a30")

var level: LevelModule = null
## 点了「删除」，等玩家点一张
var removing := false

var _title: Label
var _pages: HBoxContainer
var _page := 0
var _cards: HBoxContainer
var _reroll: Button
var _keys: HBoxContainer     # 434：三个键都没摆时整行藏起来
var _remove: Button
var _skip: Button
var _note: Label
## 作者 12-05：牌面上的关键词停一会儿开说明窗（[method HoverTip.show_term]）。地图屏开选牌时给一扇压在遮罩上的；没给就沿祖先找 / 造一扇
var tip: HoverTip = null
## 鼠标停着的牌面关键词（词条 id）、哪张牌、停了多久
var _hover_term := ""
var _term_click := false
var _hover_card: Control = null
var _hover_t := 0.0


func _init(p_level: LevelModule) -> void:
	level = p_level
	add_theme_constant_override("separation", 14)
	_title = UiTheme.make_label("", 22)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_plate(_title))
	_note = UiTheme.make_label("", 15, UiTheme.INK_SOFT)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_plate(_note))
	_pages = UiTheme.hbox(8)
	_pages.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_pages)
	_cards = UiTheme.hbox(16)
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_cards)
	_keys = UiTheme.hbox(16)
	_keys.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_keys)
	_reroll = _key(reroll)
	_reroll.name = "Reroll"
	_keys.add_child(_reroll)
	_remove = _key(toggle_remove)
	_remove.name = "Remove"
	_keys.add_child(_remove)
	_skip = _key(skip)     # 396：万神院 60 起才有
	_skip.name = "Skip"
	_keys.add_child(_skip)
	rebuild()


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
	_hover_term = ""
	_hover_card = null
	if tip != null and is_instance_valid(tip):
		tip.hide_tip()
	for c in _cards.get_children():
		_cards.remove_child(c)
		c.queue_free()
	if level == null or level.pending() <= 0:
		return
	var cur := level.current_pick()
	var lv := int(cur.get("level", level.level()))
	var qual := bool(cur.get("qual", false))
	var seed_pick := bool(cur.get("seed", false))
	var converting := bool(cur.get("convert", false))
	if converting:     # 396【改信】：连着弹的是换神后的重选
		_title.text = UiText.t("level.convert_pick") % level.repicks_left()
	elif seed_pick:     # 388 自然【初种】长了一阶：继续培育还是采摘
		_title.text = UiText.t("level.earth_select") if bool(cur.get("earth_select", false)) else UiText.t("level.seed_choice")
	elif qual:     # 388：质变位写清是开局那一次还是第几级的
		_title.text = UiText.t("level.qual_opening") if lv <= 1 else UiText.t("level.qual_of") % lv
	else:
		_title.text = UiText.t("level.pick_of") % lv
	_title.visible = converting or seed_pick or qual or level.pending() > 1     # 窗的标题条写着升到几级；只欠一次普通牌时不重复写
	var left := level.pending()
	var notes: Array[String] = []
	if left > 1:
		notes.append(UiText.t("level.left") % left)
	if bool(cur.get("generic", false)):
		notes.append(UiText.t("level.qual_faithless") if level.is_humanist() else UiText.t("level.qual_none"))
	if removing:
		notes.append(UiText.t("level.remove_tip"))
	_note.text = UiText.t("tip.gap").join(notes)
	_note.visible = not notes.is_empty()
	var ids := level.offer()
	UiTheme.clear_children(_pages)
	var ordinary: Array[int] = []
	var specific: Array[int] = []
	for i in ids.size():
		if level.rules().card(ids[i]).has("character"):
			specific.append(i)
		else:
			ordinary.append(i)
	var pages := []
	var labels := []
	if not ordinary.is_empty():
		pages.append(ordinary)
		labels.append(UiText.pick({"zh":"通用与信仰", "en":"General & Faith"}))
	for start in range(0, specific.size(), 4):
		pages.append(specific.slice(start, start + 4))
		var label := UiText.pick({"zh":"角色专属", "en":"Character"})
		if specific.size() > 4:
			label += " %d" % (1 + floori(start / 4.0))
		labels.append(label)
	_page = clampi(_page, 0, maxi(0, pages.size() - 1))
	_pages.visible = pages.size() > 1
	for i in pages.size():
		var tab := _key(_select_page.bind(i))
		tab.text = labels[i]
		tab.disabled = _page == i
		_pages.add_child(tab)
	if not pages.is_empty():
		for i in pages[_page]:
			_cards.add_child(_card(i, ids[i]))
	_reroll.visible = level.rerolls_total() > 0     # 434：万神院没开【重选】就不摆
	_reroll.text = UiText.t("level.reroll") % level.rerolls_left()
	_reroll.disabled = level.rerolls_left() <= 0 or seed_pick or ordinary.is_empty() or _page > 0
	_reroll.tooltip_text = UiText.t("level.reroll_tip") if level.rerolls_left() > 0 else UiText.t("level.none_left")
	_remove.visible = level.removals_total() > 0     # 434：没点科技【禁用】就不摆
	_remove.text = UiText.t("level.remove") % level.removals_left()
	_remove.disabled = level.removals_left() <= 0 or seed_pick
	_remove.tooltip_text = UiText.t("level.remove_tip") if level.removals_left() > 0 else UiText.t("level.none_left")
	_remove.modulate = Color(1.0, 0.86, 0.7) if removing else Color.WHITE     # 等着点一张：键染暖色
	_skip.visible = level.skips_total() > 0
	_skip.text = UiText.t("level.skip") % level.skips_left()
	_skip.disabled = level.skips_left() <= 0 or seed_pick
	_skip.tooltip_text = UiText.t("level.skip_tip") if level.skips_left() > 0 else UiText.t("level.none_left")
	_keys.visible = _reroll.visible or _remove.visible or _skip.visible


## 牌面说明的富文本：居中，数字上色
static func body_bbcode(text: String, terms: Array = []) -> String:
	return "[center]%s[/center]" % Glossary.mark_rich(Glossary.bonus_numbers(text), terms)     # 作者 12-05：关键词标出来（下划线 + 词条色）


## 437：按这块富文本现在的字体字号，把说明按分句折好（「，」「；」后断，数和单位不拆，几行长短接近）
static func wrap_body(body: RichTextLabel, text: String) -> String:
	if text.contains("["):
		return text     # 自带标签的（图标等）不量，交给自动折行
	var font := body.get_theme_font(&"normal_font")
	var px := body.get_theme_font_size(&"normal_font_size")
	if font == null:
		return text
	var measure := func(s: String) -> float: return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return ClauseWrap.wrap(text, body.size.x - WRAP_SLACK if body.size.x > 0.0 else CARD_W - 28 - WRAP_SLACK, measure)


## 说明放不下（英文、大字号）就一号一号缩小，直到不压到下沿的层数那一行；缩到最小还不够就把卡片加高（测试报告 v8.73）
## 437：每换一个字号都按分句重折一遍
func _fit_body(body: RichTextLabel, title: Control) -> void:
	if not is_instance_valid(body) or not body.is_inside_tree():
		return
	var room := CARD_H - LAYER_BOTTOM - 18.0 - (MEDALLION_TOP + MEDALLION + 8.0) - title.size.y - 6.0
	var raw := String(body.get_meta(&"card_text", ""))
	var found: Array = body.get_meta(&"card_terms", [])
	var n := BODY_SIZE
	if raw != "":
		UiTheme.set_rich(body, body_bbcode(wrap_body(body, raw), found))
	while n > BODY_MIN and body.get_content_height() > room:
		n -= 1
		UiTheme.rich_size(body, n)
		if raw != "":
			UiTheme.set_rich(body, body_bbcode(wrap_body(body, raw), found))
	var extra := ceilf(body.get_content_height() - room)
	var btn := body.get_parent().get_parent() as Control
	if extra > 0.0 and btn != null:
		# 缩到最小还放不下：卡片往下长（一排三张跟着一样高），层数那行跟着挪，不压到下面的键
		btn.custom_minimum_size.y = CARD_H + extra
		var layer := btn.get_node_or_null("Layer") as Control
		if layer != null:
			layer.position.y = CARD_H + extra - LAYER_BOTTOM - 18.0


func _card(i: int, cid: StringName) -> Control:
	var btn := Button.new()
	btn.name = "Card%d" % i
	btn.custom_minimum_size = Vector2(CARD_W, CARD_H)
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	# 富文本在松开时先发 meta_clicked。让按钮也收到松开、恢复外观，只跳过这一次选牌。
	btn.button_down.connect(func(): _term_click = false)
	btn.pressed.connect(func():
		if not _term_click:
			choose(i)
	)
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
		icon.modulate = UiTheme.INK
		icon.position = Vector2.ONE * (MEDALLION - ICON) / 2.0
		icon.size = Vector2.ONE * ICON
		medal.add_child(icon)
	# 牌名、效果
	var col := UiTheme.vbox(6)
	col.position = Vector2(14, MEDALLION_TOP + MEDALLION + 8)
	col.size = Vector2(CARD_W - 28, 0)
	btn.add_child(col)
	UiTheme.set_tone(col, UiTheme.TONE_LIGHT)
	var def: RunBuffDef = level.run_state().buff_defs.get(cid, null) if level.run_state() != null else null
	var title := UiTheme.make_display(Names.of(def) if def != null else String(cid), 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART     # 测试报告 v8.87：英文大字号的长牌名折行，不把这一栏撑出卡边
	title.custom_minimum_size.x = CARD_W - 28
	col.add_child(title)
	var raw := level.card_text(cid)
	var found := CardTerms.found_in(raw, level, cid)
	var body := UiTheme.rich_block(CARD_W - 28, BODY_SIZE, body_bbcode(raw, found))
	body.name = "Body"
	body.set_meta(&"card_text", raw)     # 437：进树量得到字宽后按分句重折（[method _fit_body]）
	body.set_meta(&"card_terms", found)
	body.meta_underlined = false     # 下划线由 BBCode 自己写（[u]）
	body.meta_hover_started.connect(func(meta): _term_entered(String(meta), btn))
	body.meta_hover_ended.connect(func(_meta): _term_left())
	body.meta_clicked.connect(_term_clicked.bind(btn))
	col.add_child(body)
	_fit_body.call_deferred(body, title)
	# 底部：拿了是第几层（388：质变牌只能拿一次，升级版写「升级」，原牌不写）
	var layer_text := UiText.t("level.layer") % (level.count_of(cid) + 1)
	if level.rules().is_qual(cid):
		layer_text = UiText.t("level.upgrade") if String(level.rules().card(cid).get("upgrade_of", "")) != "" else ""
	var layer := UiTheme.make_label(layer_text, 13, LAYER_INK)
	layer.name = "Layer"
	layer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.position = Vector2(0, CARD_H - LAYER_BOTTOM - 18)
	layer.size = Vector2(CARD_W, 18)
	btn.add_child(layer)
	# 类别条：压在上沿正中，往上探出
	var kind := String(level.rules().kind_of(cid))
	var ribbon := PanelContainer.new()
	ribbon.name = "Ribbon"
	UiTheme.box_panel(ribbon, UiTheme.art_box("level/ribbon_" + _ribbon_of(kind)))
	ribbon.position = Vector2((CARD_W - RIBBON.x) / 2.0, -RIBBON_OUT)
	ribbon.custom_minimum_size = RIBBON
	ribbon.size = RIBBON
	var tag := UiTheme.make_label(ribbon_text(level, cid), 14, Color.WHITE)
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
		return UiText.pick({"zh":"专属质变" if r.is_qual(cid) else "角色专属", "en":"Mutation" if r.is_qual(cid) else "Character"})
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
static func _icon_of_def(def: RunBuffDef) -> Texture2D:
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
	var icon := String({"brutus": "card_vitality", "marcus": "card_vitality", "astrologer": "card_element_echo", "mechanist": "card_weapon_haste", "scavenger": "card_next_search"}.get(role, ""))
	return UiTheme.art_cached("level/" + icon) if icon != "" else null


static func card_icon(p_level: LevelModule, cid: StringName) -> Texture2D:
	var run := p_level.run_state() if p_level != null else null
	var tex := _icon_of_def(run.buff_defs.get(cid, null) if run != null else null)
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
	var b := UiTheme.flat_key("", UiTheme.PAPER, KEY_LINE, KEY_HOVER, UiTheme.INK, KEY_SIZE, 15)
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
func _select_page(i: int) -> void:
	_page = i
	rebuild()


func choose(i: int) -> void:
	_page = 0
	if level == null:
		return
	if removing:
		removing = false
		level.remove(i)
	else:
		level.pick(i)
	_after()


func reroll() -> void:
	if level != null and level.reroll():
		removing = false
		_after()


func skip() -> void:
	if level != null and level.skip():
		removing = false
		_after()


func toggle_remove() -> void:
	if level == null or level.removals_left() <= 0:
		return
	removing = not removing
	rebuild()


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
