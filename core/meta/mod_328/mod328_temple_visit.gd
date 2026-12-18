## MOD-328：神殿拜访占用机会与结算解锁 —— 只读账本。从 [method Pantheon.chances_earned]、[method Pantheon.chances]
## 到 [method Pantheon.visit]、[method Pantheon.finish_visit]，按声望节点和引导委托列出：挣到的机会、拜访中占的一次、
## 永久解锁的神殿、拜访打完会记上的最早一份委托。不改牌表、迁移、出征或存档接口；只读局外状态，
## [method route] 在调用方给的那份局外上走一遍（测试给副本），用来对照「直接 unlock」和「玩家路径」。
class_name Mod328TempleVisit
extends RefCounted

## 一份机会的来路
const SRC_NODE := "node"
const SRC_COMMISSION := "commission"
## 一座神殿现在点不了【确认拜访】的原因（空 = 能点；顺序和 [method Pantheon.can_unlock] 一致）
const WHY_NOT_ARRIVED := "not_arrived"
const WHY_BUSY := "busy"            # 手上有一份拜访（不是这座）
const WHY_VISITING := "visiting"    # 正在拜访的就是这座
const WHY_NO_CHANCE := "no_chance"
const WHY_UNKNOWN := "unknown"      # 不在神殿页上
const WHY_NOT_READY := "not_ready"  # 牌表没写好（尚未开放）
const WHY_UNLOCKED := "unlocked"
## 走法
const PATH_DIRECT := "direct"   # [method Pantheon.unlock]：老档迁移、测试用，不记委托
const PATH_PLAYER := "player"   # [method Pantheon.visit] → 打一局 → [method Pantheon.finish_visit]


## 机会从哪儿来：到了的「解锁一座神殿」节点 + 接上过的 `grants: temple` 引导委托（和 [method Pantheon.chances_earned] 同一套数法）
static func sources(meta: MetaState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not Pantheon.arrived(meta):
		return out
	for n in Commissions.reached_with(meta.commissions, Pantheon.faction(), Pantheon.EFFECT_TEMPLE):
		out.append({"kind": SRC_NODE, "id": String(n.get("id", "")), "rep": int(n.get("rep", 0))})
	for d in _temple_defs():
		var st := meta.commissions.state_of(d.id)
		if meta.commissions.is_done(d.id) or st != "":
			out.append({"kind": SRC_COMMISSION, "id": String(d.id), "rep": d.min_rep, "state": st})
	return out


## 还没挣到的引导委托（声望没到 / 到了还没接上）：{"id", "rep", "state"}
static func waiting(meta: MetaState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if meta == null:
		return out
	for d in _temple_defs():
		if not meta.commissions.is_done(d.id) and meta.commissions.state_of(d.id) == "":
			out.append({"id": String(d.id), "rep": d.min_rep, "state": ""})
	return out


## 拜访打完会记上的那份委托（和 [method Pantheon.finish_visit] 同一个挑法：最早、接着、停在「拜访」那一步）。没有 = 空
static func earliest(meta: MetaState) -> StringName:
	if meta == null:
		return &""
	for d in _temple_defs():
		if meta.commissions.state_of(d.id) == CommissionBook.TAKEN:
			var s := Commissions.current_stage(meta.commissions, d.id)
			if s >= 0 and s < d.stages.size() and d.stages[s].goal == Pantheon.GOAL_VISIT:
				return d.id
	return &""


## 这座神殿为什么点不了（空 = 能点；和 [method Pantheon.can_unlock] 同真同假）
static func why(meta: MetaState, god: StringName) -> String:
	if not Pantheon.arrived(meta):
		return WHY_NOT_ARRIVED
	if meta.visiting != &"":
		return WHY_VISITING if meta.visiting == god else WHY_BUSY
	if Pantheon.chances(meta) <= 0:
		return WHY_NO_CHANCE
	if not Pantheon.gods().has(god):
		return WHY_UNKNOWN
	if not Pantheon.temple_ready(god):
		return WHY_NOT_READY
	if meta.temples.has(god):
		return WHY_UNLOCKED
	return ""


## 整页的账：所得、在访占用、永久解锁、最早可完成委托，每座神殿一行
static func ledger(meta: MetaState) -> Dictionary:
	var src := sources(meta)
	var gods: Array[Dictionary] = []
	for g in Pantheon.gods():
		gods.append({"god": String(g), "ready": Pantheon.temple_ready(g), "unlocked": meta != null and meta.temples.has(g),
			"visiting": meta != null and meta.visiting == g, "why": why(meta, g)})
	return {
		"arrived": Pantheon.arrived(meta),
		"rep": Pantheon.rep(meta),
		"sources": src,
		"earned": Pantheon.chances_earned(meta) if meta != null else 0,
		"unlocked": _names(meta.temples) if meta != null else [],
		"visiting": String(meta.visiting) if meta != null else "",
		"occupied": 1 if meta != null and meta.visiting != &"" else 0,
		"chances": Pantheon.chances(meta),
		"earliest": String(earliest(meta)),
		"waiting": waiting(meta),
		"gods": gods,
	}


## 这一局结算时拜访会不会打完：正式一局、奉神开着（[member RunState.faith_enabled]）、手上有拜访
static func quote_finish(meta: MetaState, faith_enabled: bool) -> Dictionary:
	var on := meta != null and meta.visiting != &"" and faith_enabled
	return {"runs": on, "god": String(meta.visiting) if on else "", "credit": String(earliest(meta)) if on else ""}


## 对账用的快照：钱、选择、拜访、解锁、声望、引导委托状态与回执条数、节点通知条数
static func snap(meta: MetaState) -> Dictionary:
	var states := {}
	var receipts := 0
	var ids: Array[String] = []
	for d in _temple_defs():
		ids.append(String(d.id))
		states[String(d.id)] = meta.commissions.state_of(d.id)
	for r in meta.commissions.receipts:
		if ids.has(String(r.get("id", ""))):
			receipts += 1
	return {
		"funds": meta.funds,
		"choice": String(Pantheon.choice(meta)),
		"pick": String(meta.pantheon_choice),
		"visiting": String(meta.visiting),
		"temples": _names(meta.temples),
		"rep": meta.commissions.rep_of(Pantheon.FACTION),
		"chances": Pantheon.chances(meta),
		"states": states,
		"receipts": receipts,
		"node_news": meta.commissions.node_news.size(),
	}


## 两份快照哪几项不一样（按键名排）
static func diff(a: Dictionary, b: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var keys := a.keys()
	for k in b.keys():
		if not keys.has(k):
			keys.append(k)
	keys.sort()
	for k in keys:
		if a.get(k) != b.get(k):
			out.append(String(k))
	return out


## 在 [param meta] 上按 [param path] 解锁 [param god]（会改它，测试给副本）：
## direct = [method Pantheon.unlock]；player = [method Pantheon.visit] 再 [method Pantheon.finish_visit]（中间那一局由调用方另走）。
## 返回 {"ok", "path", "credit": 记上的委托, "before", "after", "diff"}
static func route(meta: MetaState, god: StringName, path: String) -> Dictionary:
	var before := snap(meta)
	var credit := &""
	var ok := false
	if path == PATH_DIRECT:
		ok = Pantheon.unlock(meta, god)
	elif path == PATH_PLAYER:
		credit = earliest(meta)
		ok = Pantheon.visit(meta, god) and Pantheon.finish_visit(meta) == god
		if not ok:
			credit = &""
	var after := snap(meta)
	return {"ok": ok, "path": path, "credit": String(credit), "before": before, "after": after, "diff": diff(before, after)}


static func _temple_defs() -> Array[CommissionDef]:
	var out: Array[CommissionDef] = []
	for d in Commissions.defs():
		if d.faction == Pantheon.FACTION and d.grants == Pantheon.GRANT_TEMPLE:
			out.append(d)
	return out


static func _names(list: Array) -> Array[String]:
	var out: Array[String] = []
	for x in list:
		out.append(String(x))
	return out
