## MOD-620 独立副本：营地篝火 / 帐篷这一下实扣多少。
## 同一起点（这一刻的局面，只读）按选项的后果算：行动点 = 各「原地耗时」相加；倒计时实扣 = 倒计时模块按累计行动点的扣法（进阶多扣几成、向下取整，
## 暂停时冻结）算出的前后差；回体力 = 休息点照常回的 + 「回体力」后果，按上限截断。再按这几个数写一份汇总行（禁用时先写原因，额外告示保留），和原文对照。
class_name Mod620Cost
extends RefCounted

const FIRE := &"fire"
const TENT := &"tent"


## 选项 [param i]（等着选的事件里）这一下：{ok, why, actions, cd: {has, paused, before, after, cost}, vit: {now, max, nominal, real}, label}
static func plan(run: RunState, i: int) -> Dictionary:
	var out := {"ok": false, "why": "", "actions": 0, "cd": {"has": false, "paused": false, "before": -1, "after": -1, "cost": 0}, "vit": {}, "label": ""}
	if run == null or run.events == null:
		return out
	var def := run.events.pending_event()
	if def == null or i < 0 or i >= def.options.size():
		return out
	var st := run.events.option_state(i)
	out["ok"] = bool(st["ok"])
	out["why"] = String(st["why"])
	var opt := def.options[i] as EventOption
	var a := 0
	var extra := 0
	var proceed := false
	for o in opt.outcomes:
		if o is PassTime:
			a += maxi(0, (o as PassTime).actions)
		elif o is RestoreVitality:
			extra += (o as RestoreVitality).amount
		elif o is Proceed:
			proceed = true
	out["actions"] = a
	# 暂停时 CountdownModule.of 返回空（模块表里还在），这里直接取模块本身，暂停的读成「有、暂停」
	var cd := run.modules.get(CountdownModule.ID, null) as CountdownModule
	var total := run.travel.clock.total if run.travel != null and run.travel.clock != null else 0
	if cd != null and cd.has_countdown():
		var before := cd.left()
		var cost := cd.spent_at(total + a) - cd.spent_at(total)
		if cd.paused:
			cost = 0
		out["cd"] = {"has": true, "paused": cd.paused, "before": before, "after": maxi(0, before - cost), "cost": cost}
	var node := run.events.pending_node()
	var base := 0
	if proceed and node != null and NodeEvents.effective_type(node) == &"rest" and run.node_rules != null:
		base = run.node_rules.rest_restore + run.hooks.run_context().rest_bonus
	var v := run.vitality
	var nominal := base + extra
	var room := maxi(0, v.maximum - v.current) if v != null else 0
	out["vit"] = {"now": v.current if v != null else 0, "max": v.maximum if v != null else 0, "nominal": nominal, "real": mini(nominal, room)}
	var ctx := TextTemplate.context_for(run, node, {})
	out["label"] = TextTemplate.plain(opt.label_for(), TextTemplate.option_context(ctx, opt))
	return out


## 原文里写的倒计时数（「倒计时 −N」/「Countdown −N」；没写 -1）
static func label_countdown(text: String) -> int:
	var r := RegEx.create_from_string("(?:倒计时|Countdown) −(\\d+)")
	var m := r.search(text)
	return int(m.get_string(1)) if m != null else -1


## 原文里写的回体力数（没写 -1）
static func label_restore(text: String) -> int:
	var r := RegEx.create_from_string("(?:回 (\\d+) 点体力|restore (\\d+) Vitality)")
	var m := r.search(text)
	if m == null:
		return -1
	return int(m.get_string(1)) if m.get_string(1) != "" else int(m.get_string(2))


## 原文与实扣对得上没有：{countdown_ok, restore_ok, shown_cd, real_cd, shown_vit, real_vit}
static func compare(q: Dictionary, text: String) -> Dictionary:
	var scd := label_countdown(text)
	var svit := label_restore(text)
	var cd: Dictionary = q["cd"]
	var real_cd := int(cd["cost"]) if bool(cd["has"]) else -1
	var real_vit := int((q["vit"] as Dictionary).get("real", -1))
	return {"shown_cd": scd, "real_cd": real_cd, "countdown_ok": scd == real_cd or (scd < 0 and real_cd <= 0),
		"shown_vit": svit, "real_vit": real_vit, "restore_ok": svit == real_vit or svit < 0}


## 本卡的一行（独立副本，正式界面不改）：能用写实扣；不能用先写原因（没原因写「现在用不了」）
static func line(name_: String, q: Dictionary, lang: String) -> String:
	if not bool(q["ok"]):
		return name_ + " · " + (String(q["why"]) if String(q["why"]) != "" else UiText.t("camp.unavailable"))
	var parts: Array[String] = []
	var cd: Dictionary = q["cd"]
	if bool(cd["has"]):
		var c := int(cd["cost"])
		if bool(cd["paused"]):
			parts.append(TEXT["paused"][lang])
		else:
			parts.append(TEXT["cd"][lang] % c)
	else:
		parts.append(TEXT["no_cd"][lang])
	var v: Dictionary = q["vit"]
	if int(v["real"]) < int(v["nominal"]):
		parts.append(TEXT["vit_cap"][lang] % [int(v["real"]), int(v["nominal"])])
	else:
		parts.append(TEXT["vit"][lang] % int(v["real"]))
	return name_ + " · " + (TEXT["sep"][lang] as String).join(parts)


const TEXT := {
	"cd": {"zh": "倒计时 −%d", "en": "Countdown −%d"},
	"paused": {"zh": "倒计时暂停，不扣", "en": "Countdown paused, no cost"},
	"no_cd": {"zh": "没有倒计时", "en": "No countdown"},
	"vit": {"zh": "回 %d 点体力", "en": "restore %d Vitality"},
	"vit_cap": {"zh": "回 %d 点体力（满了，原本 %d）", "en": "restore %d Vitality (capped, %d listed)"},
	"sep": {"zh": "，", "en": ", "},
}
