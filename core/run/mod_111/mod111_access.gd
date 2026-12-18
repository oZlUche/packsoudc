## MOD-111：配方科技的可用等级与锻造资格。配方目录、详情和制作前校验共用这一份只读结果：
## 先问营地开关与设施（[Mod05CampHost]，键 camp.smithy），再看真实研究等级（[method TechService.level]）
## 与本趟效果等级（[Mod103Effects] 在副本上推导：配方类科技的 recipe_levels、铁匠铺级数），最后交原 [method Smithy.can_forge] 看材料、钱与仓位。
## 未学会、效果关闭、铺子级数不够、材料不足分开报。结果带戳；提交前 [method confirm] 重读，戳变了就拒（旧结果不放行）。
## 只交资格：用料、扣费与锻造仍归原入口（MOD-104）。
class_name Mod111Access
extends RefCounted

const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")
const E := preload("res://core/run/mod_103/mod103_effects.gd")

const S_OK := "ok"
const S_NO_RECIPE := "no_recipe"
const S_SMITHY_OFF := "smithy_off"       # 锻造键关 / 设施未开
const S_NOT_LEARNED := "not_learned"     # 研究等级不够
const S_EFFECT_OFF := "effect_off"       # 学了，但本趟这项效果关着
const S_SMITHY_LEVEL := "smithy_level"   # 铁匠铺本趟级数不够（级数也是科技效果）
const S_MATERIALS := "materials"
const S_FUNDS := "funds"
const S_FULL := "full"
const S_OTHER := "other"                 # 原服务的其他原因（粉尘等），原文照给

const X_STALE := "stale"
const X_BAD := "bad"


## 一张配方的资格（只读）
static func check(flow: GameFlow, snap: Dictionary, id: StringName, dust: Dictionary = {}) -> Dictionary:
	var eff := E.derive(flow.meta if flow != null else null, flow.tech_defs if flow != null else [], snap)
	return _check(flow, snap, eff, id, dust)


## 整个目录（同一次推导）
static func catalog(flow: GameFlow, snap: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if flow == null:
		return out
	var eff := E.derive(flow.meta, flow.tech_defs, snap)
	for r in flow.smith_recipes:
		out.append(_check(flow, snap, eff, (r as SmithRecipeDef).id))
	return out


static func _check(flow: GameFlow, snap: Dictionary, eff: Dictionary, id: StringName, dust: Dictionary = {}) -> Dictionary:
	var out := {"id": String(id), "state": S_NO_RECIPE, "why": "", "tech": "", "need": 0, "real": 0, "effect": 0,
		"smithy_need": 0, "smithy": 0, "dust": dust.duplicate(true), "stamp": ""}
	var r: SmithRecipeDef = SmithRecipeDef.find(flow.smith_recipes, id) if flow != null else null
	if r == null or flow.items.get_def(r.output) == null:
		return out
	out["tech"] = String(r.tech)
	out["need"] = r.tech_level if r.tech != &"" else 0
	out["smithy_need"] = r.level
	var gate := H.new(flow, snap).ask("smithy.forge")
	var fac: Dictionary = (eff.get("effects", {}) as Dictionary).get("facility_levels", {})
	out["smithy"] = int(fac.get(Smithy.ID, MetaState.BASE_FACILITY_LEVEL))
	if r.tech != &"":
		out["real"] = TechService.level(flow.meta, r.tech)
		out["effect"] = int((eff.get("recipe_levels", {}) as Dictionary).get(String(r.tech), out["real"]))
	if not bool(gate["ok"]):
		out["state"] = S_SMITHY_OFF
		out["why"] = String(gate["why"])
	elif r.tech != &"" and int(out["real"]) < r.tech_level:
		out["state"] = S_NOT_LEARNED
		out["why"] = Smithy.need_tech_text(r)
	elif r.tech != &"" and int(out["effect"]) < r.tech_level:
		out["state"] = S_EFFECT_OFF
	elif r.level > int(out["smithy"]):
		out["state"] = S_SMITHY_LEVEL
		out["why"] = UiText.t("smithy.need_level") % r.level
	else:
		var why := Smithy.can_forge(flow.meta, r, flow.items, dust)
		out["why"] = why
		if why == "":
			out["state"] = S_OK
		elif why == UiText.t("smithy.missing"):
			out["state"] = S_MATERIALS
		elif why == UiText.t("smithy.no_funds"):
			out["state"] = S_FUNDS
		elif why == UiText.t("smithy.full"):
			out["state"] = S_FULL
		else:
			out["state"] = S_OTHER
	out["stamp"] = _stamp(flow, snap, eff, r, out)
	return out


static func _stamp(flow: GameFlow, snap: Dictionary, eff: Dictionary, r: SmithRecipeDef, row: Dictionary) -> String:
	var have := Smithy.have(flow.meta, r)
	var d := [row["state"], row["real"], row["effect"], row["smithy"], JSON.stringify(snap), String(eff.get("stamp", "")),
		flow.facility_open(Smithy.ID), JSON.stringify(have), flow.meta.funds, JSON.stringify(row["dust"])]
	return JSON.stringify(d).sha256_text()


## 制作前重读：""（仍可做）/ stale（与报出的那份不同）/ 当前状态（不可做）
static func confirm(flow: GameFlow, snap: Dictionary, quote: Dictionary) -> String:
	if flow == null or String(quote.get("id", "")) == "":
		return X_BAD
	var now := check(flow, snap, StringName(String(quote["id"])), quote.get("dust", {}))
	if String(now["stamp"]) != String(quote.get("stamp", "")):
		return X_STALE
	return "" if String(now["state"]) == S_OK else String(now["state"])
