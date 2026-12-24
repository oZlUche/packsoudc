## DAILY-01 今天的路、这周的路（docs/plans/2026-12-24-same-road.md）：同一天所有人走同一张图、带同一身东西。
## 这里只管规则：日期怎么变成种子、图和角色和装备怎么配、怎么算分、记录怎么存。出发和结算在 [RoadTrip]。
## 配图配装只看日期和内容，不看玩家解锁了什么，离线也一样。
class_name SameRoad
extends RefCounted

const DAY := &"day"
const WEEK := &"week"
const KINDS: Array[StringName] = [DAY, WEEK]
## 木牌上挂最近几次
const SHOWN := {DAY: 7, WEEK: 4}
const SCALES := {DAY: &"small", WEEK: &"large"}
const DIFFICULTY := &"normal"
const RULES := {DAY: 0, WEEK: 2}
## 头一次撤离给的钱；这周的路另给一件稀有
const GOLD := {DAY: 40, WEEK: 120}
const RARE := 2
## 这一身值多少钱（不算包和角色自己的东西）
const KIT_MIN := 90
const KIT_MAX := 120
## 一件最多值这么多：一把好武器占满钱，就只剩一种摆法了
const ONE_MAX := 60
const TRIES := 400
## 分数
const PER_ACTION := 5
const PER_VITALITY := 10
const BOSS_MULT := 1.5

## 装备从哪几类里配，按这个次序轮着拿；前 [constant CORE] 件（两件武器、一件防身的）一定有，
## 只有一把小刀的日子机器人十局出不来一局
const ROUND: Array[StringName] = [&"weapon", &"guard", &"weapon", &"remedy", &"trinket"]
const CORE := 3
const SKIP_TAGS: Array[StringName] = [&"material", &"valuable", &"treasure", &"run_only", &"commission", &"pet", &"ammo", &"ranged", &"faith"]
const BAG_CELLS := 6


#region 日期
## 本机的今天，写成 2026-12-24
static func today() -> String:
	return Time.get_date_string_from_system()


## 这一天属于哪个键：今天的路就是这一天，这周的路是这一周的星期一
static func key_of(kind: StringName, date: String) -> String:
	return back(date, posmod(int(Time.get_datetime_dict_from_datetime_string(date, true)["weekday"]) + 6, 7)) if kind == WEEK else date


## [param date] 往前数 [param days] 天
static func back(date: String, days: int) -> String:
	return Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(date) - days * 86400)


## 最近几次的键，新的在前
static func recent(kind: StringName, date: String) -> Array[String]:
	var out: Array[String] = []
	for i in int(SHOWN[kind]):
		out.append(back(key_of(kind, date), i * (7 if kind == WEEK else 1)))
	return out


static func seed_of(kind: StringName, key: String) -> int:
	return ("same_road/%s/%s" % [kind, key]).md5_text().left(8).hex_to_int()
#endregion


#region 这一趟带什么
## 这一趟：{kind, key, seed, chapter, scale, character, rules, bag, layout, rare}。同一个键在哪台机器上都一样。
## [param chapters]、[param characters] = 全部定义，主图和正式角色自己挑
static func plan(kind: StringName, key: String, chapters: Array[ChapterDef], characters: Array[CharacterDef], items: ItemDatabase) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_of(kind, key)
	var maps := chapters.filter(func(c: ChapterDef) -> bool: return c.main_role != &"")
	maps.sort_custom(_by_id)
	var who := characters.duplicate()
	who.sort_custom(_by_id)
	if maps.is_empty() or who.is_empty() or items == null:
		return {}
	var chapter: ChapterDef = _pick(maps, rng)
	who = who.filter(func(c: CharacterDef) -> bool: return chapter.allows_character(c.id))
	var character: CharacterDef = _pick(who, rng)
	var rules: Array[StringName] = []
	var left := BoardVow.ALL.duplicate()
	for i in int(RULES[kind]):
		rules.append(_pick(left, rng, true))
	var kit := _kit(character, items, rng)
	var rare: ItemDef = _pick(_pool(items, func(d: ItemDef) -> bool: return d.rarity == RARE and not d.is_bag), rng) if kind == WEEK else null
	return {"kind": kind, "key": key, "seed": seed_of(kind, key), "chapter": chapter.id, "scale": SCALES[kind], "character": character.id,
		"rules": rules, "bag": kit["bag"], "layout": kit["layout"], "rare": rare.id if rare != null else &""}


## 从哪个出生点进：离不要钱的撤离点最好走的那个（一处战斗按多绕 [constant FIGHT_COST] 步算），一样好就看种子
const FIGHT_COST := 4


static func spawn(graph: MapGraph, p_seed: int) -> int:
	if graph == null or graph.entry_ids.is_empty():
		return -1
	var near: Array[int] = []
	var least := INF
	for id in graph.entry_ids:
		var far := _way_out(graph, id)
		if far < least:
			least = far
			near.clear()
		if far == least:
			near.append(id)
	return near[p_seed % near.size()]


static func _way_out(graph: MapGraph, from: int) -> float:
	var cost := {from: 0.0}
	var open: Array[int] = [from]
	while not open.is_empty():
		open.sort_custom(func(a: int, b: int) -> bool: return [cost[a], a] < [cost[b], b])
		var here: int = open.pop_front()
		var n := graph.get_node(here)
		if n.type == &"extract" and int(n.content.get("fee", 0)) == 0:
			return cost[here]
		for next: int in graph.neighbors(here):
			var step := 1.0 + (FIGHT_COST if graph.get_node(next).type in [&"battle", &"elite", &"core"] else 0)
			if not cost.has(next) or cost[here] + step < cost[next]:
				cost[next] = cost[here] + step
				if not open.has(next):
					open.append(next)
	return INF


static func _by_id(a: Resource, b: Resource) -> bool:
	return String(a.get("id")) < String(b.get("id"))


static func _pick(list: Array, rng: RandomNumberGenerator, take := false) -> Variant:
	if list.is_empty():
		return null
	var at := rng.randi_range(0, list.size() - 1)
	return list.pop_at(at) if take else list[at]


## 能配的东西：在正式的随机来源里的，成就锁没锁都算（谁来配都一样）
static func _pool(items: ItemDatabase, fits: Callable) -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	var ids := items.ids(true)
	Ids.sort(ids)
	for id: StringName in ids:
		var d := items.get_def(id)
		if d.is_no_random_source() or d.is_unique() or d.is_lesser() or d.is_ticket() or SKIP_TAGS.any(func(t: StringName) -> bool: return d.has_tag(t)):
			continue
		if ItemValue.of(d) > 0 and fits.call(d):
			out.append(d)
	return out


## 一只什么都装得下的包，加一身 [constant KIT_MIN]～[constant KIT_MAX] 金的东西，摆好了的
static func _kit(character: CharacterDef, items: ItemDatabase, rng: RandomNumberGenerator) -> Dictionary:
	var bags := _pool(items, func(d: ItemDef) -> bool: return d.is_bag and d.rarity <= RARE and d.bag_accept_tags.is_empty() and d.cell_count() >= BAG_CELLS)
	var pools := {}
	for group in ROUND:
		pools[group] = _pool(items, func(d: ItemDef) -> bool: return not d.is_bag and d.rarity <= RARE and ItemValue.of(d) <= ONE_MAX and _in(d, group))
	for i in TRIES:
		var bag: ItemDef = _pick(bags, rng)
		var board := board_for(character, items)
		if not _put_bag(board, bag):
			continue
		var worth := 0
		var got := {}
		var n := 0
		while worth < KIT_MIN and n < ROUND.size() * 3:
			var d: ItemDef = _pick(pools[ROUND[n % ROUND.size()]], rng)
			n += 1
			if d == null or got.has(d.id) or worth + ItemValue.of(d) > KIT_MAX or not board.try_add(ItemInstance.create(d), true):
				if n <= CORE:
					break     # 放不下就整身重来
				continue
			got[d.id] = true
			worth += ItemValue.of(d)
		if worth >= KIT_MIN and got.size() >= CORE:
			return {"bag": bag.id, "layout": RunState.layout_of(board)}
	return {"bag": &"", "layout": []}


static func _in(d: ItemDef, group: StringName) -> bool:
	return d.has_tag(&"armor") or d.has_tag(&"shield") if group == &"guard" else d.has_tag(group)


## 这个角色空着手的棋盘：缺格、随身之物、借来的东西都在
static func board_for(character: CharacterDef, items: ItemDatabase) -> GridInventory:
	var board := GridInventory.new(character.board_size, 0, true)
	character.shape_board(board, items)
	return board


static func _dims(def: ItemDef, rot: int) -> Vector2i:
	var out := Vector2i.ZERO
	for c in def.cells_rotated(rot):
		out = out.max(c + Vector2i.ONE)
	return out


## 包放在最靠中间的空处
static func _put_bag(board: GridInventory, bag: ItemDef) -> bool:
	var spots: Array[Vector3i] = []
	for rot in 2:
		var dims := _dims(bag, rot)
		for y in board.size.y - dims.y + 1:
			for x in board.size.x - dims.x + 1:
				spots.append(Vector3i(x, y, rot))
	var mid := Vector2(board.size) * 0.5
	var off := func(s: Vector3i) -> float: return (Vector2(s.x, s.y) + Vector2(_dims(bag, s.z)) * 0.5).distance_squared_to(mid)
	spots.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return [off.call(a), a.z, a.y, a.x] < [off.call(b), b.z, b.y, b.x])
	var inst := ItemInstance.create(bag)
	return spots.any(func(s: Vector3i) -> bool: return board.place(inst, Vector2i(s.x, s.y), s.z))
#endregion


#region 算分
## 撤离成功才有分：{total, value, clock, vitality, boss}
static func score(result: RunResult, clock_left: int, vitality_left: int) -> Dictionary:
	if result == null or not result.is_extracted():
		return {"total": 0, "value": 0, "clock": 0, "vitality": 0, "boss": false}
	var clock := maxi(0, clock_left) * PER_ACTION
	var body := maxi(0, vitality_left) * PER_VITALITY
	var boss := result.boss_won > 0
	return {"total": roundi((result.value + clock + body) * (BOSS_MULT if boss else 1.0)), "value": result.value, "clock": clock, "vitality": body, "boss": boss}
#endregion


#region 记录（[member MetaState.roads]，没走成过就是空的，不进存档）
## 自己这一天 / 这一周最好的一次；没撤离过是空的
static func best(meta: MetaState, kind: StringName, key: String) -> Dictionary:
	var rows: Dictionary = meta.roads.get(String(kind), {}) if meta != null else {}
	return rows.get(key, {})


## 头一次撤离的那份领过没有
static func paid(meta: MetaState, kind: StringName, key: String) -> bool:
	return meta != null and (meta.roads.get("paid", []) as Array).has(paid_key(kind, key))


static func paid_key(kind: StringName, key: String) -> String:
	return "%s:%s" % [kind, key]


## 记一次撤离：更好才盖掉旧的，太久以前的不留。返回是不是头一次
static func record(meta: MetaState, kind: StringName, key: String, row: Dictionary) -> bool:
	var rows: Dictionary = meta.roads.get_or_add(String(kind), {})
	if int(row["total"]) > int((rows.get(key, {}) as Dictionary).get("total", -1)):
		rows[key] = row
	var keys := rows.keys()
	keys.sort()
	for old: String in keys.slice(0, maxi(0, keys.size() - int(SHOWN[kind]))):
		rows.erase(old)
	if paid(meta, kind, key):
		return false
	(meta.roads.get_or_add("paid", []) as Array).append(paid_key(kind, key))
	return true


static func read(raw: Variant) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	for kind in KINDS:
		var rows: Variant = (raw as Dictionary).get(String(kind))
		if rows is Dictionary and not (rows as Dictionary).is_empty():
			out[String(kind)] = (rows as Dictionary).duplicate(true)
	if (raw as Dictionary).get("paid") is Array:
		out["paid"] = ((raw as Dictionary)["paid"] as Array).map(func(v: Variant) -> String: return String(v))
	return out


## 那一刻的背包，只记是什么、摆在哪（随身的、借来的也在）；包在前
static func snapshot(board: GridInventory) -> Array:
	var under: Array = board.items().filter(func(i: ItemInstance) -> bool: return i.def.is_bag)
	under.append_array(board.items().filter(func(i: ItemInstance) -> bool: return not i.def.is_bag))
	return under.map(func(i: ItemInstance) -> Dictionary:
		var out := {"id": String(i.def.id), "origin": [i.origin.x, i.origin.y], "rot": i.rotation}
		if i.state.has(BoardStack.KEY):
			out["top"] = true
		return out)


## 照记录摆回来看（[param row] = 一次的记录）
static func board_of(row: Dictionary, items: ItemDatabase) -> GridInventory:
	var size: Array = row.get("size", [1, 1])
	var board := GridInventory.new(Vector2i(maxi(1, int(size[0])), maxi(1, int(size[1]))), 0, true)
	board.loose_cells = true
	RunState.place_layout(board, row.get("bag", []), items)
	return board


## 出发那一刻的背包
static func start_board(trip: Dictionary, character: CharacterDef, items: ItemDatabase) -> GridInventory:
	var board := board_for(character, items)
	RunState.place_layout(board, trip["layout"], items)
	return board


## 能复制的一行：哪天、几分、几步，下面用方块拼出背包（一件一种颜色，包里的空格是白的，包外不画）
static func share_text(kind: StringName, key: String, row: Dictionary, items: ItemDatabase) -> String:
	var head := UiText.t("road.share") % [UiText.t("road.name_" + String(kind)), key, int(row.get("total", 0)), int(row.get("steps", 0))]
	return head + "\n" + "\n".join(blocks(row, items))


## 方块的字码：红蓝绿黄紫橙棕、包里的空格、包外（只出现在复制出去的字里，游戏字体不收）
const COLORS: Array[int] = [0x1F7E5, 0x1F7E6, 0x1F7E9, 0x1F7E8, 0x1F7EA, 0x1F7E7, 0x1F7EB]
const ROOM := 0x2B1C
const OUTSIDE := 0x2B1B


static func blocks(row: Dictionary, items: ItemDatabase) -> PackedStringArray:
	var size: Array = row.get("size", [0, 0])
	var cells := {}
	var n := 0
	for r: Dictionary in row.get("bag", []):
		var d := items.get_def(StringName(String(r.get("id", ""))))
		if d == null:
			continue
		for c: Vector2i in d.cells_rotated(int(r["rot"])):
			var at := c + Vector2i(int(r["origin"][0]), int(r["origin"][1]))
			if d.is_bag:
				cells[at] = cells.get(at, ROOM)
			else:
				cells[at] = COLORS[n % COLORS.size()]
		n += 0 if d.is_bag else 1
	var out := PackedStringArray()
	for y in int(size[1]):
		var line := ""
		for x in int(size[0]):
			line += char(int(cells.get(Vector2i(x, y), OUTSIDE)))
		out.append(line)
	return out
#endregion
