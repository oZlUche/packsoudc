## MOD-265 铸牌用于武器时的消耗与覆盖：原入口 [method InventoryService.enchant] 外面的选牌、核对与提交适配。
## [method look] 给凭据（牌在哪个容器、目标 UID 与定义、旧附魔、要写的附魔）；[method confirm] 先按最新状态重查（牌还在原容器、
## 目标还是那一件、旧附魔没变、资格还在），变了就重报；都对才提交：先把牌从原容器摘下（摘不下 = 两边不动），再以 token_from = null
## 调原入口一次，原入口拒了就把牌放回原处；最后核对武器的附魔 = 牌那份的深拷贝、牌只少了一张。原替换规则（后来者覆盖）照旧，宿主一行不改。
class_name Mod265Enchant
extends RefCounted


## 凭据：{ok, why, token_uid, from_id, in_from, weapon_uid, weapon_def, old, new, replaces, stamp}
## why：no_token / not_token / empty_token / no_target / no_weapon / self / not_weapon / token_moved / ""
static func look(token: ItemInstance, from: ItemContainer, to: ItemContainer, weapon_uid: int) -> Dictionary:
	var t := {"ok": false, "why": "", "token_uid": token.uid if token != null else -1, "from_id": from.id if from != null else -1,
		"in_from": from != null and token != null and from.has_item(token.uid), "weapon_uid": weapon_uid, "weapon_def": "", "old": {}, "new": {},
		"replaces": false, "stamp": ""}
	var weapon := to.get_item(weapon_uid) if to != null else null
	if token == null:
		t["why"] = "no_token"
	elif not Forge.is_token(token):
		t["why"] = "not_token"
	elif not (token.state.get(Forge.KEY, null) is Dictionary) or (token.state[Forge.KEY] as Dictionary).is_empty():
		t["why"] = "empty_token"
	elif to == null:
		t["why"] = "no_target"
	elif weapon == null:
		t["why"] = "no_weapon"
	elif weapon.uid == token.uid:
		t["why"] = "self"
	elif not Forge.accepts(weapon):
		t["why"] = "not_weapon"
	elif from != null and not from.has_item(token.uid):
		t["why"] = "token_moved"
	if weapon != null:
		t["weapon_def"] = String(weapon.def.id) if weapon.def != null else ""
		var own: Variant = weapon.state.get(Forge.KEY, null)
		t["old"] = (own as Dictionary).duplicate(true) if own is Dictionary else {}
		t["replaces"] = not (t["old"] as Dictionary).is_empty()
	if token != null and token.state.get(Forge.KEY, null) is Dictionary:
		t["new"] = (token.state[Forge.KEY] as Dictionary).duplicate(true)
	t["ok"] = String(t["why"]) == ""
	t["stamp"] = _stamp(t)
	return t


## 提交。{ok, why, stale（凭据过时）, now（重查的凭据）, consumed（牌少了几张）, wrote（武器上现在的附魔）, deep（与牌那份不是同一个字典）}
## why 另有：stale / source_refused（原容器不放牌）/ host_refused（原入口拒了，牌已放回）/ verify_failed
## 关 / 非布尔：照原入口直走（token_from 原样传），只记结果
static func confirm(ticket: Dictionary, token: ItemInstance, from: ItemContainer, to: ItemContainer, weapon_uid: int, cfg: Mod265Config = null) -> Dictionary:
	if cfg != null and cfg.why() != "":
		var before_n := _count(from, token)
		var ok0 := InventoryService.enchant(token, from, to, weapon_uid)
		return {"ok": ok0, "why": "plain:" + cfg.why(), "stale": false, "now": {}, "consumed": before_n - _count(from, token), "wrote": _ench(to, weapon_uid), "deep": true}
	var now := look(token, from, to, weapon_uid)
	var res := {"ok": false, "why": "", "stale": false, "now": now, "consumed": 0, "wrote": _ench(to, weapon_uid), "deep": true}
	if not bool(now["ok"]):
		res["why"] = String(now["why"])
		return res
	if not bool(ticket.get("ok", false)) or String(ticket.get("stamp", "")) != String(now["stamp"]):
		res["why"] = "stale"
		res["stale"] = true
		return res
	# 先摘牌：摘不下就两边都不动
	var spot := _where(from, token)
	if from != null:
		var got := from.remove(token.uid)
		if got == null or from.has_item(token.uid):
			res["why"] = "source_refused"
			return res
	if not InventoryService.enchant(token, null, to, weapon_uid):
		_put_back(from, token, spot)
		res["why"] = "host_refused"
		return res
	var wrote := _ench(to, weapon_uid)
	var weapon := to.get_item(weapon_uid)
	res["wrote"] = wrote
	res["consumed"] = 1 if from != null else 0
	res["deep"] = weapon != null and not is_same(weapon.state.get(Forge.KEY), token.state.get(Forge.KEY))
	if wrote != now["new"] or (from != null and from.has_item(token.uid)):
		res["why"] = "verify_failed"
		return res
	res["ok"] = true
	return res


static func _ench(to: ItemContainer, uid: int) -> Dictionary:
	var w := to.get_item(uid) if to != null else null
	if w == null:
		return {}
	var e: Variant = w.state.get(Forge.KEY, null)
	return (e as Dictionary).duplicate(true) if e is Dictionary else {}


static func _count(from: ItemContainer, token: ItemInstance) -> int:
	return 1 if from != null and token != null and from.has_item(token.uid) else 0


## 牌原来的位置（棋盘：原点 + 朝向；地上：行号 + 落点 + 斜度）
static func _where(from: ItemContainer, token: ItemInstance) -> Dictionary:
	if from is GridInventory:
		return {"origin": token.origin, "rot": token.rotation}
	if from is ItemStash:
		var s := from as ItemStash
		return {"index": s.index_of(token.uid), "spot": s.spot_of(token.uid), "tilt": s.tilt_of(token.uid)}
	return {}


static func _put_back(from: ItemContainer, token: ItemInstance, spot: Dictionary) -> void:
	if from == null:
		return
	if from is GridInventory:
		(from as GridInventory).place(token, spot["origin"], int(spot["rot"]))
	elif from is ItemStash:
		(from as ItemStash).insert(token, int(spot["index"]), spot["spot"])
		(from as ItemStash).set_tilt(token.uid, float(spot["tilt"]))


static func _stamp(t: Dictionary) -> String:
	return "%d@%d@%s@%d@%s@%s@%s" % [int(t["token_uid"]), int(t["from_id"]), str(t["in_from"]), int(t["weapon_uid"]), String(t["weapon_def"]),
		JSON.stringify(t["old"], "", true), JSON.stringify(t["new"], "", true)]
