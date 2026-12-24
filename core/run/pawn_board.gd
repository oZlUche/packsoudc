## PAWN-01 店里的押台（docs/plans/2026-12-24-pawn-and-chests.md 第一节）：一块 3×3 的小棋盘，这一局的店共用。
##
## - 押一件：按这家店平常收购价的八成拿现钱，从商人的钱袋里出（钱袋不够就不收）。行商的行情价不算在内，也不占名额。
## - 这一局里走到哪家店都能赎：当时到手的钱再加一成，向上取整，钱进那家店的钱袋。
## - 不能卖的也不能押（[method ShopSession.refuse_reason]）；没付钱的货不能押。
## - 押着的不在身上：不进 [method RunState._owned_now]，负重、条件、战斗、结算都看不见它。离开这一局时没赎的归商人。
## 东西怎么挪都行（拖、双击、按钮），挪完叫 [method sync] 收付钱。存档在 [code]pawn[/code] 键下，没押东西不写
class_name PawnBoard
extends RefCounted

const SIZE := Vector2i(3, 3)
const BOARD_ID := 6
const SHARE_PCT := 80
const FEE_PCT := 10
const PAWN := &"pawn"
const REDEEM := &"pawn_redeem"

var board: GridInventory = Tray.new(SIZE, BOARD_ID, false)
## uid → 押的时候到手多少
var cash: Dictionary = {}
## uid → [原位, 朝向]：赎不起时放回去
var _spots: Dictionary = {}


## 押台上不顶替：压着别的就放不下（顶出来的那件会变成赎了没付钱）
class Tray extends GridInventory:
	func any_locked(uids: Array) -> bool:
		return not uids.is_empty()


## 这一局的押台；头一回用到时才有
static func of(run: RunState) -> PawnBoard:
	if run.pawn == null:
		run.pawn = PawnBoard.new()
	return run.pawn


#region 价钱
## 这家店押这一件给多少
static func offer_of(session: ShopSession, inst: ItemInstance) -> int:
	return floori(session.sell_price_of(inst.def, inst) * SHARE_PCT / 100.0)


## 到手 [param got] 的东西赎回来要多少
static func price_for(got: int) -> int:
	return got + ceili(got * FEE_PCT / 100.0)


func redeem_price(uid: int) -> int:
	return price_for(int(cash.get(uid, 0)))
#endregion


#region 押、赎
## 这一件为什么不能押；能押返回空串（放不放得下另看）
static func refuse(session: ShopSession, inst: ItemInstance) -> String:
	if session == null or not session.active:
		return UiText.t("shop.no_shop")
	if inst == null or inst.def == null:
		return UiText.t("shop.no_table")
	if session.is_merchants(inst.uid):
		return UiText.t("pawn.unpaid")
	var why := session.refuse_reason(inst)
	if why != "":
		return why
	if inst.state.has("role_loan"):
		return UiText.t("act.issued")
	var n := offer_of(session, inst)
	if n <= 0:
		return UiText.t("pawn.worthless")
	return UiText.t("pawn.purse") if session.purse < n else ""


## 把身上（棋盘、地上）的一件押上去，自动找位。返回原因，空串 = 押了
func pawn(run: RunState, session: ShopSession, uid: int) -> String:
	var home := run.holder_of(uid)
	var inst := home.get_item(uid) if home != null else null
	var why := refuse(session, inst)
	if why != "":
		return why
	if not InventoryService.transfer_auto(home, uid, board):
		return UiText.t("pawn.full")
	return String(sync(run, session)["why"])


## 赎回一件：先进棋盘，放不下到地上。返回原因，空串 = 赎了
func redeem(run: RunState, session: ShopSession, uid: int) -> String:
	if session == null or not session.active:
		return UiText.t("shop.no_shop")
	if not cash.has(uid) or not board.has_item(uid):
		return UiText.t("shop.no_table")
	if not run.wallet.can_afford(redeem_price(uid)):
		return short_text(run, uid)
	if not InventoryService.transfer_auto(board, uid, run.board) and not InventoryService.transfer_auto(board, uid, run.storage):
		return UiText.t("bag.no_room") % Names.of(board.get_item(uid).def)
	return String(sync(run, session)["why"])


func short_text(run: RunState, uid: int) -> String:
	return UiText.t("shop.gap_short") + CoinShort.coin(redeem_price(uid) - run.wallet.balance)


## 挪完之后对一次账：新上台的付钱给你，离台的收你的钱；不该押的、赎不起的放回原处。拿在手上还没放下的不动。
## 返回 {"pawned": [道具], "got": 到手, "redeemed": [道具], "paid": 付了, "why": 没成的原因}
func sync(run: RunState, session: ShopSession) -> Dictionary:
	var out := {"pawned": [], "got": 0, "redeemed": [], "paid": 0, "why": ""}
	if session == null or not session.active:
		return out
	for uid: int in cash.keys():
		var home: ItemContainer = null if board.has_item(uid) else run.holder_of(uid)
		if home == null:
			continue
		var inst := home.get_item(uid)
		var price := redeem_price(uid)
		if run.wallet.spend(price, REDEEM):
			session.move_cash(price)
			cash.erase(uid)
			_spots.erase(uid)
			out["redeemed"].append(inst)
			run.tally[String(Feats.PAWN_BACK)] = 1     # ACH-02
			out["paid"] += price
			continue
		out["why"] = short_text(run, uid)
		_eject_new(run)     # 它原来的位子可能刚被占了
		home.remove(uid)
		if not board.place(inst, _spots[uid][0], int(_spots[uid][1])):
			board.try_add(inst)
	for v in board.items().duplicate():
		var inst := v as ItemInstance
		if cash.has(inst.uid):
			continue
		var why := refuse(session, inst)
		if why != "":
			out["why"] = why
			_give_back(run, inst)
			continue
		var n := offer_of(session, inst)
		session.move_cash(-n)
		cash[inst.uid] = run.wallet.earn(n, PAWN)
		out["pawned"].append(inst)
		out["got"] += int(cash[inst.uid])
	for v in board.items():
		_spots[(v as ItemInstance).uid] = [(v as ItemInstance).origin, (v as ItemInstance).rotation]
	return out


func _eject_new(run: RunState) -> void:
	for v in board.items().duplicate():
		if not cash.has((v as ItemInstance).uid):
			_give_back(run, v as ItemInstance)


func _give_back(run: RunState, inst: ItemInstance) -> void:
	board.remove(inst.uid)
	if not run.board.try_add(inst, true):
		run.storage.admit(inst)
#endregion


## 押着几件、值多少（撤离时提醒用）
static func left(run: RunState) -> int:
	return run.pawn.board.item_count() if run != null and run.pawn != null else 0


static func left_value(run: RunState) -> int:
	var n := 0
	if left(run) > 0:
		for v in run.pawn.board.items():
			n += ItemValue.of((v as ItemInstance).def)
	return n


#region 存档
func to_dict() -> Dictionary:
	var got := {}
	for uid: int in cash:
		got[str(uid)] = int(cash[uid])
	return {"board": board.to_dict(), "cash": got}


## 放不回台上的（定义改了）进 [param lost]，由调用方安置
static func from_save(raw: Variant, items: ItemDatabase, lost: Array) -> PawnBoard:
	if not raw is Dictionary or not (raw as Dictionary).get("board", null) is Dictionary:
		return null
	var out := PawnBoard.new()
	var got: Dictionary = raw["cash"] if raw.get("cash", null) is Dictionary else {}
	var box := GridInventory.from_dict(raw["board"], items, Vector2i.ZERO, lost)
	for v in box.items().duplicate():
		var inst := v as ItemInstance
		var at := [inst.origin, inst.rotation]
		var seq := inst.placed_seq
		box.remove(inst.uid)
		if not out.board.place(inst, at[0], int(at[1])) and not out.board.try_add(inst):
			lost.append(inst)
			continue
		inst.placed_seq = seq
		out.cash[inst.uid] = maxi(1, int(got.get(str(inst.uid), 1)))
		out._spots[inst.uid] = [inst.origin, inst.rotation]
	return out if not out.cash.is_empty() else null
#endregion
