## FACTION-05（docs/plans/2026-12-15-faction-rewards.md 第一节）：万神院 60【静思】、90【复诵】—— 普通选牌时花 1 次剩余的【跳过】，
## 把没选的一张留到下一次普通选牌。纯逻辑，状态在 [member LevelModule.still]（没用过 = 空，不写进存档）。
##
## - 每局一次，只存一张。这一次照常选别的；质变位、初种、甄选、改信重选不能存，也不算「下一次」。角色牌不能存。
## - 下一次普通选牌照常抽完，这张顶掉一张不是保底的普通牌（本来就抽到了 = 已经在了）。一旦出现，次数就用掉了，选不选都一样。
## - 到时候出不了（禁用、暂避、改信、失去前置、没有能顶的位置）：退回那次跳过，这一局还能再用。
## - 复诵：可以改成隔一次再出现；中间那一次可以放弃，不退。
class_name StillPick
extends RefCounted

const CARD := "card"
const LATE := "late"
## 还要再等几次普通选牌；没有这个键 = 还在存它的那一次里（能改能松）
const WAIT := "wait"


static func card(lv: LevelModule) -> String:
	return String(lv.still.get(CARD, ""))


## 存它的那一次还没选完
static func marking(lv: LevelModule) -> bool:
	return card(lv) != "" and not lv.still.has(WAIT)


## 这一次选完了，等着出现
static func waiting(lv: LevelModule) -> bool:
	return card(lv) != "" and lv.still.has(WAIT)


## 眼下这一批能不能存牌（换一张、松开也算）
static func open(lv: LevelModule) -> bool:
	var run := lv.run_state()
	if run == null or not run.faith_still or lv.still_used or waiting(lv) or not _plain_round(lv) or KitTools.plain_of(lv).size() < 2:
		return false
	return marking(lv) or lv.skips_left() > 0


static func _plain_round(lv: LevelModule) -> bool:
	return lv.plain_offer() and lv.repicks_left() <= 0


## 存下 / 换成 / 松开这一张。松开退回那次跳过
static func mark(lv: LevelModule, cid: String) -> bool:
	if not open(lv) or not KitTools.plain_of(lv).has(cid):
		return false
	if card(lv) == cid:
		_give_back(lv)
		return true
	if not marking(lv):
		lv.skips_used += 1
	lv.still[CARD] = cid
	return true


## 复诵：隔一次再出现
static func late_open(lv: LevelModule) -> bool:
	return lv.run_state() != null and lv.run_state().faith_late and marking(lv)


static func set_late(lv: LevelModule, on: bool) -> bool:
	if not late_open(lv):
		return false
	lv.still[LATE] = on
	return true


## 复诵：中间那一次可以放弃，不退次数
static func can_drop(lv: LevelModule) -> bool:
	return waiting(lv) and int(lv.still[WAIT]) > 0 and _plain_round(lv)


static func drop(lv: LevelModule) -> bool:
	if not can_drop(lv):
		return false
	lv.still = {}
	lv.still_used = true
	return true


static func _give_back(lv: LevelModule) -> void:
	lv.skips_used = maxi(0, lv.skips_used - 1)
	lv.still = {}


## 出不了了：退回那次跳过，告诉玩家一声
static func refund(lv: LevelModule) -> void:
	var cid := StringName(card(lv))
	if cid == &"":
		return
	_give_back(lv)
	lv.note_still(cid)


## 拿走了 [param cid]：拿的就是存着的那张，等于没存
static func on_pick(lv: LevelModule, cid: StringName) -> void:
	if marking(lv) and card(lv) == String(cid):
		_give_back(lv)


## 一次选牌结束（选了、跳过了）；[param plain] = 普通选牌
static func on_close(lv: LevelModule, plain: bool) -> void:
	if not plain or card(lv) == "":
		return
	if marking(lv):
		lv.still[WAIT] = 1 if bool(lv.still.get(LATE, false)) else 0
	else:
		lv.still[WAIT] = maxi(0, int(lv.still[WAIT]) - 1)


## 这张牌禁用了
static func on_removed(lv: LevelModule, cid: String) -> void:
	if card(lv) == cid:
		refund(lv)


## 重选换了一批：还在存它的那一次里、这张换掉了就松开
static func on_reroll(lv: LevelModule) -> void:
	if marking(lv) and not KitTools.plain_of(lv).has(card(lv)):
		_give_back(lv)


## 新的一批普通牌抽好了：到时候了就把存的那张放进去。[param shun] = 本趟暂避的
static func on_drawn(lv: LevelModule, shun: Array[String]) -> void:
	if not waiting(lv) or int(lv.still[WAIT]) > 0:
		return
	var cid := card(lv)
	if not lv.offer_ids.has(cid):
		var at := -1 if shun.has(cid) or not lv.eligible(StringName(cid)) else KitTools.spare_slot(lv, cid)
		if at < 0:
			refund(lv)
			return
		lv.offer_ids[at] = cid
	lv.still = {}
	lv.still_used = true
