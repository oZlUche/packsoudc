class_name P07BattleReceipt
extends RefCounted
## P07-L1-15 战后金币实收与余额（docs/collaboration/推进/发布/P07-L1-15.md；设计见发布卡所链的本批设计第 1 节）。
##
## 只记账，不发钱：胜利那一场在真实支付点（[method NodeEvents._pay_battle_reward]）交来的数，原样记进本局 [member RunState.battle_receipt]。
## - 出发（候选开关开着、不是教程章）建本局状态；旧局、关着时没有这个键 = 原路，存档不多一个字节。
## - 一场打赢（[signal NodeEvents.battle_finished] won）先锁定一笔「结算中」：槽位、远征、地图、遭遇（点与类型）、第几笔，合成结算身份 `id`。
##   搜刮通知可能早于入账，界面拿这个身份去对，不按「最后一笔」猜。
## - 支付点交来基础额、战斗修正后、入账前余额、钱包实际增量（[method Wallet.earn] 的返回值，含钱包加成）→「已入账」。
##   同一笔再交一遍（重复回调）不重记；零额照记 +0（钱包不发信号，这里照样知道是零）。
## - 展示：第一次展示亮一次（[method light]）；展示结束（离开搜刮 / 战果）→「已离开」，之后只见余额。立即关闭（还在结算中就离开）同样记离开。
## - 余额永远读钱包现值：夹进来的任务奖励、之后的花销只改余额，不改本战实收。
## 所有角色共用这一份账；本模块从不调用钱包写入。
##
## 状态：{v, run_key, slot, map, seq, current, book: [笔]}；笔 = {id, node, type, battle, seq, state, lit, base, merit, got, before, after, filled}
## （filled = 支付点交过数；对外的副本不带）

const SETTLING := "settling"
const PAID := "paid"
const LEFT := "left"
const STATES := [SETTLING, PAID, LEFT]
## 一局最多留几笔（老的「已离开」先丢；L1-17 按身份读最近的账）
const KEEP := 64

const TEXT := {
	"gain": {"zh": "本战 +%s", "en": "This fight +%s"},
	"settling": {"zh": "结算中", "en": "Settling"},
	"paid": {"zh": "已入账", "en": "Paid in"},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


#region 状态
## 出发时建本局状态（候选开关开着、不是教程章才调）。[param slot] = 存档槽
static func start(run: RunState, slot: int) -> void:
	if run == null:
		return
	run.battle_receipt = {"v": 1, "run_key": run.run_id, "slot": slot, "map": String(run.chapter.id) if run.chapter != null else "",
		"seq": 0, "current": "", "book": []}


## 本局建过状态（属于这一局）
static func mine(run: RunState) -> bool:
	return run != null and not run.battle_receipt.is_empty() and String(run.battle_receipt.get("run_key", "")) == run.run_id


## 读档：认得的键才收，数一律回到整数（JSON 读回是小数）；认不得 = 空（原路）
static func load_state(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var d := raw as Dictionary
	if int(d.get("v", 0)) != 1 or not (d.get("run_key", null) is String):
		return {}
	var s := {"v": 1, "run_key": String(d["run_key"]), "slot": int(d.get("slot", 0)), "map": String(d.get("map", "")),
		"seq": maxi(0, int(d.get("seq", 0))), "current": String(d.get("current", "")), "book": []}
	for raw_row in d.get("book", []):
		if raw_row is Dictionary:
			var row := _row_of(raw_row as Dictionary)
			if not row.is_empty():
				(s["book"] as Array).append(row)
	return s


static func _row_of(r: Dictionary) -> Dictionary:
	var id := String(r.get("id", ""))
	var st := String(r.get("state", ""))
	if id == "" or not STATES.has(st):
		return {}
	return {"id": id, "node": int(r.get("node", -1)), "type": String(r.get("type", "")), "battle": String(r.get("battle", "")),
		"seq": int(r.get("seq", 0)), "state": st, "lit": bool(r.get("lit", false)), "base": int(r.get("base", 0)), "merit": int(r.get("merit", 0)),
		"got": int(r.get("got", 0)), "before": int(r.get("before", 0)), "after": int(r.get("after", 0)), "filled": bool(r.get("filled", false))}
#endregion


#region 记账
## 一场打赢：锁定一笔「结算中」，返回结算身份。[param last_battle] = [member NodeEvents.last_battle]（取类型与战斗号，没有也行）
static func open(run: RunState, node: MapNode, last_battle: Dictionary = {}) -> String:
	if not mine(run) or node == null:
		return ""
	var st := run.battle_receipt
	st["seq"] = int(st["seq"]) + 1
	var id := "%d:%s:%s:%d:%d" % [int(st["slot"]), String(st["run_key"]), String(st["map"]), node.id, int(st["seq"])]
	var row := {"id": id, "node": node.id, "type": String(last_battle.get("type", node.type)), "battle": String(last_battle.get("battle_id", "")),
		"seq": int(st["seq"]), "state": SETTLING, "lit": false, "base": 0, "merit": 0, "got": 0, "before": 0, "after": 0, "filled": false}
	(st["book"] as Array).append(row)
	st["current"] = id
	_trim(st)
	return id


## 支付点交来这一场的钱：[param paid] = {receipt, base, merit, before, got, after}（[signal NodeEvents.battle_paid]）。
## receipt = 打赢时 [method open] 给的结算身份（挂在 [member NodeEvents.last_battle] 上随支付交回）：只填这一笔。
## 找不到、点不对、已经入过账（重复回调 / 跨场晚到）一律不收，返回 false；从不因为一笔支付新建账、不切走当前这一笔。
## 不带身份的调用只认最近锁定、同一个点、还没入账的那一笔
static func pay(run: RunState, node: MapNode, paid: Dictionary) -> bool:
	if not mine(run) or node == null:
		return false
	var id := String(paid.get("receipt", ""))
	var row := _find(run, id if id != "" else String(run.battle_receipt.get("current", "")))
	if row.is_empty() or int(row["node"]) != node.id or bool(row["filled"]):
		return false
	for k in ["base", "merit", "got", "before", "after"]:
		row[k] = int(paid.get(k, 0))
	row["filled"] = true
	if String(row["state"]) == SETTLING:
		row["state"] = PAID
	return true


## 展示结束（离开搜刮 / 战果屏）：这一笔记「已离开」，之后只见余额。结算中就离开（立即关闭）同样记离开，晚到的钱照记、不再亮
static func leave(run: RunState, id: String) -> bool:
	var row := _find(run, id)
	if row.is_empty() or String(row["state"]) == LEFT:
		return false
	row["state"] = LEFT
	return true


## 第一次展示：亮一次（返回 true）；之后（含存退读回）不再亮
static func light(run: RunState, id: String) -> bool:
	var row := _find(run, id)
	if row.is_empty() or bool(row["lit"]) or String(row["state"]) == LEFT:
		return false
	row["lit"] = true
	return true
#endregion


#region 读数
## 按结算身份读一笔（副本；没有 = 空）。给 L1-17 的账目接口
static func entry(run: RunState, id: String) -> Dictionary:
	var row := _find(run, id)
	return _public(row)


## 最近锁定的那一笔（副本；没有 = 空）
static func current(run: RunState) -> Dictionary:
	return entry(run, String(run.battle_receipt.get("current", ""))) if mine(run) else {}


## 本局全部账（副本，先到先列）
static func book(run: RunState) -> Array:
	var out: Array = []
	if mine(run):
		for row in run.battle_receipt["book"]:
			out.append(_public(row))
	return out


## 界面要的一行：余额（钱包现值）、本战实收、状态、要不要写「本战 +N」（已入账且还没离开）。[param id] 空 = 最近一笔
static func view(run: RunState, id: String = "") -> Dictionary:
	if not mine(run):
		return {}
	var row := _find(run, id if id != "" else String(run.battle_receipt.get("current", "")))
	var balance := run.wallet.balance if run.wallet != null else 0
	if row.is_empty():
		return {"id": "", "balance": balance, "state": "", "got": 0, "gain": false}
	return {"id": String(row["id"]), "balance": balance, "state": String(row["state"]), "got": int(row["got"]),
		"gain": String(row["state"]) == PAID}


## 搜刮 / 战果页该认哪一笔：最近锁定的那一笔还没离开、就在玩家脚下这个点；否则空（这一页只见余额）
static func page_id(run: RunState) -> String:
	if not mine(run):
		return ""
	var row := _find(run, String(run.battle_receipt.get("current", "")))
	if row.is_empty() or String(row["state"]) == LEFT:
		return ""
	if run.travel != null and int(row["node"]) != run.travel.current_id:
		return ""
	return String(row["id"])


## 地图入账日志写哪个数：候选开着、这个点刚入过账 = 钱包实收；否则原样（旧的发奖数）
static func log_amount(run: RunState, node: MapNode, fallback: int) -> int:
	if not mine(run) or node == null:
		return fallback
	var row := _find(run, String(run.battle_receipt.get("current", "")))
	return int(row["got"]) if not row.is_empty() and int(row["node"]) == node.id and bool(row["filled"]) else fallback
#endregion


static func _find(run: RunState, id: String) -> Dictionary:
	if not mine(run) or id == "":
		return {}
	for row in run.battle_receipt["book"]:
		if String((row as Dictionary)["id"]) == id:
			return row
	return {}


static func _public(row: Dictionary) -> Dictionary:
	if row.is_empty():
		return {}
	var out := row.duplicate()
	out.erase("filled")
	return out


static func _trim(st: Dictionary) -> void:
	var rows: Array = st["book"]
	while rows.size() > KEEP:
		var drop := -1
		for i in rows.size():
			if String((rows[i] as Dictionary)["state"]) == LEFT:
				drop = i
				break
		rows.remove_at(drop if drop >= 0 else 0)
