## GLOVE-01：靴子在这一局里起的作用（摆法看 [Boots]）。用过几次记在 [member RunState.boots]，跟着存档
class_name BootsRun
extends RefCounted


## 毡靴还能少付几次
static func cuts_left(run: RunState) -> int:
	return maxi(0, Boots.FELT_USES - int(run.boots.get("felt", 0))) if Boots.wearing(run.board, Boots.FELT) else 0


static func spend_cut(run: RunState) -> void:
	run.boots["felt"] = int(run.boots.get("felt", 0)) + 1


## 钉靴这一场开战多几点护甲
static func armor(run: RunState) -> int:
	if run.events == null or not run.events.at_battle_node() or not Boots.wearing(run.board, Boots.NAILED):
		return 0
	return Boots.NAILED_ARMOR * (Boots.NAILED_MULT if run.chapter != null and run.chapter.id in Boots.NAILED_CHAPTERS else 1)


## 战前屏摆不摆「轻轻走过」：穿着软底鞋、这一图没用过、眼前是普通战斗点
static func can_pass(run: RunState) -> bool:
	if run == null or run.events == null or run.boots.get("soft", false) or (run.chapter != null and run.chapter.skip_setup):
		return false
	var node := run.events.pending_battle_node()
	if node == null or not run.events.at_battle_node() or String(run.events.pending_battle.get("type", "")) != "battle" \
			or NodeEvents.effective_type(node) != &"battle":
		return false
	if P07EncounterActions.pending_fixed(run) != null and not bool(P07EncounterActions.escape_view(run)["shown"]):
		return false     # 偷失手被缠住了：只能打
	return Boots.wearing(run.board, Boots.SOFT)


## 走过去：这一场清掉，点不算打过，敌人和东西都留着，人站在点上可以接着走
static func pass_by(run: RunState) -> bool:
	if not can_pass(run):
		return false
	run.boots["soft"] = true
	var node := run.events.pending_battle_node()
	run.events.pending_battle = {}
	run.events.battle_retreated.emit(node)
	return true


## 存档里的次数；坏值当没用过
static func from_save(d: Variant) -> Dictionary:
	var out := {}
	if d is Dictionary:
		var n: Variant = (d as Dictionary).get("felt", 0)
		if (n is int or n is float) and int(n) > 0:
			out["felt"] = mini(int(n), Boots.FELT_USES)
		if (d as Dictionary).get("soft", false) is bool and bool((d as Dictionary).get("soft", false)):
			out["soft"] = true
	return out


## 悬浮窗：穿着的这双在这一图还剩几次；没什么可写的 = 空
static func tip_line(run: RunState, inst: ItemInstance) -> String:
	if run == null or inst == null or not Boots.is_boots(inst.def) or Boots.worn(run.board) != inst:
		return ""
	match inst.def.id:
		Boots.FELT:
			return "[color=@dim]%s[/color]" % (UiText.t("tip.felt_left") % cuts_left(run))
		Boots.SOFT:
			return "[color=@dim]%s[/color]" % UiText.t("tip.soft_spent") if run.boots.get("soft", false) else ""
	return ""
