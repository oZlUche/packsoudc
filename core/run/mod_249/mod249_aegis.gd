## MOD-249：多来源【庇护】刷新与实际减免的只读查找。照 GrantAegis.apply / set_aegis_layer / aegis_value 与伤害管线第 3 步的口径：
## 常驻层（道具属性上的庇护，编译时一件一层）与刷新层（效果给的，同来源再触发只改成新值）分开列；不同来源只取最高，
## 和格挡比：庇护严格更高才用庇护，一样高算格挡；只对攻击途径、物理 / 火 / 冰 / 雷电有效。
## 最高值有几层并列、或日志里看不到层（刷新层不发事件）就不点名装备。不改防御值、管线与护甲核算。
class_name Mod249Aegis
extends RefCounted

const K := preload("res://core/run/mod_249/mod249_keys.gd")


## 身上各层：{uid, id, value, kind: static | refresh, from_uid}
static func layers(rt: CombatantRuntime) -> Array:
	var out: Array = []
	for l in rt.aegis_layers:
		var uid := int(l["uid"])
		var id := String(l["id"])
		var from := uid
		if uid < 0 and id.begins_with("fx_") and id.substr(3).is_valid_int():
			from = id.substr(3).to_int()
		out.append({"uid": uid, "id": id, "value": int(l["value"]), "kind": "refresh" if uid < 0 else "static", "from_uid": from})
	return out


## 一包 [param type]、途径 [param attack] 的伤害打到 [param rt] 身上，减免用哪一边、哪一层
static func judge(rt: CombatantRuntime, type: StringName, attack: bool = true, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	var out := {"on": k["on"], "why": k["why"]}
	if not bool(k["on"]):
		return out
	var applies := attack and DamageResolver.AEGIS_TYPES.has(type)
	var block := rt.stat(BattleStats.BLOCK, 0) if attack and type == DamageTypes.PHYSICAL else 0
	var aegis := rt.aegis_value() if applies else 0
	var use := "none"
	if aegis > maxi(0, block):
		use = "aegis"
	elif block != 0:
		use = "block"
	var top: Array = []
	if aegis > 0:
		top = layers(rt).filter(func(l: Dictionary) -> bool: return int(l["value"]) == aegis)
	var source: Variant = "none"
	if use == "aegis":
		source = top[0] if top.size() == 1 else "tied"
	out.merge({"applies": applies, "aegis": aegis, "block": block, "use": use, "source": source, "tied": top.size() > 1,
		"block_uid": int(rt.block_layers[0]["uid"]) if use == "block" and not rt.block_layers.is_empty() else 0})
	return out


## 原日志里一方挨的每一下：{event, at, type, aegis, block, route}；只看日志时庇护来源一律 unknown（刷新层不发事件）
static func hits(r: BattleResult, side: int, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	var out := {"on": k["on"], "why": k["why"]}
	if not bool(k["on"]):
		return out
	var rows: Array = []
	for i in r.log.size():
		var e := r.log[i]
		if e.name != BattleEvent.DAMAGE or e.side != side:
			continue
		rows.append({"event": i, "at": e.time, "type": String(e.payload.get("type", "")), "aegis": e.get_int(&"aegis"),
			"block": e.get_int(&"block"), "route": e.get_int(&"route", -1), "amount": e.get_int(&"amount"),
			"source": "unknown" if e.get_int(&"aegis") > 0 else "none"})
	out["rows"] = rows
	return out
