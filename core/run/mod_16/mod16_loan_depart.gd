## MOD-16 A2：开局页到真实出发之间的借包判定（纯函数）。
##
## [method ticket] 把这一页此刻的样子抄成一份出发判定：角色、章节、借包有效值与原因、下一趟号、棋盘上每件实例的位置与借包标记、
## 卸下的借包、包架。玩家确认时拿一份，提交时再拿一份，[method stale] 比两份：换了角色或章节、借包开关变了、下一趟号变了
## （别处已出发）、挪了包或东西，旧确认都作废。作废时什么都不做，交回准备页重新确认。
class_name Mod16LoanDepart
extends RefCounted

const R := preload("res://core/run/mod_16/mod16_loan_rules.gd")

const VERSION := 1

const W_OK := ""
const W_EMPTY := "no_ticket"      # 没有确认过
const W_ROLE := "role"            # 换了角色
const W_CHAPTER := "chapter"      # 换了章节
const W_SWITCH := "switch"        # 借包有效值变了（关新借 / 重新打开）
const W_TRIP := "trip"            # 下一趟号变了
const W_LAYOUT := "layout"        # 棋盘上的包或东西挪了、增减了
const W_OFF_PAGE := "off_page"    # 卸下的借包变了
const W_LOANS_OFF := "loans_while_off"     # 关着，棋盘上却有这一页新摆的借包：先回准备页重摆


## 出发判定。[param eff]：[method Mod16LoanKeys.effective] 的结果
static func ticket(eff: Dictionary, ch: CharacterDef, chapter_id: String, board: GridInventory, off: Array, meta: MetaState) -> Dictionary:
	var snap := R.snapshot(board, meta, off)
	var slots: Array = []
	if board != null:
		for it in board.items():
			if P07ExpeditionBags.is_loan(it as ItemInstance):
				slots.append(P07ExpeditionBags.slot_of(it as ItemInstance))
	slots.sort()
	return {"v": VERSION, "ch": String(ch.id) if ch != null else "", "chapter": chapter_id, "on": bool(eff.get("on", false)),
		"why": String(eff.get("why", "")), "trip": P07ExpeditionBags.next_trip(meta, ch) if ch != null else 0,
		"board": snap["board"], "off": snap["off"], "rack": snap["rack"], "slots": slots}


## 旧确认还算不算数：空串 = 算数，否则 W_* 之一（按先后：角色、章节、开关、趟号、棋盘、卸下的）
static func stale(old: Dictionary, now: Dictionary) -> String:
	if old.is_empty():
		return W_EMPTY
	if String(old["ch"]) != String(now["ch"]):
		return W_ROLE
	if String(old["chapter"]) != String(now["chapter"]):
		return W_CHAPTER
	if bool(old["on"]) != bool(now["on"]):
		return W_SWITCH
	if int(old["trip"]) != int(now["trip"]):
		return W_TRIP
	if old["board"] != now["board"]:
		return W_LAYOUT
	if old["off"] != now["off"]:
		return W_OFF_PAGE
	return W_OK


## 这一页能不能按判定出发（不看旧确认）：关着时棋盘上不能有这一趟新摆的借包
static func page_why(t: Dictionary) -> String:
	if not bool(t["on"]) and not (t["slots"] as Array).is_empty():
		return W_LOANS_OFF
	return W_OK


## 出发后应记的那一趟（开着 = {trip, slots}；关着 = 空，不记）
static func expect_record(t: Dictionary) -> Dictionary:
	if not bool(t["on"]):
		return {}
	return {"ch": String(t["ch"]), "trip": int(t["trip"]), "slots": (t["slots"] as Array).duplicate()}
