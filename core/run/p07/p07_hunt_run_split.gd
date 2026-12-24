## P07-L1-03 第二段：实局里接受了「分标」、战前确认了副目标的那一场，狩猎拆解换成这一份（[HuntDismantlePerk] 编译时换，原规则不动）。
## 计点、到第一档都照原 [HuntDismantle]；开战时按 [method P07HuntSplit.plan] 用对手此刻的本领核对分标（不合法 = 照原拆解）；
## 第二档只问一次 [method P07HuntSplit.decide]：副目标此刻还在 = 这一档的增量改落副目标第一档（副目标自己的层数，和主目标分开），
## 否则照原加深主目标。只落一个。第二档另记一条 [constant HuntDismantle.SPLIT_KEY]：两个目标各自的实际值，不相加。
## 改落副目标时不再记「拆到了第二档」那句（副目标只到第一档）；三阶的掉落偏向把这一条也算作到了第二档（[method HuntDismantlePerk.modify_loot]）。
class_name P07HuntRunSplit
extends HuntDismantle

## 战前定的副目标（空 = 照原拆解）
@export var secondary: StringName = &""


## 照 [param base]（神坛那条拆解的数字和线索开关）做一份分标的：主目标 [param primary]（空 = 原推荐），副目标 [param second]
static func from(base: HuntDismantle, primary: StringName, second: StringName) -> P07HuntRunSplit:
	var e := P07HuntRunSplit.new()
	if base != null:
		e.point_gap_sec = base.point_gap_sec
		e.stage1 = base.stage1
		e.stage2 = base.stage2
		e.weaken1 = base.weaken1
		e.weaken2 = base.weaken2
		e.exposed1 = base.exposed1
		e.exposed2 = base.exposed2
		e.clue = base.clue
	e.mark = primary
	e.secondary = second
	return e


func numbers() -> Dictionary:
	return {"gap": point_gap_sec, "stage1": stage1, "stage2": stage2, "weaken1": weaken1, "weaken2": weaken2, "exposed1": exposed1, "exposed2": exposed2}


func apply(ctx: RuleContext) -> void:
	super.apply(ctx)
	var e := ctx.event
	if e != null and ctx.owner != null and e.name == BattleEvent.BATTLE_START:
		var st := ctx.state()
		var p := P07HuntSplit.plan(StringName(String(st.get("mark", ""))), secondary, P07HuntSplit.facts_of(ctx.opponent()))
		st["split"] = {"primary": String(p["primary"]), "secondary": String(p["secondary"]), "split": bool(p["split"]), "reason": String(p["reason"])}


func _reach(ctx: RuleContext, foe: CombatantRuntime, stage: int) -> void:
	var st := ctx.state()
	var raw: Dictionary = st.get("split", {})
	if stage < 2 or not bool(raw.get("split", false)):
		super._reach(ctx, foe, stage)
		return
	var p := {"primary": StringName(String(raw["primary"])), "secondary": StringName(String(raw["secondary"])), "split": true}
	var d := P07HuntSplit.decide(numbers(), p, stage, P07HuntSplit.facts_of(foe))
	var main := String(raw["primary"])
	var line := {"effect": SkillMomentum.MECHANIC, "key": SPLIT_KEY, "kind": String(d["kind"]), "main": main,
		"main_value": int(st.get("done1", 0)), "main_empty": bool(st.get("empty1", false)),
		"main_exact": float(st.get("exact1", 0.0)), "second": String(raw["secondary"]), "why": String(d["why"])}
	if String(d["kind"]) != P07HuntSplit.D_REPLACE:
		super._reach(ctx, foe, stage)
		line["target"] = main
		line["value"] = int(st.get("done2", 0))
		line["empty"] = bool(st.get("empty2", false))
		line["exact"] = float(st.get("exact2", 0.0))
		ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, line)
		return
	st["stage"] = stage
	var m := StringName(d["target"])
	var total := int(d["percent"])
	var side: Dictionary = st.get("second", {})
	var delta := total - int(side.get("applied", 0))
	side["applied"] = total
	st["second"] = side
	var done := _land(ctx, foe, m, side, total, delta) if delta > 0 else 0
	line["target"] = String(m)
	line["value"] = done
	line["empty"] = m == ARMOR and bool(side.get("armor_was_empty", false))     # QA-Hunt-Split
	line["exact"] = float(side.get("armor_exact", 0.0)) if m == ARMOR else float(done)
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, line)
