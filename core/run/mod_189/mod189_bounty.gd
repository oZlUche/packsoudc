## MOD-189：精英与首领额外掉落的去向（候选层）。原入口 = NodeEvents._settle_won（bounty_drop / _gets_elite_chest / _leave_elite_chest）。
##
## 额外那一件拆成三段只读：资格（精英 / 首领、有掉落规则、这类点配了额外档、池里有货、开关开着）、独立随机流（节点种子 + "bounty"，
## 不挪普通掉落、包、保底的随机数）、唯一去向（精英留得下宝箱 = 进宝箱；首领、已有箱、不留箱的精英 = 随战利品）。
## [method settle] 复核凭据后调原 _settle_won 一次；开关关或池是空的 = 这一场借一份没有额外档的掉落规则副本去打（普通掉落、保底、金币同一份数），
## 打完还回原规则。不重做 MOD-123 开箱：宝箱里只记那一件，开箱仍走原 open_chest。
class_name Mod189Bounty
extends RefCounted

const PREFIX := "mod189:"
const ROUTE_CHEST := "chest"
const ROUTE_LOOT := "loot"
const ROUTE_NONE := "none"

const WHY_TYPE := "not_bounty_type"     # 不是精英 / 首领
const WHY_NO_RULE := "no_rule"          # 没有掉落规则或道具库
const WHY_UNSET := "unset"              # 这类点没配额外档（切片、序章）
const WHY_EMPTY := "empty_pool"         # 配了，但每一档都没有合格道具（原入口会报错后给空）
const WHY_OFF := "off"
const WHY_INVALID := "invalid"

const X_STALE := "stale"
const X_CHECK := "check"
const X_BAD := "bad_request"


static func _types() -> Array:
	return [&"elite", &"core"]


## 这类点配了的额外档里，有货的那几档
static func live_rarities(ev: NodeEvents, type: StringName) -> Array:
	var out: Array = []
	if ev.drop_rule == null or ev.items == null:
		return out
	for r in ev.drop_rule.bounty_rarities(type):
		if ev.drop_rule.bounty_weight(type, r) > 0.0 and not DropResolver.bounty_candidates(ev.drop_rule, ev.items, r).is_empty():
			out.append(r)
	return out


## 只读预演：资格、这一件是什么（独立流，同点同局每次一样）、去向、最后落下的是什么（没有信仰的局里归神的会被换空）
static func look(ev: NodeEvents, node: MapNode, type: StringName, ctx: LootContext, cfg: Mod189Config) -> Dictionary:
	if ev == null or node == null:
		return {"why": PREFIX + X_BAD}
	var out := {"why": "", "node": node.id, "type": String(type), "eligible": false, "pick": "", "route": ROUTE_NONE, "final": "", "skip": ""}
	var c := ctx if ctx != null else ev._loot_ctx()
	var chest := ev._gets_elite_chest(node, type, c)
	out["chest"] = chest
	out["had_chest"] = not ChestPlacer.chest_of(node).is_empty()
	if not _types().has(type):
		out["skip"] = WHY_TYPE
	elif ev.drop_rule == null or ev.items == null:
		out["skip"] = WHY_NO_RULE
	elif ev.drop_rule.bounty_rarities(type).is_empty():
		out["skip"] = WHY_UNSET
	elif live_rarities(ev, type).is_empty():
		out["skip"] = WHY_EMPTY
	elif cfg != null and not cfg.on(Mod189Config.BOUNTY):
		out["skip"] = WHY_INVALID if cfg.invalid.has(Mod189Config.BOUNTY) else WHY_OFF
	if String(out["skip"]) == "":
		var pick := ev.bounty_drop(node, type)
		out["eligible"] = pick != &""
		out["pick"] = String(pick)
		if pick != &"":
			out["route"] = ROUTE_CHEST if chest else ROUTE_LOOT
			var d := ev.items.get_def(pick)
			out["final"] = "" if (not ev.faith_enabled and d != null and d.has_faith()) else String(pick)
	out["ticket"] = {"stamp": str(hash(JSON.stringify([node.id, node.content_seed, String(type), out["had_chest"], chest, out["skip"], out["pick"], ev.faith_enabled])))}
	return out


## 一份没有额外档的掉落规则副本（别的字段原样）：关项与空池时借它打这一场
static func without_bounty(rule: DropRule) -> DropRule:
	var r := rule.duplicate() as DropRule
	r.bounty_weights = {}
	return r


## 凭据复核 → 原 _settle_won 一次 → 核这一件的去向
static func settle(ev: NodeEvents, node: MapNode, type: StringName, content: Dictionary, ctx: LootContext, cfg: Mod189Config, ticket: Dictionary) -> Dictionary:
	if ev == null or node == null or not (ticket.get("stamp", null) is String):
		return {"ok": false, "why": PREFIX + X_BAD}
	var c := ctx if ctx != null else ev._loot_ctx()
	var p := look(ev, node, type, c, cfg)
	if String((p["ticket"] as Dictionary)["stamp"]) != String(ticket["stamp"]):
		return {"ok": false, "why": PREFIX + X_STALE, "look": p}
	var held := ev.drop_rule
	var swapped := String(p["skip"]) in [WHY_OFF, WHY_INVALID, WHY_EMPTY] and held != null
	if swapped:
		ev.drop_rule = without_bounty(held)
	var box := {"corpse": [], "n": 0}
	var on_loot := func(_n: MapNode, got: GridInventory) -> void:
		box["n"] = int(box["n"]) + 1
		var ids: Array = []
		if got != null:
			for raw in got.items():
				ids.append(String((raw as ItemInstance).def.id))
		ids.sort()
		box["corpse"] = ids
	ev.loot_ready.connect(on_loot)
	ev._settle_won(node, type, content, c)
	ev.loot_ready.disconnect(on_loot)
	if swapped:
		ev.drop_rule = held
	var bad: Array = []
	var corpse: Array = box["corpse"]
	var in_chest := String(ChestPlacer.bonus_of(node)) if ChestPlacer.is_elite(node) and not bool(p["had_chest"]) else ""
	match String(p["route"]):
		ROUTE_CHEST:
			if in_chest != String(p["final"]):
				bad.append({"field": "chest_bonus", "want": p["final"], "got": in_chest})
		ROUTE_LOOT:
			if String(p["final"]) != "" and not corpse.has(String(p["final"])):
				bad.append({"field": "corpse_bonus", "want": p["final"]})
			if in_chest != "":
				bad.append({"field": "chest_bonus", "want": "", "got": in_chest})
		_:
			if in_chest != "":
				bad.append({"field": "chest_bonus", "want": "", "got": in_chest})
	if int(box["n"]) != 1:
		bad.append({"field": "loot_events", "got": box["n"]})
	if ev.drop_rule != held:
		bad.append({"field": "drop_rule"})
	var res := {"ok": bad.is_empty(), "why": "" if bad.is_empty() else PREFIX + X_CHECK, "node": node.id, "type": String(type),
		"pick": p["pick"], "final": p["final"], "route": p["route"], "skip": p["skip"], "chest": in_chest, "corpse": corpse}
	if not bad.is_empty():
		res["check"] = bad
	return res
