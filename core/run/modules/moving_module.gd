## AREA-02：帮人搬家。章节写了 [member ChapterDef.moving_rule] 才装。
##
## - **屋子**：内容里有 [constant ROOM] 的搜索点归它开（钩子 `moving_arrive`），一间屋一块地面，板车跟着走；门口也能打开板车
## - **纸条**：开局抽几条，走的时候按车上的样子算（[HouseNotes]）
## - **走**：从门口离开或者行动钟走完，都先进结账（[member tally]），挑完报酬才回营地
class_name MovingModule
extends RunModule

const ID := &"moving"
const ROOM := "house_room"

var rule: MovingRule = null
var notes: Array[String] = []
## 每间屋的地面：点编号 → [GridInventory]
var rooms: Dictionary = {}
var cart: GridInventory = null
## 正看着这个点（屋子或门口）的搬家屏。开局就看一眼纸条
var showing: bool = true
## 进了结账：车不能再动
var tally: bool = false
## 已经挑过几次报酬；送的那件挑过（或者不要）了没
var picked: int = 0
var gifted: bool = false
## 叹过气了
var sighed: bool = false
var _stored: Dictionary = {}


static func make(p_rule: MovingRule) -> MovingModule:
	var m := MovingModule.new()
	m.rule = p_rule
	return m


static func of(run: RunState) -> MovingModule:
	var m := run.module(ID) as MovingModule if run != null else null
	return m if m != null and not m.paused else null


static func is_room(node: MapNode) -> bool:
	return node != null and node.type == &"search" and bool(node.content.get(ROOM, false))


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if cart == null:
		if _stored.is_empty():
			_lay_out()
		else:
			_unpack()
	run.hooks.register(&"moving_arrive", arrive)
	run.hooks.register(&"moving_leave", start_tally)
	if not run.stepped.is_connected(_on_stepped):
		run.stepped.connect(_on_stepped)


## 回到门口就给看车；钟走完的那一步不管走到哪都再开一次，收起就结账
func _on_stepped(_node_id: int, _reason: StringName) -> void:
	if not paused and (at_door() or (SideAreaModule.of(_run) != null and SideAreaModule.of(_run).out_of_time())):
		showing = true


#region 搬
func _lay_out() -> void:
	cart = GridInventory.new(rule.cart, 0, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:moving" % _run.run_seed)
	var at := _run.map.node_ids().filter(func(n: int) -> bool: return is_room(_run.map.get_node(n)))
	var things := HouseThings.draw(at.size() * rule.per_room, rng)
	for i in at.size():
		var ground := GridInventory.new(rule.floor_size, 0, false)
		for key in things.slice(i * rule.per_room, (i + 1) * rule.per_room):
			ground.try_add(ItemInstance.create(HouseThings.def(key)), true)
		rooms[at[i]] = ground
	var all: Array[String] = []
	all.assign(HouseNotes.ids())
	LanternRow.shuffle(all, rng)
	notes = all.slice(0, rule.notes)


## 走进一间屋、回到门口。别的点返回 false
func arrive(node: MapNode) -> bool:
	if paused or node == null or not (is_room(node) or _run.map.entry_ids.has(node.id)):
		return false
	showing = true
	if is_room(node):
		_run.events.finish_node(node)
	return true


## 收起搬家屏。行动钟走完了就不回地图，直接结账
func close() -> void:
	showing = false
	if SideAreaModule.of(_run) != null and SideAreaModule.of(_run).out_of_time():
		start_tally()


## 脚下这间屋的地面；在门口是 null
func ground() -> GridInventory:
	return rooms.get(_run.travel.current_id, null)


func at_door() -> bool:
	return _run.travel != null and _run.map.entry_ids.has(_run.travel.current_id)


## 从车上拿下来放回屋里，头一回屋主会叹气。返回这一下该不该说
func sigh() -> bool:
	var first := not sighed
	sighed = true
	return first
#endregion


#region 结账
## 接管离开：第一次进结账返回 true；都挑完了返回 false，这才真的走
func start_tally() -> bool:
	if paused or settled():
		return false
	if not tally:
		tally = true
		showing = false
		var coins := row_coins()
		if coins > 0 and _run.wallet != null:
			_run.wallet.earn(coins, ID)
	return true


## 屏该不该开着
func open() -> bool:
	return _run.phase == RunState.Phase.ON_MAP and not settled() and (showing or tally)


## 报酬全拿了（或没得拿），可以走了
func settled() -> bool:
	return tally and picks_left() == 0 and gifted


func car() -> Dictionary:
	return HouseNotes.car_of(cart)


func load_cells() -> int:
	return HouseNotes.taken(car()).size()


func loaded_enough() -> bool:
	return load_cells() >= rule.load_min


## 纸条上做到了的那几条
func done_notes() -> Array[String]:
	var now := car()
	return notes.filter(func(n: String) -> bool: return HouseNotes.done(n, now, rule.cart))


## 能挑几次
func picks() -> int:
	return mini(done_notes().size(), rule.pick_rarity.size()) if loaded_enough() else 0


func picks_left() -> int:
	return maxi(0, picks() - picked)


## 第 [param at] 次（从 0 数）给挑的几件：只看种子，读档不重抽
func offer(at: int) -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	if at < 0 or at >= rule.pick_rarity.size():
		return out
	var rarity := rule.pick_rarity[at]
	var exclude: Array[StringName] = _run.economy.shop_exclude_tags if _run.economy != null else [] as Array[StringName]
	var pool := LanternRow.pool(_run.items, exclude, LanternRow.ANY, rarity, rarity)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:moving_pick:%d" % [_run.run_seed, at])
	while out.size() < rule.pick_choices and not pool.is_empty():
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out


## 挑第 [param i] 件，落在脚下。挑不了返回 null
func pick(i: int) -> ItemInstance:
	var from := offer(picked)
	if not tally or picks_left() == 0 or i < 0 or i >= from.size():
		return null
	var got := ItemInstance.create(from[i])
	if not _run.storage.admit(got):
		return null
	picked += 1
	return got


## 没上车的家当
func left_behind() -> Array[String]:
	var out: Array[String] = []
	for at: int in rooms:
		for inst: ItemInstance in (rooms[at] as GridInventory).items():
			out.append(HouseThings.key_of(inst))
	return out


## 送的那一件换成材料，落在脚下；[param key] 空 = 都不要
func take_gift(key: String) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if not tally or gifted or (key != "" and not left_behind().has(key)):
		return out
	gifted = true
	if key == "":
		return out
	var give := HouseThings.gift(key)
	var def := _run.items.get_def(give["id"])
	for i in int(give["count"]):
		var inst := ItemInstance.create(def)
		if _run.storage.admit(inst):
			out.append(inst)
	return out


## 装满了几排
func full_rows() -> int:
	var full := HouseNotes.taken(car())
	var n := 0
	for y in rule.cart.y:
		if range(rule.cart.x).all(func(x: int) -> bool: return full.has(Vector2i(x, y))):
			n += 1
	return n


func row_coins() -> int:
	return mini(rule.coins_max, full_rows() * rule.row_coins)


## 走的时候那一句
func last_line() -> String:
	return UiText.t("moving.gone_all" if loaded_enough() and done_notes().size() >= notes.size() else "moving.gone")
#endregion


#region 存档
func to_dict() -> Dictionary:
	if cart == null:
		return _stored
	var floors := {}
	for at: int in rooms:
		floors[str(at)] = _pack(rooms[at])
	return {"notes": notes.duplicate(), "cart": _pack(cart), "rooms": floors, "showing": showing, "tally": tally,
		"picked": picked, "gifted": gifted, "sighed": sighed}


func restore(d: Dictionary) -> void:
	_stored = d.duplicate(true)


static func _pack(board: GridInventory) -> Array:
	return board.items().map(func(i: ItemInstance) -> Array: return [HouseThings.key_of(i), i.origin.x, i.origin.y, i.rotation])


func _unpack() -> void:
	notes.assign(_stored.get("notes", []))
	cart = _board(rule.cart, _stored.get("cart", []))
	for at: String in _stored.get("rooms", {}):
		rooms[int(at)] = _board(rule.floor_size, _stored["rooms"][at])
	showing = bool(_stored.get("showing", false))
	tally = bool(_stored.get("tally", false))
	picked = int(_stored.get("picked", 0))
	gifted = bool(_stored.get("gifted", false))
	sighed = bool(_stored.get("sighed", false))


static func _board(size: Vector2i, rows: Array) -> GridInventory:
	var out := GridInventory.new(size, 0, false)
	for r: Array in rows:
		var def := HouseThings.def(String(r[0]))
		if def != null:
			out.place(ItemInstance.create(def), Vector2i(int(r[1]), int(r[2])), int(r[3]))
	return out
#endregion
