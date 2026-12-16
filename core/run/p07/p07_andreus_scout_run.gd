## P07-L1-07 · 安德烈乌斯「留空与探头」的真实出征（[发布卡](docs/collaboration/推进/发布/P07-L1-07.md)，A1 = 01P3 藏身）。
##
## - 谁有：只有明确选了无信者出征的安德烈乌斯（[P07FaithlessRun] 那份选择账），在 6 / 12 / 18 / 24 / 30 级正常质变位上拿到
##   01P3（[constant P07FaithlessRun.WIRED] 里多了它）。改信 = 暂停；旧档没有选择账 = 没有。
## - 什么时候生效：开战那一刻（[method RunState.compile_player]）同一只包里有一块连续 2×2 可用空格（四格都是这只包的格、
##   没缺格、没放东西）。两只包拼出来的不算；多块只算一次；填掉一格、那只包里就没有别的整块时不算。
## - 效果：对方第一次直接命中在格挡、护甲之后仍要扣的生命，最多抵消 [constant CAP]（受伤结算
##   [method DamageResolver.resolve] 里的 [member CombatantRuntime.hit_ward]）。余 18 扣 0、余 19 扣 1，后面的段照常；
##   全挡住的那一下、持续伤害都不用掉它。
## - 2×2 的判法照 1V `2a4d9c97e` 的 [code]block_owner / hide_spots / cross_spots[/code]（按真实格子：包的形状、缺格、棋盘上每件东西），
##   在这里重写一份（只读棋盘，不改 1V 的演练）。
class_name P07AndreusScoutRun
extends RefCounted

const HIDE := "01P3"
## 最多抵消的生命
const CAP := 18.0
const BLOCK: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]

#region 原因
const W_NOT_HELD := "not_held"       # 没拿到藏身
const W_PAUSED := "paused"           # 拿了，但现在不是无信（改信 / 旧档）
const W_NONE := "no_block"           # 没有哪只包自己留着 2×2
const W_CROSS := "cross_only"        # 只有两只包拼出来的 2×2（不算）
#endregion

const TEXT := {
	"w_not_held": {"zh": "没有【藏身】", "en": "No [Hiding Place]"},
	"w_paused": {"zh": "【藏身】暂停：这一趟现在不是无信者", "en": "[Hiding Place] paused: not faithless on this run now"},
	"w_no_block": {"zh": "【藏身】：没有哪只包留着 2×2 空位", "en": "[Hiding Place]: no bag has a free 2×2"},
	"w_cross_only": {"zh": "【藏身】：两只包拼出来的空位不算", "en": "[Hiding Place]: a 2×2 made by two bags doesn't count"},
	"w_ready": {"zh": "【藏身】：开战时这样摆就生效", "en": "[Hiding Place]: works if you start the fight like this"},
	# QA-Faithless-Scout (L1-07 display): zh as ruled (acceptance skill-yield-core); en is a draft for Codex
	"w_many": {"zh": "任一块即可，每战一次", "en": "Any one block will do, once per fight"},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


#region 2×2
## 以 [param at] 为左上角的 2×2：四格都能放、都空、都在同一只包里 → 那只包的编号；都空但跨了包 → -1；否则 0
static func block_owner(board: GridInventory, at: Vector2i) -> int:
	var owner := GridInventory.EMPTY_UID
	var cross := false
	for d in BLOCK:
		var c := at + d
		if not board.is_covered(c) or board.cell_uid(c) != GridInventory.EMPTY_UID:
			return 0
		var b := board.bag_at(c)
		if b == GridInventory.EMPTY_UID:
			return 0
		if owner == GridInventory.EMPTY_UID:
			owner = b
		elif b != owner:
			cross = true
	return -1 if cross else owner


## 各包自己留着的 2×2：[{bag, at}]，按包编号、再逐行
static func spots(board: GridInventory) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if board == null:
		return out
	for y in board.size.y - 1:
		for x in board.size.x - 1:
			var owner := block_owner(board, Vector2i(x, y))
			if owner > 0:
				out.append({"bag": owner, "at": Vector2i(x, y)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := a["at"] as Vector2i
		var pb := b["at"] as Vector2i
		return [int(a["bag"]), pa.y, pa.x] < [int(b["bag"]), pb.y, pb.x])
	return out


## 只有跨包才拼得出的 2×2（左上角）
static func cross_spots(board: GridInventory) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if board == null:
		return out
	for y in board.size.y - 1:
		for x in board.size.x - 1:
			if block_owner(board, Vector2i(x, y)) < 0:
				out.append(Vector2i(x, y))
	return out


## 这样的棋盘：""（有）、[constant W_CROSS] 或 [constant W_NONE]
static func board_why(board: GridInventory) -> String:
	if not spots(board).is_empty():
		return ""
	return W_CROSS if not cross_spots(board).is_empty() else W_NONE
#endregion


#region 本局
## 拿着藏身、现在是无信者（改信暂停、旧档没有）
static func held(run: RunState) -> bool:
	return P07FaithlessRun.holds(run, HIDE)


## ""（这一刻开战就生效）或 W_*
static func why(run: RunState) -> String:
	if run == null or not P07FaithlessRun.chosen(run).has(HIDE):
		return W_NOT_HELD
	if not held(run):
		return W_PAUSED
	return board_why(run.board)


## 这一刻开战挂的规则（不生效 = null）：[method RunState.compile_player] 调
static func rule_for(run: RunState) -> AbilityRule:
	if why(run) != "":
		return null
	var first: Dictionary = spots(run.board)[0]
	return rule(CAP, int(first["bag"]), first["at"] as Vector2i)


## 一条藏身规则（最多抵消 [param cap]；[param bag_uid] / [param at] 只给战记）
static func rule(cap: float, bag_uid: int = 0, at: Vector2i = Vector2i.ZERO) -> AbilityRule:
	var fx := P07AndreusScoutRunEffect.new()
	fx.cap = cap
	fx.bag_uid = bag_uid
	fx.at = at
	var trig := FaithMechanicTrigger.new()
	trig.events = [BattleEvent.BATTLE_START, BattleEvent.DAMAGE] as Array[StringName]
	var out := AbilityRule.new()
	out.trigger = trig
	out.cadence = Always.new()
	out.effects.append(fx)
	return out


## 一场打完的藏身账：{ready（开战挂上了）, used（抵消了一下）, warded, lost（那一下实际掉的血）, at（第几秒，定点）, uid（对方哪件）}；
## 另 hp_lost：这一场己方一共掉的血（定点，含藏身那一下）。己方身上的三种「第一下」分开记（QA-Faithless-Scout L1-07），
## 每条 {at, seq（战记里第几条，同一刻按它排先后）, amount（实扣）, warded, raw, block, absorbed, direct}，没有 = {}：
## - first_hit：对方第一次直接命中（不论格挡、护甲全挡住，还是被藏身抵掉，都记）
## - first_ward：被【藏身】抵消的那一段（整下抵掉、实扣 0 也记）
## - first_hp：己方第一次真正掉血（实扣 > 0，不论来源）；整下被抵掉或全挡住的不算。探头、开场效果要「首次掉血」只取这一条
static func ledger(res: BattleResult) -> Dictionary:
	var out := {"ready": false, "used": false, "warded": 0, "lost": 0, "at": -1, "uid": 0, "hp_lost": 0,
		"first_hit": {}, "first_ward": {}, "first_hp": {}}
	if res == null:
		return out
	for i in res.log.size():
		var e := res.log[i] as BattleEvent
		if e == null:
			continue
		if e.name == BattleEvent.EFFECT_RESOLVED and e.side == 0 and P07AndreusScoutRunText.handles(e.payload):
			match String(e.payload.get("act", "")):
				P07AndreusScoutRunText.A_READY:
					out["ready"] = true
				P07AndreusScoutRunText.A_USED:
					out["used"] = true
					out["warded"] = int(e.payload.get("warded", 0))
					out["lost"] = int(e.payload.get("lost", 0))
					out["at"] = e.time
					out["uid"] = int(e.payload.get("uid", 0))
		elif e.name == BattleEvent.DAMAGE and e.side == 0:
			var amt := e.get_int(&"amount")
			if amt > 0:
				out["hp_lost"] = int(out["hp_lost"]) + amt
			var foe_hit := bool(e.payload.get("direct", false)) and int(e.payload.get("source_side", -1)) == 1
			if foe_hit and (out["first_hit"] as Dictionary).is_empty():
				out["first_hit"] = _seg(e, i)
			if e.get_int(&"warded") > 0 and (out["first_ward"] as Dictionary).is_empty():
				out["first_ward"] = _seg(e, i)
			if amt > 0 and (out["first_hp"] as Dictionary).is_empty():
				out["first_hp"] = _seg(e, i)
	return out


## 账里的一段伤害（[method ledger]）
static func _seg(e: BattleEvent, seq: int) -> Dictionary:
	return {"at": e.time, "seq": seq, "amount": e.get_int(&"amount"), "warded": e.get_int(&"warded"), "raw": e.get_int(&"raw"),
		"block": e.get_int(&"block"), "absorbed": e.get_int(&"absorbed"), "direct": bool(e.payload.get("direct", false))}
#endregion
