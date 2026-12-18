## MOD-139：主动技能的发动 / 代扣预览与一次请求（候选，不改宿主、不改角色）。
##
## 原 [RunSkills]：[method RunSkills.can_use] 判能不能用（未知 / 被动 / MOD-07 关主动 / 不在地图上 / 已立旗 / 次数用完 / 冷却中）；
## [method RunSkills.use] = 实际发动（技能 activate 成了才记账）；[method RunSkills.consume] = 只记账（别处已经替技能做完那件事，
## 如猎手事件屏的「脱身」）；记账 = 次数减一、冷却开始、要等下一场战斗的立旗；[method RunSkills.prepare_battle] 开打前兑现旗子并撤掉。
## 这里在外面加：
## - 只读预览 [method look]：原因码（与原 can_use 同序）、现次数 / 冷却 / 是否已立旗、用后次数 / 冷却 / 是否立旗；附凭据。
## - 一次请求 [method charge]：模式 activate（实际发动）或 consume（单纯扣次）。凭据复核（技能、次数、冷却、立旗、躲避、阶段、开关），
##   变了 = stale；通过才调原 use / consume 一次。事后核：次数、冷却、立旗与预览一致；consume 不发动（躲避步数、阶段不动）；
##   失败（activate 返回原因）一律不扣。
## 关主动（MOD-07 run.skills）只拦新的发动 / 扣次；已立的旗照原 prepare_battle 在下一场兑现一次。固有被动与腰带不经过这里。
class_name Mod139Charge
extends RefCounted

const MODE_ACTIVATE := "activate"
const MODE_CONSUME := "consume"

const WHY_NO_SKILLS := "no_skills"
const WHY_UNKNOWN := "unknown"
const WHY_PASSIVE := "passive"
const WHY_OFF := "off"
const WHY_NOT_ON_MAP := "not_on_map"
const WHY_IN_BATTLE := "in_battle"
const WHY_ARMED := "armed"
const WHY_NO_USES := "no_uses"
const WHY_COOLDOWN := "cooldown"
const WHY_ACTIVATE := "activate_failed"   # 技能自己拒绝（原 activate 返回原因）
const WHY_STALE := "stale"
const WHY_CHECK := "check"
const WHY_BAD := "bad_request"


## 原 can_use 的同序原因码（空串 = 能）；[param fighting] = 宿主正在战斗屏里
static func why_of(run: RunState, id: StringName, fighting: bool = false) -> String:
	if run == null or run.skills == null:
		return WHY_NO_SKILLS
	var sk := run.skills
	var d := sk.skill(id)
	if d == null:
		return WHY_UNKNOWN
	if not d.is_active():
		return WHY_PASSIVE
	if run.mod07 != null and not run.mod07.on(Mod07Keys.SKILLS):
		return WHY_OFF
	if run.phase != RunState.Phase.ON_MAP:
		return WHY_NOT_ON_MAP
	if fighting:
		return WHY_IN_BATTLE
	if sk.is_armed(id):
		return WHY_ARMED
	if sk.uses_of(id) == 0:
		return WHY_NO_USES
	if sk.cooldown_of(id) > 0:
		return WHY_COOLDOWN
	return ""


static func look(run: RunState, id: StringName, mode: String = MODE_ACTIVATE, fighting: bool = false) -> Dictionary:
	var out := {"id": String(id), "mode": mode, "why": why_of(run, id, fighting)}
	if mode != MODE_ACTIVATE and mode != MODE_CONSUME:
		out["why"] = WHY_BAD
	var sk: RunSkills = run.skills if run != null else null
	var d := sk.skill(id) if sk != null else null
	if sk != null:
		out["text"] = sk.can_use(id)     # 原句（界面用）
		out["uses"] = sk.uses_of(id)
		out["cooldown"] = sk.cooldown_of(id)
		out["armed"] = sk.is_armed(id)
		out["evade_left"] = sk.evade_left
	if d != null and d.is_active():
		var u := int(out["uses"])
		out["uses_after"] = u - 1 if u > 0 else u
		out["cooldown_after"] = maxi(0, d.cooldown_steps)
		out["arms"] = d.arms_battle()
		out["map_usable"] = d.map_usable()
	out["ticket"] = _ticket(run, out)
	return out


## 一次请求（发动或代扣）。返回 {ok, why, id, mode, uses: [前, 后], cooldown, armed, ...}
static func charge(run: RunState, ticket: Dictionary, fighting: bool = false) -> Dictionary:
	if run == null or not (ticket.get("id", null) is String) or not (ticket.get("mode", null) is String) or not (ticket.get("stamp", null) is String):
		return {"ok": false, "why": WHY_BAD}
	var id := StringName(String(ticket["id"]))
	var mode := String(ticket["mode"])
	var now := look(run, id, mode, fighting)
	if String((now["ticket"] as Dictionary)["stamp"]) != String(ticket["stamp"]):
		return {"ok": false, "why": WHY_STALE, "look": now}
	if String(now["why"]) != "":
		return {"ok": false, "why": String(now["why"]), "look": now}
	var sk := run.skills
	var before := sk.to_dict()
	var phase0 := run.phase
	var res_text := sk.use(id) if mode == MODE_ACTIVATE else sk.consume(id)
	if res_text != "":
		var untouched := _same_books(sk.to_dict(), before)
		var r := {"ok": false, "why": WHY_ACTIVATE, "text": res_text, "id": String(id), "mode": mode}
		if not untouched:
			r["why"] = WHY_CHECK
			r["check"] = ["charged on failure"]
		return r
	var bad: Array = []
	if sk.uses_of(id) != int(now["uses_after"]):
		bad.append("uses")
	if sk.cooldown_of(id) != int(now["cooldown_after"]):
		bad.append("cooldown")
	if sk.is_armed(id) != bool(now["arms"]):
		bad.append("armed")
	if mode == MODE_CONSUME and (sk.evade_left != int(before["evade_left"]) or run.phase != phase0):
		bad.append("activated on consume")
	var res := {"ok": bad.is_empty(), "why": "" if bad.is_empty() else WHY_CHECK, "id": String(id), "mode": mode,
		"uses": [int(now["uses"]), sk.uses_of(id)], "cooldown": sk.cooldown_of(id), "armed": sk.is_armed(id), "evade_left": sk.evade_left}
	if not bad.is_empty():
		res["check"] = bad
	return res


## 失败时技能的账（次数 / 冷却 / 立旗）不动 —— activate 自己可能改了别的（原规则），不算扣次
static func _same_books(a: Dictionary, b: Dictionary) -> bool:
	return _same(a["uses"], b["uses"]) and _same(a["cooldowns"], b["cooldowns"]) and _same(a["armed"], b["armed"])


static func _same(a: Variant, b: Variant) -> bool:
	return JSON.stringify(a) == JSON.stringify(b)


static func _ticket(run: RunState, lk: Dictionary) -> Dictionary:
	var key := [lk["id"], lk["mode"], lk["why"], lk.get("uses", 0), lk.get("cooldown", 0), lk.get("armed", false), lk.get("evade_left", 0),
		run.phase if run != null else -1, run.mod07.on(Mod07Keys.SKILLS) if run != null and run.mod07 != null else true,
		(run.skills.armed.duplicate() if run != null and run.skills != null else [])]
	return {"id": lk["id"], "mode": lk["mode"], "stamp": str(hash(JSON.stringify(key)))}
