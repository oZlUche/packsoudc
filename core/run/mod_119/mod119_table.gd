## MOD-119 地图商店交易盘与找零：在原 [ShopSession]（sync / can_deal / deal / cancel_table）之上加报价与确认，不改 ShopSession 与 MOD-06。
## 报价只读：按原价规则（tag 价 / 回购价、收购价、随身格价）在一份副本数字上逐件算两盘、补差、腰带实收与找零，
## 绑定 {点号, 这次进店, 每件物主 / UID / 定义 / 在哪 / 价, 双方钱袋, 腰带实际可收几格}。
## 确认：重查地图商店开关与是否还在店里，再算一遍、逐项一样才交原 deal 一次；成交后逐件核物主、成交事件与钱的变化。
## 撤单交原 cancel_table（所有权还原）。关地图商店：不成交，盘上东西照原规则各回各家（[method shut]），一件不吞。
## 不调用营地集市；营地集市开关不影响这里。账本 book = {v, done: {请求号: 回执}}
class_name Mod119Table
extends RefCounted

const PREFIX := "mod119:"
const X_OFF := "off"              # 地图商店关着 / 坏值
const X_LEFT := "left"            # 已离开这个点（旧请求）
const X_EMPTY := "empty"
const X_SHORT := "short"          # 补差不够：mine 你 / his 商人零钱不足
const X_STALE := "stale"
const X_REFUSED := "refused"      # 原 deal 不让成交，一分不动
const X_DONE := "done"
const X_MISMATCH := "mismatch"
const X_NO_RID := "no_request"
const X_CHECK := "check"          # 成交后对不上

const BLOCKED := [
	{"at": "ShopSession.deal", "need": "no quote / request id; a double tap after a refresh of the table deals the new table. The host must quote, then Mod119Table.confirm with the same ticket"},
	{"at": "ShopSession.belt_grant", "need": "grants while dealing; the quote needs a read-only room probe (opts.belt_room) to show how many belt slots will really be taken"},
]


static func new_book() -> Dictionary:
	return {"v": 1, "done": {}}


## 地图商店开关：MOD-06 的 map.shop；非布尔只停本项（不按 MOD-06 的「坏值沿用基线」）
static func gate(cfg: Mod06Config) -> String:
	if cfg == null:
		return ""
	if String(cfg.sources.get(Mod06Keys.SHOP, "")) == "invalid":
		return PREFIX + X_OFF + ":invalid"
	return "" if cfg.on(Mod06Keys.SHOP) else PREFIX + X_OFF + ":" + String(cfg.reasons.get(Mod06Keys.SHOP, "disabled"))


static func _where(s: ShopSession, uid: int) -> String:
	if s.board.has_item(uid):
		return "shop"
	if s.home_board != null and s.home_board.has_item(uid):
		return "board"
	if s.home_ground != null and s.home_ground.has_item(uid):
		return "ground"
	return ""


## 只读报价。opts：{belt_room: () -> int 腰带还能收几格（只读探针）；没给 = 全按能收算}
static func quote(s: ShopSession, cfg: Mod06Config, opts: Dictionary = {}) -> Dictionary:
	var out := {"ok": false, "why": ""}
	if s == null:
		out["why"] = PREFIX + X_LEFT
		return out
	out["why"] = gate(cfg)
	if out["why"] != "":
		return out
	if not s.active:
		out["why"] = PREFIX + X_LEFT
		return out
	# 副本数字：按「谁的、在哪」重算两份清单（同原 sync，不动真实桌面）
	var taken: Array = []
	var given: Array = []
	var left_goods := 0
	var right_goods := 0
	for uid in s.board.items().map(func(i: ItemInstance) -> int: return i.uid):
		if not s.is_merchants(uid):
			var inst := s.board.get_item(uid)
			var p := s.sell_price_of(inst.def, inst)
			given.append({"uid": uid, "def": String(inst.def.id), "owner": "player", "at": "shop", "price": p,
				"refuse": s.refuse_reason(inst)})
			right_goods += p
	var held := s.home_board.items() if s.home_board != null else []
	var lying := s.home_ground.items() if s.home_ground != null else []
	for raw in held + lying:
		var inst := raw as ItemInstance
		if s.is_merchants(inst.uid):
			var p := int(s.resale.get(inst.uid, s.price_of(inst.def)))
			taken.append({"uid": inst.uid, "def": String(inst.def.id), "owner": "merchant", "at": _where(s, inst.uid), "price": p})
			left_goods += p
	taken.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["uid"]) < int(b["uid"]))
	given.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["uid"]) < int(b["uid"]))
	var belts: Array = []
	var belt_goods := 0
	for i in s.belt_on:
		belts.append({"slot": i, "id": String(s.belt_offers[i]["id"]), "price": int(s.belt_offers[i]["price"])})
		belt_goods += int(s.belt_offers[i]["price"])
	var room := belts.size()
	if opts.get("belt_room") is Callable and (opts["belt_room"] as Callable).is_valid():
		room = maxi(0, int((opts["belt_room"] as Callable).call()))
	var bal := s.wallet.balance if s.wallet != null else 0
	# 原 settle：补差
	var d := left_goods + belt_goods - right_goods
	var mine := clampi(d, 0, bal) if d > 0 else 0
	var his := clampi(-d, 0, s.purse) if d < 0 else 0
	var short := ""
	if d > 0 and bal < d:
		short = "mine"
	elif d < 0 and s.purse < -d:
		short = "his"
	# 原 deal：随身格按序进腰带，收不下的退回不算钱
	var kept: Array = []
	var back: Array = []
	for b in belts:
		if kept.size() < room:
			kept.append(b)
		else:
			back.append(b)
	var left_after := left_goods + his
	for b in kept:
		left_after += int(b["price"])
	var paid := mini(mine, maxi(0, left_after - right_goods))
	var goods_left_after := left_after - his
	var change := mini(maxi(his, right_goods - goods_left_after), s.purse)
	out["taken"] = taken
	out["given"] = given
	out["belts"] = belts
	out["belt_room"] = room
	out["belt_kept"] = kept.map(func(b: Dictionary) -> int: return int(b["slot"]))
	out["belt_back"] = back.map(func(b: Dictionary) -> int: return int(b["slot"]))
	out["left"] = left_goods + belt_goods
	out["right"] = right_goods
	out["my_coins"] = mine
	out["his_coins"] = his
	out["short"] = short
	out["paid"] = paid
	out["change"] = change
	out["wallet"] = bal
	out["purse"] = s.purse
	out["wallet_after"] = bal - paid + change
	out["purse_after"] = s.purse + paid - change
	if taken.is_empty() and given.is_empty() and belts.is_empty():
		out["why"] = PREFIX + X_EMPTY
		return out
	for g in given:
		if String(g["refuse"]) != "":
			out["why"] = PREFIX + X_REFUSED + ":" + String(g["refuse"])
			return out
	if short != "":
		out["why"] = PREFIX + X_SHORT + ":" + short
		return out
	out["ok"] = true
	out["ticket"] = {"node": s.node.id if s.node != null else -1, "visit": s.get_instance_id(), "taken": taken, "given": given,
		"belts": belts, "belt_room": room, "wallet": bal, "purse": s.purse, "paid": paid, "change": change,
		"stamp": _stamp(s, taken, given, belts, room, bal)}
	return out


static func _stamp(s: ShopSession, taken: Array, given: Array, belts: Array, room: int, bal: int) -> String:
	return JSON.stringify([s.node.id if s.node != null else -1, s.get_instance_id(), taken, given, belts, room, bal, s.purse])


## 确认。opts 同 [method quote]。成功：原 deal 一次，回执带成交事件（拿到 / 给出 UID、付、找、进腰带的格）
static func confirm(s: ShopSession, cfg: Mod06Config, book: Dictionary, ticket: Dictionary, rid: String, opts: Dictionary = {}) -> Dictionary:
	if rid == "":
		return {"why": PREFIX + X_NO_RID}
	var done: Dictionary = book["done"]
	if done.has(rid):
		var was: Dictionary = done[rid]
		if String(was.get("stamp", "")) != String(ticket.get("stamp", "")):
			return {"why": PREFIX + X_MISMATCH, "receipt": was.duplicate(true)}
		return {"why": PREFIX + (X_CHECK if String(was["state"]) == "check" else X_DONE), "receipt": was.duplicate(true)}
	var now := quote(s, cfg, opts)
	if not bool(now["ok"]):
		return {"why": now["why"], "quote": now}
	if String(now["ticket"]["stamp"]) != String(ticket.get("stamp", "")):
		return {"why": PREFIX + X_STALE, "quote": now}
	var ev := {"got": [], "gave": [], "paid": -1, "change": -1, "belts": []}
	var on_deal := func(got: Array, gave: Array, paid: int, change: int) -> void:
		ev["got"] = got.map(func(i: ItemInstance) -> int: return i.uid)
		ev["gave"] = gave.map(func(i: ItemInstance) -> int: return i.uid)
		ev["paid"] = paid
		ev["change"] = change
	var on_belt := func(sid: StringName, _price: int) -> void:
		(ev["belts"] as Array).append(String(sid))
	s.dealt.connect(on_deal)
	s.bought_belt.connect(on_belt)
	var bal0 := s.wallet.balance
	var purse0 := s.purse
	var ok := s.deal()
	s.dealt.disconnect(on_deal)
	s.bought_belt.disconnect(on_belt)
	if not ok:
		var still := s.wallet.balance == bal0 and s.purse == purse0
		return {"why": PREFIX + X_REFUSED if still else PREFIX + X_CHECK}
	var receipt := {"rid": rid, "stamp": String(ticket["stamp"]), "node": ticket["node"], "event": ev, "state": "done",
		"wallet": [bal0, s.wallet.balance], "purse": [purse0, s.purse]}
	var bad := _verify(s, now, ev, bal0, purse0)
	if bad != "":
		receipt["state"] = "check"
		receipt["bad"] = bad
	done[rid] = receipt
	return {"why": "" if bad == "" else PREFIX + X_CHECK + ":" + bad, "receipt": receipt.duplicate(true)}


## 成交后逐件核：拿到的已是你的、在你这边；给出的已是他的、在他盘上；钱的变化 = 报价；成交事件与报价一致
static func _verify(s: ShopSession, q: Dictionary, ev: Dictionary, bal0: int, purse0: int) -> String:
	var got := (q["taken"] as Array).map(func(r: Dictionary) -> int: return int(r["uid"]))
	var gave := (q["given"] as Array).map(func(r: Dictionary) -> int: return int(r["uid"]))
	for uid in got:
		if s.is_merchants(uid) or s.board.has_item(uid) or _where(s, uid) == "":
			return "got:%d" % uid
	for uid in gave:
		if not s.is_merchants(uid) or not s.board.has_item(uid):
			return "gave:%d" % uid
	var eg: Array = (ev["got"] as Array).duplicate()
	eg.sort()
	var egv: Array = (ev["gave"] as Array).duplicate()
	egv.sort()
	if eg != got or egv != gave:
		return "event_items"
	if int(ev["paid"]) != int(q["paid"]) or int(ev["change"]) != int(q["change"]):
		return "event_money"
	if s.wallet.balance - bal0 != int(q["change"]) - int(q["paid"]) or s.purse - purse0 != int(q["paid"]) - int(q["change"]):
		return "money"
	if (ev["belts"] as Array).size() != (q["belt_kept"] as Array).size():
		return "belt"
	return ""


## 撤单：交原 cancel_table。返回 {why, back: 回到他盘上的 UID, home: 回到你这边的 UID}；核所有权还原
static func cancel(s: ShopSession) -> Dictionary:
	if s == null or not s.active:
		return {"why": PREFIX + X_LEFT}
	var q := quote(s, null)
	var taken := (q.get("taken", []) as Array).map(func(r: Dictionary) -> int: return int(r["uid"]))
	var given := (q.get("given", []) as Array).map(func(r: Dictionary) -> int: return int(r["uid"]))
	var bal0 := s.wallet.balance
	var purse0 := s.purse
	s.cancel_table()
	for uid in taken:
		if not (s.is_merchants(uid) and s.board.has_item(uid)):
			return {"why": PREFIX + X_CHECK + ":back:%d" % uid}
	for uid in given:
		if s.is_merchants(uid) or s.board.has_item(uid) or _where(s, uid) == "":
			return {"why": PREFIX + X_CHECK + ":home:%d" % uid}
	if s.wallet.balance != bal0 or s.purse != purse0 or not s.table_empty():
		return {"why": PREFIX + X_CHECK + ":money"}
	return {"why": "", "back": taken, "home": given}


## 地图商店关了（或要关店）：不成交，盘上东西按原规则各回各家，再关门（原 leave）。一件不吞
static func shut(s: ShopSession) -> Dictionary:
	if s == null or not s.active:
		return {"why": PREFIX + X_LEFT}
	var r := cancel(s)
	s.leave()
	return r
