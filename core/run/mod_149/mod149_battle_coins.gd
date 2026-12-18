## MOD-149：普通战斗的金币与战利品各自结算。继承原 [NodeEvents]，只接管打赢后的那一笔金币（_pay_battle_reward）：
## 每场（点 + 这个点第几场，按 battle_finished 计）记一行账：赢没赢、应付（breakdown 的只读构成）、实付、记没记过。
## 开着时照原服务付（强度、深度、难度、奖励倍率、原取整全不动），按场次只付一次：同一场的重复胜利通知不再付；
## 关着（battle.coins = false）时这一场记成「停付」不进账。缺钱包 / 缺经济规则同原服务不付，记下原因。
## 掉落、尸体、精英箱、事件奖励全走原服务，不当作已付金币的凭证；不重跑整场来补款。存读带着账，恢复后不重发。
class_name Mod149BattleCoins
extends NodeEvents

const KEY := "battle.coins"
const PREFIX := "mod149:"
const W_OFF := PREFIX + "off"            # 停金币：这一场不付
const W_WALLET := PREFIX + "no_wallet"   # 缺钱包或经济规则：原服务就不付
const W_DUP := PREFIX + "dup"            # 同一场的重复胜利通知：不再付
const W_LOST := PREFIX + "lost"          # 输了：本来就没有
const W_DIFF := PREFIX + "diff"          # 实付和应付对不上（不该出现；出现就照实记）

var coins_on: bool = true
var ledger: Dictionary = {}       # "点:第几场" → {node, seq, won, expected, paid, booked, why}
var fights_at: Dictionary = {}    # 点 id（字符串）→ 这个点打过几场
var dups: int = 0
var _current: Dictionary = {}     # 点 id（字符串）→ 这个点正在结算的那一场的键


func _init(p_graph: MapGraph = null, cfg: Dictionary = {}) -> void:
	super(p_graph)
	coins_on = bool(cfg.get(KEY, true))
	battle_finished.connect(_on_finished)


## 只读：这一场打赢该给多少，和原服务一样的算法与取整；不碰钱包、不动随机数
func breakdown(node: MapNode, content: Dictionary) -> Dictionary:
	var out := {"strength": int(content.get("strength", 0)), "depth": _depth_of(node) if node != null else 0.0,
		"difficulty": difficulty, "base": 0, "mult": 1.0, "amount": 0, "economy": economy != null}
	if economy == null:
		return out
	out["base"] = economy.battle_reward(int(out["strength"]), float(out["depth"]), difficulty)
	out["mult"] = hooks.run_context().battle_reward_mult
	out["amount"] = int(roundf(float(out["base"]) * float(out["mult"])))
	return out


static func key_of(node_id: int, seq: int) -> String:
	return "%d:%d" % [node_id, seq]


func _on_finished(node: MapNode, _result: BattleResult, won: bool) -> void:
	if node == null:
		return
	var at := str(node.id)
	var seq := int(fights_at.get(at, 0)) + 1
	fights_at[at] = seq
	var key := key_of(node.id, seq)
	var content: Dictionary = last_battle.get("content", node.content) if int(last_battle.get("node", -1)) == node.id else node.content
	ledger[key] = {"node": node.id, "seq": seq, "won": won, "expected": int(breakdown(node, content)["amount"]) if won else 0,
		"paid": 0, "booked": not won, "why": "" if won else W_LOST}
	_current[at] = key


## 原服务的那一笔，按场次只付一次
func _pay_battle_reward(node: MapNode, content: Dictionary) -> void:
	var key := String(_current.get(str(node.id), ""))
	if key == "" or not ledger.has(key):
		return     # 没有对应的一场（不是打赢后来的）：不付
	var row: Dictionary = ledger[key]
	if bool(row["booked"]):
		dups += 1
		return
	row["booked"] = true
	if not coins_on:
		row["why"] = W_OFF
		return
	if wallet == null or economy == null:
		row["why"] = W_WALLET
		return
	var bal0 := wallet.balance
	super(node, content)
	row["paid"] = wallet.balance - bal0
	row["why"] = "" if int(row["paid"]) == int(row["expected"]) else W_DIFF


## 这个点各场的账（按场次）
func rows_at(node_id: int) -> Array:
	var out: Array = []
	for seq in range(1, int(fights_at.get(str(node_id), 0)) + 1):
		out.append(ledger.get(key_of(node_id, seq), {}))
	return out


func paid_total() -> int:
	var n := 0
	for k in ledger:
		n += int((ledger[k] as Dictionary)["paid"])
	return n


#region 存读
func coins_to_dict() -> Dictionary:
	return {"on": coins_on, "ledger": ledger.duplicate(true), "fights_at": fights_at.duplicate(), "dups": dups,
		"current": _current.duplicate()}


func coins_from_dict(d: Dictionary) -> void:
	coins_on = bool(d.get("on", coins_on))
	ledger = {}
	var src: Dictionary = d.get("ledger", {})
	for k in src:
		var r: Dictionary = src[k]
		ledger[String(k)] = {"node": int(r.get("node", -1)), "seq": int(r.get("seq", 0)), "won": bool(r.get("won", false)),
			"expected": int(r.get("expected", 0)), "paid": int(r.get("paid", 0)), "booked": bool(r.get("booked", false)),
			"why": String(r.get("why", ""))}
	fights_at = {}
	var f: Dictionary = d.get("fights_at", {})
	for k in f:
		fights_at[String(k)] = int(f[k])
	dups = int(d.get("dups", 0))
	_current = {}
	var c: Dictionary = d.get("current", {})
	for k in c:
		_current[String(k)] = String(c[k])
#endregion
