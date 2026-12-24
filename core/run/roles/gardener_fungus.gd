## GARDENER-04 园丁的菌袋：【共生菌袋】怎么长、【寄生】哪只包、【菌丝】多攒一点（docs/plans/2026-12-18-gardener-cards.md）。
## 格子和进度记在包自己身上（[FungusBag]），这里只决定每走到一个新地方谁长、往哪长、为什么长不了
class_name GardenerFungus
extends RefCounted

const RoleRules := preload("res://core/run/role_rules.gd")
const BAG := &"gardener_fungus"
const BAG_CARD := &"card_gardener_fungus"
## 攒几点长一格
const NEED := 3
## 【菌丝】每级多一点的概率
const HYPHA_PCT := 20

## 前面那一格会怎样
const GROW := &"grow"
const HOST := &"host"
const BLOCKED := &"blocked"


## 拿到【共生菌袋】：一只 2×2 的菌袋落在脚下
static func give(run: RunState) -> ItemInstance:
	var def := run.items.get_def(BAG)
	if def == null:
		return null
	var inst := ItemInstance.create(def)
	FungusBag.seed_state(inst)
	GardenerSeeds.hand_over(run, inst)
	return inst


## 棋盘上的菌袋，按最靠上、再最靠左的那一格排
static func bags(board: GridInventory) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if board == null:
		return out
	for b: ItemInstance in board.bags():
		if FungusBag.is_fungus(b):
			out.append(b)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return first_cell(a) < first_cell(b))
	return out


## 最靠上、再最靠左的一格，写成 (y, x) 好直接比
static func first_cell(inst: ItemInstance) -> Vector2i:
	var best := Vector2i.MAX
	for c in inst.def.cells_rotated(inst.rotation):
		var at := Vector2i(inst.origin.y + c.y, inst.origin.x + c.x)
		if at < best:
			best = at
	return best


## 这件东西在这只包里占了几格
static func cells_in(board: GridInventory, bag: ItemInstance, it: ItemInstance) -> int:
	var n := 0
	for c in it.def.cells_rotated(it.rotation):
		if board.bag_at(it.origin + c) == bag.uid:
			n += 1
	return n


## 一件东西算哪只包的：占格最多的那只；一样多就归它最靠上、再最靠左那一格所在的
static func owner_of(board: GridInventory, it: ItemInstance) -> int:
	var room := {}
	for c in it.def.cells_rotated(it.rotation):
		var uid := board.bag_at(it.origin + c)
		room[uid] = int(room.get(uid, 0)) + 1
	var top := first_cell(it)
	var best := board.bag_at(Vector2i(top.y, top.x))
	for uid in room:
		if room[uid] > room[best]:
			best = uid
	return best


## 算作装在这只包里的东西
static func held(board: GridInventory, bag: ItemInstance) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for it: ItemInstance in board.items():
		if not board.acts_as_bag(it.def) and owner_of(board, it) == bag.uid:
			out.append(it)
	return out


## 袋里有没有完整作物或种子（没有就不长）
static func fed(run: RunState, bag: ItemInstance) -> bool:
	for it in held(run.board, bag):
		if GardenerSeeds.is_seed(it) or GardenerForage.is_crop(run.items, it.def.id):
			return true
	return false


## 前面那一格：`{"uid", "cell", "kind", "host"（要寄生的包，没有 = 0）, "why"（长不了的原因，文案键）}`
static func plan(run: RunState, bag: ItemInstance) -> Dictionary:
	var at := FungusBag.next_cell(bag)
	var out := {"uid": bag.uid, "cell": at, "kind": BLOCKED, "host": 0, "why": ""}
	if not run.board.in_bounds(at) or run.board.is_blocked(at):
		out["why"] = "fungus.why_edge"
		return out
	var other := run.board.get_item(run.board.bag_at(at))
	if other == null:
		if run.board.can_place_bag([Vector2i.ZERO] as Array[Vector2i], at):
			out["kind"] = GROW
		else:
			out["why"] = "fungus.why_pinned"
		return out
	out["host"] = other.uid
	out["why"] = host_why(run, other)
	if out["why"] == "":
		out["kind"] = HOST
	return out


## 这只包为什么不能寄生（空 = 能）
static func host_why(run: RunState, bag: ItemInstance) -> String:
	if FungusBag.is_fungus(bag):
		return "fungus.why_fungus"
	if RoleRules.rank(run, "parasite") <= 0:
		return "fungus.why_bag"
	if bag.is_pinned() or bag.is_loan() or bag.is_issued() or bag.state.has("role_loan") or bag.def.is_commission() or run._merchant_owns(bag.uid):
		return "fungus.why_own"
	return "" if BagFold.plain_def(bag.def) else "fungus.why_special"


## 徒步走到一个新地方：每只喂着的菌袋攒一点，攒够了长一格或寄生。
## 按开始时的袋子从上到下、从左到右结算，这一次新寄生的不算。返回发生了什么：[{"kind", "bag", "host"}]
static func visit(run: RunState, node: MapNode) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var hypha := RoleRules.rank(run, "hypha") * HYPHA_PCT
	var list := bags(run.board)
	for i in list.size():
		var bag := list[i]
		if not fed(run, bag):
			continue
		var n := FungusBag.progress(bag)
		if n < NEED:     # 攒够了却长不出去：等着，不再多攒
			n += 1
			if hypha > 0 and run.events._rng_for(node, "hypha:%d" % i).randi_range(1, 100) <= hypha:
				n += 1
		if n >= NEED:
			var p := plan(run, bag)
			if p["kind"] != BLOCKED:
				n -= NEED
				var host := run.board.get_item(int(p["host"]))
				if host != null:
					FungusBag.infect(run.board, host)
				else:
					FungusBag.grow(run.board, bag)
				out.append({"kind": p["kind"], "bag": bag, "host": host})
		FungusBag.set_progress(bag, n)
	return out


## 棋盘上要画的预览（改信、没喂的时候也画，好让玩家先摆）
static func plans(run: RunState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if run == null or run.character_id != GardenerForage.CHARACTER:
		return out
	for b in bags(run.board):
		out.append(plan(run, b))
	return out


## 悬浮窗：攒了多少、前面会怎样、为什么长不了
static func tip(run: RunState, bag: ItemInstance) -> String:
	if not FungusBag.is_fungus(bag) or run.board == null:
		return ""
	var lines := PackedStringArray()
	if FungusBag.is_host(bag):
		lines.append(UiText.t("fungus.host") % FungusBag.host_weight(bag))
	if run.board.get_item(bag.uid) != bag:
		return "\n".join(lines)
	var mod := GardenModule.of(run)
	if mod == null or not mod.growing():
		lines.append(UiText.t("fungus.still"))
	elif not fed(run, bag):
		lines.append(UiText.t("fungus.hungry") % [FungusBag.progress(bag), NEED])
	else:
		lines.append(UiText.t("fungus.progress") % [mini(NEED, FungusBag.progress(bag)), NEED])
	if GardenerSpore.on(run):
		lines.append_array(GardenerSpore.lines(run, bag))
	var p := plan(run, bag)
	var host := run.board.get_item(int(p["host"]))
	match p["kind"]:
		HOST:
			lines.append(UiText.t("fungus.to_host") % [Names.of_item(host), host.def.cell_count()])
		BLOCKED:
			lines.append(UiText.t(String(p["why"])) % Names.of_item(host) if host != null else UiText.t(String(p["why"])))
	return "\n".join(lines)


## 本趟结束：带走的包里，被寄生的都变回原样
static func revert_all(run: RunState, lists: Array) -> void:
	for list in lists:
		for inst: ItemInstance in list:
			FungusBag.revert(inst, run.items.get_def(inst.def.id))
