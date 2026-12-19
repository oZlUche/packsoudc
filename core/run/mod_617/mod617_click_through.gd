## MOD-617：初种「继续培育」（不弹「获得」）/「采摘」（弹「获得」）之后，同一个选牌窗接着摆下一批牌，
## 旧的一下点击会不会跨批落在下一批的牌上。只读快照、命中判定，加一个只在副本里用的「隔离旧输入」选牌面板。
##
## 不改宿主：[LevelPickPanel]、地图屏、等级模块都只读。[Guarded] 继承 [LevelPickPanel]，只在工具 / 测试里
## 替换掉地图屏开出来的那个面板实例（同一个等级模块、同一个窗、同一个 done 收尾），验证：
## - 换批之后 [member Guarded.guard_ms] 毫秒内按下的牌不算（按下发生在上一批、或刚换批时）；
## - 过了这段时间，下一次主动点击照常生效，只生效一次。
class_name Mod617ClickThrough
extends RefCounted

const KEEP := "god_nature_seed_keep"
const PICK := "god_nature_seed_pick"


## 这一刻选牌相关的读数
static func snap(lv: LevelModule) -> Dictionary:
	if lv == null:
		return {}
	var cur := lv.current_pick()
	return {"level": lv.level(), "pending": lv.pending(), "picks_done": lv.picks_done, "offer": lv.offer_ids.duplicate(), "draws": lv.draws,
		"seed_offer": lv.seed_offer(), "due": NatureCyclePerk.choice_due(lv), "stage": NatureCyclePerk.seed_stage(lv),
		"pts": int(lv.god_state.get(NatureCyclePerk.SEED_PTS, 0)),
		"current": "seed" if bool(cur.get("seed", false)) else ("qual" if bool(cur.get("qual", false)) else ("normal" if not cur.is_empty() else "")),
		"taken": lv.taken.duplicate()}


static func is_seed_batch(ids: Array) -> bool:
	return ids.size() == 2 and String(ids[0]) == KEEP and String(ids[1]) == PICK


## 棋盘和地上的全部物品实例 uid → [容器, def id]
static func items(run: RunState) -> Dictionary:
	var out := {}
	if run == null:
		return out
	for pair in [["board", run.board], ["ground", run.storage]]:
		var c: ItemContainer = pair[1]
		if c == null:
			continue
		for inst in c.items():
			out[(inst as ItemInstance).uid] = [pair[0], String((inst as ItemInstance).def.id)]
	return out


static func gained(before: Dictionary, after: Dictionary) -> Dictionary:
	var out := {}
	for uid in after.keys():
		if not before.has(uid):
			out[uid] = after[uid]
	return out


## 面板里每张牌的全局矩形（按 Card0、Card1… 排）
static func card_rects(panel: LevelPickPanel) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if panel == null or not is_instance_valid(panel):
		return out
	var i := 0
	while true:
		var c := panel.find_child("Card%d" % i, true, false) as Control
		if c == null or c.is_queued_for_deletion():
			break
		out.append(c.get_global_rect())
		i += 1
	return out


## 这个全局点落在第几张牌上；落在牌缝或牌外 = -1
static func card_at(panel: LevelPickPanel, p: Vector2) -> int:
	var rects := card_rects(panel)
	for i in rects.size():
		if rects[i].has_point(p):
			return i
	return -1


## 一张牌矩形里的点：fx / fy 是 0～1 的相对位置（0.5, 0.5 = 正中）
static func point_in(r: Rect2, fx: float, fy: float) -> Vector2:
	return r.position + Vector2(r.size.x * fx, r.size.y * fy)


## 副本：换批之后一小段时间内按下的牌不算；按下要发生在这一批上。时钟可换（测试用假时钟）
class Guarded extends LevelPickPanel:
	var guard_ms := 300
	var clock: Callable = Time.get_ticks_msec
	## 被拦下的：{at, card, batch, why}
	var refused: Array[Dictionary] = []
	var accepted: Array[Dictionary] = []
	var _batch := ""
	var _switched_at := -1000000
	var _down_at := -1000000
	var _down_batch := ""

	func _init(p_level: LevelModule) -> void:
		super(p_level)

	func batch_key() -> String:
		return "%s|%d|%d" % [str(level.offer()), level.pending(), level.picks_done] if level != null else ""

	func rebuild() -> void:
		super()
		var k := batch_key()
		if k != _batch:
			_batch = k
			_switched_at = int(clock.call())
		for c in _cards.get_children():
			if c is Button and not (c as Button).button_down.is_connected(_on_down):
				(c as Button).button_down.connect(_on_down)

	func _on_down() -> void:
		_down_at = int(clock.call())
		_down_batch = _batch

	## 牌按钮的 pressed 走这里；按下不在这一批、或按下离换批不到 guard_ms 都不算
	func choose(i: int) -> void:
		var why := ""
		if _down_batch != _batch:
			why = "按下在上一批"
		elif _down_at - _switched_at < guard_ms:
			why = "换批后 %d ms 内按下" % (_down_at - _switched_at)
		var row := {"at": int(clock.call()), "card": i, "batch": _batch, "why": why, "since": _down_at - _switched_at}
		if why != "":
			refused.append(row)
			return
		accepted.append(row)
		_down_batch = ""     # 一次按下只换一次选牌
		super.choose(i)

	## 测试 / 方法调用用：当作这一刻按下了第 i 张再松开
	func press(i: int) -> void:
		_on_down()
		choose(i)


## 把地图屏开着的选牌面板换成 [Guarded]（同一个等级模块、同一个窗位置、同样的收尾）。返回新面板；没开着返回 null
static func swap_in(map, guard_ms: int = 300) -> Guarded:
	var old: LevelPickPanel = map.level_pick_panel()
	if old == null or not is_instance_valid(old):
		return null
	var parent := old.get_parent()
	var idx := old.get_index()
	var g := Guarded.new(old.level)
	g.guard_ms = guard_ms
	g.tip = old.tip
	parent.remove_child(old)
	old.queue_free()
	parent.add_child(g)
	parent.move_child(g, idx)
	map._level_pick_panel = g
	g._switched_at = -1000000     # 这一批原面板已经摆着了，不算刚换批
	g.done.connect(func():
		map._level_pick_dismissed = 0
		map._drop_level_pick())
	return g
