## MOD-243 状态转化、复制和保底层数：沿原 ConvertStatus.apply（→ RemoveStatus.take → ApplyStatus.give）按目标分开
## 请求层数（have × ratio 四舍五入、至少 1）、可移除层数（保底以上）、实际扣掉与实际新加。取整、复制（keep_from）、系统状态限制都照原规则；
## 不改比例、不加状态。[method look] 只读预测；[method run] 照原入口跑一次并从这次发出的事件取实际，逐目标对账。
## 疑似规则差异单列在 suspect（不改）：
## - partial_guard_full_n：部分保底时只扣掉了保底以上的层，却按全部层数换算新层（原 apply 用 have 算 n，不用实际扣掉的）
## - copy_ignores_guard：复制不看保底，被锁住的层也照样按全部换算
class_name Mod243Convert
extends RefCounted

const W_NO_FROM := "no_from"          # 没写源状态
const W_NO_TO := "no_to"
const W_SAME := "same"                # 同源同目标：原规则直接不做
const W_ABSENT := "absent"            # 目标身上没有源状态
const W_SYSTEM := "system"            # 系统状态不可转
const W_EMPTY := "empty"
const W_LOCKED := "locked"            # 全部在保底里：扣不掉 → 原规则不转
const S_PARTIAL := "partial_guard_full_n"
const S_COPY_GUARD := "copy_ignores_guard"


## 这一下会怎样（只读）：每个目标一行
static func look(rc: RuleContext, eff: ConvertStatus) -> Array:
	var out: Array = []
	var why_all := ""
	if eff.from == &"":
		why_all = W_NO_FROM
	elif eff.to == null:
		why_all = W_NO_TO
	elif eff.to.id == eff.from:
		why_all = W_SAME
	for who in CombatEffect.resolve_targets(rc, eff.target):
		out.append(_look_one(who, eff, why_all))
	return out


static func _look_one(who: CombatantRuntime, eff: ConvertStatus, why_all: String) -> Dictionary:
	var row := {"side": who.side, "from": String(eff.from), "to": String(eff.to.id) if eff.to != null else "", "ratio": eff.ratio,
		"copy": eff.keep_from, "have": 0, "guard": 0, "removable": 0, "requested": 0, "will_remove": 0, "why": why_all,
		"to_before": who.stacks_of(eff.to.id) if eff.to != null else 0, "to_immune": eff.to != null and who.is_immune(eff.to.id),
		"suspect": []}
	var inst := who.find_buff(eff.from) if eff.from != &"" else null
	if inst != null:
		row["have"] = inst.stacks
		row["guard"] = inst.guard
		row["removable"] = inst.removable() if not inst.def.system else 0
	if why_all != "":
		row["removable"] = 0
		return row
	if inst == null:
		row["why"] = W_ABSENT
		return row
	if inst.def.system:
		row["why"] = W_SYSTEM
		return row
	if inst.stacks <= 0:
		row["why"] = W_EMPTY
		return row
	row["requested"] = maxi(1, roundi(float(inst.stacks) * eff.ratio))
	if eff.keep_from:
		if inst.guard > 0:
			(row["suspect"] as Array).append(S_COPY_GUARD)
		return row
	if int(row["removable"]) <= 0:
		row["why"] = W_LOCKED
		row["requested"] = 0
		return row
	row["will_remove"] = row["removable"]
	if int(row["removable"]) < inst.stacks:
		(row["suspect"] as Array).append(S_PARTIAL)
	return row


## 照原入口跑一次。关 / 非布尔：只跑原 apply，返回 {"why": off|invalid}。
## 开：{why:"", rows:[每目标 look + 实际 removed / added / from_after / to_after / guard_after / events / note], events:[这一下全部事件]}
static func run(rc: RuleContext, eff: ConvertStatus, cfg: Mod243Config = null) -> Dictionary:
	var why := cfg.why() if cfg != null else ""
	if why != "":
		eff.apply(rc)
		return {"why": why}
	var rows := look(rc, eff)
	var tap := Mod243Tap.new()
	tap.prev = rc.battle.trace
	rc.battle.trace = tap
	eff.apply(rc)
	rc.battle.trace = tap.prev
	var to_id := String(eff.to.id) if eff.to != null else ""
	for r in rows:
		var side := int(r["side"])
		var who := rc.battle.sides[side] as CombatantRuntime
		var removed := 0
		var added := 0
		var applied := 0
		var mine: Array = []
		for e in tap.events:
			if int(e["side"]) != side:
				continue
			var p: Dictionary = e["payload"]
			var b := String(p.get("buff", ""))
			if e["name"] == String(BattleEvent.STATUS_UNSTACKED) and b == String(r["from"]) and String(p.get("reason", "")) == "converted":
				removed += -int(p.get("delta", 0))
				mine.append(e)
			elif e["name"] == String(BattleEvent.STATUS_STACKED) and b == to_id and to_id != "" and not p.has("guard"):
				added += int(p.get("delta", 0))
				mine.append(e)
			elif e["name"] == String(BattleEvent.STATUS_APPLIED) and b == to_id and to_id != "":
				applied += int(p.get("delta", 0))
				mine.append(e)
		r["removed"] = removed
		r["added"] = added
		r["applied"] = applied
		r["from_after"] = who.stacks_of(StringName(String(r["from"]))) if String(r["from"]) != "" else 0
		r["to_after"] = who.stacks_of(StringName(to_id)) if to_id != "" else 0
		var inst := who.find_buff(StringName(String(r["from"]))) if String(r["from"]) != "" else null
		r["guard_after"] = inst.guard if inst != null else 0
		r["events"] = mine
		r["note"] = _note(r)
	return {"why": "", "rows": rows, "events": tap.events}


## 实际新层与请求不一样时的原因（照原 give：免疫不加、元素先过反应、叠满只刷新）
static func _note(r: Dictionary) -> String:
	if String(r["why"]) != "" or int(r["requested"]) <= 0:
		return ""
	if int(r["added"]) == int(r["requested"]):
		return ""
	if bool(r["to_immune"]):
		return "immune"
	if int(r["added"]) < int(r["requested"]):
		return "reacted_or_capped"
	return "more"


## 按目标分组合计（多目标 BOTH 时一方一行）
static func by_target(res: Dictionary) -> Dictionary:
	var out := {}
	for r in res.get("rows", []):
		out[int(r["side"])] = {"requested": int(r["requested"]), "removable": int(r["removable"]), "removed": int(r.get("removed", 0)),
			"added": int(r.get("added", 0)), "why": String(r["why"]), "suspect": r["suspect"]}
	return out


## 对账：实际扣掉 = 预测可扣；没有原因时新加 = 请求；都对上返回 []
static func check(res: Dictionary) -> Array:
	var bad: Array = []
	for r in res.get("rows", []):
		if int(r.get("removed", 0)) != int(r["will_remove"]):
			bad.append("%d:removed %d != %d" % [int(r["side"]), int(r.get("removed", 0)), int(r["will_remove"])])
		if String(r.get("note", "")) == "" and String(r["why"]) == "" and int(r.get("added", 0)) != int(r["requested"]):
			bad.append("%d:added %d != %d" % [int(r["side"]), int(r.get("added", 0)), int(r["requested"])])
		if String(r["why"]) != "" and int(r.get("added", 0)) != 0:
			bad.append("%d:added while %s" % [int(r["side"]), String(r["why"])])
	return bad
