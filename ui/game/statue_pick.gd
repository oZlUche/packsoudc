## GALLERY-01 结算页「做成雕像」挑哪一座：这一局的敌人一排、道具一排，点一个就做
extends VBoxContainer

signal chosen(from: Dictionary)

const Floor := preload("res://ui/game/gallery_floor.gd")
const TILE := Vector2(118, 160)
const PIC := 84.0
const WIDTH := 900.0


func setup(options: Dictionary, items: ItemDatabase) -> void:
	name = "StatuePick"
	UiTheme.spacing(self, 10)
	for pair in [["enemies", "gallery.enemies"], ["items", "gallery.items"]]:
		var rows: Array = options.get(pair[0], [])
		if rows.is_empty():
			continue
		var head := UiTheme.make_label(UiText.t(pair[1]), 20, LedgerView.INK_TOTAL)
		head.theme_type_variation = UiTheme.LABEL_NOTE_TITLE
		add_child(head)
		var scroll := UiTheme.vscroll()
		scroll.custom_minimum_size = Vector2(WIDTH, TILE.y + 8.0 if pair[0] == "enemies" or rows.size() <= 7 else TILE.y * 1.8)
		scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		add_child(scroll)
		var flow := UiTheme.hflow(8)
		flow.name = pair[0]
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(flow)
		for i in rows.size():
			var b := UiTheme.make_stone_button("", func() -> void: chosen.emit(rows[i]), false, TILE)
			b.name = "%s_%d" % [pair[0], i]
			var pic := StatuePic.new()
			pic.setup(rows[i], items)
			pic.position = Vector2((TILE.x - PIC) * 0.5, 8)
			pic.size = Vector2(PIC, PIC)
			b.add_child(pic)
			var text := Floor.title(rows[i])
			var l := UiTheme.make_label(text, 15, UiPalette.rarity_color(int(rows[i].get("rarity", 0)), UiTheme.TONE_LIGHT) if rows[i]["kind"] == "item" else LedgerView.INK_LABEL)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.max_lines_visible = 2
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.position = Vector2(4, PIC + 10.0)
			l.size = Vector2(TILE.x - 8.0, TILE.y - PIC - 14.0)
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(l)
			b.tooltip_text = text
			flow.add_child(b)


## 一座雕像的小图：照占格缩到框里
class StatuePic extends Control:
	var _s := {}
	var _db: ItemDatabase = null

	func setup(s: Dictionary, db: ItemDatabase) -> void:
		_s = s
		_db = db
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var box := Vector2(Floor.Gallery.shape_of(_s).size_rotated(0))
		var px := minf(size.x / box.x, size.y / box.y)
		px = minf(px, 42.0)
		Floor.draw_statue(self, _s, 0, (size - box * px) * 0.5, px, _db, 1.0, false)
