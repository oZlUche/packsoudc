## BELL-01 校钟室（魔法师协会 75 声望，docs/plans/2026-12-23-camp-facilities-2.md 第二节）：一局一次，
## 在搜索点、休息点、商店点上把这一次花的时间先欠着，之后的头两步各还一半（单数时第一步多还 1）。
##
## - 欠着时行动钟没走：侵蚀、猎手、饱食都不动。还的那一步钟多走几点（[member MapTravel.debt_due]，早于侵蚀推进），
##   原来那次等待该给猎手和时效的一回合，在第一步走完后补上（[method take_turn]）。
## - 传送当步全还；被猎手赶回去、这一局结束时当场结清（[method settle]）。总时间和没欠时一样。
## 声望到了的局才装；进度跟存档走（`modules.bell`）
class_name BellModule
extends RunModule

const ID := &"bell"
const FACTION := &"society"
const EFFECT := &"bell_room"
const REASON := &"bell"
const KINDS: Array[StringName] = [&"search", &"rest", &"shop"]

var used := false
## 接下来每一步还几点
var parts: Array[int] = []
## 欠下的那次等待还没给猎手和时效走的一回合
var turn_due := false


static func has(meta: MetaState) -> bool:
	return meta != null and Commissions.has_effect(meta.commissions, Commissions.faction(FACTION), EFFECT)


static func of(run: RunState) -> BellModule:
	return run.module(ID) as BellModule if run != null else null


static func wanted(run: RunState) -> bool:
	return run.modules_saved.has(String(ID)) or not run.module_input(ID).is_empty()


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	run.hooks.register(&"owe_refusal", refusal)
	run.hooks.register(&"owe_time", owe)
	if run.travel != null:
		run.travel.debt_due = pay_step
		run.travel.debt_parts = parts_left


## 欠 [param n] 点怎么分
static func split(n: int) -> Array[int]:
	if n <= 0:
		return []
	@warning_ignore("integer_division")
	var second := n / 2
	var out: Array[int] = [n - second]
	if second > 0:
		out.append(second)
	return out


func parts_left() -> Array[int]:
	return parts


func owed() -> int:
	var n := 0
	for p in parts:
		n += p
	return n


## 这个点上现在有没有校钟可用（选项另看 [method refusal]）
func offered(node: MapNode) -> bool:
	if paused or used or node == null or _run == null or not KINDS.has(NodeEvents.effective_type(node)):
		return false
	var cd := CountdownModule.of(_run)
	return cd != null and cd.has_countdown()


## 在 [param node] 上欠 [param n] 点为什么不行；空 = 行
func refusal(node: MapNode, n: int) -> String:
	if n <= 0 or not offered(node):
		return UiText.t("bell.no")
	var cd := CountdownModule.of(_run)
	var total := _run.travel.clock.total
	return "" if cd.left() > cd.spent_delta(total, total + n) else UiText.t("bell.no_time")


func owe(node: MapNode, n: int) -> bool:
	if refusal(node, n) != "":
		return false
	used = true
	turn_due = true
	parts = split(n)
	return true


## 走这一步要还几点，还剩怎么还：[现在还的, 剩下的]。实走和预览共用
static func due(p_parts: Array[int], intent: MoveIntent) -> Array:
	if p_parts.is_empty():
		return [0, p_parts]
	if intent.kind == MoveIntent.TELEPORT:
		var all := 0
		for p in p_parts:
			all += p
		return [all, [] as Array[int]]
	return [p_parts[0], p_parts.slice(1)]


func pay_step(intent: MoveIntent) -> int:
	var bill := due(parts, intent)
	parts.assign(bill[1])
	return int(bill[0])


## 还的第一步走完了：把那一回合交出来，只交一次。进点被猎手挂起时留到下一步
func take_turn() -> bool:
	if not turn_due or _run.is_over() or _run.travel.is_holding():
		return false
	turn_due = false
	return true


## 当场结清。[param over] = 这一局正在结束：只记时间；否则照原地耗时结算，再看倒计时
func settle(over: bool) -> void:
	var n := owed()
	parts.clear()
	if n <= 0:
		return
	if over:
		_run.travel.clock.spend(n, REASON)
		return
	_run.travel.wait(n, REASON)
	var cd := CountdownModule.of(_run)
	if cd != null:
		cd.evaluate_status()


## 「下一步还 1」「接下来两步还 2、1」
static func plan_text(p_parts: Array[int]) -> String:
	if p_parts.size() < 2:
		return UiText.t("bell.plan_one") % (p_parts[0] if not p_parts.is_empty() else 0)
	return UiText.t("bell.plan_two") % [p_parts[0], p_parts[1]]


func to_dict() -> Dictionary:
	return {"used": used, "parts": parts.duplicate(), "turn_due": turn_due}


func restore(d: Dictionary) -> void:
	used = bool(d.get("used", false))
	parts.assign((d.get("parts", []) as Array).map(func(v: Variant) -> int: return maxi(0, int(v))))
	turn_due = bool(d.get("turn_due", false))


func dispose() -> void:
	if _run != null and _run.travel != null:
		_run.travel.debt_due = Callable()
		_run.travel.debt_parts = Callable()
	super()
