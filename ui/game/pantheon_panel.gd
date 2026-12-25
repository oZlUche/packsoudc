## 报告 377（作者 2026-11-22 22:53 改）：万神院的神龛一排，两种用法 ——
## - [constant PICK]：出征第一屏信仰横条展开后的内容（383：不再是【开始探索】时跳出的弹窗；万神院到了营地才有这一条）。第一项是【无信者】（不奉神，只是一个选项），
##   再按档位列六位神；没解锁的神写「？？？？」、不露神像，点不了。点一位就是这一局奉祂（[signal picked]）。
## - [constant VIEW]：营地后勤里的万神院页（396，作者 11-25 19:25）：六座神殿，没解锁的是黑色剪影、名字「？？？？」，悬浮窗写一句神的样子；
##   手里有解锁机会时点一座选中，底下写它的资料，右边【确认拜访】（[method confirm]）。牌表没写好的神选中了也解锁不了，左边写「神殿尚未落成」。
## 排版按万神院稿第七轮（docs/plans/2026-12-21-navigation/pantheon.html）：顶上一条声望、六座一排、点中那座的资料、底下【神牌图鉴】【确认拜访】。
extends VBoxContainer

signal picked(faith_id: StringName)
## 396：营地页解锁了一座神殿（营地刷新红点）
signal unlocked()

const CP := preload("res://ui/game/commission_panel.gd")
const INK := Color("2e2219")
const SHRINE_W := 150.0
const SHRINE_H := 200.0
## 396 定稿：营地那一页的神殿（美术正式图 190 × 250）
const TEMPLE_W := 190.0
const TEMPLE_H := 250.0
const NAME_H := 34.0
const STATE_H := 24.0
## 神徽嵌在山墙的圆位里（美术给的数：190 × 250 图上的圆心，圆位内径 30）
const MEDAL := 30.0
const STATUE_MEDAL_AT := Vector2(95.0, 192.0)
const MEDAL_AT := {&"": Vector2(95.0, 77.0), &"brute": Vector2(95.0, 77.0), &"nature": Vector2(95.0, 76.0), &"sun": Vector2(95.0, 77.0),
	&"skill": Vector2(95.0, 78.0), &"hunt": Vector2(95.0, 77.0), &"earth": Vector2(95.0, 81.0)}
## 选中的光：3 像素描边 + 12 像素 #FFD776 发光
const HALO := Color("ffd776")
const NAME_INK := Color("3c3426")
const NAME_LOCKED := Color("8f866f")
const NAME_PICKED := Color("9b7630")
const BAR_INK := Color("e8dcc0")
const NOT_BUILT := Color("e8a08a")
const ICON := 72.0
## 声望条、资料、底下那条一样宽
const STAGE_W := 1440.0
## 界面统一样张：营地页画成一座神殿的正面（[PantheonFacade]）；这几个是石面上用的字色
const ON_MARBLE := Color("8a4a12")
const ON_MARBLE_WARN := Color("a8322a")
const DIM := Color(1, 1, 1, 0.45)
const PICK := &"pick"
const VIEW := &"view"

var flow: GameFlow = null
var mode := VIEW
var _body: VBoxContainer = null
## 396：营地页上点中的那座（还没确认）
var selected: StringName = &""
var book: GodCardsWindow = null
var _facade: PantheonFacade = null


func setup(p_flow: GameFlow, p_mode: StringName = VIEW) -> void:
	flow = p_flow
	mode = p_mode
	name = "PantheonPanel"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pad := UiTheme.margins(MarginContainer.new(), 16, 12, 16, 12)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(pad)
	if mode == VIEW:
		_facade = PantheonFacade.new()
		_facade.name = "Facade"
		pad.add_child(_facade)
	_body = UiTheme.vbox(18)
	_body.name = "Stage"
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.set_tone(_body, UiTheme.TONE_DARK)
	pad.add_child(_body)
	if _facade != null:
		_facade.body = _body
	refresh()


func refresh() -> void:
	if _body == null or flow == null or flow.meta == null:
		return
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	if mode == VIEW:
		if not Pantheon.gods().has(selected):
			selected = _first()
		_body.add_child(_gap("Gable", PantheonFacade.GABLE - 18.0))     # 山花占的高
		_body.add_child(_head())
		if _facade != null:
			_facade.selected = selected
			_facade.queue_redraw()
	var row := UiTheme.hflow(40 if mode == VIEW else 14)     # 出征页的卡窄：神龛一行摆不下就折行
	row.name = "Shrines"
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	_body.add_child(row)
	if mode == PICK:
		row.add_child(_shrine(&""))
	for fid in Pantheon.gods(flow.faith_defs):
		row.add_child(_shrine(fid) if mode == PICK else _temple(fid))
	if mode == VIEW:
		_body.add_child(_gap("Ledge", 6.0))     # CHK-1225-32：给资料板上面那道石棱让出位置
		_body.add_child(_info())
		_body.add_child(_unlock_bar())
		_body.add_child(_gap("Steps", PantheonFacade.FOOT - 18.0))     # 台阶占的高
		var prefs := UiTheme.vbox(10)     # P07-L1-01：「推荐分担」与「下次暂避」并列（上下两块，暂避的牌多，横排放不下）
		prefs.name = "EarthPrefs"
		prefs.alignment = BoxContainer.ALIGNMENT_CENTER
		if memory_open():
			prefs.add_child(_memory_row())     # P07-1F
		if sun_memory_open():
			prefs.add_child(_sun_memory_row())     # P07-L1-05
		if hunt_memory_open():
			prefs.add_child(_hunt_memory_row())     # P07-L1-06：狩猎同一种行
		if brute_memory_open():
			prefs.add_child(_brute_memory_row())     # P07-L1-10
		if nature_memory_open():
			prefs.add_child(_nature_memory_row())     # P07-L1-11
		if skill_memory_open():
			prefs.add_child(_skill_memory_row())     # P07-L1-12
		if avoid_open():
			prefs.add_child(_avoid_row())
		if prefs.get_child_count() > 0:
			_body.add_child(prefs)
		else:
			prefs.free()


func _gap(p_name: String, height: float) -> Control:
	var g := Control.new()
	g.name = p_name
	g.custom_minimum_size.y = maxf(height, 0.0)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


## 顶上一条：徽、声望条、解锁了几座、还能拜访几次（拜访着的时候不写次数，底下那句写着）
func _head() -> Control:
	var p := UiTheme.margins(MarginContainer.new(), 34, 10, 38, 14)     # 底是 [PantheonFacade] 画的檐部
	UiTheme.set_tone(p, UiTheme.TONE_LIGHT)
	p.name = "Head"
	p.custom_minimum_size.x = STAGE_W
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := UiTheme.hbox(16)
	p.add_child(row)
	row.add_child(CP.emblem(Pantheon.FACTION, 44))
	var f := Pantheon.faction()
	if f != null:
		var bar := RepBar.new()
		bar.setup(flow.meta.commissions, f, Vector2(440, 16))
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.mouse_filter = Control.MOUSE_FILTER_STOP
		bar.tooltip_text = "%d" % flow.meta.commissions.rep_of(Pantheon.FACTION)
		row.add_child(bar)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	var gods := Pantheon.gods()
	row.add_child(UiTheme.make_label(UiText.t("pantheon.opened") % [gods.filter(func(g: StringName) -> bool: return flow.meta.temples.has(g)).size(), gods.size()], 18, UiTheme.STONE_INK))
	if flow.meta.visiting == &"":
		var parts := UiText.t("pantheon.visits").split("%d")
		var visits := UiTheme.hbox(8)
		row.add_child(visits)
		for i in parts.size():
			if parts[i].strip_edges() != "":
				visits.add_child(UiTheme.make_label(parts[i].strip_edges(), 18, UiTheme.STONE_INK))
			if i == 0:
				var num := UiTheme.make_display(str(Pantheon.chances(flow.meta)), 28)
				num.name = "Chances"
				visits.add_child(num)
	return p


## 点中的那座：左边线索 / 核心机制，右边怎么解锁 / 神坛赐福
func _info() -> Control:
	var p := StoneKit.slate(20)
	p.name = "Info"
	p.custom_minimum_size = Vector2(STAGE_W, 128)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := UiTheme.hbox(36)
	p.add_child(row)
	var def := flow.faith_defs.get(selected, null) as FaithDef
	if flow.meta.temples.has(selected) and def != null:
		row.add_child(_note("pantheon.core", Names.pick(def.core_lines, def.core_line)))
		row.add_child(_note("pantheon.bless", bless_text(def), _bless_wait(def)))
	else:
		row.add_child(_note("pantheon.clue", Pantheon.blurb(selected)))
		row.add_child(_note("pantheon.how", UiText.t("pantheon.how_text" if flow.temple_ready(selected) else "pantheon.not_built")))
	return p


## 赐福还没开：写声望几点开（开了、没有赐福的神不写）
func _bless_wait(def: FaithDef) -> String:
	if def.blessings.is_empty() or Pantheon.has_service(flow.meta, Pantheon.SERVICE_BLESS):
		return ""
	for n in Commissions.nodes_of(Pantheon.faction()):
		if String(n.get("effect", "")) == String(Pantheon.SERVICE_BLESS):
			return "　" + UiText.t("pantheon.bless_at") % int(n.get("rep", 0))
	return ""


func _note(head: String, text: String, more: String = "") -> Control:
	var col := UiTheme.vbox(8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(StoneKit.head(UiText.t(head) + more))
	var l := UiTheme.make_label(text, 17, StoneKit.TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(l)
	return col


## 神坛赐福给什么：能赐福的几类和加成，声望没到再写几点开
static func bless_text(def: FaithDef) -> String:
	var lines := PackedStringArray()
	for b in def.blessings:
		if b == null:
			continue
		var tags: Array[String] = []
		for t in b.tags:
			tags.append(Glossary.tag_name(t))
		var gain: Array[String] = []
		for fb in b.faith_bonuses:
			gain.append((fb as FaithBonus).effect_text().strip_edges().replace("\n", UiText.t("tip.list_sep")))
		var who := UiText.t("tip.list_sep").join(tags)
		if who == "" and b.min_cells > 0:
			who = UiText.t("pantheon.bless_cells") % b.min_cells
		lines.append(who + "　" + UiText.t("tip.list_sep").join(gain))
	return "\n".join(lines) if not lines.is_empty() else UiText.t("pantheon.no_bless")


## 进页面先点着哪座：有机会就是头一座能拜访的，不然是头一座解锁了的
func _first() -> StringName:
	var gods := Pantheon.gods()
	for g in gods:
		if flow.can_visit(g):
			return g
	for g in gods:
		if flow.meta.temples.has(g):
			return g
	return gods[0] if not gods.is_empty() else &""


## 一座神龛（[param fid] 空 = 无信者，只在选神界面）
func _shrine(fid: StringName) -> Control:
	var open := fid == &"" or flow.god_open(fid)
	var def := flow.faith_defs.get(fid, null) as FaithDef
	var p := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 10, 10, 10, 8)
	UiTheme.set_tone(p, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	p.name = "Shrine_" + (String(fid) if fid != &"" else "none")
	p.custom_minimum_size = Vector2(SHRINE_W, SHRINE_H)
	if not open:
		p.modulate = DIM
		p.tooltip_text = UiText.t("pantheon.locked") if flow.temple_ready(fid) else UiText.t("pantheon.not_built")
	elif def != null:
		p.tooltip_text = Pantheon.blurb(fid) if Pantheon.blurb(fid) != "" else Names.description_of(def)     # 作者 11-28：和神殿页同一句
	var col := UiTheme.vbox(6)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(col)
	var pic := TextureRect.new()
	pic.name = "Image"
	if open:
		pic.texture = UiTheme.art_cached("faith/%s" % fid) if fid != &"" else null
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(ICON, ICON)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_PASS
	col.add_child(pic)
	var text := UiText.t("pantheon.unknown")
	if fid == &"":
		text = UiText.t("pantheon.humanist")
	elif open:
		text = Names.of(def) if def != null else String(fid)
	var nm := UiTheme.make_label(text, 18, INK)
	nm.name = "Name"
	nm.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(nm)
	if mode == PICK:
		var b := UiTheme.make_stone_button(_choose_text(fid, false) if open else UiText.t("pantheon.unknown"),
			func(): choose(fid), true, Vector2(110, 34), 16)
		b.name = "Choose_" + (String(fid) if fid != &"" else "none")
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var chosen := open and fid == flow.faith_choice()     # 383：这一局奉着的那位（默认沿用上回）
		if chosen:
			b.text = _choose_text(fid, true)
			p.theme_type_variation = UiTheme.PANEL_HOME_PLAQUE_SMALL
		b.disabled = not open or chosen or (flow.meta.visiting != &"" and fid != flow.meta.visiting)     # 396 第十节：拜访着的那一局锁定奉祂
		col.add_child(b)
	return p


## 无信者不奉神：键写【选择】/【已选】，别的神写【奉祂】/【奉着】
static func _choose_text(fid: StringName, chosen: bool) -> String:
	if fid == &"":
		return UiText.t("pantheon.chosen_none" if chosen else "pantheon.choose_none")
	return UiText.t("pantheon.chosen" if chosen else "pantheon.choose")


## 396 定稿（作者 11-25 23:08，UI设计 s396 规格）：营地页的一座神殿。解锁了 = 亮的石殿、山墙嵌神徽、写名字；
## 没解锁 = 黑色剪影、「？？？？」，悬浮窗「？？？？」加作者写的一句（没落成的多一行「神殿尚未落成」）；
## 选中 = 剪影外一圈黄铜光、名字换黄铜色。六座靠顶上的饰物区分（美术正式图 `pantheon/temple_<神>` 与剪影 `_sil`）。点一下选中（[method select]）
func _temple(fid: StringName) -> Control:
	var open := flow.god_open(fid)
	var def := flow.faith_defs.get(fid, null) as FaithDef
	var b := Button.new()
	b.name = "Temple_" + String(fid)
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	# CHK-1225-32：名字和状态两行的高跟字号档走，大字号不再压到下面的石棱
	b.custom_minimum_size = Vector2(TEMPLE_W, TEMPLE_H + maxf(NAME_H, UiTheme.sz(22) * 1.5 + 2.0) + maxf(STATE_H, UiTheme.sz(15) * 1.5 + 6.0))
	b.tooltip_text = temple_tip(fid)
	b.pressed.connect(select.bind(fid))
	var col := UiTheme.vbox(4)
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	var pic := TextureRect.new()
	pic.name = "Image"
	var look := "" if open else "_sil"     # 剪影是美术另画的一套，不把亮图压黑
	pic.set_meta(&"look", look)
	pic.texture = UiTheme.art_cached("pantheon/statue_%s%s" % [fid, look])     # 作者 12-25：一座殿里立着各位神的像，不是殿里套殿
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(TEMPLE_W, TEMPLE_H)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if fid == selected:     # 选中：外面描一圈黄铜光
		var halo := Halo.new()
		halo.name = "Halo"
		halo.texture = UiTheme.art_cached("pantheon/statue_%s_sil" % fid)
		halo.set_anchors_preset(Control.PRESET_FULL_RECT)
		halo.show_behind_parent = true
		halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.add_child(halo)
	col.add_child(pic)
	if open:     # 山墙上嵌这位神的信仰徽记
		var medal := TextureRect.new()
		medal.name = "Medal"
		medal.texture = UiTheme.art_cached("faith/%s" % fid)
		medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		medal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		medal.size = Vector2(MEDAL, MEDAL)
		medal.position = STATUE_MEDAL_AT - Vector2(MEDAL, MEDAL) * 0.5     # 嵌在像座正面
		medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.add_child(medal)
	var ink := NAME_INK if open else (NAME_PICKED if fid == selected else NAME_LOCKED)
	var nm := UiTheme.make_label(Names.of(def) if open and def != null else UiText.t("pantheon.unknown"), 22, ink)
	nm.name = "Name"
	nm.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(nm)
	TextFit.shrink_label(nm, TEMPLE_W + 24.0, UiTheme.sz(22), 14)     # CHK-1225-32：长名字缩到神龛宽以内
	if not open:     # 能拜访 / 还没落成
		var built := flow.temple_ready(fid)
		var st := UiTheme.make_label(UiText.t("pantheon.can_visit") if built and flow.can_visit(fid) else ("" if built else UiText.t("pantheon.not_built_short")), 15, NAME_PICKED if built else NAME_LOCKED)
		st.name = "State"
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(st)
	return b


## 一座神殿的悬浮窗：解锁了只写那一句；没解锁第一行「？？？？」、第二行那一句，没落成再加「神殿尚未落成」
func temple_tip(fid: StringName) -> String:
	if flow.meta.visiting == fid:
		return UiText.t("pantheon.visiting_tip")
	if flow.god_open(fid):
		return Pantheon.blurb(fid)
	var lines := PackedStringArray([UiText.t("pantheon.unknown")])
	if Pantheon.blurb(fid) != "":
		lines.append(Pantheon.blurb(fid))
	if not flow.temple_ready(fid):
		lines.append(UiText.t("pantheon.not_built"))
	return "\n".join(lines)


## 底下一条：左边【神牌图鉴】（解锁了的神才有），右边【确认拜访】（396 第十节：拜访 → 下一局奉祂 → 打完永久解锁）；
## 选中没落成的神殿时键灰着、键左边写「神殿尚未落成」；拜访着的时候写「正在拜访某神」那一句
func _unlock_bar() -> Control:
	var p := MarginContainer.new()     # 底是 [PantheonFacade] 画的石阶
	p.name = "UnlockBar"
	UiTheme.set_tone(p, UiTheme.TONE_LIGHT)
	p.custom_minimum_size = Vector2(STAGE_W, 88)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pad := UiTheme.margins(MarginContainer.new(), 28, 10, 28, 10)
	p.add_child(pad)
	var row := UiTheme.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	pad.add_child(row)
	var n := Pantheon.chances(flow.meta)
	if flow.meta.temples.has(selected) and not GodCardsWindow.groups(selected).is_empty():
		var book_key := _kit_key(UiKit.secondary(UiText.t("pantheon.cards"), open_book, UiKit.STONE), Vector2(180, 56))
		book_key.name = "Cards"
		row.add_child(book_key)
	if flow.meta.visiting != &"":
		var d := flow.faith_defs.get(flow.meta.visiting, null) as FaithDef
		var vis := UiTheme.fixed_color(UiTheme.make_label(UiText.t("pantheon.visiting") % (Names.of(d) if d != null else String(flow.meta.visiting)), 20, ON_MARBLE), ON_MARBLE)
		vis.name = "Visiting"
		vis.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART     # v8.99 测试：英文大字号一行放不下，撑出屏幕
		vis.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vis.custom_minimum_size.x = 520.0
		row.add_child(vis)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	if selected != &"" and not flow.temple_ready(selected):
		var nb := UiTheme.fixed_color(UiTheme.make_label(UiText.t("pantheon.not_built"), 20, ON_MARBLE_WARN), ON_MARBLE_WARN)
		nb.name = "NotBuilt"
		row.add_child(nb)
	if selected == P07HuntRun.HUNT and flow.can_visit(selected):     # P07-L1-06：拜访狩猎前说清它用通用选牌（机会照常在左边）
		var hv := UiTheme.fixed_color(UiTheme.make_label(P07PantheonPlay.tx("hunt_visit"), 18, ON_MARBLE), ON_MARBLE)
		hv.name = "HuntVisitNote"
		hv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hv.custom_minimum_size.x = 260.0
		row.add_child(hv)
	if play_open():     # P07-L1-06：候选开关开着时，各身份的免费演练目录
		var pk := _kit_key(UiKit.secondary(P07PantheonPlay.tx("open"), open_play, UiKit.STONE), Vector2(200, 56))
		pk.name = "PlayKey"
		row.add_child(pk)
	if trial_open():     # P07-0：试验开关开着时，大地之神的免费试摆（不要求奉神、抽到牌或读剧情）
		var tb := _kit_key(UiKit.secondary(UiText.t("earth_trial.open"), open_trial, UiKit.STONE), Vector2(200, 56))
		tb.name = "EarthTrial"
		row.add_child(tb)
	var b := _kit_key(UiKit.primary(UiText.t("pantheon.unlock"), confirm), Vector2(200, 56))     # 界面统一：这一页唯一的青铜主键
	KeyWalk.risky(b)
	b.name = "Unlock"
	b.disabled = selected == &"" or not flow.can_visit(selected)
	b.tooltip_text = "" if not b.disabled or selected != &"" else (UiText.t("pantheon.pick_temple") if n > 0 else UiText.t("pantheon.no_chance"))
	row.add_child(b)
	return p


## 界面统一（作者 12-25）：统一规范的键，给个最小尺寸、靠中
func _kit_key(b: Button, min_size: Vector2) -> Button:
	b.custom_minimum_size = min_size
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


## 点一座神殿：底下换成它的资料
func select(fid: StringName) -> void:
	if mode != VIEW:
		return
	selected = fid
	refresh()


## 开点中那位神的神牌图鉴，盖在整屏上
func open_book() -> GodCardsWindow:
	var host: Control = self
	var up: Node = self
	while up != null:
		if up is Control:
			host = up as Control
		if up is GameScreen:
			break
		up = up.get_parent()
	book = GodCardsWindow.open(host, flow, selected)
	return book


## Esc：先收神牌图鉴。收了没有
func escape() -> bool:
	if not is_instance_valid(book) or book.is_queued_for_deletion():
		return false
	book.close()
	return true


## 396 第十节【确认拜访】：用掉一次机会，下一局出征锁定奉这位神，打完永久解锁。返回拜访成了没有
func confirm() -> bool:
	if mode != VIEW or selected == &"" or not flow.visit_god(selected):
		return false
	flow.save()
	refresh()
	unlocked.emit()
	return true


## 选神界面：这一局奉 [param fid]（空 = 无信者）。返回选没选上
func choose(fid: StringName) -> bool:
	if mode != PICK or not flow.choose_god(fid):
		return false
	refresh()
	picked.emit(fid)
	return true


## 选中的剪影外那圈光：同一张剪影图压成黄铜色，四周错开画几圈（近处实、远处淡）
class Halo extends Control:
	const SHADER := "shader_type canvas_item;\nvarying float v_a;\nuniform vec4 tint : source_color;\nvoid vertex() { v_a = COLOR.a; }\nvoid fragment() { COLOR = vec4(tint.rgb, texture(TEXTURE, UV).a * v_a); }"
	var texture: Texture2D = null

	func _ready() -> void:
		var sh := Shader.new()
		sh.code = SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter(&"tint", HALO)
		material = m

	func _draw() -> void:
		if texture == null:
			return
		for ring in [[3.0, 1.0], [6.0, 0.45], [9.0, 0.25], [12.0, 0.12]]:
			var r: float = ring[0]
			var c := Color(HALO, float(ring[1]))
			for k in 16:
				var a := TAU * float(k) / 16.0
				draw_texture_rect(texture, Rect2(Vector2(cos(a), sin(a)) * r, size), false, c)


## P07-0：万神院页给不给「免费试摆」入口（试验开关 + 盾与示例牌都在内容里）
func trial_open() -> bool:
	return mode == VIEW and flow != null and flow.settings != null and flow.settings.earth_free_trial and EarthTrial.available(flow.items)


## P07-0：开大地免费试摆（只读，不动存档）
func open_trial() -> EarthTrialWindow:
	return EarthTrialWindow.open(self, flow.items) if trial_open() else null


## P07-L1-06：万神院页给不给「免费演练」目录（营地那一页、候选开关开着、至少一个身份能演练）
func play_open() -> bool:
	return mode == VIEW and P07PantheonGroups.open(flow)     # P07-L1-13：算上分组目录加的项


## P07-L1-06：开免费演练目录（只读，不动存档）；关掉后焦点回到入口键
func open_play() -> P07PantheonPlayWindow:
	if not play_open():
		return null
	var w: P07PantheonPlayWindow = P07PantheonGroupsWindow.open_groups(self, flow)     # P07-L1-13：同一入口、同一目录，多一排组键
	if w != null:
		w.on_close = _play_closed
	return w


func _play_closed() -> void:
	var key := find_child("PlayKey", true, false) as Button
	if key != null and key.is_inside_tree() and key.is_visible_in_tree():
		key.grab_focus()


## P07-1F：大地页「已发现【分担防护】」那一行给不给（候选开关开着、账号已发现；没发现不显示）
func memory_open() -> bool:
	return mode == VIEW and flow != null and flow.earth_memory_open()


## P07-1F：已发现那一行 + 「奉大地时在选牌处给出」开关（默认关；改了只管下一趟起）
func _memory_row() -> Control:
	var p := PanelContainer.new()
	p.name = "EarthMemory"
	UiTheme.stone(p, UiTheme.ART_STONE_SLATE)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pad := UiTheme.margins(MarginContainer.new(), 28, 6, 28, 6)
	p.add_child(pad)
	var row := UiTheme.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	pad.add_child(row)
	var known := UiTheme.fixed_color(UiTheme.make_label(UiText.t("share.known"), 20, UiTheme.STONE_GOLD), UiTheme.STONE_GOLD)
	known.name = "Known"
	row.add_child(known)
	var meta_owner := flow.meta     # QA-Earth-Discovery 1F: a chip built for one save never writes another save's switch
	var chip := StoneChip.toggle(UiText.t("share.join"), func():
		if flow.meta != meta_owner:
			refresh()
			return
		set_memory(not flow.meta.earth_share.get("prefer", false)))
	chip.name = "Join"
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chip.set_pressed_no_signal(P07EarthMemory.prefer(flow.meta))
	row.add_child(chip)
	return p


## P07-L1-12：「已发现【让手】」那一行给不给（候选开关开着、账号已发现）
func skill_memory_open() -> bool:
	return mode == VIEW and flow != null and flow.skill_memory_open()


## P07-L1-12：已发现那一行 + 「奉技巧时在选牌处给出」开关（默认关；改了只管下一趟起，只是建议），同日神那一行
func _skill_memory_row() -> Control:
	var p := PanelContainer.new()
	p.name = "SkillMemory"
	UiTheme.stone(p, UiTheme.ART_STONE_SLATE)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pad := UiTheme.margins(MarginContainer.new(), 28, 6, 28, 6)
	p.add_child(pad)
	var row := UiTheme.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	pad.add_child(row)
	var known := UiTheme.fixed_color(UiTheme.make_label(P07SkillYieldRun.tx("known"), 20, UiTheme.STONE_GOLD), UiTheme.STONE_GOLD)
	known.name = "Known"
	row.add_child(known)
	var chip := StoneChip.toggle(P07SkillYieldRun.tx("join"), func(): set_skill_memory(not P07SkillYieldRun.prefer(flow.meta)))
	chip.name = "Join"
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chip.set_pressed_no_signal(P07SkillYieldRun.prefer(flow.meta))
	row.add_child(chip)
	return p


## P07-L1-12：开 / 关「让手」的选用。返回成没成
func set_skill_memory(value: bool) -> bool:
	var ok := flow != null and flow.skill_memory_prefer(value)
	refresh()
	return ok


## P07-L1-11：「已发现【接枝】」那一行给不给（候选开关开着、账号已发现）
func nature_memory_open() -> bool:
	return mode == VIEW and flow != null and flow.nature_memory_open()


## P07-L1-11：已发现那一行 + 「奉自然时在选牌处给出」开关（默认关；改了只管下一趟起），同日神那一行
func _nature_memory_row() -> Control:
	var p := PanelContainer.new()
	p.name = "NatureMemory"
	UiTheme.stone(p, UiTheme.ART_STONE_SLATE)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pad := UiTheme.margins(MarginContainer.new(), 28, 6, 28, 6)
	p.add_child(pad)
	var row := UiTheme.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	pad.add_child(row)
	var known := UiTheme.fixed_color(UiTheme.make_label(P07NatureGraftRun.tx("known"), 20, UiTheme.STONE_GOLD), UiTheme.STONE_GOLD)
	known.name = "Known"
	row.add_child(known)
	var chip := StoneChip.toggle(P07NatureGraftRun.tx("join"), func(): set_nature_memory(not P07NatureGraftRun.prefer(flow.meta)))
	chip.name = "Join"
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chip.set_pressed_no_signal(P07NatureGraftRun.prefer(flow.meta))
	row.add_child(chip)
	return p


## P07-L1-11：开 / 关「接枝」的选用。返回成没成
func set_nature_memory(value: bool) -> bool:
	var ok := flow != null and flow.nature_memory_prefer(value)
	refresh()
	return ok


## P07-L1-05：「已发现【借明】」那一行给不给（候选开关开着、账号已发现）
func sun_memory_open() -> bool:
	return mode == VIEW and flow != null and flow.sun_memory_open()


## P07-L1-05：已发现那一行 + 「奉日神时在选牌处给出」开关（默认关；改了只管下一趟起），同大地那一行
func _sun_memory_row() -> Control:
	var p := PanelContainer.new()
	p.name = "SunMemory"
	UiTheme.stone(p, UiTheme.ART_STONE_SLATE)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pad := UiTheme.margins(MarginContainer.new(), 28, 6, 28, 6)
	p.add_child(pad)
	var row := UiTheme.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	pad.add_child(row)
	var known := UiTheme.fixed_color(UiTheme.make_label(P07SunRun.tx("known"), 20, UiTheme.STONE_GOLD), UiTheme.STONE_GOLD)
	known.name = "Known"
	row.add_child(known)
	var chip := StoneChip.toggle(P07SunRun.tx("join"), func(): set_sun_memory(not P07SunRun.prefer(flow.meta)))
	chip.name = "Join"
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chip.set_pressed_no_signal(P07SunRun.prefer(flow.meta))
	row.add_child(chip)
	return p


## P07-L1-10：「已发现【压怒】」那一行给不给（候选开关开着、账号已发现）
func brute_memory_open() -> bool:
	return mode == VIEW and flow != null and flow.brute_memory_open()


## P07-L1-10：已发现那一行 + 「奉蛮神时在选牌处给出」开关（默认关；改了只管下一趟起），同日神那一行
func _brute_memory_row() -> Control:
	var p := PanelContainer.new()
	p.name = "BruteMemory"
	UiTheme.stone(p, UiTheme.ART_STONE_SLATE)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pad := UiTheme.margins(MarginContainer.new(), 28, 6, 28, 6)
	p.add_child(pad)
	var row := UiTheme.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	pad.add_child(row)
	var known := UiTheme.fixed_color(UiTheme.make_label(P07BruteDelayRun.tx("known"), 20, UiTheme.STONE_GOLD), UiTheme.STONE_GOLD)
	known.name = "Known"
	row.add_child(known)
	var chip := StoneChip.toggle(P07BruteDelayRun.tx("join"), func(): set_brute_memory(not P07BruteDelayRun.prefer(flow.meta)))
	chip.name = "Join"
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chip.set_pressed_no_signal(P07BruteDelayRun.prefer(flow.meta))
	row.add_child(chip)
	return p


## P07-L1-10：开 / 关「压怒」的选用。返回成没成
func set_brute_memory(value: bool) -> bool:
	var ok := flow != null and flow.brute_memory_prefer(value)
	refresh()
	return ok


## P07-L1-05：开 / 关「借明」的选用。返回成没成
func set_sun_memory(value: bool) -> bool:
	var ok := flow != null and flow.sun_memory_prefer(value)
	refresh()
	return ok


## P07-L1-06：「已发现【分标】」那一行给不给（候选开关开着、账号已发现；L1-03 的 [method GameFlow.hunt_memory_open]）
func hunt_memory_open() -> bool:
	return mode == VIEW and flow != null and flow.hunt_memory_open()


## P07-L1-06：已发现【分标】+「奉狩猎时在选牌处给出」开关（默认关；改了只管下一趟起），同日神那一行
func _hunt_memory_row() -> Control:
	var p := PanelContainer.new()
	p.name = "HuntMemory"
	UiTheme.stone(p, UiTheme.ART_STONE_SLATE)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pad := UiTheme.margins(MarginContainer.new(), 28, 6, 28, 6)
	p.add_child(pad)
	var row := UiTheme.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	pad.add_child(row)
	var known := UiTheme.fixed_color(UiTheme.make_label(P07PantheonPlay.tx("hunt_known"), 20, UiTheme.STONE_GOLD), UiTheme.STONE_GOLD)
	known.name = "Known"
	row.add_child(known)
	var chip := StoneChip.toggle(P07PantheonPlay.tx("hunt_join"), func(): set_hunt_memory(not P07HuntRun.prefer(flow.meta)))
	chip.name = "Join"
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chip.set_pressed_no_signal(P07HuntRun.prefer(flow.meta))
	row.add_child(chip)
	return p


## P07-L1-06：开 / 关「分标」的选用。返回成没成
func set_hunt_memory(value: bool) -> bool:
	var ok := flow != null and flow.hunt_memory_prefer(value)
	refresh()
	return ok


## P07-1F：开 / 关加入。写不成按钮退回原样。返回成没成
func set_memory(value: bool) -> bool:
	var ok := flow != null and flow.earth_memory_prefer(value)
	refresh()
	return ok


#region P07-L1-01 下次暂避
## 上一次没写成的那一下（{cid}；空 = 没有）：留着让玩家再点一次重试，不改账号
var avoid_failed: Dictionary = {}
## 「下次暂避」那一块牌签区的宽（折行）
const AVOID_W := 1080.0


## 大地页给不给「下次暂避」（候选开关开着、大地神殿已开）
func avoid_open() -> bool:
	return mode == VIEW and flow != null and flow.earth_avoid_open()


## 「下次暂避」一块：标题 + 每张可暂避的大地普通牌一个石签（点选、再点取消、点另一张替换；停上去看牌的说明）、
## 受保护的灰着写原因、【恢复默认】；下面一行写下次出发的样子（或没写成、点重试）
func _avoid_row() -> Control:
	var p := PanelContainer.new()
	p.name = "EarthAvoid"
	UiTheme.stone(p, UiTheme.ART_STONE_SLATE)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pad := UiTheme.margins(MarginContainer.new(), 28, 6, 28, 6)
	p.add_child(pad)
	var col := UiTheme.vbox(6)
	pad.add_child(col)
	var head := UiTheme.hbox(16)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(head)
	head.add_child(UiTheme.fixed_color(UiTheme.make_label(P07EarthAvoid.tx("title"), 20, UiTheme.STONE_GOLD), UiTheme.STONE_GOLD))
	var row := HFlowContainer.new()     # 大地普通牌十几张：折行
	row.name = "AvoidCards"
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.custom_minimum_size.x = AVOID_W
	col.add_child(row)
	var cur := P07EarthAvoid.draft(flow.meta)
	for r in P07EarthAvoid.rows(LevelRules.load_rules(), flow.buff_defs):
		var cid: StringName = r["id"]
		var chip := StoneChip.toggle(String(r["name"]), func(): set_avoid(cid))
		chip.name = "Avoid_" + String(cid)
		chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		chip.set_pressed_no_signal(cid == cur)
		if String(r["state"]) == P07EarthPoolPlan.PROTECTED:
			chip.disabled = true
			chip.tooltip_text = P07EarthAvoid.tx("protected") % ("、" if UiText.lang == "zh" else ", ").join(r["needed_by"])
		else:
			chip.tooltip_text = "%s\n%s" % [String(r["text"]), P07EarthAvoid.tx("may_change")]
		row.add_child(chip)
	var reset := StoneChip.make(P07EarthAvoid.tx("default"), func(): set_avoid(&""))
	reset.name = "AvoidDefault"
	reset.toggle_mode = false
	reset.disabled = cur == &""
	head.add_child(reset)
	var line := ""
	if not avoid_failed.is_empty():
		line = P07EarthAvoid.tx("save_failed")
	elif cur != &"":
		line = (P07EarthAvoid.tx("next") % P07EarthAvoid.card_name(flow.buff_defs, cur)) + UiText.t("tip.gap") + P07EarthAvoid.tx("may_change")
	else:
		line = P07EarthAvoid.tx("next_none")
	var foot := UiTheme.hbox(12)     # 说明一行；没写成时【重试】跟在同一行（大字号下页高不够再起一行）
	foot.name = "AvoidFoot"
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(foot)
	var state := UiTheme.fixed_color(UiTheme.make_label(line, 16, BAR_INK), BAR_INK)
	state.name = "AvoidState"
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_child(state)
	if not avoid_failed.is_empty():
		var again := StoneChip.make(P07EarthAvoid.tx("retry"), func(): set_avoid(StringName(String(avoid_failed["cid"]))))
		again.name = "AvoidRetry"
		again.toggle_mode = false
		again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		foot.add_child(again)
	return p


## 点一张（&"" = 恢复默认）。写成了才改账号；没写成记下这一下，页上给【重试】。返回 GameFlow 的原因（"" = 成）
func set_avoid(cid: StringName) -> String:
	var why := flow.earth_avoid_choose(cid) if flow != null else "closed"
	avoid_failed = {"cid": String(cid)} if why == "save_failed" else {}
	refresh()
	return why
#endregion
