## 导航稿（docs/plans/2026-12-21-navigation/base.html，作者 12-21）：铁匠铺底部展开的那一条 —— 选中一张配方才露。
## 左：成品的名字、属性、效果（字多在自己那块里滚）；中：材料一行一项「有几、已选 / 要几」，点一行去仓库挑这一项；
## 右：工钱、已选几件、一颗主键（字和做什么由 [SmithyPanel] 定）、【收起】
class_name ForgeDrawer
extends StonePanel

## 点了一行材料
signal line_picked(key: String)
## 354：点了一行里的那小堆尘
signal dust_toggled(key: String)
signal main_pressed()
signal fold_pressed()
signal back_pressed()

const HEIGHT := 280.0
const TEXT_W := 520.0
const SIDE_W := 250.0
const ROW_H := 44.0
const ICON := 34.0
const COL_HAVE := 64.0
const COL_PICK := 92.0

var forge_key: Button = null
## 做法、拼单、现炼、并排、备料、抵那一排，用得上才露
var options: ForgeOptions = null
var back_key: Button = null
var _text: RichTextLabel = null
var _text_pane: ScrollContainer = null
var _rows: VBoxContainer = null
var _wage: CoinLabel = null
var _picked: Label = null
var _why: Label = null
var _dust_row: HBoxContainer = null
var _dust_label: Label = null
var _title := ""
var _shown: StringName = &""
var _lines: Array[String] = []


static func make() -> ForgeDrawer:
	var d := ForgeDrawer.new()
	d._build()
	return d


func _build() -> void:
	name = "ForgeDrawer"
	UiTheme.stone(self, UiTheme.ART_STONE_FRAME, 16)
	custom_minimum_size.y = HEIGHT
	var row := UiTheme.hbox(14)
	add_child(row)
	var left := StoneKit.slate(14)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	_text_pane = UiTheme.vscroll()
	left.add_child(_text_pane)
	_text = UiTheme.rich_block(0.0, 16)
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.mouse_filter = Control.MOUSE_FILTER_PASS
	_text_pane.add_child(_text)
	var mid := StoneKit.slate(12)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(mid)
	var mcol := UiTheme.vbox(4)
	mid.add_child(mcol)
	options = ForgeOptions.new()
	options.visible = false
	mcol.add_child(options)
	mcol.add_child(_heads())
	var pane := UiTheme.vscroll()
	mcol.add_child(pane)
	_rows = UiTheme.vbox(4)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pane.add_child(_rows)
	var side := UiTheme.vbox(6)
	side.custom_minimum_size.x = SIDE_W
	row.add_child(side)
	var top := UiTheme.hbox(8)
	side.add_child(top)
	top.add_child(UiTheme.make_label(UiText.t("smithy.wage"), 18, UiTheme.STONE_INK))
	_wage = CoinLabel.make(0, UiTheme.sz(20), UiTheme.STONE_INK)
	_wage.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_wage)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	var fold := UiTheme.make_stone_button(UiText.t("smithy.fold"), func(): fold_pressed.emit(), false, Vector2(0, 40), 16)
	fold.name = "Fold"
	top.add_child(fold)
	var nums := UiTheme.hbox(12)
	side.add_child(nums)
	_picked = UiTheme.make_label("", 18, UiTheme.STONE_INK)
	nums.add_child(_picked)
	_dust_row = UiTheme.hbox(4)     # 354：要花几点尘 / 有几点
	_dust_row.name = "DustCost"
	_dust_row.add_child(load("res://ui/game/alchemy_panel.gd").dust_icon(24.0))
	_dust_label = UiTheme.make_label("", 18, UiTheme.STONE_INK)
	_dust_row.add_child(_dust_label)
	nums.add_child(_dust_row)
	_why = UiTheme.make_label("", 16, StoneKit.RED)
	_why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_why)
	var room := Control.new()     # 键贴底
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(room)
	back_key = UiTheme.make_stone_button(UiText.t("smithy.back_pick"), func(): back_pressed.emit(), false, Vector2(0, 40), 16)
	back_key.size_flags_horizontal = Control.SIZE_FILL
	side.add_child(back_key)
	forge_key = UiTheme.make_stone_button("", func(): main_pressed.emit(), true, Vector2(0, 60), 24)
	forge_key.name = "ForgeKey"
	forge_key.size_flags_horizontal = Control.SIZE_FILL
	side.add_child(forge_key)


## 材料那几列的列名
func _heads() -> Control:
	var h := UiTheme.hbox(8)
	var a := UiTheme.make_label(UiText.t("smithy.col_need"), StoneKit.HEAD_FONT, StoneKit.BRASS)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	for pair in [["smithy.col_have", COL_HAVE], ["smithy.col_picked", COL_PICK]]:
		var l := UiTheme.make_label(UiText.t(pair[0]), StoneKit.HEAD_FONT, StoneKit.BRASS)
		l.custom_minimum_size.x = pair[1]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(l)
	var pad := Control.new()
	pad.custom_minimum_size.x = 14.0
	h.add_child(pad)
	return h


## 换成这一张。[param lines]：一行一项 `{"key", "def", "name", "have", "picked", "need", "used"（标准制作：会扣几件真料）, "dust"（用尘补几件，-1 = 不能补）, "dust_cost"}`；
## [param open_line] 正在挑的那行；[param side] = `{"text"（主键的字）, "off"（主键灰）, "why", "short"（钱不够）, "back"（露【返回选料】）, "dust", "dust_have", "wage"（工钱，不写照配方）}`
func show_recipe(r: SmithRecipeDef, def: ItemDef, p_title: String, lines: Array[Dictionary], open_line: String, side: Dictionary) -> void:
	_title = p_title
	if _shown != r.id:
		_shown = r.id
		UiTheme.set_rich(_text, describe(def) if def != null else p_title)
		_text_pane.set_deferred("scroll_vertical", 0)
	UiTheme.clear_children(_rows)
	_lines.clear()
	var picked := 0
	var need := 0
	for line in lines:
		_rows.add_child(_row(line, String(line["key"]) == open_line))
		var n := maxi(0, int(line["dust"])) + int(line.get("extra", 0))
		_lines.append("%d%s / %d" % [int(line.get("used", line["have"])), "+%d" % n if n > 0 else "", int(line["need"])])
		picked += int(line["picked"]) + n
		need += int(line["need"])
	_picked.text = UiText.t("smithy.picked_all") % [picked, need]
	_wage.amount = int(side.get("wage", r.funds))
	_wage.short = bool(side.get("short", false))     # 「金币不够」：工钱那枚金币变红、斜划一道，不写字
	_dust_row.visible = int(side.get("dust", 0)) > 0
	_dust_label.text = "%d / %d" % [int(side.get("dust", 0)), int(side.get("dust_have", 0))]
	_why.text = String(side.get("why", ""))
	_why.visible = _why.text != ""
	forge_key.text = String(side.get("text", ""))
	forge_key.disabled = bool(side.get("off", false))
	back_key.visible = bool(side.get("back", false))


## 成品说明：和道具悬浮窗同一套字（名字、标签、战斗数值、效果）
static func describe(def: ItemDef) -> String:
	var got := ItemTooltip.describe_full(ItemInstance.create(def, 0))
	var out: PackedStringArray = []
	for k in ["nameplate", "tags_line", "fight", "body"]:
		if String(got.get(k, "")) != "":
			out.append(String(got[k]))
	return "\n".join(out)


func _row(line: Dictionary, on: bool) -> Button:
	var key := String(line["key"])
	var b := UiTheme.make_stone_button("", func(): line_picked.emit(key), on, Vector2(0, ROW_H), 16)
	b.name = "Line_" + key.replace(":", "_")
	b.size_flags_horizontal = Control.SIZE_FILL
	var ink: Color = StoneKit.TEXT if on else UiTheme.STONE_INK
	var h := UiTheme.hbox(8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 10.0
	h.offset_right = -14.0
	b.add_child(h)
	var icon := MatIcon.new()
	icon.def = line["def"]
	icon.custom_minimum_size = Vector2(ICON, ICON)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(icon)
	var name_ := UiTheme.fixed_color(UiTheme.make_label(String(line["name"]), 17, ink), ink)
	name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_.clip_text = true
	name_.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(name_)
	var n := int(line["dust"])
	if n >= 0:     # 354：这一项能用尘补 —— 一小堆尘，点一下补 / 不补
		var d := UiTheme.make_stone_button("%d" % n if n > 0 else "", func(): dust_toggled.emit(key), n > 0, Vector2(52, 34), 15)
		d.name = "Dust"
		d.icon = UiTheme.art("alchemy/dust")
		d.expand_icon = true
		d.tooltip_text = UiText.t("smithy.dust_on_tip") % n if n > 0 else UiText.t("smithy.dust_tip") % int(line["dust_cost"])
		h.add_child(d)
	var have := int(line["have"])
	var need := int(line["need"])
	var short := have + maxi(0, n) < need
	for cell in [[str(have), COL_HAVE, short], ["%d / %d" % [int(line["picked"]) + maxi(0, n), need], COL_PICK, false]]:
		var c: Color = (Color("ff8a70") if on else StoneKit.RED) if cell[2] else ink
		var l := UiTheme.fixed_color(UiTheme.make_label(cell[0], 18, c), c)
		l.custom_minimum_size.x = cell[1]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(l)
	return b


## 测试看
func title() -> String:
	return _title


## 每项「有几 / 要几」（用尘补了写「有几+补几 / 要几」）
func material_lines() -> Array[String]:
	return _lines


func wage() -> int:
	return _wage.amount


func why() -> String:
	return _why.text


func picked_text() -> String:
	return _picked.text


func line_button(key: String) -> Button:
	return _rows.get_node_or_null("Line_" + key.replace(":", "_"))


## 一样材料的小图：265（作者 16:43「在铁匠铺的材料栏里面，材料也要可以显示悬浮窗并被收藏」）—— 停上去出这一种的道具窗（右上角收藏丝带），收藏了右上角一枚星
class MatIcon extends Control:
	var def: ItemDef = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _ready() -> void:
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

	func _draw() -> void:
		var tex := ItemPainter.art_of(def) if def != null else null
		if tex != null:
			var ts := tex.get_size()
			var r := Rect2(Vector2.ZERO, ts * minf(size.x / ts.x, size.y / ts.y))
			r.position = (size - r.size) * 0.5
			draw_texture_rect(tex, r, false)
		elif def != null:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-size.x * 0.15), ItemPainter.body_color(def))
		if def != null and ItemFavorites.has(def.id):
			var side := size.x * 0.4
			ItemPainter.draw_favorite_badge(self, Rect2(Vector2(size.x - side, 0), Vector2(side, side)))
