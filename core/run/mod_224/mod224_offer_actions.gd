## MOD-224：普通升级供选的刷新、移除和跳过。对照 [method LevelModule.reroll] / [code]remove[/code] / [code]skip[/code]：
## 原来三样都先调 [method LevelModule.offer]，没摆出来就当场抽一批（看一眼也会抽、会动抽牌计数）；
## 请求不认这一轮、这一批、候选顺序和剩余次数，界面拿着旧的一批点「删第 2 张」也照删新一批的第 2 张。
## 这里：
##   [method look] 只读，不调 offer：这一批摆出来才有操作，没摆就报 not_drawn。
##   [method request] 出一份报价，绑本局、这一轮（已选普通 / 质变位）、这一批（顺序、是否质变位）、抽牌计数、三种次数的已用和总数、操作和位置。
##   [method submit] 按报价重查，对不上就拒；再调原来的 reroll / remove / skip，一次做完、按回执核：
##   刷新换一整批（原规则尽量避开原组）、移除那一张本局不再出（池里没别的就空着）、跳过才把这一次选择用掉。
## 拒绝和取消不抽牌、不扣次、不发 level_changed。同一请求号成了只做一次，拒过的可以再试。
## 开关：[constant KEY_REROLL] / [constant KEY_REMOVE] / [constant KEY_SKIP] 各停一样，停了不影响正常选牌。
## 特殊供选（初种、甄选、改信重选）不归这里。不做角色池、经验、补次。
class_name Mod224OfferActions
extends RefCounted

const KEY_REROLL := &"level.reroll"
const KEY_REMOVE := &"level.remove"
const KEY_SKIP := &"level.skip"

const OP_REROLL := "reroll"
const OP_REMOVE := "remove"
const OP_SKIP := "skip"
const OPS: Array[String] = [OP_REROLL, OP_REMOVE, OP_SKIP]

const NO_RUN := "mod224:no_run"
const PAUSED := "mod224:paused"          # 升级模块暂停了
const NONE := "mod224:none"              # 不欠选牌
const NOT_DRAWN := "mod224:not_drawn"    # 这一批还没摆出来（这里不替它抽）
const SPECIAL := "mod224:special"        # 初种 / 甄选 / 改信重选
const BAD_OP := "mod224:bad_op"
const OFF := "mod224:off"
const NO_LEFT := "mod224:no_left"
const BAD_INDEX := "mod224:bad_index"
const STALE := "mod224:stale"
const FAILED := "mod224:failed"          # 原操作没做成（不该发生：已重查过）

var run: RunState = null
## 共享设置里的开关（没写 = 开）
var switches: Dictionary = {}
## 请求号 → 回执（只记成了的）
var done: Dictionary = {}


func _init(p_run: RunState, p_switches: Dictionary = {}) -> void:
	run = p_run
	switches = p_switches


func on(key: StringName) -> bool:
	return bool(switches.get(String(key), switches.get(key, true)))


func _lv() -> LevelModule:
	return LevelModule.of(run) if run != null else null


## 只读（不抽牌）：[code]{open, why, offer, qual, round, left: {reroll, remove, skip}, keys: {...}}[/code]
func look() -> Dictionary:
	var lv := _lv()
	var why := _gate(lv)
	var out := {"open": why == "", "why": why, "offer": [], "qual": false, "round": [], "left": {}, "keys": {}}
	if lv == null:
		return out
	out["offer"] = lv.offer_ids.duplicate()
	out["qual"] = lv.offer_qual
	out["round"] = [lv.picks_done, lv.qual_done]
	out["left"] = {OP_REROLL: lv.rerolls_left(), OP_REMOVE: lv.removals_left(), OP_SKIP: lv.skips_left()}
	out["keys"] = {OP_REROLL: on(KEY_REROLL), OP_REMOVE: on(KEY_REMOVE), OP_SKIP: on(KEY_SKIP)}
	return out


func _gate(lv: LevelModule) -> String:
	if run == null or run.is_over():
		return NO_RUN
	if run.module_paused(LevelModule.ID) or (lv != null and lv.paused):
		return PAUSED
	if lv == null:
		return NO_RUN
	if lv.pending() <= 0:
		return NONE
	if lv.seed_offer() or EarthHeavenPerk.select_offer(lv) or NatureCyclePerk.choice_due(lv) or EarthHeavenPerk.select_due(lv) \
			or lv.repicks_left() > 0:
		return SPECIAL
	if lv.offer_ids.is_empty():
		return NOT_DRAWN
	return ""


func _key(op: String) -> StringName:
	match op:
		OP_REROLL:
			return KEY_REROLL
		OP_REMOVE:
			return KEY_REMOVE
	return KEY_SKIP


func _left(lv: LevelModule, op: String) -> int:
	match op:
		OP_REROLL:
			return lv.rerolls_left()
		OP_REMOVE:
			return lv.removals_left()
	return lv.skips_left()


## 报价。[param at] 只对移除有用（第几张，0 起）。返回 [code]{ok, why, ticket}[/code]
func request(op: String, at: int = -1) -> Dictionary:
	var lv := _lv()
	var why := _check(lv, op, at)
	if why != "":
		return {"ok": false, "why": why, "ticket": {}}
	return {"ok": true, "why": "", "ticket": {"op": op, "at": at, "ver": _ver(lv, op, at), "offer": lv.offer_ids.duplicate()}}


func _check(lv: LevelModule, op: String, at: int) -> String:
	var why := _gate(lv)
	if why != "":
		return why
	if not OPS.has(op):
		return BAD_OP
	if not on(_key(op)):
		return OFF
	if _left(lv, op) <= 0:
		return NO_LEFT
	if op == OP_REMOVE and (at < 0 or at >= lv.offer_ids.size()):
		return BAD_INDEX
	return ""


## 本局、这一轮、这一批（顺序、质变位）、抽牌计数、三种次数、操作和位置
func _ver(lv: LevelModule, op: String, at: int) -> String:
	var parts := [run.run_id, run.run_seed, lv.picks_done, lv.qual_done, lv.offer_qual, lv.offer_ids, lv.draws,
		[lv.rerolls_used, lv.rerolls_total()], [lv.removals_used, lv.removals_total()], [lv.skips_used, lv.skips_total()],
		lv.removed, op, at]
	return JSON.stringify(parts).md5_text().substr(0, 12)


## 提交。返回 [code]{ok, why, replayed, op, at, before, after, gone, left, round_before, round_after, draws}[/code]
func submit(ticket: Dictionary, req: String = "") -> Dictionary:
	if req != "" and done.has(req):
		var again: Dictionary = (done[req] as Dictionary).duplicate(true)
		again["replayed"] = true
		return again
	var lv := _lv()
	var op := String(ticket.get("op", ""))
	var at := int(ticket.get("at", -1))
	var why := _check(lv, op, at)
	if why == "" and _ver(lv, op, at) != String(ticket.get("ver", "")):
		why = STALE
	if why != "":
		return _no(why, op, at)
	var before: Array = lv.offer_ids.duplicate()
	var round_before := [lv.picks_done, lv.qual_done]
	var draws_before := lv.draws
	var ok := false
	match op:
		OP_REROLL:
			ok = lv.reroll()
		OP_REMOVE:
			ok = lv.remove(at)
		OP_SKIP:
			ok = lv.skip()
	if not ok:
		return _no(FAILED, op, at)
	var r := {"ok": true, "why": "", "replayed": false, "op": op, "at": at, "before": before, "after": lv.offer_ids.duplicate(),
		"gone": String(before[at]) if op == OP_REMOVE else "", "left": _left(lv, op), "round_before": round_before,
		"round_after": [lv.picks_done, lv.qual_done], "draws": [draws_before, lv.draws]}
	if req != "":
		done[req] = r.duplicate(true)
	return r


func _no(why: String, op: String, at: int) -> Dictionary:
	return {"ok": false, "why": why, "replayed": false, "op": op, "at": at, "before": [], "after": [], "gone": "", "left": -1,
		"round_before": [], "round_after": [], "draws": []}
