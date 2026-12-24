## GARDENER-03 园丁的十二张牌（docs/plans/2026-12-18-gardener-cards.md 06M05、06M06、06M08、06P01–06P09）。
##
## 摆法只在 [method view] 里算一次：哪几件作物连成一丛、哪几件被围住、每把武器嫁接到什么。棋盘带着入口
## （[member GridInventory.garden]），相邻判定、负重、悬浮窗和背包高亮都读同一份，试摆的副本也跟着算。
## - 质变（只给无信者）：【嫁接】武器轮流触发挨着的作物（结算在 [GardenerBattle]）；
##   【连根】贴着同一丛作物的道具互相算相邻；【篱笆】围住的道具不计负重
## - 基础（什么信仰都能拿）：轻装采收、顺手采摘、辨草、细嚼慢咽、饭后赶路、配菜、荆棘、疏枝、百草识
## 跟这一局走的数记在 [member RunState.gardener]：`ate` 饭后赶路攒了几件、`back` 返还过几点倒计时、`chew` 下一战的开场护甲、`seen` 搜到过的作物
class_name GardenerCards
extends RefCounted

const RoleRules := preload("res://core/run/role_rules.gd")
const CHARACTER := &"gardener"
const PREFIX := "card_gardener_"

const LIGHT_PCT: Array[int] = [0, 10, 20, 30, 40]
const PLUCK_PCT: Array[int] = [0, 15, 30, 45]
const HERBS_PCT: Array[int] = [0, 50, 100, 150]
const CHEW_PCT: Array[int] = [0, 3, 6, 9]
const STROLL_NEED: Array[int] = [0, 4, 3, 2]
const SIDES_PCT: Array[int] = [0, 6, 12, 18]
const SIDES_HIT: Array[int] = [0, 10, 20, 30]
const SIDES_MAX := 3
const THORN_PCT: Array[int] = [0, 25, 50, 75]
const PRUNE_PCT: Array[int] = [0, 15, 30, 45]
const BOTANY_PCT: Array[int] = [0, 10, 20, 30]
## 一次搜索的基础经验（和打赢一场普通战斗一样）。搜索本身不给经验，只有【百草识】按它算
const SEARCH_XP := 10.0

const DIRS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const AROUND: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0),
	Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]
const MEMO_MAX := 16

static var _memo: Dictionary = {}


static func active(run: RunState) -> bool:
	return run != null and run.character_id == CHARACTER


static func rank(run: RunState, key: String) -> int:
	return RoleRules.rank(run, key) if active(run) else 0


## 表里第几级的数（多拿的按最后一级）
static func _at(table: Array[int], level: int) -> int:
	return table[clampi(level, 0, table.size() - 1)]


## 这件是不是完整的可播种作物；返回作物 id（不是 = 空）
static func crop_of(def: ItemDef) -> StringName:
	if def == null or def.is_unique() or def.is_bullion():
		return &""
	return Nursery.crop_for_seed(def)


## 读档
static func read(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for key in ["ate", "back", "chew"]:
			if (raw as Dictionary).has(key):
				out[key] = maxi(0, int(raw[key]))
		if raw.get("seen") is Dictionary:
			out["seen"] = (raw["seen"] as Dictionary).duplicate()
	return out


#region 摆法
## 给棋盘接上入口（开局、读档后）
static func attach(run: RunState) -> void:
	if not active(run) or run.board == null:
		return
	var ref: WeakRef = weakref(run)
	run.board.garden = func(board: GridInventory) -> Dictionary:
		var owner := ref.get_ref() as RunState
		return view(owner, board) if owner != null else {}


## 这块棋盘现在的摆法（没拿相关的牌 = 空）：
## `crops` {uid: 作物}、`clusters` [[uid…]]（两件以上才算一丛）、`touch` 每一丛外面贴着的道具、`peers` {uid: 因连根算相邻的 uid}、
## `exempt` {不计负重的 uid: true}、`graft` {武器 uid: [{id, group}…]}、`light` 作物减重百分数
static func view(run: RunState, board: GridInventory) -> Dictionary:
	if board == null or not board.requires_bag:
		return {}
	var graft := rank(run, "graft") > 0
	var weave := rank(run, "weave") > 0
	var fence := rank(run, "fence") > 0
	var light := _at(LIGHT_PCT, rank(run, "light"))
	if not (graft or weave or fence or light > 0):
		return {}
	var key := hash([board.layout_key(), graft, weave, fence, light])
	if _memo.has(key):
		return _memo[key]
	var out := layout(board, graft, weave, fence, light)
	if _memo.size() >= MEMO_MAX:
		_memo.clear()
	_memo[key] = out
	return out


## [method view] 的本体，不看拿了什么牌
static func layout(board: GridInventory, graft: bool, weave: bool, fence: bool, light: int = 0) -> Dictionary:
	var crops := {}     # uid → 作物（不参战的也算：围墙和重量不管参不参战）
	for it: ItemInstance in board.items():
		var crop := crop_of(it.def)
		if crop != &"":
			crops[it.uid] = crop
	var out := {"crops": crops, "clusters": [], "touch": [], "peers": {}, "exempt": {}, "graft": {}, "light": light}
	if crops.is_empty():
		return out
	if weave:
		_weave(board, crops, out)
	if fence:
		out["exempt"] = fenced(board, crops)
	if graft:
		_graft(board, crops, out)
	return out


static func _live(board: GridInventory, uid: int) -> bool:
	return not board.get_item(uid).is_benched()


## 和这几件有边相贴的道具（不含它们自己），升序
static func _touching(board: GridInventory, uids: Array) -> Array[int]:
	var out: Array[int] = []
	for uid: int in uids:
		for near in RuleBreakers.touching(board, board.get_item(uid)):
			if not uids.has(near) and not out.has(near):
				out.append(near)
	out.sort()
	return out


## 【连根】：正交相连的两件以上作物是一丛；贴着同一丛的道具彼此算相邻，不经过道具再接下一丛
static func _weave(board: GridInventory, crops: Dictionary, out: Dictionary) -> void:
	var done := {}
	var uids := crops.keys()
	uids.sort()
	for first: int in uids:
		if done.has(first) or not _live(board, first):
			continue
		done[first] = true
		var cluster: Array[int] = [first]
		var i := 0
		while i < cluster.size():
			for near in RuleBreakers.touching(board, board.get_item(cluster[i])):
				if crops.has(near) and not done.has(near) and _live(board, near):
					done[near] = true
					cluster.append(near)
			i += 1
		if cluster.size() < 2:
			continue
		cluster.sort()
		var touch := _touching(board, cluster)
		(out["clusters"] as Array).append(cluster)
		(out["touch"] as Array).append(touch)
		var peers: Dictionary = out["peers"]
		for a in touch:
			for b in touch:
				if a != b and not (peers.get_or_add(a, []) as Array).has(b):
					(peers[a] as Array).append(b)


## 【嫁接】：每把武器按作物最上、再最左的占格排，同品种只留第一件；有【连根】时读贴着的整丛
static func _graft(board: GridInventory, crops: Dictionary, out: Dictionary) -> void:
	for it: ItemInstance in board.items():
		if not it.def.has_tag(&"weapon") or it.is_benched():
			continue
		var found: Array[int] = []
		for uid in RuleBreakers.touching(board, it) + RuleBreakers.mirror_peers(board, it.uid):
			if crops.has(uid) and _live(board, uid) and not found.has(uid):
				found.append(uid)
		for cluster: Array in out["clusters"]:
			if cluster.any(func(u: int) -> bool: return found.has(u)):
				for uid: int in cluster:
					if not found.has(uid):
						found.append(uid)
		if found.is_empty():
			continue
		found.sort_custom(func(a: int, b: int) -> bool:
			var ca := _corner(board.get_item(a))
			var cb := _corner(board.get_item(b))
			return ca.y < cb.y or (ca.y == cb.y and ca.x < cb.x))
		var row: Array = []
		var seen := {}
		for uid in found:
			var crop: StringName = crops[uid]
			if not seen.has(crop):
				seen[crop] = true
				row.append({"id": String(board.get_item(uid).def.id), "group": String(Nursery.group_of(crop))})
		out["graft"][it.uid] = row


## 最上、再最左的占格
static func _corner(it: ItemInstance) -> Vector2i:
	var best := Vector2i(1 << 20, 1 << 20)
	for c in it.cells():
		var p := it.origin + c
		if p.y < best.y or (p.y == best.y and p.x < best.x):
			best = p
	return best


## 【篱笆】：先看作物自己围出来的，再逐条边试着封口（一次只借一条边）。返回 {uid: true}
static func fenced(board: GridInventory, crops: Dictionary) -> Dictionary:
	var walls := {}
	for uid: int in crops:
		var it := board.get_item(uid)
		for c in it.cells():
			walls[it.origin + c] = true
	var out := {}
	_collect(board, crops, walls, {}, out)
	for seal: Dictionary in _seals(board, walls):
		_collect(board, crops, walls, seal, out)
	return out


## 能借的边：棋盘四边和每只包的四边，按连续直边逐段看；一段上最外面的两格作物之间至少隔一格才封得住。
## 每条 `{"d": 朝外的方向, "at": 这一行 / 列, "from", "to"}`
static func _seals(board: GridInventory, walls: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var regions: Array[Dictionary] = [{}]
	for y in board.size.y:
		for x in board.size.x:
			regions[0][Vector2i(x, y)] = true
	for bag: ItemInstance in board.bags():
		var cells := {}
		for c in bag.cells():
			cells[bag.origin + c] = true
		regions.append(cells)
	for region in regions:
		for d in DIRS:
			var lines := {}     # 行 / 列 → 这条边上的格（按沿边的坐标）
			for c: Vector2i in region:
				if region.has(c + d):
					continue
				(lines.get_or_add(c.y if d.x == 0 else c.x, []) as Array).append(c.x if d.x == 0 else c.y)
			for at: int in lines:
				var along: Array = lines[at]
				along.sort()
				var start := 0
				for i in along.size():
					if i + 1 < along.size() and int(along[i + 1]) == int(along[i]) + 1:
						continue
					var posts := along.slice(start, i + 1).filter(func(p: int) -> bool:
						return walls.has(Vector2i(p, at) if d.x == 0 else Vector2i(at, p)))
					start = i + 1
					if posts.size() >= 2 and int(posts[-1]) - int(posts[0]) >= posts.size():
						var seal := {"d": d, "at": at, "from": int(posts[0]), "to": int(posts[-1])}
						if not out.has(seal):
							out.append(seal)
	return out


## 从 [param a] 到 [param b] 这一步（相邻或斜角）是不是被封口挡住
static func _sealed(seal: Dictionary, a: Vector2i, b: Vector2i) -> bool:
	if seal.is_empty():
		return false
	var d: Vector2i = seal["d"]
	var across := Vector2i(a.y, b.y) if d.x == 0 else Vector2i(a.x, b.x)
	var along := Vector2i(a.x, b.x) if d.x == 0 else Vector2i(a.y, b.y)
	var inner := int(seal["at"])
	var outer := inner + d.x + d.y
	if not ((across.x == inner and across.y == outer) or (across.x == outer and across.y == inner)):
		return false
	return mini(along.x, along.y) >= int(seal["from"]) and maxi(along.x, along.y) <= int(seal["to"])


## 从棋盘外往里漫（八个方向，作物和封口挡路），漫不到的就是围住的。借边时只认这条边里侧的
static func _collect(board: GridInventory, crops: Dictionary, walls: Dictionary, seal: Dictionary, out: Dictionary) -> void:
	var reached := {Vector2i(-1, -1): true}
	var queue: Array[Vector2i] = [Vector2i(-1, -1)]
	var i := 0
	while i < queue.size():
		var at := queue[i]
		i += 1
		for d in AROUND:
			var to := at + d
			if to.x < -1 or to.y < -1 or to.x > board.size.x or to.y > board.size.y or reached.has(to) or walls.has(to) or _sealed(seal, at, to):
				continue
			reached[to] = true
			queue.append(to)
	for it: ItemInstance in board.items():
		if out.has(it.uid) or board.acts_as_bag(it.def):
			continue
		var wall := crops.has(it.uid)
		var shut := true
		for c in it.cells():
			var p := it.origin + c
			if not _inside(seal, p):
				shut = false
			elif not wall:
				shut = not reached.has(p)
			else:     # 当围墙的作物照样计重：八个方向碰得到外面（借来的那条边外也算）就不算围在里头
				shut = not AROUND.any(func(d: Vector2i) -> bool: return reached.has(p + d))
			if not shut:
				break
		if shut:
			out[it.uid] = true


static func _inside(seal: Dictionary, p: Vector2i) -> bool:
	if seal.is_empty():
		return true
	var d: Vector2i = seal["d"]
	return p.x * d.x + p.y * d.y <= int(seal["at"]) * (d.x + d.y)
#endregion


#region 负重
## 一件减多少重（[param full] = 没减之前的）：围住的全免，作物按【轻装采收】
static func _cut(seen: Dictionary, uid: int, full: float) -> float:
	if (seen.get("exempt", {}) as Dictionary).has(uid):
		return full
	if (seen.get("crops", {}) as Dictionary).has(uid):
		return full * int(seen.get("light", 0)) / 100.0
	return 0.0


## 一共减多少。和搬货器具照顾同一件时只取多的那份（器具那份由 [HaulRelief] 减，这里只补差）
static func weight_relief(board: GridInventory, rules: Array) -> int:
	var seen := board.garden_view()
	if seen.is_empty():
		return 0
	var cuts := HaulRelief.cuts(board)
	var sum := 0.0
	for it: ItemInstance in board.items():
		var mine := _cut(seen, it.uid, ItemWeight.of_in(it, board) * ItemWeight._scale_factor(it.def, rules))
		if mine > 0.0:
			sum += maxf(0.0, mine - int((cuts.get(it.uid, {}) as Dictionary).get("cut", 0)))
	return roundi(sum)


## 悬浮窗脚注：这一件现在算多重
static func shown_weight(inst: ItemInstance, board: ItemContainer, rules: Array) -> int:
	var full := ItemWeight.of_in_scaled(inst, board, rules)
	var cut := float(HaulRelief.cut_of(board, inst.uid).get("cut", 0)) if board != null else 0.0
	if board is GridInventory:
		cut = maxf(cut, _cut((board as GridInventory).garden_view(), inst.uid, full))
	return maxi(0, roundi(full - cut))
#endregion


#region 战斗
static func compile(run: RunState, spec: CombatantSpec) -> void:
	if not active(run) or run.board == null:
		return
	var chew := int(run.gardener.get("chew", 0))
	if chew > 0:
		spec.baseline.ensure(BattleStats.MAX_ARMOR).base += roundi(spec.max_hp * chew / 100.0)
	var me := GardenerBattle.of(spec)
	var rows: Dictionary = run.board.garden_view().get("graft", {})
	for uid: int in rows:
		if spec.item_of(uid) != null:
			me.graft[uid] = (rows[uid] as Array).duplicate(true)
	var prune := _at(PRUNE_PCT, rank(run, "prune"))
	var thorn := _at(THORN_PCT, rank(run, "thorn"))
	var sides := _at(SIDES_PCT, rank(run, "sides"))
	var fruits := {}
	for it: ItemInstance in run.board.items():
		if crop_of(it.def) == &"":
			continue
		if thorn > 0:
			me.thorn = thorn
		if it.is_benched():
			continue
		if FoodModule.is_fruit(it.def):
			fruits[it.def.id] = true
		if prune > 0:
			for near in RuleBreakers.touching(run.board, it):
				if run.board.get_item(near).def.has_tag(&"weapon") and spec.item_of(near) != null:
					me.prune[near] = prune
	if sides > 0 and not fruits.is_empty():
		var less := sides * mini(SIDES_MAX, fruits.size())
		var hit := DamageAmp.make(&"card_gardener_sides", _at(SIDES_HIT, rank(run, "sides")) * mini(SIDES_MAX, fruits.size()), DamageAmp.When.ALWAYS, DamageAmp.At.CONFIRMED)
		hit.tag = &"weapon"
		hit.auto_only = true
		hit.once = true
		hit.shared = true
		spec.amps.append(hit)
		spec.first_cost_pct = 100 - roundi((100 - spec.first_cost_pct) * (100 - less) / 100.0)


## 真的开打：【细嚼慢咽】的护甲用掉了
static func consume(run: RunState) -> void:
	run.gardener.erase("chew")
#endregion


#region 进食
## 实际吃下 [param n] 件（生吃、篝火边的一餐、当场端来的都算）。返回返还了几点倒计时
static func on_eat(run: RunState, n: int = 1) -> int:
	if not active(run) or n <= 0:
		return 0
	var chew := _at(CHEW_PCT, rank(run, "chew"))
	if chew > int(run.gardener.get("chew", 0)):
		run.gardener["chew"] = chew
	var need := _at(STROLL_NEED, rank(run, "stroll"))
	if need <= 0:
		return 0
	var back := 0
	var ate := int(run.gardener.get("ate", 0)) + n
	var cd := CountdownModule.of(run)
	if ate >= need and cd != null and not cd.paused and cd.has_countdown() and cd.spent() > 0:
		ate -= need
		back = 1
		run.gardener["back"] = refund(run) + 1
	run.gardener["ate"] = ate
	return back


## 【饭后赶路】一共拨回来几点（[method CountdownModule.net_spent_at] 减去它）
static func refund(run: RunState) -> int:
	return int(run.gardener.get("back", 0)) if run != null else 0
#endregion


#region 搜索
## 【辨草】：包里没有的品种权重提高，再按原来的作物合计归一（每个稀有度各归各的），搜到作物的机会不变
static func adjust(run: RunState, ids: Array[StringName], weights: Array[float]) -> void:
	var more := _at(HERBS_PCT, rank(run, "herbs"))
	if more <= 0 or run.board == null:
		return
	var carried := {}
	for it: ItemInstance in run.board.items():
		carried[crop_of(it.def)] = true
	var before := {}
	var after := {}
	var tiers := {}
	for i in ids.size():
		var def := run.items.get_def(ids[i])
		var crop := crop_of(def)
		if crop == &"":
			continue
		tiers[i] = def.rarity
		before[def.rarity] = float(before.get(def.rarity, 0.0)) + weights[i]
		if not carried.has(crop):
			weights[i] *= 1.0 + more / 100.0
		after[def.rarity] = float(after.get(def.rarity, 0.0)) + weights[i]
	for i: int in tiers:
		if after[tiers[i]] > 0.0:
			weights[i] *= float(before[tiers[i]]) / float(after[tiers[i]])


## 一次成功的普通搜索之后（[param forage] = 就地取材的结果）：先【顺手采摘】，再按整批记【百草识】
static func after_search(session: SearchSession, run: RunState, result: Dictionary, forage: Dictionary) -> void:
	if not active(run) or session == null or session.detached or session.node == null or session.kind != SearchSession.KIND_SEARCH \
			or not (result.get("encounter", {}) as Dictionary).is_empty():
		return
	if String(forage.get("status", "")) in [GardenerForage.NATURAL, GardenerForage.GRANTED, GardenerForage.EMPTY_POOL]:
		_pluck(session, run, result)
	var fresh := 0
	var seen: Dictionary = run.gardener.get("seen", {})
	for it in session.last_new:
		var crop := String(crop_of(it.def))
		if crop != "" and not seen.has(crop):
			seen[crop] = true
			fresh += 1
	if fresh == 0:
		return
	run.gardener["seen"] = seen
	var pct := _at(BOTANY_PCT, rank(run, "botany"))
	var lv := LevelModule.of(run)
	if pct > 0 and lv != null:
		lv.gain(SEARCH_XP * pct / 100.0 * fresh, &"gardener_botany")


static func _pluck(session: SearchSession, run: RunState, result: Dictionary) -> void:
	var pct := _at(PLUCK_PCT, rank(run, "pluck"))
	if pct <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.run_seed, session.node.id, session.node.content_seed, "gardener_pluck"])
	if rng.randf() * 100.0 >= pct:
		return
	var fruit := func(id: StringName) -> bool: return FoodModule.is_fruit(session.items.get_def(id))
	var pool := GardenerForage.local_pool(session.rules, session.items, session.extra_ids).filter(fruit)
	if pool.is_empty():
		pool = GardenerForage.legal(session.items).filter(fruit)
	if not pool.is_empty():
		GardenerForage.put(session, pool[rng.randi_range(0, pool.size() - 1)], result)
#endregion


#region 文字
## 选牌页：这张牌现在的进度（空 = 不写）
static func now_text(run: RunState, card_id: StringName) -> String:
	if card_id == &"card_gardener_stroll" and rank(run, "stroll") > 0:
		return UiText.t("gardener.now_stroll") % int(run.gardener.get("ate", 0))
	return ""


## 悬浮窗：武器嫁接了什么，按出手的先后
static func tip_lines(inst: ItemInstance, board: ItemContainer, items: ItemDatabase = null) -> Array[String]:
	var out: Array[String] = []
	var grid := board as GridInventory
	if inst == null or grid == null or not grid.has_item(inst.uid):
		return out
	var row: Array = (grid.garden_view().get("graft", {}) as Dictionary).get(inst.uid, [])
	if row.is_empty():
		return out
	var names: Array[String] = []
	for e: Dictionary in row:
		names.append(UiText.t("gardener.graft_%s" % e["group"]) % _crop_name(grid, String(e["id"]), items))
	out.append("[color=@grant]%s[/color]" % (UiText.t("gardener.graft") % UiText.t("gardener.graft_next").join(names)))
	return out


static func _crop_name(board: GridInventory, id: String, items: ItemDatabase) -> String:
	for it: ItemInstance in board.items():
		if String(it.def.id) == id:
			return Names.of(it.def)
	var def := items.get_def(StringName(id)) if items != null else null
	return Names.of(def) if def != null else id
#endregion
