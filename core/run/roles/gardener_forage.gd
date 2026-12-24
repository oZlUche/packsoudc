## ROLE-06 园丁固有被动【就地取材】（docs/plans/2026-12-18-gardener.md）：每个可搜索节点**首次成功搜索**时，
## 这一批里至少有一件可播种作物。先看这批正常掉落，已有合法作物就算完成保底；没有就补一件进同一批地面收获。
##
## 本文件只给规则与接线契约，不改原搜索、掉落池、存档与角色注册：
## - [method settle] 纯判定：给这一批的 id、节点、是否遇敌等，返回状态与要补的 id，并在 [param ledger] 里记账；
## - [method apply] 给接线方用：在该次普通搜索的掉落入箱后、结算信号前调用，按 [method settle] 的结果把补件放进同一个 haul_box。
## 记账放在 `map.layout_meta[KEY]`（随地图存读），键是节点编号的字符串：`{"done": true, "batch": [...], "granted": id}`。
## 补件只进收获盒，不加 searches_done、不发经验、不触发额外抽奖；用自己派生的随机数，不消耗搜索主随机数
class_name GardenerForage
extends RefCounted

const CHARACTER := &"gardener"
## layout_meta 里的账本键
const KEY := "gardener_forage"
## 判定结果
const NOT_GARDENER := "not_gardener"
const NOT_SEARCH := "not_search"
const INTERRUPTED := "interrupted"
const ALREADY := "already"
const NATURAL := "natural"
const GRANTED := "granted"
const EMPTY_POOL := "empty_pool"
## 补足的组权重（组内等权）：药材 20、主食 25、蔬菜 25、水果 30
const GROUP_WEIGHT := {&"herb": 20.0, &"staple": 25.0, &"veg": 25.0, &"fruit": 30.0}


## 合法作物：苗圃有种苗映射（带【可播种】且某种作物的 seed 写着它）、不是唯一物、不是金银。id 升序
static func legal(items: ItemDatabase) -> Array[StringName]:
	var out: Array[StringName] = []
	if items == null:
		return out
	for id in items.ids():
		var d := items.get_def(id)
		if d == null or d.is_unique() or d.is_bullion():
			continue
		if Nursery.crop_for_seed(d) != &"":
			out.append(id)
	Ids.sort(out)
	return out


## 这件是不是合法作物
static func is_crop(items: ItemDatabase, id: StringName) -> bool:
	var d := items.get_def(id) if items != null else null
	return d != null and not d.is_unique() and not d.is_bullion() and Nursery.crop_for_seed(d) != &""


## 当地普通池里的合法作物（按该点搜索规则的候选筛掉禁出标签后取交集）；空 = 改用园丁池
static func local_pool(rules: SearchRules, items: ItemDatabase, extra: Array[StringName] = []) -> Array[StringName]:
	var out: Array[StringName] = []
	if rules == null or items == null:
		return out
	for id in SearchSession.candidates(rules, items, -1, extra):
		if is_crop(items, id):
			out.append(id)
	return out


## 按组权重抽一件：先抽组（只算池里有的组），组内等权。池空返回 &""
static func pick(pool: Array[StringName], rng: RandomNumberGenerator) -> StringName:
	if pool.is_empty():
		return &""
	var groups: Array[StringName] = []
	var by_group := {}
	for id in pool:
		var g := _group(id)
		if not by_group.has(g):
			by_group[g] = []
			groups.append(g)
		(by_group[g] as Array).append(id)
	var w: Array[float] = []
	for g in groups:
		w.append(float(GROUP_WEIGHT.get(g, 0.0)))
	var gi := MapRng.pick_index(w, rng)
	if gi < 0:
		gi = rng.randi_range(0, groups.size() - 1)
	var inside: Array = by_group[groups[gi]]
	return inside[rng.randi_range(0, inside.size() - 1)]


## 纯判定并记账。[param ctx]：
## `character` 角色 id；`kind` 搜索种类（只有 [constant SearchSession.KIND_SEARCH] 算）；`encounter` 这次遇到的（非空 = 中断）；
## `items` 道具库；`rules` 该点搜索规则；`extra` 放行的额外 id；`seed` 派生随机数的种子（不传按节点编号）。
## 返回 `{status, grant, pool}`：grant 是要补的 id（只在 GRANTED 时非空），pool 是 "local" / "gardener" / ""
static func settle(ledger: Dictionary, node_id: int, got: Array, ctx: Dictionary) -> Dictionary:
	var out := {"status": "", "grant": &"", "pool": ""}
	if StringName(String(ctx.get("character", ""))) != CHARACTER:
		out["status"] = NOT_GARDENER
		return out
	if StringName(String(ctx.get("kind", SearchSession.KIND_SEARCH))) != SearchSession.KIND_SEARCH:
		out["status"] = NOT_SEARCH
		return out
	var key := str(node_id)
	if ledger.has(key) and bool((ledger[key] as Dictionary).get("done", false)):
		out["status"] = ALREADY
		return out
	var met: Variant = ctx.get("encounter", {})
	if met is Dictionary and not (met as Dictionary).is_empty():
		out["status"] = INTERRUPTED     # 不发、不记，下一次成功搜索再看
		return out
	var items: ItemDatabase = ctx.get("items", null)
	var batch: Array = []
	for id in got:
		batch.append(String(id))
	for id in got:
		if is_crop(items, StringName(String(id))):
			out["status"] = NATURAL
			ledger[key] = {"done": true, "batch": batch, "granted": ""}
			return out
	var extra: Array[StringName] = []
	for e in ctx.get("extra", []):
		extra.append(StringName(String(e)))
	var pool := local_pool(ctx.get("rules", null), items, extra)
	out["pool"] = "local"
	if pool.is_empty():
		pool = legal(items)
		out["pool"] = "gardener"
	var rng := RandomNumberGenerator.new()
	rng.seed = int(ctx["seed"]) if ctx.has("seed") else hash([node_id, "gardener_forage"])
	var grant := pick(pool, rng)
	if grant == &"":
		out["status"] = EMPTY_POOL     # 配置缺陷：记账免得每次重试，报给接线方
		out["pool"] = ""
		ledger[key] = {"done": true, "batch": batch, "granted": ""}
		return out
	batch.append(String(grant))
	ledger[key] = {"done": true, "batch": batch, "granted": String(grant)}
	out["status"] = GRANTED
	out["grant"] = grant
	return out


## 接线：一批普通掉落摆好之后、搜索结算信号发出之前调。[param result] 是 search() 的返回值。
## 只在园丁、普通搜索、非 detached 时生效；补件进同一个 haul_box（并入 found / last_new），不改 searches_done。返回 [method settle] 的结果
static func apply(session: SearchSession, run: RunState, result: Dictionary) -> Dictionary:
	if session == null or run == null or run.map == null or session.node == null or result.is_empty() or session.detached:
		return {"status": NOT_SEARCH, "grant": &"", "pool": ""}
	if run.character_id != CHARACTER:
		return {"status": NOT_GARDENER, "grant": &"", "pool": ""}
	if session.kind != SearchSession.KIND_SEARCH:
		return {"status": NOT_SEARCH, "grant": &"", "pool": ""}
	if not run.map.layout_meta.has(KEY) or not (run.map.layout_meta[KEY] is Dictionary):
		run.map.layout_meta[KEY] = {}
	var ctx := {"character": run.character_id, "kind": session.kind, "encounter": result.get("encounter", {}),
		"items": session.items, "rules": session.rules, "extra": session.extra_ids,
		"seed": hash([session.rng.state if session.rng != null else 0, session.node.id, "gardener_forage"])}
	var placed: Array[StringName] = []
	for inst in session.last_new:
		placed.append(inst.def.id)
	var ledger: Dictionary = run.map.layout_meta[KEY]
	var r := settle(ledger, session.node.id, placed, ctx)
	if r["status"] != GRANTED:
		return r
	if not put(session, r["grant"], result):
		ledger.erase(str(session.node.id))
		return {"status": "no_room", "grant": &"", "pool": r["pool"]}
	return r


## 把 [param id] 补进这一批收获（同一个 haul_box，并入 found / last_new）；满盒时加高，保留已摆好的实物和 uid。返回放进去没有
static func put(session: SearchSession, id: StringName, result: Dictionary) -> bool:
	var add: Array[StringName] = [id]
	var before := {}
	for inst in session.haul_box.items():
		before[(inst as ItemInstance).uid] = true
	var packed := LootPacker.add(session.haul_box, add, session.items, session._haul_size().y)
	if not (packed["left"] as Array).is_empty():
		var room: GridInventory = packed["board"]
		var crop_size := session.items.get_def(id).shape.size_rotated(0)
		packed = LootPacker.add(room, add, session.items, room.size.y + maxi(crop_size.x, crop_size.y))
		if not (packed["left"] as Array).is_empty():
			return false
	if packed["board"] != session.haul_box:
		session.haul_box = packed["board"]
		session.haul_changed.emit(session.haul_box)
	for inst in session.haul_box.items():
		if not before.has((inst as ItemInstance).uid):
			session.last_new.append(inst)
	session.found.append(id)
	(result["found"] as Array).append(id)
	return true


static func _group(id: StringName) -> StringName:
	for c in Nursery.ORDER:
		if ((Nursery.CROPS[c] as Dictionary).get("seed", {}) as Dictionary).has(id):
			return Nursery.group_of(c)
	return &""
