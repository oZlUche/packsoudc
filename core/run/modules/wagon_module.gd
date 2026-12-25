## WAGON-01：旧驿道的货车。章节写了 [member ChapterDef.wagon_rule] 才装（[method RunState.install_modules]）。
##
## 驿站接活（[method take]）→ 打赢抢车轴的人 → 到车场装上车轴（[method start]）→ 过 [member WagonRule.wait] 点倒计时 →
## 之后随时回车场坐车离开（[method leave]）：不收钱，东西全带走，算成功撤离。不用守着等。
## 三个点站上出生点那一刻挑（[method place]）：驿站挨着出生点，另两个分在左右两头。固定地图可以在点的 `layout` 里写明（[constant KEY]）。
## 没接活先打赢了也算数，接下来就直接有车轴。只有一次机会（作者 12-25）：输了或躲开了，人就跑了，这一局的货车走不了（[method lost]）
class_name WagonModule
extends RunModule

const ID := &"wagon"
const REASON := &"post_wagon"
## 旧版顺路货车的结算原因：只在老的对局记录里还有
const OLD_REASON := &"wagon"
## 点的内容里记的：[constant POST] / [constant FOE] / [constant YARD]。别的特殊点靠它避开
const KEY := "wagon"
const POST := "post"
const FOE := "foe"
const YARD := "yard"
const FALLBACK_FOE := &"raider"

var rule: WagonRule = null
## 角色 → 点 id；没有合适的点就是空的
var spots := {}
var taken := false
var won := false
## 行动钟走到多少能走；−1 = 还没装上车轴
var ready_at := -1


static func make(p_rule: WagonRule) -> WagonModule:
	var m := WagonModule.new()
	m.rule = p_rule
	return m


## 这一局的货车（这一章没有、停用了、图上没有合适的点都返回 null）
static func of(run: RunState) -> WagonModule:
	var m := run.module(ID) as WagonModule if run != null else null
	return m if m != null and not m.paused and not m.spots.is_empty() else null


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if run.events != null and not run.events.battle_finished.is_connected(_on_battle):
		run.events.battle_finished.connect(_on_battle)


#region 挑点
func place() -> void:
	if not spots.is_empty() or _run == null or _run.map == null or paused:
		return
	var marked := {}
	for nid in _run.map.node_ids():
		var as_what := String(_run.map.get_node(nid).layout.get(KEY, ""))
		if as_what in [POST, FOE, YARD]:
			marked[as_what] = nid
	spots = marked if marked.size() == 3 else _pick()
	for as_what: String in spots:
		var n := _run.map.get_node(int(spots[as_what]))
		if as_what != FOE:
			n.type = &"rest"
			n.content = {"event": "rest_default"}
		elif not EnemyKit.has_enemy(n.content):
			_put_foe(n)
		n.content[KEY] = as_what


## 几层里一场普通战斗都没有（小图偶尔）：把这个点换成一场打强盗的
func _put_foe(n: MapNode) -> void:
	n.type = &"battle"
	n.content = {"strength": 1}
	var rng := RandomNumberGenerator.new()
	rng.seed = n.content_seed
	Weather.put_foe(_run, n, _run.enemies.enemy(FALLBACK_FOE), rng, _run.difficulty)


func _pick() -> Dictionary:
	var g := _run.map
	var here := _run.travel.current_id
	var steps := MapNavigator.distance_map(g, here)
	var last := 0
	for nid in g.node_ids():
		last = maxi(last, _row(g.get_node(nid)))
	var post := -1
	var fights: Array[int] = []
	var yards: Array[int] = []
	var spare: Array[int] = []
	for nid in g.node_ids():
		var n := g.get_node(nid)
		if not steps.has(nid) or nid == here or n.is_visited() or nid in g.entry_ids or nid in g.goal_ids or n.type in [&"extract", &"core", &"shop"]:
			continue
		if _row(n) <= 1 and (post < 0 or int(steps[nid]) < int(steps[post])):
			post = nid
		if _row(n) >= 1 and _row(n) < last and n.type in [&"battle", &"elite"]:
			fights.append(nid)
		if _row(n) < last:
			spare.append(nid)
		if _row(n) >= 2 and _row(n) < last and n.type != &"elite":
			yards.append(nid)
	fights.erase(post)
	yards.erase(post)
	if post < 0:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("post_wagon:%d" % _run.run_seed)
	var side := 1 if rng.randf() < 0.5 else -1
	spare.erase(post)
	var foe := _edge(fights if not fights.is_empty() else spare, side)
	yards.erase(foe)
	var yard := _edge(yards, -side)
	if yard < 0:     # 小图里几层可能全是精英和商店：退一步，别处哪儿都行
		yard = _edge(spare.filter(func(nid: int) -> bool: return nid != foe), -side)
	return {POST: post, FOE: foe, YARD: yard} if foe >= 0 and yard >= 0 else {}


## 最靠 [param side] 那一头的点；一样靠边先挑精英，再挑里面几层的
func _edge(from: Array[int], side: int) -> int:
	var best := -1
	var top := -INF
	for nid in from:
		var n := _run.map.get_node(nid)
		var score := int(n.layout.get("col", 0)) * side * 100 + (50 if n.type == &"elite" else 0) + _row(n)
		if score > top:
			top = score
			best = nid
	return best


static func _row(n: MapNode) -> int:
	return int(n.layout.get("row", 0))
#endregion


#region 到哪一步了
func at(as_what: String) -> bool:
	return _run.travel != null and _run.travel.current_id == int(spots.get(as_what, -1)) and StillLoft.settled(_run)


## 抢车轴的人那一场已经了结、又没打赢：车轴拿不回来了。从点的状态推，不另存（旧存档照样认）
func lost() -> bool:
	return not won and _run.map != null and _run.map.has_node(int(spots.get(FOE, -1))) and _run.map.get_node(int(spots[FOE])).is_visited()


func can_take() -> bool:
	return not taken and not lost() and at(POST)


func can_start() -> bool:
	return taken and won and ready_at < 0 and at(YARD)


## 还要等几点；没装上车轴 −1
func left() -> int:
	return maxi(0, ready_at - _run.travel.clock.total) if ready_at >= 0 else -1


func can_leave() -> bool:
	return left() == 0 and at(YARD)
#endregion


#region 做
func take() -> bool:
	if not can_take():
		return false
	taken = true
	return true


func start() -> bool:
	if not can_start():
		return false
	ready_at = _run.travel.clock.total + rule.wait
	return true


func leave() -> bool:
	return can_leave() and _run.leave_early(REASON)


func _on_battle(node: MapNode, _result: BattleResult, victory: bool) -> void:
	if victory and not paused and node != null and node.id == int(spots.get(FOE, -1)):
		won = true
#endregion


func to_dict() -> Dictionary:
	return {"spots": spots.duplicate(), "taken": taken, "won": won, "ready_at": ready_at}


func restore(d: Dictionary) -> void:
	spots = {}
	var raw: Variant = d.get("spots", {})
	if raw is Dictionary and (raw as Dictionary).has_all([POST, FOE, YARD]):
		for as_what: String in [POST, FOE, YARD]:
			spots[as_what] = int(raw[as_what])
	taken = bool(d.get("taken", false))
	won = bool(d.get("won", false))
	ready_at = int(d.get("ready_at", -1))
