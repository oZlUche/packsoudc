## 216（作者 2026-10-20 选定丁 火漆签）：背包窗与战利品 / 搜索屏右棋盘下面那条数值栏 —— 三张羊皮纸签，从左到右
## 耐力 / DPS / 负重；每张 = 签底 + 大字 + 小字 + 左头一枚火漆。三张总在（作者 2026-10-20 16:20：负重签任何章节都显示）。
##
## 数据一个入口 [method refresh]（和战前屏同一套算法：`StaminaEstimate.of`、`rough_dps`、`encumbrance_*`）；出征中点击 DPS 可固定或清除换装基准。
## 三张签各自停上去开悬浮窗（[member tip]）。
##
## 画法读 `assets/ui/stats_strip/`（`tag` 签底、`seal_<stamina|dps|load>` 火漆、`layout.json` 尺寸与字位，UI替换美术 出）。浅底墨字（tone light）
##
## 铜面板三屏（UI替换美术 bronze3的嵌槽签方案，作者 2026-10-21 16:21）：[method use_inlay] 换成凹进铜板的深槽签、浅字（tone dark）——
## 战利品 / 搜索屏是 152 宽的 `tag_inlay_wide`；战前准备屏是窄签 `tag_inlay`（三段切，按签宽拉），敌我两边各五张：
## 生命 / 耐力 / 耗气 / DPS + 敌人「特殊能力」或自己「负重」（battle_stats v2，作者 15:19–15:20）

class_name StatsStrip
extends Control

const HP := &"hp"
const VIGOR := &"vigor"
const STAMINA := &"stamina"
const DPS := &"dps"
const LOAD := &"load"
const SPECIAL := &"special"
const ORDER: Array[StringName] = [STAMINA, DPS, LOAD]
## 战前准备屏的两排（battle_stats v2 `prebattle_row`）
const ORDER_PLAYER: Array[StringName] = [HP, VIGOR, STAMINA, DPS, LOAD]
const ORDER_ENEMY: Array[StringName] = [HP, VIGOR, STAMINA, DPS, SPECIAL]
const ALL: Array[StringName] = [HP, VIGOR, STAMINA, DPS, LOAD, SPECIAL]
## 切图目录（[method UiTheme.art_cached] 的名字前缀）与排版文件
const ART := "stats_strip/"
const LAYOUT := ART + "layout"
const BATTLE_LAYOUT := ART + "battle_layout"
const BRONZE := "bronze/"
## 没有 `layout.json` 时的排版（设计像素，和精修稿同一份）
const DEFAULTS := {
	"strip": {"width": 480, "height": 58, "tag_top_in_strip": 6, "tag_w": 152, "tag_gap": 12},
	"text": {"main": {"pos_in_tag": [50, 23], "size": 19}, "sub": {"pos_in_tag": [50, 38], "size": 12}},
	"pieces": {"tag": {"origin_in_tag": [16, -6]}, "seal": {"center_in_tag": [20, 23], "size": [56, 56]}},
}
## 签高
const TAG_H := 46.0
## 签里的字离签右沿至少这么远；放不下就收字号，最小到这么大
const TEXT_RIGHT_PAD := 8.0
## 纸签小字的最小字号（设计像素，按设置缩放）与小字分段符（耐力签「耗 6.7 · 回 12.0」）
const PAPER_SUB_SIZE := 18
const SUB_SEP := " · "
const MIN_TEXT_SIZE := 10     # 10-27 正文换思源宋体 Medium 后字面变宽：英文「Stamina」11 号多出 1 px，再让一号
## 切图文件里负重那枚叫 load、DPS 那枚叫 dps
const SEAL_ART := {HP: "seal_hp", VIGOR: "seal_vigor", STAMINA: "seal_stamina", DPS: "seal_dps", LOAD: "seal_load", SPECIAL: "seal_special"}
## 221 F1：耐力档（[StaminaEstimate] 给的中文档名，配色按它比对）→ 给人看的字的 [UiText] 键
const RATING_KEYS := {"低": "strip.rating_low", "中": "strip.rating_mid", "高": "strip.rating_high", "极高": "strip.rating_max"}
## 嵌槽签：深槽里看得见的那段从切图上沿往下 8；三段切（窄签）左 20 / 右 12；签图左头藏在火漆下面
const INLAY_TOP := -8.0
const INLAY_LEFT := 20.0
const INLAY_RIGHT := 12.0
const INLAY_TAG_X := 16.0
## 纸签：签底图里纸面占的行（上下是阴影），字离纸面上下沿的空白
const PAPER_ROWS := Vector2(7.0, 51.0)
const PAPER_PAD_TOP := 6.0
const PAPER_PAD_BOTTOM := 8.0

## 悬浮窗（宿主给；没有就不开）
var tip: HoverTip = null
## 每张签：{"main", "sub", "main_color", "sub_color", "sub_bold", "tip"}
var _blocks: Dictionary = {}
## 这一条有哪几张（按顺序；默认 [constant ORDER]）
var _kinds: Array[StringName] = []
var _shown: Array[StringName] = []
var _tags: Dictionary = {}
var _layout: Dictionary = {}
var _width := 0.0
## "" = 羊皮纸签（216，背包窗）；"wide" = 铜面板宽嵌槽（战利品 / 搜索）；"narrow" = 铜面板窄嵌槽（战前准备）
var _inlay := ""
## 385：状态界面里换浅石小格（[method use_stone]）
var _stone := false
var _bronze: Dictionary = {}
var _row: Dictionary = {}
## 上一次 [method refresh] 的参数（换嵌槽后按新字色重算）
var _comparison := preload("res://ui/widgets/equipment_comparison.gd").new()
var _spec: CombatantSpec = null
var _run: RunState = null
var _player_row := false


## 两个玩家棋盘共享紧凑双行签，不影响战前、商店和纸签的尺寸。
func use_player_row() -> void:
	_player_row = true
	use_inlay(false)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_meta(&"tone", UiTheme.TONE_LIGHT)
	_layout = _read_layout()
	_width = float(_strip().get("width", 480))
	for kind in ALL:
		_blocks[kind] = {"main": "", "sub": "", "main_color": UiTheme.INK, "sub_color": UiTheme.INK_SOFT, "sub_bold": false, "tip": ""}
		var tag := Control.new()
		tag.name = String(kind)
		tag.mouse_filter = Control.MOUSE_FILTER_STOP
		tag.draw.connect(_draw_tag.bind(tag, kind))
		if kind == DPS:
			tag.gui_input.connect(_compare_input.bind(tag))
		tag.mouse_entered.connect(_hover.bind(tag, kind))
		tag.mouse_exited.connect(func():
			if tip != null:
				tip.release())
		add_child(tag)
		_tags[kind] = tag
	_kinds.assign(ORDER)
	_shown.assign(ORDER)
	_relayout()


## 铜面板的嵌槽签（[param narrow]：战前准备屏那排窄签，否则 152 宽）；换完浅字、tone dark。[param kinds] 给了就换这几张
func use_inlay(narrow: bool, kinds: Array[StringName] = []) -> void:
	_inlay = "narrow" if narrow else "wide"
	_bronze = UiTheme.art_meta(BRONZE + "layout")
	_row = (UiTheme.art_meta(BATTLE_LAYOUT).get("prebattle_row", {}) as Dictionary)
	set_meta(&"tone", UiTheme.TONE_DARK)
	if not kinds.is_empty():
		_kinds.assign(kinds)
		_shown.assign(kinds)
	if _spec != null:
		refresh(_spec, _run)
	else:
		_relayout()


## 385（作者定局内石刻）：纸签换浅石小格（顶端栏那种凹槽），火漆照旧、墨字照旧
func use_stone() -> void:
	_stone = true
	for tag in _tags.values():
		(tag as Control).queue_redraw()


## 只摆这几张（羊皮纸签；作者 11-11 配装备页只要耐力那张）
func set_kinds(kinds: Array[StringName]) -> void:
	_kinds.assign(kinds)
	_shown.assign(kinds)
	_relayout()


## 跟棋盘一样宽（三张签在这宽度里居中；棋盘窄于签就按签宽）。窄嵌槽那排从左沿排起，不居中
func set_width(px: float) -> void:
	_width = maxf(px, 0.0)
	_relayout()


## 给 [param px] 宽时整条实际多宽（宽签一张不拉伸：签比棋盘宽就按签宽；窄嵌槽那排按各签宽之和）
func span_for(px: float) -> float:
	if _inlay == "narrow":
		var widths: Dictionary = _row.get("tag_w", {})
		var total := 0.0
		for kind in _shown:
			total += float(widths.get(String(kind), 88))
		return total + float(_row.get("gap", 6)) * maxi(0, _shown.size() - 1)
	var s := _strip()
	var n := _shown.size()
	return maxf(px, float(s.get("tag_w", 152)) * n + float(s.get("tag_gap", 12)) * maxi(0, n - 1))


## 重算各张签的字。负重那张：算负重的章「当前 / 上限」+ 档名；不算负重的章有上限照样写「当前 / 上限」、小字空着，
## 没有上限（没角色、角色没配）只写当前重量。[param run] 为 null 时负重那张不显示
func refresh(spec: CombatantSpec, run: RunState) -> void:
	if _run != run or run == null or spec.board != run.board:
		_comparison.baseline.clear()
	_spec = spec
	_run = run
	var e := StaminaEstimate.of(spec)
	var rating := String(e["rating"])
	var soft := _sub_color()
	var rated := UiText.t(RATING_KEYS[rating]) if RATING_KEYS.has(rating) else rating
	_blocks[STAMINA] = {"main": net_text(float(e["regen"]) - float(e["cost"])) if _inlay == "narrow" else rated, "sub": UiText.t("strip.stamina_sub") % [e["cost"], e["regen"]],
		"main_color": _rating_ink(rating), "sub_color": soft, "sub_bold": false,
		"tip": StaminaEstimate.describe(spec, CombatantSpec.item_names(spec, run.items) if run != null else {})}     # 289：两段来源用棋盘上的名字
	var dps := spec.rough_dps()
	_blocks[DPS] = {"main": "%.1f" % dps, "sub": "DPS", "main_color": _main_color(), "sub_color": soft, "sub_bold": false,
		"tip": _dps_tip(spec, run)}
	if _player_row:
		var sources := {}
		for item in spec.active_items():
			if spec.estimated_dps_of(item) > 0.0:
				sources[item.source_uid] = true
		_blocks[DPS]["sources"] = sources.size()
	var hp := spec.max_hp_int()
	_blocks[HP] = {"main": str(hp), "sub": UiText.t("strip.hp"), "main_color": _main_color(), "sub_color": soft, "sub_bold": false,
		"tip": UiText.t("strip.hp_tip") % hp}
	var vigor := vigor_of(spec)
	_blocks[VIGOR] = {"main": str(vigor), "sub": UiText.t("strip.vigor"), "main_color": _main_color(), "sub_color": soft, "sub_bold": false,
		"tip": UiText.t("strip.vigor_tip") % vigor}
	var specials := specials_of(spec)
	_blocks[SPECIAL] = {"main": str(specials.size()) if not specials.is_empty() else UiText.t("strip.special_none"), "sub": UiText.t("strip.special"),
		"main_color": _main_color(), "sub_color": soft, "sub_bold": false,
		"tip": (UiText.t("strip.special") + "\n" + "\n".join(specials)) if not specials.is_empty() else UiText.t("strip.special_empty")}
	var shown_: Array[StringName] = []
	for k in _kinds:
		if k != LOAD or run != null:
			shown_.append(k)
	_shown = shown_
	if run != null:
		_blocks[LOAD] = _load_block(run)
	_relayout()
	for kind in ALL:
		(_tags[kind] as Control).queue_redraw()


## SMALL-READ-01：战前的耗气签只写每秒净变化 ——「+3」「−2.5」，不多不少写「0」
static func net_text(net: float) -> String:
	var n := snappedf(net, 0.1)
	if is_zero_approx(n):
		return "0"
	return ("+" if n > 0.0 else "−") + String.num(absf(n), 1).trim_suffix(".0")


## 耐力上限（开场那一池，和回放里耐力条的上限同一个数）
static func vigor_of(spec: CombatantSpec) -> int:
	return StatMath.to_int(CombatantRuntime.from_spec(spec, 0).stat(BattleStats.MAX_STAMINA)) if spec != null else 0


## ELITE-01：仿剑客、司拍、拉车人，RIDGE-BOSS-02 雷羽母鹫各自那一行（别的敌人 = 空）；战前屏直接写出来，也进特殊能力签
static func elite_intel(spec: CombatantSpec) -> String:
	for line: String in [MimicWeapon.intel(spec), BeatClash.intel(spec), OreCarts.intel(spec), FeatherSnatch.intel(spec), TollKeeper.intel(spec), FoeTrick.intel(spec), BranchSnare.intel(spec), HiveSwarm.intel(spec)]:
		if line != "":
			return line
	return ""


## 特殊能力（battle_stats v2）：免疫的状态并成一条（「免疫流血、中毒」），再加编译进来的常驻加成（[member CombatantSpec.passives]）；每条一行「名字：效果」
static func specials_of(spec: CombatantSpec) -> Array[String]:
	var out: Array[String] = []
	if spec == null:
		return out
	var lib := ContentLibrary.buffs()
	if spec.element_body != &"":
		out.append(element_body_line(spec.element_body, spec.element_body_taken))     # 426
	for line: String in [ThunderFall.intel(spec), elite_intel(spec)]:     # MAP03-C 落雷、ELITE-01 三名精英
		if line != "":
			out.append(line)
	var immune: Array[String] = []     # WORDS-01：几样免疫并成一行
	for id in spec.immune_buffs:
		var b: BuffDef = lib.get(id, null)
		immune.append(Names.of(b) if b != null and b.display_name != "" else String(id))
	if not immune.is_empty():
		out.append(UiText.t("strip.special_immune") % UiText.t("tip.list_sep").join(immune))
	if not spec.halved_buffs.is_empty():     # AILMENT-01
		out.append(UiText.t("strip.special_halved") % UiText.t("tip.list_sep").join(spec.halved_buffs.map(func(id: StringName) -> String: return Names.of(lib.get(id)))))
	for p in spec.passives:
		var n := p as PassiveNote
		var line := n.name
		var detail := Glossary.mods_text(n.mods) if not n.mods.is_empty() else n.note
		if detail != "":
			line += UiText.t("strip.special_sep") + detail.replace("\n", UiText.t("strip.special_sep"))
		out.append(line)
	return out


## 426：元素之躯那一行 ——「【火焰之躯】：始终带火元素（只引发反应），免疫火焰伤害，受到冰霜、雷电、毒素伤害 ×1.5」（名牌徽记的悬浮说明也用它）
static func element_body_line(body: StringName, taken: float) -> String:
	var others: Array[String] = []
	for e in EnemyDef.ELEMENT_BODIES:
		if e != body:
			others.append(Glossary.damage_type_name(e))
	return UiText.t("strip.special_element_body") % [UiText.t("body." + String(body)), ReactionResolver.element_name(body), Glossary.damage_type_name(body),
		UiText.t("strip.list_sep").join(PackedStringArray(others)), _mult_text(taken)]


## 1.5 → 「1.5」，2.0 → 「2」
static func _mult_text(x: float) -> String:
	return str(int(x)) if is_equal_approx(x, roundf(x)) else ("%.2f" % x).rstrip("0")


## 测试看：现在显示的几张（按顺序）与某张的大字 / 小字
func shown() -> Array[StringName]:
	return _shown.duplicate()


func texts(kind: StringName) -> Array[String]:
	var b: Dictionary = _blocks[kind]
	return [String(b["main"]), String(b["sub"])] as Array[String]


func tip_text(kind: StringName) -> String:
	var text := String((_blocks[kind] as Dictionary)["tip"])
	if kind == DPS and _run != null and _spec != null and _spec.board == _run.board:
		var comparison := _comparison.describe(_spec, _run)
		return comparison + "\n\n" + text
	return text


func _compare_input(event: InputEvent, tag: Control) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	if _run == null or _spec == null or _spec.board != _run.board:
		return
	_comparison.toggle(_spec, _run)
	tag.accept_event()
	_hover(tag, DPS)


func tag_rect(kind: StringName) -> Rect2:
	var t := _tags[kind] as Control
	return Rect2(t.position, t.size)


func _roomy_row() -> bool:
	return _player_row and _width >= 720.0


func strip_height() -> float:
	if _roomy_row():
		return 72.0
	return float(_strip().get("tag_top_in_strip", 6)) * 2.0 + paper_h() if _inlay == "" else float(_strip().get("height", 58))


## 数字的字体（作者 12-05：签上的数字别用正文那套）：一串里没有英文字母就用 Cinzel（汉字照样落到思源宋体），
## 有英文字母（「DPS」「Use 6.7」）还是思源宋体 —— Cinzel 只有大写字形
static func text_font(text: String, bold: bool) -> Font:
	for c in text:
		if (c >= "a" and c <= "z") or (c >= "A" and c <= "Z"):
			return UiPalette.cjk_font_bold() if bold else UiPalette.cjk_font()
	return UiPalette.numeral_font_bold() if bold else UiPalette.numeral_font()


## 纸签的大字字号（设计像素，按设置缩放）
func _paper_main_size() -> int:
	var main: Dictionary = ((_layout.get("text", {}) as Dictionary).get("main", {}))
	return UiTheme.sz(maxi(20, int(main.get("size", 19))))


## 纸签大字的基线（作者 12-05：以前写死 23，大字号时字头伸出纸面上沿）
func _paper_main_y() -> float:
	return PAPER_PAD_TOP + ceilf(UiPalette.cjk_font_bold().get_ascent(_paper_main_size()))


## 纸签第一行小字的基线：紧跟在大字下面
func _paper_sub_y() -> float:
	return _paper_main_y() + ceilf(UiPalette.cjk_font_bold().get_descent(_paper_main_size())) + ceilf(UiPalette.cjk_font().get_ascent(UiTheme.sz(PAPER_SUB_SIZE)))


## 纸签的高 = 上空白 + 大字 + 小字几行 + 下空白（各张取一样高）
func paper_h() -> float:
	var sub_px := UiTheme.sz(PAPER_SUB_SIZE)
	var lines := 1
	for kind in _shown:
		lines = maxi(lines, sub_lines(kind).size())
	return _paper_sub_y() + _paper_line_h() * (lines - 1) + ceilf(UiPalette.cjk_font().get_descent(sub_px)) + PAPER_PAD_BOTTOM


## 纸签的小字：一行放不下又有「 · 」分段（耐力签的「耗 · 回」）就拆成几行 —— 字号照设置走，末尾的数字不被裁掉（测试报告 12-02 P2）
func sub_lines(kind: StringName) -> PackedStringArray:
	var text := String((_blocks[kind] as Dictionary)["sub"])
	if _inlay != "" or not text.contains(SUB_SEP):
		return PackedStringArray([text])
	var font := text_font(text, bool(_blocks[kind]["sub_bold"]))
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.sz(PAPER_SUB_SIZE)).x <= _paper_room():
		return PackedStringArray([text])
	return text.split(SUB_SEP, false)


func _paper_line_h() -> float:
	return ceilf(UiPalette.cjk_font().get_height(UiTheme.sz(PAPER_SUB_SIZE)))


## 纸签小字能用的宽（签宽 − 字的起点 − 右边留白）
func _paper_room() -> float:
	var sub: Dictionary = (_layout.get("text", {}) as Dictionary).get("sub", {})
	return float(_strip().get("tag_w", 152)) - _vec(sub.get("pos_in_tag", [50, 38])).x - TEXT_RIGHT_PAD


## 嵌槽签（测试看）
func inlay() -> String:
	return _inlay


func _relayout() -> void:
	var s := _strip()
	var top := float(s.get("tag_top_in_strip", 6))
	if _inlay == "narrow":
		var widths: Dictionary = _row.get("tag_w", {})
		var gap_ := float(_row.get("gap", 6))
		var x_ := 0.0
		for kind in ALL:
			var tag := _tags[kind] as Control
			tag.visible = _shown.has(kind)
		for kind in _shown:
			var tag := _tags[kind] as Control
			var w_ := float(widths.get(String(kind), 88))
			tag.position = Vector2(x_, top)
			tag.size = Vector2(w_, float(_row.get("tag_h", TAG_H)))
			x_ += w_ + gap_
		custom_minimum_size = Vector2(maxf(0.0, x_ - gap_), strip_height())
		size = custom_minimum_size
		return
	var w := float(s.get("tag_w", 152))
	var gap := float(s.get("tag_gap", 12))
	if _player_row and not _shown.is_empty():
		w = maxf(w, floorf((_width + gap) / _shown.size()) - gap)
	var total := w * _shown.size() + gap * maxi(0, _shown.size() - 1)
	var span := maxf(_width, total)     # 签宽固定（图不拉伸）：棋盘比三张签窄时整条撑到签那么宽
	var x := floorf((span - total) * 0.5)
	for kind in ALL:
		(_tags[kind] as Control).visible = false
	for kind in _shown:
		var tag := _tags[kind] as Control
		tag.visible = true
		tag.position = Vector2(x, top)
		tag.size = Vector2(w, paper_h() if _inlay == "" else (60.0 if _roomy_row() else TAG_H))
		x += w + gap
	custom_minimum_size = Vector2(span, strip_height())
	size = custom_minimum_size


func _draw_tag(tag: Control, kind: StringName) -> void:
	var b: Dictionary = _blocks[kind]
	if _player_row:
		_draw_player_tag(tag, kind, b)
		return
	var pieces: Dictionary = _layout.get("pieces", {})
	# 字的位置与字号：窄嵌槽读这一行的版式（[member _row]），宽嵌槽与纸签读整套版式
	var narrow := _inlay == "narrow"
	var text: Dictionary = (_row if narrow else _layout).get("text", {})
	var main: Dictionary = text.get("main", {})
	var sub: Dictionary = text.get("sub", {})
	var main_pos := _vec(main.get("pos_in_tag", [36, 22] if narrow else [50, 23]))
	var sub_pos := _vec(sub.get("pos_in_tag", [36, 37] if narrow else [50, 38]))
	var main_size := int(main.get("size", 17 if narrow else 19))
	if narrow:
		main_size = UiTheme.sz(main_size)     # SMALL-READ-01：只剩一个数，跟着字号设置变
	var sub_size := int(sub.get("size", 11 if narrow else 12))
	if _inlay == "":
		main_size = maxi(20, main_size)
		sub_size = maxi(PAPER_SUB_SIZE, sub_size)
		main_pos.y = 29.0
		sub_pos.y = 55.0
	var seal_scale := 0.8 if narrow else 1.0
	var center := Vector2(16, 23) if narrow else Vector2(20, 23)
	if narrow:
		_draw_inlay(tag, UiTheme.art_cached(BRONZE + "tag_inlay"), true)
	elif _inlay == "wide":
		_draw_inlay(tag, UiTheme.art_cached(BRONZE + "tag_inlay_wide"), false)
	else:
		var bg := UiTheme.art_cached(ART + "tag")
		var well := UiTheme.art_box(UiTheme.ART_HUD_WELL) if _stone else null
		if well != null:
			tag.draw_style_box(well, Rect2(Vector2.ZERO, tag.size))
		elif bg != null:
			# 纸面那几行正好铺满签高，阴影伸出上下沿
			var k := tag.size.y / (PAPER_ROWS.y - PAPER_ROWS.x)
			var x0 := _vec((pieces.get("tag", {}) as Dictionary).get("origin_in_tag", [16, -6])).x
			tag.draw_texture_rect(bg, Rect2(x0, -PAPER_ROWS.x * k, bg.get_width(), bg.get_height() * k), false)
		var seal_piece: Dictionary = pieces.get(SEAL_ART[kind], pieces.get("seal", {}))
		center = _vec(seal_piece.get("center_in_tag", [20, 23]))
	var room := tag.size.x - main_pos.x - TEXT_RIGHT_PAD     # 复测 v3.79：「37 / 40」「Very high」比签宽时收字号，不顶签的右沿
	var sub_bold := bool(b["sub_bold"])
	if _inlay == "":
		main_pos.y = _paper_main_y()
		sub_pos.y = _paper_sub_y()
	_draw_fit(tag, text_font(String(b["main"]), true), main_pos, String(b["main"]), main_size, room, b["main_color"])
	if _inlay == "":
		var line_h := _paper_line_h()
		var lines := sub_lines(kind)
		for i in lines.size():
			_draw_fit(tag, text_font(lines[i], sub_bold), sub_pos + Vector2(0, line_h * i), lines[i], sub_size, tag.size.x - sub_pos.x - TEXT_RIGHT_PAD, b["sub_color"])
	elif not narrow:     # SMALL-READ-01：战前签上只有图标和一个数，小字那行在悬浮窗里
		_draw_fit(tag, text_font(String(b["sub"]), sub_bold), sub_pos, String(b["sub"]), sub_size, tag.size.x - sub_pos.x - TEXT_RIGHT_PAD, b["sub_color"])
	if bool(b.get("up", false)):     # TRAVEL-LIGHT-01：背得轻有好处，字后面一支小的上箭头
		var font := text_font(String(b["sub"]), sub_bold)
		var span := tag.size.x - sub_pos.x - TEXT_RIGHT_PAD
		var px := paper_size(font, String(b["sub"]), sub_size, span) if _inlay == "" else TextFit.size_for(font, String(b["sub"]), sub_size, span, MIN_TEXT_SIZE)
		var h := px * 0.72
		var at := Vector2(minf(sub_pos.x + font.get_string_size(String(b["sub"]), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + h * 0.75, tag.size.x - h * 0.45), sub_pos.y)
		var ink: Color = b["sub_color"]
		tag.draw_line(at, at - Vector2(0, h * 0.7), ink, maxf(1.6, h * 0.18), true)
		tag.draw_colored_polygon([at - Vector2(0, h), at + Vector2(h * 0.42, -h * 0.45), at + Vector2(-h * 0.42, -h * 0.45)] as PackedVector2Array, ink)
	var seal := UiTheme.art_cached(ART + String(SEAL_ART[kind]))
	if seal != null:
		var side := seal.get_size() * seal_scale
		tag.draw_texture_rect(seal, Rect2((center - side * 0.5).floor(), side), false)


## 纸签上这段字实际用的字号：设置给的字号放得下就照用，放不下往回缩到放得下（最小 [constant MIN_TEXT_SIZE]）
static func paper_size(font: Font, text: String, p_size: int, room: float) -> int:
	return TextFit.size_for(font, text, UiTheme.sz(p_size), room, MIN_TEXT_SIZE)


## 收到最小字号还放不下的（英文「Overloaded」之类），横向压扁到正好 [param room] 宽 —— 不伸出签的右沿（游戏测试 10-27）
static func squeeze(font: Font, text: String, p_size: int, room: float) -> float:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, p_size).x
	return 1.0 if w <= room or w <= 0.0 else room / w


func _draw_fit(tag: Control, font: Font, pos: Vector2, text: String, p_size: int, room: float, color: Color) -> void:
	if _inlay == "":
		# 字号跟设置走；放不下（英文大字号的「Very high」）就一号一号往回缩，不裁字（测试报告 12-02 复测）
		tag.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, paper_size(font, text, p_size, room), color)
		return
	var n := TextFit.size_for(font, text, p_size, room, MIN_TEXT_SIZE)
	var k := squeeze(font, text, n, room)
	if k < 1.0:
		tag.draw_set_transform(Vector2(pos.x * (1.0 - k), 0.0), 0.0, Vector2(k, 1.0))
	tag.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, n, color)
	if k < 1.0:
		tag.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 嵌槽签底：从火漆下面（x = [constant INLAY_TAG_X]）铺到签右沿；[param sliced] 三段切拉到签宽，否则原大
func _draw_inlay(tag: Control, tex: Texture2D, sliced: bool) -> void:
	var at := Vector2(INLAY_TAG_X, INLAY_TOP)
	if tex == null:
		return
	if not sliced:
		tag.draw_texture(tex, at)
		return
	var ts := tex.get_size()
	var w := maxf(tag.size.x - INLAY_TAG_X, INLAY_LEFT + INLAY_RIGHT)
	tag.draw_texture_rect_region(tex, Rect2(at, Vector2(INLAY_LEFT, ts.y)), Rect2(0, 0, INLAY_LEFT, ts.y))
	tag.draw_texture_rect_region(tex, Rect2(at + Vector2(INLAY_LEFT, 0), Vector2(w - INLAY_LEFT - INLAY_RIGHT, ts.y)),
		Rect2(INLAY_LEFT, 0, ts.x - INLAY_LEFT - INLAY_RIGHT, ts.y))
	tag.draw_texture_rect_region(tex, Rect2(at + Vector2(w - INLAY_RIGHT, 0), Vector2(INLAY_RIGHT, ts.y)), Rect2(ts.x - INLAY_RIGHT, 0, INLAY_RIGHT, ts.y))


func _hover(tag: Control, kind: StringName) -> void:
	if tip != null and tip_text(kind) != "":
		tip.show_text(tip_text(kind), tag.global_position + Vector2(0, tag.size.y))


func _load_block(run: RunState) -> Dictionary:
	return run.on_fight_board(_load_words.bind(run))     # TECH-NEW-01：先放地上的不算


func _load_words(run: RunState) -> Dictionary:
	var weight := run.carry_weight()
	var cap := run.carry_capacity()
	var main := "%d / %d" % [weight, cap] if cap > 0 else str(weight)
	var line := run.encumbrance_line()
	if line == "":     # 这一章不算负重：没有档（战前准备屏那排窄签副行写「负重」；作者 10-25：别的签副行也写状态「不计负重」，不空着）
		return {"main": main, "sub": UiText.t("strip.load") if _inlay == "narrow" else UiText.t("strip.load_not_counted"), "main_color": _main_color(), "sub_color": _sub_color(), "sub_bold": false,
			"tip": UiText.t("strip.load_off") % main}
	var lv := run.encumbrance_level()
	var used := run.battle_load_level()
	var eased := "\n" + UiText.t("star.ballast_now") % run.encumbrance.name_of(used) if used < lv else ""     # STAR-LINES-02：星轨【压舱】
	if _inlay == "narrow":     # 战前屏写这一场实际算的那一档
		lv = used
	var level_name := run.encumbrance.name_of(lv)
	return {"main": main, "sub": level_name,
		"main_color": _load_ink(level_name, lv) if _inlay == "narrow" and lv > 0 else _main_color(), "sub_color": _load_ink(level_name, lv), "sub_bold": lv > 0, "up": run.light_regen() > 0,
		"tip": line + ("\n" + run.encumbrance.effect_text(lv) if lv > 0 else "\n" + UiText.t("strip.light") % run.light_regen() if run.light_regen() > 0 else "") + eased}


## 出手的几件各自约多少 DPS（3.1 待定：列）
func _dps_tip(spec: CombatantSpec, run: RunState) -> String:
	var lines: Array[String] = [UiText.t("strip.dps_total") % spec.rough_dps()]
	var names := CombatantSpec.item_names(spec, run.items) if run != null else {}
	for it in spec.active_items():
		var d := spec.estimated_dps_of(it)
		if d > 0.0:
			lines.append(UiText.t("strip.dps_row") % [names.get(it.source_uid, String(it.def_id)), d])
	return "\n".join(lines)


## 嵌槽签上的浅字（铜面板 `tags_on_bronze.text`）
func _bronze_text() -> Dictionary:
	return ((_bronze.get("tags_on_bronze", {}) as Dictionary).get("text", {}) as Dictionary)


func _main_color() -> Color:
	return Color(String(_bronze_text().get("main", "#f3e6c8"))) if _inlay != "" else UiTheme.INK


func _sub_color() -> Color:
	return Color(String(_bronze_text().get("sub", "#c8b890"))) if _inlay != "" else UiTheme.INK_SOFT


func _rating_ink(rating: String) -> Color:
	if _inlay != "":
		var m: Dictionary = _bronze_text().get("rating", {})
		return Color(String(m[rating])) if m.has(rating) else _main_color()
	return _color("stamina", "main_color", rating, _rating_color(rating))


func _load_ink(level_name: String, lv: int) -> Color:
	if _inlay != "":
		var m: Dictionary = _bronze_text().get("load", {})
		return Color(String(m[level_name])) if m.has(level_name) else _sub_color()
	return _color("load", "sub_color", level_name, _level_color(lv))


## 精修稿 json 里给了这档的颜色就用它，没给按调色板压成墨上看得清的版本
func _color(block: String, key: String, value: String, fallback: Color) -> Color:
	var v = ((_layout.get("text", {}) as Dictionary).get(block, {}) as Dictionary).get(key, null)
	if v is Dictionary and (v as Dictionary).has(value):
		return Color(String(v[value]))
	return fallback


static func _rating_color(rating: String) -> Color:
	match rating:
		"低":
			return UiTheme.ink_color(UiPalette.GOOD)
		"高":
			return UiTheme.ink_color(UiPalette.STAMINA)
		"极高":
			return UiTheme.ink_color(UiPalette.HP)
	return UiTheme.INK


static func _level_color(level: int) -> Color:
	if level >= 2:
		return UiTheme.ink_color(UiPalette.HP)
	return UiTheme.ink_color(UiPalette.STAMINA) if level == 1 else UiTheme.INK_SOFT


func _strip() -> Dictionary:
	return _layout.get("strip", {})


static func _read_layout() -> Dictionary:
	var d := UiTheme.art_meta(LAYOUT)
	return d if not d.is_empty() else DEFAULTS


static func _vec(a) -> Vector2:
	return Vector2(float(a[0]), float(a[1])) if a is Array and (a as Array).size() >= 2 else Vector2.ZERO


func _draw_player_tag(tag: Control, kind: StringName, block: Dictionary) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("38291f")
	box.border_color = Color("b18c59")
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	tag.draw_style_box(box, Rect2(Vector2.ZERO, tag.size))
	var large := _roomy_row()
	var seal := UiTheme.art_cached(ART + String(SEAL_ART[kind]))
	if seal != null:
		tag.draw_texture_rect(seal, Rect2(6, 5, 50, 50) if large else Rect2(4, 3, 40, 40), false)
	var heading := UiText.t({STAMINA:"pack.stamina", DPS:"pack.damage", LOAD:"strip.load"}[kind])
	var main := String(block["main"])
	var sub := UiText.t("pack.sources") % int(block.get("sources", 0)) if kind == DPS else String(block["sub"])
	var left := 60.0 if large else 47.0
	var room := tag.size.x - left - (14.0 if large else 9.0)
	var px := 22 if large else 18
	var sub_px := 17 if large else 15
	var baseline := 25.0 if large else 20.0
	var bold := text_font(main, true)
	var value_w := minf(room * 0.60, ceilf(bold.get_string_size(main, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x))
	var label_w := room - value_w - 6.0
	_draw_fit(tag, text_font(heading, false), Vector2(left, baseline), heading, sub_px, label_w, Color("f5dab0"))
	_draw_fit(tag, bold, Vector2(left + room - value_w, baseline), main, px, value_w, block["sub_color"] if kind == LOAD and block["sub_bold"] else block["main_color"])
	_draw_fit(tag, text_font(sub, block["sub_bold"]), Vector2(left, 50 if large else 39), sub, sub_px, room, block["sub_color"])
