## MOD-187：首次反应讲解与百科记录分开（候选）。原版 battle_finished 回调里的 ReactionResolver.reactions_in、
## MetaState.reactions_seen / note_reactions 只读调用。
##
## - [method preview]：只读。本场打出的反应（按首次出现顺序、不重复）与讲解资格：原规则 = 存档里还没见过任何反应时，这一场打出的都讲。
## - [method apply]：按场次凭据一次：先按登记前的状态定讲解清单，再登记反应事实；开关只管讲解清单，登记照做。
##   同一凭据再报（重报、回放重开）不再登记、不再讲；关着那几场的讲解不补放。
## - 不写盘：登记后返回 dirty，由宿主按原时机存局外档（写盘归 MOD-186 / 一线）；不读百科查阅（MOD-177）。
class_name Mod187Guide
extends RefCounted

var done := {}          # 凭据 → 那一场 apply 的结果（本次开机）
var guided := 0         # 真正给出讲解清单的场数（非空）


static func preview(meta: MetaState, p_log: Array) -> Dictionary:
	var ids := ReactionResolver.reactions_in(p_log)
	var eligible := meta != null and meta.reactions_seen.is_empty() and not ids.is_empty()
	var fresh: Array[StringName] = []
	if eligible:
		fresh.assign(ids)
	return {"ids": ids, "eligible": eligible, "fresh": fresh}


func apply(meta: MetaState, p_log: Array, ticket: String, cfg: Variant = {}) -> Dictionary:
	var sw := Mod187Keys.resolve(cfg)
	var empty: Array[StringName] = []
	if meta == null or ticket == "":
		return {"ok": false, "why": "no_meta" if meta == null else "no_ticket", "ids": empty, "fresh": empty, "noted": 0, "dirty": false, "switch": sw}
	if done.has(ticket):
		var old: Dictionary = done[ticket]
		return {"ok": true, "why": "again", "ids": old["ids"], "fresh": empty, "noted": 0, "dirty": false, "switch": sw}
	var p := preview(meta, p_log)
	var fresh: Array[StringName] = []
	if bool(sw["on"]):
		fresh.assign(p["fresh"])
	var noted := meta.note_reactions(p["ids"])
	if not fresh.is_empty():
		guided += 1
	var why := "" if bool(sw["on"]) else ("off" if String(sw["why"]) == "set" else "bad_value")
	done[ticket] = {"ids": p["ids"], "fresh": fresh}
	return {"ok": true, "why": why, "ids": p["ids"], "fresh": fresh, "noted": noted, "dirty": noted > 0, "switch": sw}
