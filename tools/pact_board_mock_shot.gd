## 466 样品：开局屏第三页右栏的难度块改成「加点棋盘」—— 只是截图用的样品，不是实装。非 headless：
##     xvfb-run godot --path . --script res://tools/pact_board_mock_shot.gd -- <输出目录>
## 沿用现在的组件：「当前难度」铜牌 + 翻页计数器（改写总点数）+ −/＋（改成按旧进阶一档一档整套填）+ 卷轴羊皮纸（纸上改成选项棋盘）
extends SceneTree

const SetupTests := preload("res://tests/ui/test_setup_180.gd")

## 选项：名字、各级点数、体魄折成两行（6 × 2）
const OPTIONS := [
	["体魄", [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]],
	["装备", [1, 1, 2]],
	["强种", [1, 1]],
	["侵蚀", [1, 1, 2]],
	["休整", [1]],
	["撤离", [1]],
	["敌情", [2, 1]],
	["猎手", [2, 1, 1]],
	["首领", [1, 2, 2]],
]
## 每张截图：文件名、各选项点亮几级、计数器、纸底一行
const SHOTS := [
	["pact_a6", [6, 2, 0, 1, 1, 1, 0, 1, 1], "14", "计分 ×1.50"],
	["pact_custom", [12, 0, 0, 0, 0, 0, 0, 0, 3], "17", "计分 ×1.575"],
	["pact_all", [12, 3, 2, 3, 1, 1, 2, 3, 3], "36", "计分 ×2.02"],
]

var _frames := 0
var _game: Node = null
var _out := "user://"
var _i := 0
var _board: Control = null


class PactBoard extends Control:
	var NAME_W := 44.0
	const CELL := 14.0
	const GAP := 1.5
	const ROW_H := 21.0
	const WRAP := 12
	var lit: Array = []
	var _labels: Array[Label] = []

	func setup(p_lit: Array) -> void:
		lit = p_lit
		for l in _labels:
			l.free()
		_labels.clear()
		var y := 0.0
		NAME_W = 0.0
		for i in OPTIONS.size():
			var on: int = lit[i]
			var label := UiTheme.make_label(String(OPTIONS[i][0]), 14, UiTheme.PARCHMENT_RED if on > 0 else UiTheme.INK)
			label.position = Vector2(0, y)
			label.size = Vector2(NAME_W, ROW_H)
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			add_child(label)
			_labels.append(label)
			NAME_W = maxf(NAME_W, label.get_combined_minimum_size().x + 6.0)
			y += ROW_H * _rows_of(i)
		for l in _labels:
			l.size.x = NAME_W
		custom_minimum_size = Vector2(NAME_W + WRAP * (CELL + GAP), y)
		queue_redraw()

	func _rows_of(i: int) -> int:
		return ceili(float((OPTIONS[i][1] as Array).size()) / WRAP) if (OPTIONS[i][1] as Array).size() > 4 else 1

	func _draw() -> void:
		var y := 0.0
		var ink: Color = UiTheme.INK
		var red: Color = UiTheme.PARCHMENT_RED
		for i in OPTIONS.size():
			var ranks: Array = OPTIONS[i][1]
			var per_row := WRAP
			var x := NAME_W
			var row := 0
			for r in ranks.size():
				if r > 0 and r % per_row == 0:
					row += 1
					x = NAME_W
				var w: float = CELL * int(ranks[r]) + GAP * (int(ranks[r]) - 1)
				var rect := Rect2(x, y + row * ROW_H + (ROW_H - CELL) * 0.5, w, CELL)
				if r < int(lit[i]):
					draw_rect(rect.grow(-2.0), Color(red, 0.85))
				else:
					draw_rect(rect, Color(ink, 0.06))
				draw_rect(rect, Color(ink, 0.55), false, 1.0)
				if int(ranks[r]) == 2:     # 两点的一级：两格之间的格线（形状 1 × 2）
					var mid := rect.position.x + CELL + GAP * 0.5
					draw_line(Vector2(mid, rect.position.y + 3), Vector2(mid, rect.end.y - 3), Color(ink, 0.3) if r >= int(lit[i]) else Color(1, 1, 1, 0.35), 1.0)
				x += w + GAP
			y += ROW_H * (row + 1)
		draw_rect(Rect2(NAME_W - 4.0, 0.0, WRAP * (CELL + GAP) + 6.0, y), Color(ink, 0.7), false, 1.5)     # 棋盘外框


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	root.size = Vector2i(2560, 1440)
	GameDirector.preloads_allowed = false
	GameDirector.fades_allowed = false


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 1:
		_game = SetupTests._game(root, "pact466")
	elif _frames == 3:
		var setup = _game.base()
		setup.show_page(2)
		setup.step_difficulty(1)
		setup._diff_block.finish()
	elif _frames > 5 and _frames % 6 == 0:
		if _i >= SHOTS.size():
			quit(0)
			return true
		_dress(_game.base(), SHOTS[_i])
	elif _frames > 5 and _frames % 6 == 4 and _i < SHOTS.size():
		var img := root.get_texture().get_image()
		img.save_png("%s/%s.png" % [_out, String(SHOTS[_i][0])])
		_i += 1
	return false


func _dress(setup, shot: Array) -> void:
	var block: DifficultyBlock = setup._diff_block
	block.flipper.set_value(String(shot[2]), 0, false)
	block.minus_btn.disabled = false
	block.plus_btn.disabled = false
	var sc: ChallengeScroll = block.scroll
	sc.set_lines([], false)
	sc.set_affixes([] as Array[String])
	for c in sc._list.get_children():
		c.visible = false
	if _board == null:
		_board = PactBoard.new()
		sc.paper.add_child(_board)
	_board.setup(shot[1])
	var foot := sc.paper.get_node_or_null("Foot") as Label
	if foot == null:
		foot = UiTheme.make_label("", 14, UiTheme.INK)
		foot.name = "Foot"
		foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sc.paper.add_child(foot)
	foot.text = ""
	var bw: float = _board.custom_minimum_size.x
	var pw: float = sc.paper.size.x
	_board.position = Vector2((pw - bw) * 0.5, ChallengeScroll.PAD_Y + 4.0)
	_board.size = _board.custom_minimum_size
	var h: float = ChallengeScroll.PAD_Y + 4.0 + _board.custom_minimum_size.y + 4.0
	foot.position = Vector2(0, h - 26.0)
	print("max_paper ", sc.max_paper, " h ", h)
	foot.size = Vector2(pw, 26)
	sc.hold_h = h
	sc.shown_h = h
	block.update_minimum_size()
