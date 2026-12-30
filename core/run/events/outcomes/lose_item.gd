## 后果：失去身上的道具（8-3）—— 献祭、被偷、交钥匙。挑法与 [ErodeDamageItem] 一样（[ItemPick]）：随机 / 最值钱 / 最不值钱，
## 再加「指定 id」；从棋盘、地上或两处拿；一次拿几件。没得拿就什么也不发生（条件层该先用 HasItem 挡住）
class_name LoseItem
extends EventOutcome

## 前三档与 [enum ItemPick.Mode] 对齐
enum Pick { RANDOM, MOST_VALUABLE, LEAST_VALUABLE, BY_ID, TOP_ROW }
enum Where { BOARD, STORAGE, BOTH }

@export var pick: Pick = Pick.BY_ID
## BY_ID 时拿哪个
@export var item: StringName = &""
@export var count: int = 1
@export var where: Where = Where.BOTH
## 包也在候选里？默认不：包没了里面的东西全散
@export var include_bags: bool = false
## MAP03-E：这些标签都得带（「自然」+「素材」）；空 = 不限
@export var tags: Array[StringName] = []
## MAP03-E：不是没了，是从棋盘掉到地上（还能捡回来）。只从棋盘拿
@export var to_ground: bool = false
## CHAIN-02：选项里讲明要交出去的那件（BY_ID）：锁着的、独一的也交
@export var even_kept: bool = false


func apply(ctx: EventContext) -> void:
	for i in maxi(0, count):
		var chosen := _choose(ctx)
		if chosen.is_empty():
			return
		var inst := chosen["inst"] as ItemInstance
		if to_ground:
			if ctx.storage == null or chosen["from"] == ctx.storage:
				return
			if (chosen["from"] as ItemContainer).remove(inst.uid) == null:
				return
			if ctx.storage.admit(inst):
				ctx.items_dropped.append(Names.of(inst.def))
			else:
				ctx.items_lost.append(Names.of(inst.def))     # 地上放不下（不该发生）：照实记丢了
			continue
		if preload("res://core/run/scavenger_bundle.gd").take_one(chosen["from"] as ItemContainer, inst.uid) != null:     # CHK-1225-150
			ctx.items_lost.append(Names.of(inst.def))


## 303（事件方案 §7 祭坛）：会拿走哪一件（最值钱 / 最不值钱 / 指定 id 是确定的；随机的不预告，返回 null）。选项文字的 `{lose_name}` 用它
func preview(ctx: EventContext) -> ItemInstance:
	if pick == Pick.RANDOM or pick == Pick.TOP_ROW:
		return null
	var chosen := _choose(ctx)
	return chosen.get("inst", null) as ItemInstance if not chosen.is_empty() else null


func _choose(ctx: EventContext) -> Dictionary:
	var cands: Array = []
	var from: int = Where.BOARD if to_ground else where
	if pick == Pick.TOP_ROW:
		cands = _top_row(ctx.containers(Where.BOARD))
	elif pick == Pick.BY_ID:
		for c in ctx.containers(from):
			for inst in (c as ItemContainer).items():
				if (inst as ItemInstance).def.id == item:
					cands.append({"inst": inst, "from": c})
	else:
		cands = ItemPick.candidates(ctx.containers(from), include_bags)
	# 事件方案 2026-11-11 §2.6：锁定的、独一的不拿（和 HasItem 的 takeable 同一批）
	cands = cands.filter(func(c: Dictionary) -> bool: return (even_kept or EventContext.takeable(c["inst"] as ItemInstance, include_bags)) and EventContext.has_tags((c["inst"] as ItemInstance).def, tags))
	if pick == Pick.TOP_ROW:
		cands = _topmost(cands)
	var mode: int = int(ItemPick.Mode.RANDOM) if pick == Pick.TOP_ROW else int(pick)
	return ItemPick.choose(cands, mode, ctx.rng)     # BY_ID 不在挑法里：取第一件


## MAP03-E：棋盘上的候选（带格子位置的才算）
static func _top_row(containers: Array) -> Array:
	var out: Array = []
	for c in containers:
		if c is GridInventory:
			for inst in (c as GridInventory).items():
				out.append({"inst": inst, "from": c})
	return out


## MAP03-E：只留占到最上面那一行的（物品任一格在那一行就算）；按 uid 排好，随机只掷一次
static func _topmost(cands: Array) -> Array:
	var top := 1 << 30
	var rows := {}
	for c in cands:
		var inst := c["inst"] as ItemInstance
		var row := 1 << 30
		for cell in inst.def.cells_rotated(inst.rotation):
			row = mini(row, inst.origin.y + (cell as Vector2i).y)
		rows[inst.uid] = row
		top = mini(top, row)
	var out := cands.filter(func(c: Dictionary) -> bool: return int(rows[(c["inst"] as ItemInstance).uid]) == top)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["inst"] as ItemInstance).uid < (b["inst"] as ItemInstance).uid)
	return out


func describe() -> String:
	var what: String = ["随机一件", "最值钱的一件", "最不值钱的一件", String(item), "最上面一行随机一件"][pick]
	var from: String = "棋盘上" if to_ground or pick == Pick.TOP_ROW else ["棋盘上", "地上", ""][where]
	return "%s%s%s%s" % ["掉到地上：" if to_ground else "失去", from, what, " ×%d" % count if count != 1 else ""]
