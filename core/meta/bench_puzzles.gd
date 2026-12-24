## PUZZLE-01 试阵台小题（docs/plans/2026-12-24-bench-puzzles.md）：一块固定的背包、几件固定的东西、一个固定的木桩、一个目标。
## 题目在 [constant PATH]，验证和找答案用 `tools/puzzle_check.gd`。东西都是样品，不碰仓库；打法只看题目，和玩家的科技、信仰、角色无关。
class_name BenchPuzzles
extends RefCounted

const PATH := "res://data/authoring/puzzles/bench_puzzles.json"
## 打倒木桩 / 撑住
const BEAT := "beat"
const HOLD := "hold"
const SEED := 20261224
## 样品的编号：自己这边的和木桩那边的各一段，和仓库、一局里的都撞不上
const UID := 1 << 28
const FOE_UID := (1 << 28) + 1000
## 打赢过任意一位核心首领以后才翻得开的组
const LATER: Array[String] = ["hold", "odd"]
## 做完、按标准件数做完
const DONE := 1
const NEAT := 2

static var _all: Array = []
static var _groups: Array = []


#region 题目
static func all() -> Array:
	_load()
	return _all


## 四组：{id, name, reward}
static func groups() -> Array:
	_load()
	return _groups


static func find(id: String) -> Dictionary:
	for p: Dictionary in all():
		if p["id"] == id:
			return p
	return {}


static func in_group(group: String) -> Array:
	return all().filter(func(p: Dictionary) -> bool: return p["group"] == group)


static func _load() -> void:
	if not _all.is_empty():
		return
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if raw is Dictionary:
		_all = raw["puzzles"]
		_groups = raw["groups"]


## 按现在的语言取一句
static func words(pair: Dictionary) -> String:
	return String(pair.get(UiText.lang, pair["zh"]))
#endregion


#region 摆
## 空的题目背包：题里写了包就铺好、钉住，没写就是整块能放
static func board_of(p: Dictionary, items: ItemDatabase) -> GridInventory:
	var bags: Array = p.get("bags", [])
	var board := GridInventory.new(_cell(p["board"]), 1, not bags.is_empty())
	for i in bags.size():
		var bag := _sample(items.get_def(StringName(bags[i]["id"])), UID + 500 + i)
		bag.set_pinned(true)
		board.place(bag, _cell(bags[i]["at"]), int(bags[i].get("rot", 0)))
	return board


## 这道题的样品，按题里的顺序；编号固定
static func samples(p: Dictionary, items: ItemDatabase) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for i in (p["items"] as Array).size():
		out.append(_sample(items.get_def(StringName(p["items"][i])), UID + i))
	return out


static func _sample(def: ItemDef, uid: int) -> ItemInstance:
	var mark := ItemInstance._next_uid
	var inst := ItemInstance.create(def)
	ItemInstance._next_uid = mark
	inst.uid = uid
	return inst


static func _cell(raw: Array) -> Vector2i:
	return Vector2i(int(raw[0]), int(raw[1]))


## 把 [param rows]（[{i: 第几件, at, rot}]）摆上空背包；认不出、放不下的跳过
static func laid(p: Dictionary, rows: Array, items: ItemDatabase) -> GridInventory:
	var board := board_of(p, items)
	var pool := samples(p, items)
	for row: Dictionary in rows:
		var i := int(row["i"])
		if i >= 0 and i < pool.size() and pool[i] != null and not board.has_item(pool[i].uid):
			board.place(pool[i], _cell(row["at"]), int(row.get("rot", 0)))
	return board


## 反过来：背包现在摆成什么样
static func rows_of(board: GridInventory) -> Array:
	var out: Array = []
	for inst: ItemInstance in board.items():
		if not inst.is_pinned():
			out.append({"i": inst.uid - UID, "at": [inst.origin.x, inst.origin.y], "rot": inst.rotation})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["i"] < b["i"])
	return out


static func used(board: GridInventory) -> int:
	return board.items().filter(func(i: ItemInstance) -> bool: return not i.is_pinned()).size()
#endregion


#region 打
static func foe_board(p: Dictionary, items: ItemDatabase) -> GridInventory:
	var foe: Dictionary = p["foe"]
	var mark := ItemInstance._next_uid
	ItemInstance._next_uid = FOE_UID
	var board := EnemyKit.board_of({"board": foe.get("board", [4, 4]), "items": foe.get("items", [])}, items)
	ItemInstance._next_uid = mark
	return board


## 一方的编译结果。食物吃了才算，放在包里不给东西，和出征时一样
static func spec_of(board: GridInventory, stats: Dictionary) -> CombatantSpec:
	var base := CombatantBaseline.new()
	base.base_stats = {"max_hp": float(stats["hp"]), "max_stamina": float(stats.get("stamina", 100.0)), "regen_stamina": float(stats.get("regen", 8.0))}
	# 小题里谁也不暴击：打不打得成只看摆法，不看运气
	var input := CompileInput.of(base, [StatModifier.make(BattleStats.CRIT_CHANCE, StatModifier.Mode.ADD, -1.0)] as Array[StatModifier])
	input.skip_tags = [FoodModule.TAG]
	return BattleCompiler.compile(board, input)


## 打一场：{ok, seconds, result, player, enemy}。[param seed_add] 只给验证脚本换种子用，正式的一直是同一场
static func fight(p: Dictionary, board: GridInventory, items: ItemDatabase, seed_add: int = 0) -> Dictionary:
	var me := spec_of(board, p["me"])
	var foe := spec_of(foe_board(p, items), p["foe"])
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + seed_add
	var r := BattleSim.run(me, foe, rng, float(p["seconds"]))
	var down := r.log.any(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DIED and e.side == 0)
	return {"ok": r.winner == 0 if p["goal"] == BEAT else not down, "seconds": r.duration_sec(), "result": r, "player": me, "enemy": foe}
#endregion
