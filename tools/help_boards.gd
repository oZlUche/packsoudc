## CODEX-01：百科里的小棋盘图（叠放、穿带、星轨、地形、纸符、流水线），用正式棋盘画，不写字，中英共用；纸符和流水线的机器上有字，两种语言各一张。棋盘改了样子就重跑：
##
##     xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --script res://tools/help_boards.gd
extends SceneTree

const OUT := "res://assets/help/shots/%s/"
const PAD := 14
const GAP := 48
const LINE_SEED := 20     # 压机和染缸，路要拐弯

var _db := ItemDatabase.new()
var _names := ["codex_stack", "codex_strap", "codex_star", "codex_terrain", "codex_charm", "codex_charm:en", "codex_line", "codex_line:en"]
var _at := -1
var _grounds := {}     # 棋盘 → 地形
var _wait := 0


func _initialize() -> void:
	_db.load_dir()
	root.transparent_bg = true


func _process(_d: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	if _at >= 0:
		_save(_names[_at])
	_at += 1
	if _at >= _names.size():
		quit()
		return true
	for c in root.get_children():
		if c is Control:
			c.free()
	var row := GridContainer.new()
	row.columns = 3
	row.position = Vector2(PAD, PAD)
	row.add_theme_constant_override("h_separation", GAP)
	row.add_theme_constant_override("v_separation", PAD)
	root.add_child(row)
	UiText.lang = _lang(_names[_at])
	for board: Variant in call("_" + _names[_at].get_slice(":", 0)):
		if board is Control:
			row.add_child(board)
			continue
		var v := InventoryView.new()
		v.label_font = ThemeDB.fallback_font
		v.show_adjacency = _names[_at].begins_with("codex_charm")     # 要看得见它指着哪件
		v.ground = InventoryView.GROUND_WAREHOUSE
		v.inventory = board
		v.terrain = _grounds.get(board, {})
		row.add_child(v)
	_wait = 12
	return false


func _save(name: String) -> void:
	var img := root.get_texture().get_image()
	img = img.get_region(img.get_used_rect())
	print("HELP_BOARDS %s %s %d" % [name, img.get_size(), img.save_png(ProjectSettings.globalize_path(OUT % _lang(name) + name.get_slice(":", 0) + ".png"))])


## `图名:en` = 英文那一张
func _lang(name: String) -> String:
	return "en" if name.ends_with(":en") else "zh"


func _board(size: Vector2i) -> GridInventory:
	var b := GridInventory.new(size, RunState.BOARD_ID, true)
	b.stack_quota = 1
	return b


func _put(b: GridInventory, id: StringName, at: Vector2i, rot := 0, stack := false) -> ItemInstance:
	var it := ItemInstance.create(_db.get_def(id))
	b.stack_mode = stack
	if not b.place(it, at, rot):
		push_error("放不下 %s" % id)
	b.stack_mode = false
	return it


## 左：分开放；右：剑压住盾的一格，腾出一列
func _codex_stack() -> Array:
	var bag := _db.get_def(&"bag_leather").duplicate() as ItemDef
	bag.shape = ItemShape.from_ascii(["11111", "11111"])
	var out := []
	for on: bool in [false, true]:
		var b := _board(Vector2i(5, 2))
		b.place(ItemInstance.create(bag), Vector2i.ZERO, 0)
		_put(b, &"round_shield", Vector2i(2 if on else 3, 0))
		_put(b, &"shortsword", Vector2i.ZERO, 1, on)
		out.append(b)
	return out


## 左：跨着两只包；右：系好了
func _codex_strap() -> Array:
	var out := []
	for on: bool in [false, true]:
		var b := _board(Vector2i(6, 3))
		var home := _put(b, &"bag_leather", Vector2i.ZERO)
		_put(b, &"bag_leather", Vector2i(3, 0))
		var pole := _put(b, &"iron_spear", Vector2i(1, 1), 1)
		if on and not BagStrap.apply(b, home, pole, 1)["ok"]:
			push_error("系不上")
		out.append(b)
	return out


## 上排：地、水、地
func _codex_star() -> Array:
	var b := _board(Vector2i(4, 2))
	var chart := _db.get_def(&"star_ruler").duplicate() as ItemDef
	chart.display_name = " "     # 没有图的包会写名字，这里不要字
	chart.display_names = {}
	b.place(ItemInstance.create(chart), Vector2i.ZERO, 0)
	_put(b, &"round_shield", Vector2i.ZERO)
	_put(b, &"bandage", Vector2i(2, 0))
	_put(b, &"riposte_buckler", Vector2i(3, 0))
	return [b]


## 六种地形各一块空背包，次序同图鉴那一页的字
func _codex_terrain() -> Array:
	var out := []
	for id: StringName in Terrain.ALL:
		var b := _board(Vector2i(4, 4))
		var bag := _db.get_def(&"bag_leather").duplicate() as ItemDef
		bag.shape = ItemShape.from_ascii(["1111", "1111", "1111", "1111"])
		b.place(ItemInstance.create(bag), Vector2i.ZERO, 0)
		_grounds[b] = Terrain.make(id, 3)
		out.append(b)
	return out


## 左：没转，贴给下面的剑；右：转了一下，贴给旁边的盾
func _codex_charm() -> Array:
	var out := []
	for turned: bool in [false, true]:
		var b := _board(Vector2i(5, 2))
		var bag := _db.get_def(&"bag_leather").duplicate() as ItemDef
		bag.shape = ItemShape.from_ascii(["11111", "11111"])
		b.place(ItemInstance.create(bag), Vector2i.ZERO, 0)
		_put(b, &"shortsword", Vector2i(0, 1), 1)
		_put(b, &"round_shield", Vector2i(3, 0))
		_put(b, &"charm_haste", Vector2i(2, 0), 3 if turned else 0)
		out.append(b)
	return out


## 一块铺好路的板子，机器上画着铁矿石经过以后的样子
func _codex_line() -> Array:
	var v := LineScreen.LineView.new()
	v.font = ThemeDB.fallback_font if UiText.lang == "en" else load("res://assets/fonts/serif_regular.otf")
	v.board = LineBoard.build(LINE_SEED)
	v.board.laid = v.board.solve(LineBoard.MUST_PASS)
	var goods := LineBoard.Load.new()
	goods.units.append(ItemInstance.create(_db.get_def(&"iron_ore")))
	v.set_preview(v.board.roll(goods, _db))
	return [v]
