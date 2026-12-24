## 布鲁图斯在战斗里的专属部分（报告 478 的样板）。牌的层数由 [code]core/run/roles/brutus_run.gd[/code] 开战前填好。
##
## 困兽之力、压舱是 [DamageAmp]，不在这里；破釜沉舟的倍率越线那一刻才知道，由这里现加一条
class_name BrutusBattle
extends RoleBattle

## 信手投掷：隔多久扔一轮（定点秒）、连抛最多几层
const TOSS_EVERY := 4 * StatMath.ONE
const TOSS_CHAIN_MAX := 5
const EFFECT_BURN := "brutus_burn"

#region 牌（开战前填好，场上只读；标了「用掉」的除外）
## 【养伤】低于半血时治疗每层 +10%
var mend := 0
## 【信手投掷】{"layers": 连抛层数, "items": [{"uid", "weight"}…]}，重的在前
var toss: Dictionary = {}
## 【破甲回生】【硬撑】【燃命】【破釜沉舟】
var recover := false
var harden := false
var burn := false
var last := false
## 【余烬】燃命时每层 5% 生命上限的护甲
var ember := 0
## 【咬牙坚持】燃命时每层 5%；开战就带着的百分点（战外掉过体力攒的）
var grit := 0
var grit_open := 0
## 【双手抡圆】武器 uid → 自主出手实付耐力返还百分之几
var swing: Dictionary = {}
## 【卸肩】首件武器出手回多少耐力（定点）、【探路口粮】首件武器出手回耐力上限的百分之几；都用掉一次
var unload_fp := 0
var ration_pct := 0
#endregion

#region 场上的状态
## 燃命救过了（打完要付体力）；付过了
var spent_life := false
var settled := false
var recovered := false
var harden_spent := false
## 破釜沉舟锁定的那一条；null = 还没越线
var last_amp: DamageAmp = null
## 咬牙坚持第一次加成前的 [生命上限, 每秒回耐]
var grit_base: Array[int] = []
var toss_idx := 0
var toss_at := -1
#endregion


## [CombatantSpec]、[CombatantRuntime] 或 [BattleResult] 上的那一份；没有就现放一份
static func of(holder: RefCounted) -> BrutusBattle:
	var role := holder.get("role") as BrutusBattle
	if role == null:
		role = BrutusBattle.new()
		holder.set("role", role)
	return role


func fresh() -> RoleBattle:
	var r := BrutusBattle.new()
	r.mend = mend
	r.toss = toss.duplicate(true)
	r.recover = recover
	r.harden = harden
	r.burn = burn
	r.last = last
	r.ember = ember
	r.grit = grit
	r.grit_open = grit_open
	r.swing = swing.duplicate()
	r.unload_fp = unload_fp
	r.ration_pct = ration_pct
	return r


func started(me: CombatantRuntime) -> void:
	add_grit(me, grit_open)


func healing(me: CombatantRuntime, amount: int) -> int:
	if mend > 0 and me.resources.current(BattleStats.RES_HP) * 2 < me.resources.maximum(BattleStats.RES_HP):
		amount += StatMath.mul(amount, StatMath.from_percent(10 * mend))
	return amount


#region 付耐力：探路口粮、双手抡圆、卸肩
func paid(rc: RuleContext, key: StringName, amount: int) -> void:
	if key != BattleStats.RES_STAMINA:
		return
	var pool := rc.owner.resources
	var uid := rc.source_uid()
	var weapon := rc.owner.tags_of(uid).has(&"weapon")
	if ration_pct > 0 and weapon:
		var gain := StatMath.mul(pool.maximum(key), StatMath.from_percent(ration_pct))
		ration_pct = 0
		pool.change(key, gain, &"brutus_road_ration")
	if rc.kind != RuleEngine.KIND_AUTO:
		return
	var pct := int(swing.get(uid, 0))
	if pct > 0:
		pool.change(key, StatMath.mul(amount, StatMath.from_percent(pct)), &"brutus_swing")
	if unload_fp > 0 and weapon:
		var back := mini(unload_fp, maxi(0, pool.maximum(key) - pool.current(key)))
		unload_fp = 0
		if back > 0:
			pool.change(key, back, &"brutus_road_unload")
#endregion


#region 挨打：燃命（余烬、咬牙坚持）→ 破釜沉舟 → 硬撑 → 破甲回生
func hurt(ctx: BattleContext, me: CombatantRuntime, packet: DamagePacket, hp_before: int, to_hp: int) -> void:
	if burn and not spent_life and to_hp > 0 and _would_die(me):
		_burn(ctx, me, hp_before)     # 燃命救回来的那一下，不再触发硬撑、破甲回生
		return
	_note_last(me, hp_before)
	if packet.source_side < 0 or packet.source_side == me.side:
		return
	if harden:
		harden_on(ctx, me, hp_before, to_hp)
	# 破甲回生：每场第一次护甲被敌人打空且还活着，这一下打掉的护甲转成生命
	if recover and not recovered and packet.absorbed > 0 and me.resources.current(BattleStats.RES_ARMOR) == 0 and me.is_alive():
		recovered = true
		me.heal(ctx, packet.absorbed)


## 别的免死（不倒）排在燃命前面
static func _would_die(me: CombatantRuntime) -> bool:
	return me.resources.current(BattleStats.RES_HP) <= 0 and not me.holding_on() and not (me.undying_sec > 0 and not me.undying_used)


## 燃命：每场第一次致命伤免死，生命回到上限的 32%
func _burn(ctx: BattleContext, me: CombatantRuntime, hp_before: int) -> void:
	spent_life = true
	var hp := StatMath.mul(me.resources.maximum(BattleStats.RES_HP), StatMath.from_percent(32))
	if hp > 0:
		me.resources.change(BattleStats.RES_HP, hp, BattleEvent.REASON_REGEN)
	_note_last(me, hp_before)
	if grit > 0:
		add_grit(me, 4 * grit)
		hp = me.resources.current(BattleStats.RES_HP)
	var armor := 0
	if ember > 0:
		armor = StatMath.mul(me.resources.maximum(BattleStats.RES_HP), StatMath.from_percent(5 * ember))
		DamageResolver.expand_resource(me, BattleStats.RES_ARMOR, armor, &"brutus_ember")
	# 回放要有触发那一刻的事件，不能只有一条回血
	ctx.emit(BattleEvent.EFFECT_RESOLVED, me.side, {
		"effect": EFFECT_BURN, "grit_pct": 4 * grit, "uid": 0, "hp": hp, "ember_armor": armor, "ember_level": ember,
	})


## 战记里【燃命】那一行
static func told(e: BattleEvent, who: String, _item: String) -> String:
	var line := UiText.pick({"zh":"%s发动【燃命】，消耗一心，生命回到32%%", "en":"%s spent 1 heart on Burn for Life and returned to 32%% HP."}) % who
	if e.get_int(&"grit_pct") > 0:
		line += UiText.pick({"zh":"，咬牙坚持使生命上限和每秒回耐 +%d%%", "en":" Grit raises max HP and stamina regen by %d%%."}) % e.get_int(&"grit_pct")
	if e.get_int(&"ember_armor") > 0:
		line += UiText.pick({"zh":"，余烬获得 %s 护甲", "en":" Embers granted %s armor."}) % StatMath.to_float(e.get_int(&"ember_armor"))
	return line


## 破釜沉舟：第一次从半血以上跌到半血或以下，按那一刻缺的生命锁定倍率；之后治疗不撤销
func _note_last(me: CombatantRuntime, hp_before: int) -> void:
	if not last or last_amp != null:
		return
	var hp := me.resources.current(BattleStats.RES_HP)
	var most := me.resources.maximum(BattleStats.RES_HP)
	if most <= 0 or hp >= hp_before or hp_before * 2 <= most or hp * 2 > most:
		return
	last_amp = DamageAmp.make(&"brutus_last", 0.0, DamageAmp.When.ALWAYS, DamageAmp.At.CONFIRMED)
	@warning_ignore("integer_division")
	last_amp.bonus = clampi(most - hp, 0, most) * StatMath.ONE * 2 / (most * 5)
	me.amps.append(last_amp)


## 【硬撑】和星轨上的同一手
func own_line(id: String) -> int:
	return 25 if id == "BAB" and harden else 0


## 硬撑：每场第一次被从 40% 以上打到 40% 以下（没死），回复缺的生命的 25%。用整数比，免得取整挪了界线
func harden_on(ctx: BattleContext, me: CombatantRuntime, hp_before: int, to_hp: int) -> void:
	var hp := me.resources.current(BattleStats.RES_HP)
	var most := me.resources.maximum(BattleStats.RES_HP)
	if harden_spent or to_hp <= 0 or hp <= 0 or hp >= hp_before or most <= 0:
		return
	if hp_before * 5 < most * 2 or hp * 5 >= most * 2:
		return
	harden_spent = true
	var back := StatMath.mul(most - hp, StatMath.from_percent(25))
	if back > 0:
		me.heal(ctx, back)


## 咬牙坚持：生命上限与每秒回耐再加 [param points] 个百分点。几次加成都按第一次之前的数算，不复利
func add_grit(me: CombatantRuntime, points: int) -> void:
	if points == 0:
		return
	if grit_base.is_empty():
		grit_base = [me.resources.maximum(BattleStats.RES_HP) if me.resources.has(BattleStats.RES_HP) else me.stat(BattleStats.MAX_HP),
			me.stat(BattleStats.REGEN_STAMINA)]
	var pct := StatMath.from_percent(points)
	var hp := StatMath.mul(grit_base[0], pct)
	if hp != 0:
		me.add_max(BattleStats.RES_HP, hp)
	var regen := StatMath.mul(grit_base[1], pct)
	if regen != 0:
		me.base.ensure(BattleStats.REGEN_STAMINA).add_flat(regen)
		me.mark_dirty()
#endregion


#region 信手投掷
func next_due(ctx: BattleContext, me: CombatantRuntime) -> int:
	if not me.is_alive() or toss_idx >= _goods().size():
		return -1
	if toss_at < 0:
		toss_at = ctx.now + TOSS_EVERY
	return maxi(toss_at, ctx.now)


## 每轮扔一件，连抛有机会多扔一件；每件按重量的两倍打物理伤害，不算武器出手
func resolve_due(ctx: BattleContext, me: CombatantRuntime) -> void:
	var due := next_due(ctx, me)
	var foe := ctx.opponent_of(me)
	if due < 0 or due > ctx.now or foe == null or not foe.is_alive():
		return
	var goods := _goods()
	var layers := clampi(int(toss.get("layers", 0)), 0, TOSS_CHAIN_MAX)
	var n := 1
	if layers > 0 and goods.size() - toss_idx > 1 and ctx.roll("brutus_toss_chain", 1, 100) <= layers * 20:
		n = 2
	for i in n:
		if not me.is_alive() or not foe.is_alive():
			break
		var weight := int(goods[toss_idx]["weight"])
		toss_idx += 1
		var p := DamagePacket.create(DamageTypes.PHYSICAL, StatMath.mul(weight * StatMath.ONE, StatMath.from_percent(200)),
			foe, me.side, 0, DamagePacket.Route.ATTACK)
		p.origin = "brutus_toss"
		p.quiet = true
		DamageResolver.resolve(ctx, p)
		ctx.drain()
	toss_at = ctx.now + TOSS_EVERY


func _goods() -> Array:
	return toss.get("items", [])
#endregion
