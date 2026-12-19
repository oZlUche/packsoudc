## MOD-574：真实移动跨过撤离关闭时刻时，倒计时模块发不发「撤离点关了」的提示。
## 一律实走：走一步用 RunState.step_to，原地耗时用休息点事件里真实的选项（NodeEvents.choose，后果里有 PassTime）；
## 不直接调模块的回调、不拨时钟。每个动作记：行动原因、动作前后的剩余与已扣、宿主发了几次 stepped、
## 时钟发了几次 advanced（整笔扣还是逐点扣）、提示发了几次与文字、阶段、撤离点关没关；
## 再按动作前后的剩余**独立**判这一下有没有越过关门线（前 > 线 ≥ 后），分出「提示到了 / 提示缺失 / 重复提示 / 真正未关」。
## 原配置里没有来源的（熟门熟路的免费步、走一步花 2 点）在同一局上改走路参数单列为「通用副本」，不改时钟。
class_name Mod574ClosingWalk
extends RefCounted

## 走路时不想碰上的点（进去会挂起一场战斗或换类型）
const AVOID := [&"battle", &"elite", &"core", &"random", &"extract"]

var run: RunState
var cd: CountdownModule
var line := -1
var closing := -1
var rows: Array = []
var notices: Array = []
var _stepped := 0
var _advanced: Array = []


func _init(p_run: RunState) -> void:
	run = p_run
	cd = CountdownModule.of(run)
	closing = cd.closing_extract_id() if cd != null else -1
	line = PaidExtracts.closes_at(run.map.get_node(closing)) if closing >= 0 else -1
	cd.notice.connect(func(text: String): notices.append(text))
	run.stepped.connect(func(_id: int, _why: StringName): _stepped += 1)
	run.travel.clock.advanced.connect(func(_total: int, delta: int): _advanced.append(delta))


## 做一个动作并记一行。act = Callable，返回 bool（动作被接受没有）
func act(label: String, reason: String, body: Callable) -> Dictionary:
	var left0 := cd.left()
	var spent0 := cd.spent()
	var n0 := notices.size()
	_stepped = 0
	_advanced = []
	var ok: bool = body.call()
	var left1 := cd.left()
	var got := notices.size() - n0
	var closed := cd.extract_closed(run.map.get_node(closing)) if closing >= 0 else false
	var crossed := cd.has_countdown() and not cd.paused and left0 > line and left1 <= line
	var landed := left1 == line
	var kind := "—"
	if got > 0 and left0 <= line and left0 >= 0:
		kind = "重复提示"
	elif got > 0:
		kind = "提示到了"
	elif crossed and closed:
		kind = "提示缺失"
	elif left0 > line and not closed and cd.paused:
		kind = "真正未关（倒计时停用）"
	var row := {"label": label, "reason": reason, "ok": ok, "left0": left0, "left1": left1, "spent0": spent0, "spent1": cd.spent(),
		"stepped": _stepped, "advanced": _advanced.duplicate(), "notices": got, "text": notices[-1] if got > 0 else "",
		"closed": closed, "crossed": crossed, "landed": landed, "kind": kind, "phase": _phase(), "paused": cd.paused, "at": run.travel.current_id}
	rows.append(row)
	return row


func _phase() -> String:
	match run.phase:
		RunState.Phase.ON_MAP:
			return "图上"
		RunState.Phase.DEFEATED:
			return "失败（%s）" % String(run.end_reason)
		RunState.Phase.EXTRACTED:
			return "撤离"
	return str(run.phase)


## 走一步（实走）
func step(to_id: int, label := "走一步") -> Dictionary:
	return act(label, "step", func() -> bool: return run.step_to(to_id))


## 站在休息点上选「休息」：后果里 PassTime 耗 need 点的那个选项（休息点里有 1 点的小歇和 2 点的整休）
func rest(need: int, label := "休息") -> Dictionary:
	var def := run.events.pending_event()
	var at := -1
	if def != null:
		for i in def.options.size():
			for o in (def.options[i] as EventOption).outcomes:
				if o is PassTime and (o as PassTime).actions == need and at < 0:
					at = i
	var idx := at
	return act(label, "wait", func() -> bool: return idx >= 0 and run.events.choose(idx))


## 停用 / 恢复倒计时（局内模块开关）
func switch(on: bool) -> Dictionary:
	return act("恢复倒计时" if on else "停用倒计时", "switch", func() -> bool: return run.set_module_enabled(CountdownModule.ID, on))


## 在 a、b 两点之间来回走，直到剩余 ≤ want（或走了 cap 步）
func shuttle(a: int, b: int, want: int, cap := 200) -> void:
	var n := 0
	while cd.left() > want and n < cap and run.phase == RunState.Phase.ON_MAP:
		var to := b if run.travel.current_id == a else a
		var r := step(to, "来回走")
		if not bool(r.ok):
			break
		n += 1


## 在 a、b 之间来回走，正好停在 a 上、剩余 = want（每步 1 点时；奇偶对不上就多走 b 一下）
func park(a: int, b: int, want: int) -> bool:
	if run.travel.current_id != a and run.travel.current_id != b:
		return false
	var at_a := run.travel.current_id == a
	var n := cd.left() - want
	if n < 0:
		return false
	# 走 n 步后停在哪：从 a 出发走偶数步回到 a
	if (n % 2 == 0) != at_a:
		return false
	shuttle(a, b, want)
	return run.travel.current_id == a and cd.left() == want


## 出生点旁边一个不会挂起战斗的点
func safe_neighbor() -> int:
	for nb in run.map.neighbors(run.travel.current_id):
		if not AVOID.has(run.map.get_node(nb).type):
			return nb
	return -1


## 从现在的点到最近的休息点、只经过不会挂起战斗的点的路（含终点，不含起点）；没有返回空
func path_to_rest(skip: Array = []) -> Array:
	var start := run.travel.current_id
	var prev := {start: -1}
	var queue: Array = [start]
	var head := 0
	while head < queue.size():
		var at: int = queue[head]
		head += 1
		if at != start and run.map.get_node(at).type == &"rest" and not skip.has(at):
			var path: Array = []
			var v := at
			while v != start:
				path.push_front(v)
				v = int(prev[v])
			return path
		for nb in run.map.neighbors(at):
			if prev.has(nb):
				continue
			var ty := run.map.get_node(nb).type
			if ty != &"rest" and AVOID.has(ty):
				continue
			prev[nb] = at
			queue.append(nb)
	return []


## 计数：这一串动作里共发了几次提示
func total_notices() -> int:
	return notices.size()


## 独立算：按累计行动点 t 扣倒计时 floor(t ×(100 + pct)/100) 时，剩余会不会跳过关门线（limit 与线按 mark_closing：线 = limit / 2）
static func skips_line(limit: int, pct: int) -> Dictionary:
	@warning_ignore("integer_division")
	var at := limit / 2
	var prev := limit
	for t in range(1, limit * 2):
		@warning_ignore("integer_division")
		var left := maxi(0, limit - t * (100 + pct) / 100)
		if prev > at and left < at:
			return {"skips": true, "t": t, "from": prev, "to": left, "line": at}
		if left <= at:
			return {"skips": false, "t": t, "line": at}
		prev = left
	return {"skips": false, "line": at}
