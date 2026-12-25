## STAGGER-01【错峰装填】：把一件定时出手的武器（以后还有乐器）的第一次往后挪 0.25 / 0.5 / 0.75 秒。
##
## 只记在那件的实例状态里（[code]state["stagger"] = {"n": 几个 0.25 秒, "lv": 研究到几级}[/code]），编译时写成 [member CompiledItem.late]，
## 开战排第一次时加上（[method CooldownCadence.next_time]），以后照原间隔走。带动别件的、等着被带动的都不算
class_name Stagger
extends RefCounted

const KEY := "stagger"
const TECH := &"stagger"
const MAX_LEVEL := 3
const STEP_SEC := 0.25
const TAGS: Array[StringName] = [&"weapon", &"instrument"]

## 作者 2026-12-24：暂时先关闭，重开就改回 true。关着时：科技树上没有这一项（研究过的退见识）、没有按钮、百科页收起来；
## 调过的武器记号留着不动，但第一次照常出手。测试运行器打开它，各套件照旧测规则，关着的样子在 test_closed_mechanics.gd
static var enabled := false


## [param level] 级最多挪几个 0.25 秒
static func most(level: int) -> int:
	return clampi(level, 0, MAX_LEVEL)


## [param level] 级能同时调几件
static func limit(level: int) -> int:
	return 2 if level >= MAX_LEVEL else 1


static func steps_of(inst: ItemInstance) -> int:
	return int(inst.state[KEY]["n"]) if enabled and inst != null and inst.state.has(KEY) else 0


static func seconds_of(inst: ItemInstance) -> float:
	return steps_of(inst) * STEP_SEC


## 这一件能不能调：自己按间隔出手的武器、乐器
static func fits(def: ItemDef) -> bool:
	if def == null or def.combat == null or not TAGS.any(func(t: StringName) -> bool: return def.tags.has(t)):
		return false
	var timed := false
	for rule in def.combat.rules:
		if rule == null:
			continue
		if rule.effects.any(func(e: Variant) -> bool: return e is CallItem):
			return false
		timed = timed or (rule.trigger is OnSchedule and rule.cadence is CooldownCadence)
	return timed


## 存档里的记号认不认；不认就去掉
static func normalize(inst: ItemInstance) -> void:
	if inst == null or not inst.state.has(KEY):
		return
	var raw: Variant = inst.state[KEY]
	var ok := raw is Dictionary and _whole(raw.get("n", null)) and _whole(raw.get("lv", null)) \
		and int(raw["lv"]) in range(1, MAX_LEVEL + 1) and int(raw["n"]) in range(1, most(int(raw["lv"])) + 1) and fits(inst.def)
	if ok:
		inst.state[KEY] = {"n": int(raw["n"]), "lv": int(raw["lv"])}
	else:
		inst.state.erase(KEY)


static func _whole(v: Variant) -> bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v) == floorf(float(v))


## 盘上调过的，编号小的在前
static func tuned(c: ItemContainer) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if c != null:
		for it: ItemInstance in c.items():
			if steps_of(it) > 0:
				out.append(it)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	return out


## 挪成 [param n] 个 0.25 秒（0 = 照常）。成没成
static func put(c: ItemContainer, inst: ItemInstance, n: int, level: int) -> bool:
	if n <= 0:
		inst.state.erase(KEY)
	elif n > most(level) or not fits(inst.def) or not has_room(c, inst, level):
		return false
	else:
		inst.state[KEY] = {"n": n, "lv": clampi(level, 1, MAX_LEVEL)}
	c.touch()
	return true


static func has_room(c: ItemContainer, inst: ItemInstance, level: int) -> bool:
	return tuned(c).filter(func(i: ItemInstance) -> bool: return i != inst).size() < limit(level)


## 再按一下变成几（转一圈回到照常）
static func next_of(inst: ItemInstance, level: int) -> int:
	return (steps_of(inst) + 1) % (most(level) + 1)


## 悬浮窗上那一颗；不能调的件、没研究 = null。[param after] 改完叫（存档、刷新）
static func action(c: ItemContainer, inst: ItemInstance, level: int, after: Callable = Callable()) -> ItemActions.Action:
	if not enabled or level <= 0 or inst == null or not fits(inst.def):
		return null
	var n := next_of(inst, level)
	var a := ItemActions.make(&"stagger", UiText.t("stagger.normal") if n == 0 else UiText.t("stagger.late") % sec(n * STEP_SEC), func():
		if put(c, inst, n, level) and after.is_valid():
			after.call())
	if n > 0 and not has_room(c, inst, level):
		var held := tuned(c).filter(func(i: ItemInstance) -> bool: return i != inst).map(func(i: ItemInstance) -> String: return Names.of_item(i))
		ItemActions.disable(a, UiText.t("stagger.full") % UiText.t("stagger.and").join(PackedStringArray(held)))
	return a


## 秒数写法：1、0.5、1.25
static func sec(v: float) -> String:
	return String.num(snappedf(v, 0.01), 2)


#region 编译与开战
## 调过的写进 [member CompiledItem.late]。件数多过能调的（几件在不同时候调的凑到一盘）照编号先后
static func compile_into(spec: CombatantSpec, board: GridInventory) -> void:
	var on := tuned(board)
	if on.is_empty():
		return
	var left := limit(on.map(func(i: ItemInstance) -> int: return int(i.state[KEY]["lv"])).max())
	for inst in on:
		var it := spec.item_of(inst.uid)
		if left <= 0 or it == null or it.calls != 0 or it.stopped or not fits(inst.def):
			continue
		it.late = StatMath.from_float(seconds_of(inst))
		left -= 1


## 调过的那几件第一次在第几秒动：uid → 秒。拿真的开场排一遍（[method BattleContext.create]），不开打
static func first_times(spec: CombatantSpec) -> Dictionary:
	var out := {}
	if spec == null or not spec.items.any(func(i: Variant) -> bool: return (i as CompiledItem).late > 0):
		return out
	var ctx := BattleContext.create(CombatantRuntime.from_spec(spec, 0), CombatantRuntime.from_spec(CombatantSpec.new(), 1), RandomNumberGenerator.new())
	var me := ctx.sides[0] as CombatantRuntime
	for r: RuleRuntime in me.rules:
		var at := RuleEngine.ready_at_of(r, RuleContext.create(ctx, me, r)) if me.item_late.has(r.source_uid) and r.buff == null and r.rule.trigger.is_self_driven() else -1
		if at < 0 and r.rule.cadence is OnceLater and me.item_late.has(r.source_uid):
			at = StatMath.from_float((r.rule.cadence as OnceLater).seconds)     # 折着的长枪开战那一刺
		if at >= 0:
			out[r.source_uid] = minf(StatMath.to_float(at), float(out.get(r.source_uid, INF)))
	return out


## 棋盘上写在那件旁边的字：uid → 「1.25 秒」
static func marks(spec: CombatantSpec) -> Dictionary:
	var out := first_times(spec)
	for uid in out:
		out[uid] = UiText.t("stagger.mark") % sec(out[uid])
	return out
#endregion
