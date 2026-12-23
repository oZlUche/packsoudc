## COLLECTOR-07 收藏家【扩建展馆】【加开一列】【增设一排】：展示柜的宽、高各自可调（docs/plans/2026-12-19-collector-investment.md「藏品组合流」）。
##
## 先 [method plan] 看会动到什么，再 [method commit]。柜子尽量留在原处，伸到棋盘外才往回挪；柜里的东西一格不动。
## 被新柜子压到的包连同里面的东西、柜子缩小后悬空的展品（跨界的整件）都移到当前地面。
extends RefCounted

const Geometry := preload("res://core/inventory/case_geometry.gd")
const Expand := preload("res://core/inventory/gear_expand.gd")
const BASE := 6
const ANNEX := 7


static func box_of(run: RunState) -> ItemInstance:
	if run == null or run.character_id != &"collector" or run.board == null:
		return null
	return preload("res://core/run/role_rules.gd").bag(run, &"display_case")


static func _rank(run: RunState, key: String) -> int:
	return preload("res://core/run/role_rules.gd").rank(run, key)


## 牌开到多宽、多高（不超过当前棋盘）。改信暂停时回到 6×6
static func unlocked(run: RunState) -> Vector2i:
	var out := Vector2i(BASE, BASE)
	if _rank(run, "annex") > 0:
		out = Vector2i(ANNEX + _rank(run, "column"), ANNEX + _rank(run, "row"))
	return out.min(run.board.size)


## 这会儿最大能调到多少：暂停时已经扩出去的不强行收回，只是不能再扩
static func limit(run: RunState) -> Vector2i:
	return unlocked(run).max(Geometry.dims(box_of(run)))


## 「加开一列 / 增设一排」还有没有用：已开的上限还没到棋盘边
static func can_grow(run: RunState, tall: bool) -> bool:
	if box_of(run) == null:
		return false
	var cap := unlocked(run)
	return cap.y < run.board.size.y if tall else cap.x < run.board.size.x


## 能不能调（有东西可调）
static func adjustable(run: RunState) -> bool:
	return box_of(run) != null and limit(run) != Vector2i(BASE, BASE)


## 改成 [param size] 会怎样：{"drops": [uid], "origin", "size", "draft"}。不能改（没开到、动了扎根的东西、地上放不下）= 空
static func plan(run: RunState, size: Vector2i) -> Dictionary:
	var box := box_of(run)
	if box == null or size == Geometry.dims(box) or size.x < BASE or size.y < BASE:
		return {}
	var most := limit(run)
	if size.x > most.x or size.y > most.y:
		return {}
	var board := run.board
	var origin := box.origin.min(board.size - size).max(Vector2i.ZERO)
	var area := Rect2i(origin, size)
	for y in size.y:
		for x in size.x:
			if board.is_blocked(origin + Vector2i(x, y)):
				return {}
	var gone := {}
	for raw in board.bags():
		var bag := raw as ItemInstance
		if bag != box and bag.cells().any(func(c: Vector2i) -> bool: return area.has_point(bag.origin + c)):
			gone[bag.uid] = true
			for uid in board.contents_of(bag.uid):
				gone[uid] = true
	for raw in board.items():
		var inst := raw as ItemInstance
		if board.acts_as_bag(inst.def) or gone.has(inst.uid):
			continue
		for c in inst.cells():
			var p: Vector2i = inst.origin + c
			var under := board.bag_at(p)
			if not area.has_point(p) and (under == box.uid or gone.has(under)):
				gone[inst.uid] = true     # 脚下的格子没了：整件移走
				break
	var drops: Array = gone.keys()
	drops.sort()
	for uid in drops:
		if board.keeps(int(uid)) or run._merchant_owns(int(uid)):
			return {}
	if run.storage == null or not run.storage.room_for(drops.size()):
		return {}
	var draft := _draft(board, box, size, origin, drops)
	return {} if draft == null else {"drops": drops, "origin": origin, "size": size, "draft": draft}


## 在一份副本上摆好；任何一步摆不成就整件事作废
static func _draft(board: GridInventory, box: ItemInstance, size: Vector2i, origin: Vector2i, drops: Array) -> GridInventory:
	var draft := board.layout_copy()
	for bags_now in [false, true]:     # 先摘单件，再摘空出来的包
		for uid in drops:
			if board.acts_as_bag(board.get_item(int(uid)).def) == bags_now and draft.remove(int(uid)) == null:
				return null
	var payload := draft.detach_bag(box.uid)
	if payload.is_empty():
		return null
	var copy: ItemInstance = payload["bag"]
	if not Geometry.apply(copy, size) or not draft.place(copy, origin, 0):
		return null
	var stay: Array = (payload["contents"] as Array).duplicate()
	for s in payload["straddlers"]:
		stay.append(s["inst"])
	for raw in stay:
		var inst := raw as ItemInstance
		var home := board.get_item(inst.uid)
		if not draft.place(inst, home.origin, home.rotation):
			return null
	return draft


## 照 [method plan] 现算一遍再改（预览之后东西动过也不会错）。返回成没成
static func commit(run: RunState, size: Vector2i) -> bool:
	var p := plan(run, size)
	return Expand._commit_prepared(run.board, run.storage, box_of(run), p)
