## 固定试摆桌。使用独立试件，不授予角色、配方或局内物品。
extends CenterContainer

const Move := preload("res://core/inventory/star_move.gd")
const Forecast := preload("res://core/inventory/star_forecast.gd")
const NO_CELL := Vector2i(-1, -1)
var source := NO_CELL

const Snapshot := preload("res://core/inventory/star_snapshot.gd")
const Layout := preload("res://core/battle/star_layout.gd")
const Loadout := preload("res://core/battle/star_loadout.gd")
const Schedule := preload("res://core/battle/star_schedule.gd")
const Duel := preload("res://core/battle/star_duel.gd")
const Board := preload("res://core/inventory/star_board.gd")
const Trial := preload("res://core/inventory/star_trial.gd")
const SYMBOL := {"A":"地", "B":"水", "C":"火", "D":"风", "":"·"}
const Items := preload("res://core/inventory/star_items.gd")
const Distance := preload("res://core/inventory/star_distance.gd")
var distance := Distance.new()
var db := ItemDatabase.new()
var calibration := 0
var stone_button: Button
var rank_button: Button
var board := Board.new()
var trial := Trial.new()
var opening_armor := 0.0
var selected := "A"
var identities := {}
var serial := 0
var grid := GridContainer.new()
var status := Label.new()
var result := Label.new()
var choice := Label.new()


func _ready() -> void:
	var box := VBoxContainer.new()
	add_child(box)
	box.add_theme_constant_override("separation", 12)
	box.add_child(UiTheme.make_label("星轨仪    /    固定试摆桌", 32))
	var models := HBoxContainer.new()
	box.add_child(models)
	var layouts := {"经尺":"ruler", "十字盘":"cross", "三岔盘":"fork"}
	for model in layouts:
		var key: String = layouts[model]
		models.add_child(UiTheme.make_button(model, reset.bind(key)))
	models.add_child(UiTheme.make_button("一键试摆", demo))
	models.add_child(UiTheme.make_button("移动整件", select_tool.bind("move", "移动整件")))
	models.add_child(UiTheme.make_button("取消移动", cancel_move))
	var tools := HBoxContainer.new()
	box.add_child(tools)
	var modes := {"地":"A", "水":"B", "火":"C", "风":"D", "地 / 水":"AB", "风长件":"DD", "旋转":"turn", "移除":"erase"}
	for title in modes:
		tools.add_child(UiTheme.make_button(title, select_tool.bind(modes[title], title)))
	db.load_dir()
	var real := HBoxContainer.new()
	box.add_child(real)
	for key in Items.ELEMENTS:
		var def := db.get_def(key)
		if def != null:
			var title := Names.of(def)
			real.add_child(UiTheme.make_button(title, select_tool.bind(String(key), title)))
	var actions := HBoxContainer.new()
	box.add_child(actions)
	actions.add_child(UiTheme.make_button("行走 1 步", walk.bind(1)))
	actions.add_child(UiTheme.make_button("免费行走 1 步", walk.bind(1)))
	actions.add_child(UiTheme.make_button("原地等待", walk.bind(0)))
	rank_button = UiTheme.make_button("校准 0 级", cycle_rank)
	actions.add_child(rank_button)
	for label in [choice, status, result]:
		label.add_theme_font_override("font", UiPalette.cjk_font())
		label.add_theme_font_size_override("font_size", 20)
	box.add_child(choice)
	var center := HBoxContainer.new()
	center.add_theme_constant_override("separation", 32)
	box.add_child(center)
	center.add_child(grid)
	center.add_child(status)
	var toggles := HBoxContainer.new()
	box.add_child(toggles)
	for pattern in Trial.NAMES:
		var b := UiTheme.make_button(_read(pattern) + " " + Trial.NAMES[pattern], toggle.bind(pattern))
		b.toggle_mode = true
		b.button_pressed = true
		toggles.add_child(b)
	box.add_child(UiTheme.make_button("试战    ·    负重 36 / 48    ·    受击 75    ·    治疗 5    ·    直击 100    ·    耗耐 5", simulate))
	var fights := HBoxContainer.new()
	box.add_child(fights)
	fights.add_child(UiTheme.make_button("短剑对短剑", battle.bind(&"shortsword")))
	fights.add_child(UiTheme.make_button("匕首对短剑", battle.bind(&"knife")))
	stone_button = UiTheme.make_button("磨刀石：远置", toggle_stone)
	stone_button.toggle_mode = true
	fights.add_child(stone_button)
	fights.add_child(UiTheme.make_button("按盘面装备对战", battle_layout))
	box.add_child(result)
	select_tool("A", "地")
	demo()


func _read(text: String) -> String:
	var out := ""
	for ch in text:
		out += SYMBOL[ch]
	return out


func select_tool(mode: String, title: String) -> void:
	cancel_move()
	selected = mode
	choice.text = "当前工具  " + title + "    ·    点击格子操作，同编号为同一件。下方按键可停用配方。"


func reset(model: String) -> void:
	source = NO_CELL
	board = Board.new(model)
	identities.clear()
	serial = 0
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	grid.columns = board.size.x
	for y in board.size.y:
		for x in board.size.x:
			var b := UiTheme.make_button("", edit.bind(Vector2i(x, y)))
			b.custom_minimum_size = Vector2(92, 72)
			b.mouse_entered.connect(preview_move.bind(Vector2i(x, y)))
			b.mouse_exited.connect(clear_preview)
			grid.add_child(b)
	refresh()


func demo() -> void:
	reset("fork")
	for pos in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(2, 1)]:
		serial += 1
		board.place(serial, pos, [Vector2i.ZERO], "A")
	serial += 1
	board.place(serial, Vector2i.ONE, [Vector2i.ZERO], "AB")
	refresh()


func cancel_move() -> void:
	if source != NO_CELL:
		source = NO_CELL
		refresh()


func clear_preview() -> void:
	if source != NO_CELL:
		refresh()


func preview_move(target: Vector2i) -> void:
	if source == NO_CELL:
		return
	var projected := Move.project(board, source, target)
	if projected == null:
		refresh()
		result.text = "此处放不下，请另选落点或取消移动。"
		return
	var lines := projected.lines()
	var prediction := Forecast.forecast(lines, trial, distance, calibration)
	var moved := board.uid_at(source)
	for i in grid.get_child_count():
		var cell := Vector2i(i % grid.columns, floori(float(i) / grid.columns))
		var button := grid.get_child(i) as Button
		button.modulate = Color.AQUAMARINE if projected.uid_at(cell) == moved else Color.GRAY
	status.text = "落点预览    /    下次试战"
	for i in lines.size():
		var hit: Dictionary = prediction.hits[i]
		var steps: int = prediction.remaining[i]
		var verdict := "休眠" if steps > 0 else "未连成"
		if not hit.is_empty():
			verdict = Trial.NAMES[hit.id]
			for key in hit.extra:
				verdict += "  %s +%d" % [SYMBOL[key], hit.extra[key]]
		if steps > 0:
			verdict += "  余 %d 步" % steps
		status.text += "\n%s    %s    →    %s" % [["横", "竖", "斜"][i], _read(lines[i].text), verdict]
	result.text = "点击确认移位。取消移动将保留原盘面。"


func edit(cell: Vector2i) -> void:
	var uid := board.uid_at(cell)
	var ok := true
	match selected:
		"move":
			if source == NO_CELL:
				if uid == 0:
					result.text = "请先点选一件物品。"
					return
				source = cell
			else:
				var projected := Move.project(board, source, cell)
				if projected == null:
					preview_move(cell)
					return
				board = projected
				source = NO_CELL
		"turn": ok = board.rotate(uid)
		"erase":
			board.remove(uid)
			identities.erase(uid)
		_:
			if Items.ELEMENTS.has(StringName(selected)):
				ok = Items.place(board, serial + 1, cell, db.get_def(StringName(selected)))
				if ok:
					identities[serial + 1] = StringName(selected)
			else:
				var shape := [Vector2i.ZERO]
				if selected == "DD":
					shape.append(Vector2i.RIGHT)
				ok = board.place(serial + 1, cell, shape, selected)
			if ok:
				serial += 1
	refresh()
	if not ok:
		result.text = "不能这样放置或旋转，原摆法保留。"


func toggle(pattern: String) -> void:
	if not trial.disabled.erase(pattern):
		trial.disabled[pattern] = true
	refresh()


func walk(steps: int) -> void:
	distance.travel(steps)
	refresh()


func cycle_rank() -> void:
	calibration = (calibration + 1) % 4
	rank_button.text = "校准 %d 级" % calibration
	refresh()


func effective(lines: Array, candidates: Array, commit: bool) -> Array:
	var hits := distance.evaluate(candidates, commit, calibration)
	# 冷却期仍能维持原配方时，按当前摆法重算它的强化。
	for i in hits.size():
		var locked := distance.locked_id(i)
		if hits[i].is_empty() and not locked.is_empty():
			hits[i] = trial.resolve([lines[i]], locked)[0]
	return hits


func refresh() -> void:
	for i in grid.get_child_count():
		var cell := Vector2i(i % grid.columns, floori(float(i) / grid.columns))
		var uid := board.uid_at(cell)
		var b := grid.get_child(i) as Button
		b.text = "%s %d" % [SYMBOL[board.symbol(uid)], uid] if uid else "·"
		b.tooltip_text = Names.of(db.get_def(identities[uid])) if identities.has(uid) else ""
		var on_line := cell.y == (0 if board.size.y == 2 else 1) or (board.size.y > 2 and cell.x == 1) or (board.size.y == 4 and cell.x == cell.y)
		b.modulate = Color.WHITE if on_line else Color(0.6, 0.6, 0.6)
		if source != NO_CELL and uid == board.uid_at(source):
			b.modulate = Color.GOLD
	var lines := board.lines()
	var hits := trial.resolve(lines)
	var active := effective(lines, hits, false)
	status.text = "线路    /    从左、从上、从左上读取\n"
	for i in lines.size():
		var verdict := "未连成"
		if not hits[i].is_empty():
			verdict = Trial.NAMES[hits[i].id]
			for key in hits[i].extra:
				verdict += "  %s +%d" % [SYMBOL[key], hits[i].extra[key]]
		if distance.remaining(i) > 0:
			var current: String = "休眠" if active[i].is_empty() else Trial.NAMES[active[i].id]
			verdict += "  /  当前%s，余 %d 步" % [current, distance.remaining(i)]
		status.text += "\n%s    %s    →    %s" % [["横", "竖", "斜"][i], _read(lines[i].text), verdict]
	result.text = "盘面对战按实物计重，匕首、短剑与磨刀石按位置生效。远置开关仅影响固定对战。"
	if source != NO_CELL:
		result.text = "选中 %d 号，悬停预览，点击落点确认。" % board.uid_at(source)


func simulate() -> void:
	cancel_move()
	var lines := board.lines()
	var hits := effective(lines, trial.resolve(lines), true)
	var duel := Duel.new(hits, 36, 48, db.get_def(&"shortsword"))
	opening_armor = StatMath.to_float(duel.opening)
	var guard := duel.receive(75 * StatMath.ONE)
	var healed := duel.effects.heal(5 * StatMath.ONE)
	var strike := duel.attack(5 * StatMath.ONE, 100 * StatMath.ONE)
	refresh()
	result.text = "开场护甲 %.1f    ·    硬撑 %.2f    ·    实回 %.1f    ·    直击 %.1f    ·    返耐 %.1f" % [
		StatMath.to_float(duel.opening), StatMath.to_float(guard), StatMath.to_float(healed),
		StatMath.to_float(strike.get("damage", 0)), StatMath.to_float(strike.get("refund", 0))]


func toggle_stone() -> void:
	stone_button.text = "磨刀石：邻接" if stone_button.button_pressed else "磨刀石：远置"
	refresh()


func battle(weapon: StringName) -> BattleResult:
	cancel_move()
	var player := Loadout.compile_side(db, 0, weapon, true, stone_button.button_pressed, false)
	return _fight(player, 36)


func battle_layout() -> BattleResult:
	cancel_move()
	var snapshot := Snapshot.capture(board, identities, db)
	if snapshot.is_empty():
		result.text = "装备与盘面不一致，请重新摆放。"
		return null
	var player := Layout.compile_layout(db, board.size, snapshot.entries)
	if player == null:
		result.text = "请先在盘面放置实物匕首或短剑。"
		return null
	var fight := _fight(player, snapshot.weight)
	if fight != null:
		result.text = "盘面负重 %d / 48    ·    " % snapshot.weight + result.text
	return fight


func _fight(player: CombatantSpec, weight: int) -> BattleResult:
	var enemy := Loadout.compile_side(db, 1, &"shortsword", false, false, false)
	if player == null or enemy == null:
		result.text = "试战装备无法编译。"
		return null
	var lines := board.lines()
	var candidates := trial.resolve(lines)
	var hits := effective(lines, candidates, false)
	var fight := Schedule.run(player, enemy, hits, weight, 48)
	if fight == null:
		result.text = "试战未能启动。"
		return null
	effective(lines, candidates, true)
	refresh()
	var counts := [0, 0]
	for event in fight.log:
		if event.name == BattleEvent.ITEM_FIRED and event.side in [0, 1]:
			counts[event.side] += 1
	var outcome := "平局" if fight.is_draw() else ("胜利" if fight.winner == 0 else "落败")
	result.text = "%s    %.2f 秒    ·    我方 / 对手    出手 %d / %d    剩余生命 %d / %d" % [
		outcome, fight.duration_sec(), counts[0], counts[1],
		fight.final.sides[0].resources.hp[0], fight.final.sides[1].resources.hp[0]]
	return fight
