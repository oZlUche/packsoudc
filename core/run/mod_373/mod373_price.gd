## MOD-373：商店回售标价与破损折价。逐件把买价、卖价、随身技能价拆成每一步（基础价值、哪类倍率、乘出来的小数、取整、保底、出售比例、向下取整），
## 与原 price_for / sell_price_for / belt_price_of 对照；商人棋盘上每件的挂价说明来源（这次卖给他的按收购价 / 其余按售价），
## 按 UID 认件、不按名字；询价只读，前后核钱包、钱袋、回售表不变；重开同一家店再读挂价。只核定价，不碰交易和找零。
class_name Mod373Price
extends RefCounted

const K := preload("res://core/run/mod_373/mod373_keys.gd")
const S := preload("res://core/run/shop_session.gd")


## 买价每一步
static func buy_steps(def: ItemDef, rules: EconomyRules, mult: float = 1.0) -> Dictionary:
	var base := ItemValue.of(def)
	var out := {"defined": def != null, "base": base, "kind": "", "factor": 1.0, "raw": 0.0, "rounded": 0, "floor1": false, "final": 0, "orig": S.price_for(def, rules, mult)}
	if def != null and def.is_bullion():
		out["kind"] = "bullion"
		out["factor"] = rules.bullion_premium if rules != null else 1.0
	else:
		out["kind"] = "normal" if def != null else "missing"
		out["factor"] = (rules.shop_price_mult if rules != null else 1.0) * mult
	out["raw"] = float(base) * float(out["factor"])
	out["rounded"] = roundi(float(out["raw"]))
	out["floor1"] = int(out["rounded"]) < 1
	out["final"] = maxi(1, int(out["rounded"]))
	out["same"] = int(out["final"]) == int(out["orig"])
	return out


## 卖价每一步（不吃 buff 倍数）
static func sell_steps(def: ItemDef, inst: ItemInstance, rules: EconomyRules) -> Dictionary:
	var out := {"defined": def != null, "list": 0, "broken": false, "ratio": null, "broken_raw": null, "broken_rounded": null, "broken_floor1": false,
		"sell_ratio": rules.shop_sell_ratio if rules != null else 0.5, "raw": 0.0, "final": 0, "orig": S.sell_price_for(def, inst, rules)}
	if def == null:
		out["same"] = int(out["orig"]) == 0
		return out
	var buy := buy_steps(def, rules, 1.0)
	var price := float(buy["final"])
	out["list"] = buy["final"]
	if inst != null and inst.is_broken():
		out["broken"] = true
		out["ratio"] = def.wear.broken_value_ratio
		out["broken_raw"] = price * def.wear.broken_value_ratio
		out["broken_rounded"] = roundf(float(out["broken_raw"]))
		out["broken_floor1"] = float(out["broken_rounded"]) < 1.0
		price = maxf(1.0, float(out["broken_rounded"]))
	out["raw"] = price * float(out["sell_ratio"])
	out["final"] = maxi(0, floori(float(out["raw"])))
	out["same"] = int(out["final"]) == int(out["orig"])
	return out


## 随身技能价每一步
static func belt_steps(skill_id: StringName, rules: EconomyRules, mult: float) -> Dictionary:
	var def := BeltSkillDef.find(skill_id)
	var out := {"defined": def != null, "price": def.price if def != null else 0, "factor": (rules.shop_price_mult if rules != null else 1.0) * mult}
	out["raw"] = float(out["price"]) * float(out["factor"])
	out["final"] = maxi(1, roundi(float(out["raw"]))) if def != null else 0
	return out


## 商人棋盘上一件的挂价：{uid, id, price, source: resale | list, list}；按 UID 认，不按名字
static func tag_of(session: ShopSession, inst: ItemInstance) -> Dictionary:
	if inst == null:
		return {"uid": -1, "price": session.tag_price(null), "source": "none"}
	var list := session.price_of(inst.def)
	var src := "resale" if session.resale.has(inst.uid) else "list"
	var mine := int(session.resale[inst.uid]) if src == "resale" else list
	return {"uid": inst.uid, "id": String(inst.def.id), "price": mine, "orig": session.tag_price(inst), "source": src, "list": list,
		"sold_in": bool(inst.state.get(S.SOLD_IN_KEY, false)), "same": mine == session.tag_price(inst)}


## 只读快照：钱包、钱袋、回售表、桌上两份清单
static func ledger(session: ShopSession) -> String:
	var bal: Variant = null
	if session.wallet != null:
		bal = session.wallet.balance
	return JSON.stringify([bal, session.purse, session.resale, session.taken, session.given,
		session.my_coins, session.his_coins], "", true)


## 全店询价：每件挂价、每格随身技能价，前后账目不变
static func quote_all(session: ShopSession, raw: Variant = null) -> Dictionary:
	var key := K.resolve(raw)
	if not key["on"]:
		return key
	var before := ledger(session)
	var rows: Array = []
	for v in session.board.items():
		rows.append(tag_of(session, v as ItemInstance))
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["uid"]) < int(b["uid"]))
	var belt: Array = []
	for i in session.belt_offers.size():
		var sid := StringName(String(session.belt_offers[i]["id"]))
		var st := belt_steps(sid, session.rules, session.price_mult)
		st["offer"] = int(session.belt_offers[i]["price"])
		st["orig"] = session.belt_price_of(sid)
		belt.append(st)
	return {"on": true, "rows": rows, "belt": belt, "unchanged": before == ledger(session)}
