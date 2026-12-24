## 神牌图鉴里的一张牌：神牌羊皮纸底，牌名顶上居中，圆章里是牌自己的图（没有就用神徽），底下写效果或战绩。
## 有升级版的点一下翻到升级版、再点翻回来（位置不动）；没选过的压暗。停上去开说明窗由 [GodCardsWindow] 管
class_name GodCardTile
extends Button

const SIZE := Vector2(236, 304)
const PAD := 16.0
const MEDAL := 84.0
const ICON := 56.0
const UNUSED := Color(0.76, 0.76, 0.78)
const UP_NAME := Color("9b6a14")

## 原牌在前，升级版在后
var versions: Array[StringName] = []
var at := 0
var flow: GameFlow = null
## 底下写战绩（关着写效果）
var show_stats := false


static func make(p_flow: GameFlow, p_versions: Array[StringName], start: int) -> GodCardTile:
	var t := GodCardTile.new()
	t.flow = p_flow
	t.versions = p_versions
	t.at = start
	t.name = "God_" + String(p_versions[0])
	t.flat = true
	t.custom_minimum_size = SIZE
	t.pressed.connect(t.flip)
	t.redraw()
	return t


func card() -> StringName:
	return versions[at]


func flip() -> void:
	if versions.size() > 1:
		at = (at + 1) % versions.size()
		redraw()


## 牌面那一句，数填好了
static func text_of(p_flow: GameFlow, id: StringName) -> String:
	var def := p_flow.buff_defs.get(id, null) as RunBuffDef
	var gc := LevelModule.god_card_of(def)
	if gc != null:
		return gc.fill(UiText.t("gcard." + String(id)))
	return def.summary() if def != null else ""


## 牌名（升级版不带「（升级）」，牌角另外标）
static func name_of(p_flow: GameFlow, id: StringName) -> String:
	var def := p_flow.buff_defs.get(id, null) as RunBuffDef
	return Names.of(def).trim_suffix("（升级）").trim_suffix(" (Upgrade)") if def != null else String(id)


static func rate(n: int, of_all: int) -> String:
	return "%d%%" % roundi(100.0 * n / of_all) if of_all > 0 else UiText.t("records.no_score")


func redraw() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var rules := LevelRules.load_rules()
	var id := card()
	var row := CardTally.of(flow.meta.card_tally, id)
	var up := String(rules.card(id).get("upgrade_of", "")) != ""
	var face := PanelContainer.new()
	face.name = "Face"
	UiTheme.box_panel(face, UiTheme.art_box(LevelPickPanel.ART_CARD_GOD))
	UiTheme.set_tone(face, UiTheme.TONE_LIGHT)
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.modulate = Color.WHITE if row[CardTally.PICKS] > 0 else UNUSED
	add_child(face)
	var pad := UiTheme.margins(MarginContainer.new(), int(PAD), 12, int(PAD), 12)
	face.add_child(pad)
	var col := UiTheme.vbox(8)
	pad.add_child(col)
	var title := UiTheme.make_display(name_of(flow, id), 22)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if up:
		UiTheme.fixed_color(title, UP_NAME)
	col.add_child(title)
	var medal := TextureRect.new()
	medal.texture = UiTheme.art_cached(LevelPickPanel.ART_MEDALLION)
	medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	medal.custom_minimum_size = Vector2.ONE * MEDAL
	medal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(medal)
	var own := LevelPickPanel.icon_of_def(flow.buff_defs.get(id, null) as RunBuffDef)
	var icon := TextureRect.new()
	icon.texture = own if own != null else UiTheme.art_cached("faith/" + String(rules.god_of(id)))
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = UiTheme.INK if own != null else Color.WHITE
	icon.position = Vector2.ONE * (MEDAL - ICON) * 0.5
	icon.size = Vector2.ONE * ICON
	medal.add_child(icon)
	var kind := UiTheme.make_label(kind_text(id) + ("" if versions.size() < 2 else ("  ↓" if up else "  ↑")), 14, LevelPickPanel.LAYER_INK)
	kind.name = "Kind"
	kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(kind)
	if show_stats:
		for pair: Array in [["gods.picks", str(row[CardTally.PICKS])], ["gods.wins", rate(row[CardTally.WINS], row[CardTally.RUNS])], ["gods.clears", rate(row[CardTally.CLEARS], row[CardTally.RUNS])]]:
			col.add_child(StoneKit.row(UiText.t(pair[0]), pair[1], UiTheme.INK))
			for l: Label in col.get_child(-1).get_children():
				UiTheme.fixed_color(l, UiTheme.INK)
	else:
		var body := UiTheme.make_label(text_of(flow, id), 15, UiTheme.INK)
		body.name = "Body"
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.clip_text = true
		col.add_child(body)
	_let_through(face)


func _let_through(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in c.get_children():
		if k is Control:
			_let_through(k as Control)


static func kind_text(id: StringName) -> String:
	var rules := LevelRules.load_rules()
	if String(rules.card(id).get("upgrade_of", "")) != "":
		return UiText.t("level.upgrade")
	return UiText.t("level.kind_qual" if rules.is_qual(id) else "gods.kind_basic")
