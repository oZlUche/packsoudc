## 伤害结算管线（架构文档 4.6）。
##
## [b]一切血量的减少都走这里[/b] —— 武器命中、持续伤害、以血为代价的自伤，
## 区别只在伤害类型。这样减伤、护甲、免疫、反转只需要实现一次。
##
## 六步，顺序不可调换（305，作者 2026-11-11：护甲是血量的延伸，放在扣血之前）：
## [codeblock]
## 1. 确认类型      要不要通知；攻方的伤害类型加成（火焰轴）在这里乘
## 2. 受伤前效果    【同步派发】效果在这里改写伤害包：减伤、反转、免疫
## 3. 计算受伤量    百分比 → 固定增减 → 反转 → 格挡（只对直接伤害，106）→ 「受到伤害」轴（103）→ 按类型易伤 → 元素之躯（426）
## 4. 护甲吸收      从第 3 步的最终伤害里扣；中毒之类（类型不吃护甲）、真实伤害、穿透（[member DamagePacket.penetration]）绕过
## 5. 剩下的落到血量
## 6. 受伤后效果    发 damage 事件；流失类不通知默认监听（175 补充五：伤害不盖元素印 —— 印只从施加状态来）
## [endcodeblock]
## 175 补充四：真实伤害（[member DamageTypeDef.pure]，流血）跳过加成、受伤前、格挡、轴与护甲，原值直接落血
##
## 第 3 步是整条管线存在的理由。护甲那种无条件减伤写成一个属性就够了，
## 但「消耗 2 层格挡减免 10 点」「喝了解毒剂时中毒反转成治疗」有前置条件，
## 它们必须是**带消耗、带扳机的普通规则**，只是作用对象是这一包伤害。
class_name DamageResolver
extends RefCounted



## 结算一包伤害，返回实际扣掉的血量（正数；治疗则为负）。
static func resolve(ctx: BattleContext, packet: DamagePacket) -> int:
	if packet == null or packet.victim == null:
		return 0
	var victim := packet.victim
	var td := packet.def()
	# 411：元素反应当场打的那一下（反应效果没有来源道具）记成「元素反应」途径
	if ctx.reacting > 0 and ctx.reaction != &"" and packet.source_uid == 0 and packet.route == DamagePacket.Route.EFFECT:
		packet.route = DamagePacket.Route.REACTION
	# 411（作者 11-28 确认台 130. B）：持续伤害的造成者算「无来源」，不记在任何一方名下
	if packet.route == DamagePacket.Route.DOT:
		packet.source_side = -1
	if victim.dead:
		return 0     # 087：倒下的不再受伤也不再被治（倒下是终局）
	# 117：内部日志要「原始值 → 每一级 → 实际扣血」，进管线前先记下起点
	var raw_in := packet.raw
	var hp_before := victim.resources.current(BattleStats.RES_HP) if ctx.trace != null else 0
	var taken_factor := StatMath.ONE

	var pure := td.pure or packet.pure     # 279：武器的「其中 N 点真实伤害」
	# --- 1a. 出手方改类型（411，作者 11-28 确认台 136. A）：晶石把这一下改成火 / 冰 / 雷，挪到类型乘区**之前**，
	# 火晶石法杖才吃得到【炽烈】。只派发出手方「受伤前改类型」的那几条（[member DamagePacket.converting]），别的受伤前效果照旧在第 2 步
	if not pure and packet.source_side >= 0 and packet.source_side != victim.side:
		packet.converting = true
		ctx.dispatch_before_damage(packet)
		packet.converting = false
		td = packet.def()

	# --- 1b. 攻方的伤害类型乘区（105 → 411）：每种类型一条标准轴，按**最终类型**只吃一条，放在**防御之前**乘原值 ——
	# 和「受到伤害」轴在第 4 步乘守方的最终伤害对称。于是附魔、灼烧、任何火焰来源都吃【炽烈】
	var type_axis: StringName = StatAxes.TYPE_AXIS.get(packet.type, &"")
	if packet.raw > 0 and type_axis != &"" and not pure:
		var attacker := _side_of(ctx, packet.source_side)
		if packet.route == DamagePacket.Route.DOT:
			attacker = ctx.opponent_of(victim)     # 175 补充四 / 411：持续伤害无来源，乘区按挨打者的对手算（灼伤吃对手的【炽烈】）
		if attacker != null:
			var boost := attacker.axis_factor(type_axis)
			if boost != StatMath.ONE:
				packet.raw = maxi(0, StatMath.mul(packet.raw, boost))

	# HUNTER-02：敌人自带的本事改自己武器这一下的原值（背尸人、雪橇犬）
	var striker := _side_of(ctx, packet.source_side) if packet.is_attack() and not pure and packet.source_side != victim.side else null
	if striker != null and striker.trick != null and packet.raw > 0:
		striker.trick.strike(ctx, packet)

	# 布鲁图斯困兽之力：自身生命不高于一半时对敌直接伤害 +8% 每层
	if packet.direct and not pure and packet.source_side >= 0 and packet.source_side != victim.side:
		var fury_attacker := _side_of(ctx, packet.source_side)
		if fury_attacker != null and fury_attacker.brutus_fury > 0:
			var hp := fury_attacker.resources.current(BattleStats.RES_HP)
			var max_hp := fury_attacker.resources.maximum(BattleStats.RES_HP)
			if max_hp > 0 and hp * 2 <= max_hp:
				var fury_factor := StatMath.ONE + fury_attacker.brutus_fury * 800
				packet.raw = maxi(0, StatMath.mul(packet.raw, fury_factor))

	# 布鲁图斯压舱：按开战时记录的来源武器实际重量，每点令其直接伤害 +2%
	if packet.direct and not pure and packet.source_side >= 0 and packet.source_side != victim.side and packet.source_uid != 0:
		var ballast_attacker := _side_of(ctx, packet.source_side)
		if ballast_attacker != null:
			var weight := int(ballast_attacker.brutus_weight.get(packet.source_uid, 0))
			if weight > 0:
				packet.raw = maxi(0, StatMath.mul(packet.raw, StatMath.ONE + StatMath.from_percent(2 * weight)))

	# COLLECTOR-08 狩猎旗：敌人不到半血时，柜外武器的直接伤害提高
	if packet.direct and not pure and packet.raw > 0 and packet.source_side >= 0 and packet.source_side != victim.side:
		var banner_attacker := _side_of(ctx, packet.source_side)
		if banner_attacker != null and not banner_attacker.exhibit.is_empty():
			packet.raw = preload("res://core/battle/exhibit_battle.gd").banner(banner_attacker, victim, packet)
	# GAMBLER-04 连胜：武器的直接伤害按开战时的连胜数提高
	if packet.direct and not pure and packet.raw > 0 and packet.source_side >= 0 and packet.source_side != victim.side and packet.source_uid != 0:
		var streak_attacker := _side_of(ctx, packet.source_side)
		var streak := int(streak_attacker.streak_pct.get(packet.source_uid, 0)) if streak_attacker != null else 0
		if streak > 0:
			packet.raw = maxi(0, StatMath.mul(packet.raw, StatMath.ONE + StatMath.from_percent(streak)))
	# UNIQUE-01【逆秤】：开战时超重多少，自己的直接伤害就加多少
	if packet.direct and not pure and packet.source_side >= 0 and packet.source_side != victim.side:
		var scale_attacker := _side_of(ctx, packet.source_side)
		var heavy := int(scale_attacker.breakers.get(RuleBreakers.HEAVY, 0)) if scale_attacker != null else 0
		if heavy > 0:
			packet.raw = maxi(0, StatMath.mul(packet.raw, StatMath.ONE + StatMath.from_percent(heavy)))

	var gated := victim.only_damage_type != &""     # 281：只受一种伤害的（寂灭的试炼）

	# --- 2. 受伤前效果。同步派发，不入队 —— 排队就赶不上这次结算了 ---
	# 真实伤害（作者 11-26）：也派发，但只有【免疫伤害】那类效果听得到（[OnBeforeDamage]）；类型照原样
	var type_in := packet.type
	ctx.dispatch_before_damage(packet)
	if pure:
		packet.type = type_in
		packet.inverted = false
	td = packet.def()     # 132：受伤前可能改了类型（convert_damage_type）；之后按新类型通知
	# 281：类型（改过之后的）不对、或是真实伤害，减 100%
	if gated and packet.raw > 0 and (pure or packet.type != victim.only_damage_type):
		packet.cancelled = true
	# 426：元素之躯 —— 最后落到身上的类型（改过之后的）和它的属性一样，这一下取消；真实伤害照常
	if victim.element_body != &"" and not pure and not packet.cancelled and packet.raw > 0 and packet.type == victim.element_body:
		packet.cancelled = true
		packet.element_immune = true

	if victim.trick != null and not packet.cancelled and not pure and packet.source_side != victim.side and victim.trick.shrug(ctx, packet):
		packet.cancelled = true     # RUINS-FOE-01 数数的人

	if packet.cancelled:
		packet.final = 0
		packet.applied = 0
		if ctx.trace != null:
			_trace(ctx, packet, raw_in, hp_before, taken_factor)
		_notify(ctx, packet, td)
		return 0

	# 稳手：贴牌武器本战首次有效直接攻击包 +10% × 层数；取消、非直接、纯伤不触发也不消耗
	if not pure and packet.raw > 0 and packet.route == DamagePacket.Route.ATTACK and packet.source_side >= 0 and packet.source_side != victim.side and packet.source_uid != 0:
		var steady_attacker := _side_of(ctx, packet.source_side)
		if steady_attacker != null and not steady_attacker.steady_uids.is_empty():
			var steady_layers := int(steady_attacker.steady_uids.get(packet.source_uid, 0))
			if steady_layers > 0:
				packet.raw = maxi(0, StatMath.mul(packet.raw, StatMath.ONE + StatMath.from_percent(10 * steady_layers)))
				steady_attacker.steady_uids[packet.source_uid] = 0

	# 布鲁图斯破釜沉舟：越线时锁定的独立倍率，在常规直接增伤之后乘一次
	if packet.direct and not pure and packet.raw > 0 and packet.source_side >= 0 and packet.source_side != victim.side:
		var last_attacker := _side_of(ctx, packet.source_side)
		if last_attacker != null and last_attacker.brutus_last and last_attacker.brutus_last_factor > 0:
			packet.raw = maxi(0, StatMath.mul(packet.raw, last_attacker.brutus_last_factor))

	# --- 3. 计算受伤量 ---
	var amount := packet.pending()
	if pure:
		# 作者 11-26 15:07：真实伤害不受任何增幅与衰减、减伤与增伤，也无视护甲（格挡按无视，等作者定）—— 原值直接落血
		packet.percent = 0
		packet.flat = 0
		amount = packet.pending()
	if packet.percent < 0 and packet.ignore_reduction > 0:
		packet.percent = StatMath.mul(packet.percent, StatMath.from_percent(maxi(0, 100 - packet.ignore_reduction)))     # 388 破甲升级：减伤少算几成
	if packet.percent != 0:
		amount = StatMath.mul(amount, StatMath.ONE + packet.percent)
	if victim.pendulum_cut > 0:
		packet.pendulum = PendulumPhase.apply(ctx.now, packet, pure)
		if packet.pendulum != 0:
			# 对照同击不含换向时的固定减伤，识破和零下限均按原规则。
			var base_flat := packet.flat - packet.pendulum
			if base_flat < 0 and packet.ignore_flat > 0:
				base_flat += mini(packet.ignore_flat, -base_flat)
			packet.pendulum_before = maxi(0, amount + base_flat)
	var see := packet.ignore_flat
	if see > 0 and packet.flat < 0:
		var cut := mini(see, -packet.flat)
		packet.flat += cut     # 396【识破】：固定减伤少算几点
		see -= cut
	amount += packet.flat
	# 减伤减到头就是 0：固定减伤（塔盾 -4 挨一把 3 点的匕首）不能把伤害减成治疗 —— 变治疗只有 invert 一条路（作者反馈 085）
	amount = maxi(0, amount)
	if packet.pendulum != 0:
		packet.pendulum_after = amount
	if victim.mirror != null:
		amount = victim.mirror.resolve(ctx,packet,amount,pure)
	if packet.inverted:
		amount = -amount
	# MAP06-C：敌人自带的本事挨打时改这一下（学舌鸫、割胶人），排在格挡前
	if amount > 0 and packet.is_attack() and victim.trick != null and packet.source_side >= 0 and packet.source_side != victim.side:
		var after := victim.trick.struck(ctx, packet, amount)
		amount = amount if pure else after
	# 格挡只动伤害，不动治疗。106 第八节（作者定）：**只减直接伤害**（武器造成的），
	# buff 造成的灼烧 / 中毒 / 流血不吃格挡 —— 按来源判，不再按伤害类型的护甲列。
	# 格挡为负（破绽）时倒贴：10 点打成 13（作者定），所以负值不走 min。
	# 153：这里读到的已经是「最高那面盾 + 加固 / 破绽」（[CombatantRuntime]），几面盾不相加
	# 411（作者 11-28）：格挡**只减物理** —— 火 / 冰 / 雷电的攻击绕过格挡；【庇护】减物理和火冰雷。
	# 两个都有时取较高的一个（131. A），一样高算格挡（「被格挡后」的触发认得到）。无视格挡的效果对庇护同样有效
	if amount > 0 and packet.is_attack() and not pure:
		var block := victim.stat(BattleStats.BLOCK, 0) if packet.type == DamageTypes.PHYSICAL else 0
		if packet.type == DamageTypes.PHYSICAL and packet.source_uid != 0:     # ARMOR-01（藤牌）：远程武器打来的，盾另加「对远程」
			var shooter := _side_of(ctx, packet.source_side)
			if shooter != null and shooter.tags_of(packet.source_uid).has(BattleStats.RANGED_TAG):
				var vs := victim.block_vs_ranged()
				block += int(vs.get("extra", 0))
				packet.block_by = int(vs.get("uid", 0))
		var aegis := victim.aegis_value() if AEGIS_TYPES.has(packet.type) else 0
		var use_aegis := aegis > maxi(0, block)
		var cut := aegis if use_aegis else block
		if cut > 0 and packet.pierce_block:
			cut = 0     # GEAR-01：蟹钳剪第三下。破绽（负格挡）照常倒贴
		if cut > 0 and packet.ignore_block and packet.ignore_reduction > 0:
			cut = StatMath.mul(cut, StatMath.from_percent(maxi(0, 100 - packet.ignore_reduction)))     # 388 破甲升级（开关）
		if cut > 0 and see > 0:
			cut = maxi(0, cut - see)     # 396【识破】：剩下的抵格挡
		if cut > 0 and packet.ignore_block_flat > 0:
			cut = maxi(0, cut - packet.ignore_block_flat)     # 百器：缠手、碰撞
		var taken_off := mini(cut, amount) if cut > 0 else cut
		if use_aegis:
			packet.aegis = taken_off
		else:
			packet.block = taken_off
		amount = maxi(0, amount - taken_off)
	# 103（作者定）：加时放大的是角色受到的「最终伤害」—— 减伤、格挡都按原值算完，扛下来的那部分再乘；治疗不放大
	if amount > 0 and not pure:
		var taken := victim.axis_factor(StatAxes.DAMAGE_TAKEN)     # 标准轴（4.3）：易伤为正、坚韧为负，加时在系统层
		if taken < StatMath.ONE and packet.ignore_reduction > 0:
			taken = StatMath.ONE - StatMath.mul(StatMath.ONE - taken, StatMath.from_percent(maxi(0, 100 - packet.ignore_reduction)))     # 388 破甲升级
		taken_factor = taken
		if taken != StatMath.ONE:
			amount = maxi(0, StatMath.mul(amount, taken))
		# 175 补充四：按类型的易伤（剧毒：受到的毒素伤害每层 +X%）—— 只读一次，不加轴
		var by_type := victim.taken_by_type_percent(packet.type)
		if by_type != 0.0:
			amount = maxi(0, StatMath.mul(amount, StatMath.ONE + StatMath.from_float(by_type / 100.0)))
		# 426：元素之躯 —— 另外两种元素自己一个乘区，排在易伤轴、按类型的易伤之后，和它们相乘；乘完才扣护甲
		if element_body_hits(victim, packet.type):
			amount = maxi(0, StatMath.mul(amount, victim.element_body_factor))
		if victim.trick != null:
			amount = maxi(0, victim.trick.suffer(ctx, amount))     # RUINS-FOE-01 堵门的
	packet.final = amount
	if not victim.exhibit.is_empty():
		amount = preload("res://core/battle/exhibit_battle.gd").guard(victim, packet, amount)     # COLLECTOR-02 替身衣
		packet.final = amount

	# 拾荒者 07B02 护身弹：敌方直接攻击命中、扣护甲前，消耗下一件材料抵挡至多原单发伤害，按实际抵挡量反击
	if amount > 0 and packet.origin != "brutus_toss" and packet.is_attack() and not pure and packet.source_side >= 0 and packet.source_side != victim.side:
		var guard := ScrapFire.guard_reduce(victim, amount)
		amount = maxi(0, int(guard.get("amount", amount)))
		packet.final = amount
		if int(guard.get("counter", 0)) > 0:
			var guard_attacker := _side_of(ctx, packet.source_side)
			if guard_attacker != null and guard_attacker.is_alive():
				deal(ctx, guard_attacker, int(guard["counter"]), DamageTypes.PHYSICAL, victim.side, 0, DamagePacket.Route.EFFECT, &"scrap_guard")

	# --- 4. 护甲吸收（305）：最终伤害先扣护甲，扣到见底；治疗、不吃护甲的类型、真实伤害、穿透都不碰 ---
	if amount > 0 and td.armor_absorbable and not pure and not packet.penetration and victim.resources.has(BattleStats.RES_ARMOR):
		var boosted := amount
		if packet.armor_bonus > 0:
			boosted = StatMath.mul(amount, StatMath.ONE + StatMath.from_percent(packet.armor_bonus))     # 388 破甲：对护甲按放大后的量扣
		var take := mini(victim.resources.current(BattleStats.RES_ARMOR), boosted)
		if take > 0:
			victim.resources.change(BattleStats.RES_ARMOR, -take, BattleEvent.REASON_ABSORBED)
			packet.absorbed = take
		if boosted != amount and take > 0:
			# 扣掉的护甲折回原值是多少（向下取整，剩下落血的就多一点）
			@warning_ignore("integer_division")
			var used := mini(amount, (take * amount) / maxi(1, boosted))
			var to_hp_b := amount - used
			return _land(ctx, packet, td, victim, amount, to_hp_b, raw_in, hp_before, taken_factor)
	return _land(ctx, packet, td, victim, amount, amount - packet.absorbed, raw_in, hp_before, taken_factor)


## 426：这一类型打在 [param victim] 身上吃不吃元素之躯的倍率（另外三种属性才吃；同属性在第 2 步就取消了）
static func element_body_hits(victim: CombatantRuntime, type: StringName) -> bool:
	return victim != null and victim.element_body != &"" and type != victim.element_body and EnemyDef.ELEMENT_BODIES.has(type)


## 411：【庇护】减得动的伤害类型
const AEGIS_TYPES := [&"physical", &"fire", &"ice", &"lightning"]


## 第 5、6 步（388 从 [method resolve] 拆出来：破甲要按折回的量落血）
static func _land(ctx: BattleContext, packet: DamagePacket, td: DamageTypeDef, victim: CombatantRuntime, amount: int, to_hp: int,
		raw_in: int, hp_before: int, taken_factor: int) -> int:
	# P07-L1-07【藏身】：对方第一次直接命中、过完格挡与护甲后仍要扣的生命，先抵消至多 hit_ward（用一次就清；全挡、持续伤不走到这里）
	if to_hp > 0 and victim.hit_ward > 0 and packet.is_attack() and packet.source_side >= 0 and packet.source_side != victim.side:
		packet.warded = mini(victim.hit_ward, to_hp)
		to_hp -= packet.warded
		victim.hit_ward = 0
	# 388 痛觉残留：落血的几成挪走，之后慢慢扣（挨打一方的规则在 damage 事件里接）
	if to_hp > 0 and packet.defer_percent > 0:
		packet.deferred = StatMath.mul(to_hp, StatMath.from_percent(clampi(packet.defer_percent, 0, 100)))
		to_hp -= packet.deferred

	# --- 5. 落血 ---
	var hp_before_land := victim.resources.current(BattleStats.RES_HP)
	if to_hp > 0:
		packet.applied = victim.resources.change(
			BattleStats.RES_HP, -to_hp, BattleEvent.REASON_DAMAGE
		)
		# 093（蛮神 4 级）：坚持期里血停在 0，扣不动 —— 但受到的伤害**照记**（作者定），事件里的 amount 是真实伤害
		if victim.holding_on() and -packet.applied < to_hp:
			packet.applied = -to_hp
	elif amount < 0:
		packet.applied = victim.heal(ctx, -amount)     # 175：反转成的治疗也走治疗入口

	# 布鲁图斯燃命：每战首次致命伤时免死，并把生命置为上限 40%。先尊重原有免死（undying），
	# 只有这笔伤害在本步之后仍会死才触发。破釜沉舟稍后会读取救回后的生命。
	var brutus_burn_triggered := false
	if to_hp > 0 and victim.brutus_burn and not victim.brutus_paid and victim.resources.current(BattleStats.RES_HP) <= 0 and not victim.holding_on() and not (victim.undying_sec > 0 and not victim.undying_used):
		victim.brutus_paid = true
		brutus_burn_triggered = true
		var burn_max_hp := victim.resources.maximum(BattleStats.RES_HP)
		var burn_hp := StatMath.mul(burn_max_hp, StatMath.from_percent(40))
		if burn_hp > 0:
			victim.resources.change(BattleStats.RES_HP, burn_hp, BattleEvent.REASON_REGEN)
		_note_brutus_last(victim, hp_before_land, victim.resources.current(BattleStats.RES_HP))
		if victim.brutus_grit > 0:
			preload("res://core/battle/brutus_grit_effect.gd").apply(victim, 5 * victim.brutus_grit)
			burn_max_hp = victim.resources.maximum(BattleStats.RES_HP)
			burn_hp = victim.resources.current(BattleStats.RES_HP)
		var ember_armor := 0
		if victim.brutus_ember > 0:
			ember_armor = StatMath.mul(burn_max_hp, StatMath.from_percent(5 * victim.brutus_ember))
			_expand_resource(victim, BattleStats.RES_ARMOR, ember_armor, &"brutus_ember")
		# 回放需要明确的触发时刻事件：不能只有一条 regen 记录（参考 undying 的 EFFECT_RESOLVED）。
		ctx.emit(BattleEvent.EFFECT_RESOLVED, victim.side, {
			"effect": "brutus_burn",
			"grit_pct": 5 * victim.brutus_grit,
			"uid": 0,
			"hp": burn_hp,
			"ember_armor": ember_armor,
			"ember_level": victim.brutus_ember,
		})

	# 非致命伤先记录破釜沉舟，再进入受伤后效果
	if not brutus_burn_triggered:
		_note_brutus_last(victim, hp_before_land, victim.resources.current(BattleStats.RES_HP))

	if victim.brutus_harden:
		preload("res://core/battle/brutus_harden.gd").on_damage(ctx, victim, packet, hp_before_land, to_hp, brutus_burn_triggered)

	# 布鲁图斯破甲回生：每战首次护甲被敌方伤害从正数打空且仍存活，把本次实际损失护甲转为生命回复。
	# 燃命触发的那一击不再触发本技能；治疗按已损失生命截断。
	if not brutus_burn_triggered and victim.brutus_recover and not victim.brutus_recovered and packet.absorbed > 0 and victim.resources.current(BattleStats.RES_ARMOR) == 0 and victim.is_alive() and packet.source_side >= 0 and packet.source_side != victim.side:
		victim.brutus_recovered = true
		victim.heal(ctx, packet.absorbed)

	preload("res://core/battle/exhibit_battle.gd").after_land(ctx, victim, packet, hp_before_land)     # COLLECTOR-02 碎晶炮、封瓮、猎宴、留声机、磨牙罐
	if victim.hive != null:
		victim.hive.after_land(ctx, victim, packet)     # MAP06-D

	if not victim.garden.is_empty() or packet.source_side >= 0 and not _side_of(ctx, packet.source_side).garden.is_empty():
		preload("res://core/battle/garden_battle.gd").after_land(ctx, victim, packet, hp_before_land)     # GARDENER-03 嫁接、荆棘

	# --- 6. 受伤后 ---
	if ctx.trace != null:
		_trace(ctx, packet, raw_in, hp_before, taken_factor)
	_notify(ctx, packet, td)
	var hitter := _side_of(ctx, packet.source_side) if packet.is_attack() and packet.source_side != victim.side else null
	if hitter != null and hitter.trick != null:
		hitter.trick.landed(ctx, packet)     # HUNTER-02
	_recover_hold(victim, packet)
	preload("res://core/battle/marcus_line.gd").after_damage(ctx, victim, packet)     # MARCUS-02【守住阵线】
	if packet.mirror_before > 0:
		victim.mirror._note(ctx,victim.side,"hit",packet)
	if victim.libra and packet.applied < 0 and victim.resources.current(BattleStats.RES_HP) > 0:
		victim.libra = false
		var missing := victim.resources.maximum(BattleStats.RES_HP) - victim.resources.current(BattleStats.RES_HP)
		if missing > 0:
			victim.heal(ctx, roundi(missing * 0.2))
	victim.settle_death(ctx)
	return -packet.applied


## 让资源可以临时突破上限：先走普通池子，容量不够时再放到需要的量，扩容自动给到的部分不再重复给。
static func _expand_resource(victim: CombatantRuntime, key: StringName, amount: int, reason: StringName) -> void:
	if amount <= 0 or victim == null:
		return
	var resources := victim.resources
	if not resources.has(key):
		victim.add_max(key, amount)
		return
	var cur := resources.current(key)
	var actual := resources.change(key, amount, reason)
	if actual == amount:
		return
	var want := cur + amount
	victim.add_max(key, want - resources.maximum(key))
	# set_max 会按扩容差值自动补上普通池子没给到的部分；万一仍不足再补差（理论上不会）。
	var after := resources.current(key)
	if after < want:
		resources.change(key, want - after, reason)


## 破釜沉舟：首次由半血以上跌破半血（含恰好半血）时锁定倍率；治疗不撤销。
static func _note_brutus_last(victim: CombatantRuntime, hp_before: int, hp_after: int) -> void:
	if victim == null or not victim.brutus_last or victim.brutus_last_factor > 0:
		return
	if hp_after >= hp_before:
		return
	var max_hp := victim.resources.maximum(BattleStats.RES_HP)
	if max_hp <= 0:
		return
	if hp_before * 2 > max_hp and hp_after * 2 <= max_hp:
		var missing := clampi(max_hp - hp_after, 0, max_hp)
		@warning_ignore("integer_division")
		victim.brutus_last_factor = StatMath.ONE + (missing * StatMath.ONE) / (max_hp * 2)


## 坚守：每包按实际格挡量恢复一次耐力；庇护、无格挡、破绽不返，且不超过耐力上限。
static func _recover_hold(victim: CombatantRuntime, packet: DamagePacket) -> void:
	if victim == null or packet == null or victim.hold_rank <= 0:
		return
	if packet.block <= 0 or packet.aegis > 0:
		return
	if not victim.resources.has(BattleStats.RES_STAMINA):
		return
	var gain := StatMath.mul(packet.block, StatMath.from_percent(10 * victim.hold_rank))
	if gain <= 0:
		return
	var cur := victim.resources.current(BattleStats.RES_STAMINA)
	var max_v := victim.resources.maximum(BattleStats.RES_STAMINA)
	gain = mini(gain, maxi(0, max_v - cur))
	if gain > 0:
		victim.resources.change(BattleStats.RES_STAMINA, gain, &"hold_guard")


## 出手的那一方（source_side 没填 / 不在场则 null）。自伤、环境伤害都没有攻方
static func _side_of(ctx: BattleContext, side: int) -> CombatantRuntime:
	if ctx == null or side < 0 or side >= ctx.sides.size():
		return null
	return ctx.sides[side]


## 117：内部日志的一条伤害管线：原始值 → 火焰加成 → 受伤前效果 → 格挡 → 受到伤害轴 → 护甲 → 实际扣血（305 起护甲在最后）
static func _trace(ctx: BattleContext, packet: DamagePacket, raw_in: int, hp_before: int, taken: int) -> void:
	ctx.trace.record(ctx.now, packet.victim_side(), BattleTrace.DAMAGE, {
		"type": String(packet.type), "source_side": packet.source_side, "uid": packet.source_uid, "victim": packet.victim_side(),
		"raw_in": raw_in, "raw": packet.raw, "crit": packet.crit, "direct": packet.direct, "route": packet.route,
		"absorbed": packet.absorbed, "flat": packet.flat, "percent": packet.percent, "inverted": packet.inverted,
		"cancelled": packet.cancelled, "penetration": packet.penetration, "block": packet.block, "aegis": packet.aegis, "taken": taken, "final": packet.final,
		"hp_before": hp_before, "hp_after": packet.victim.resources.current(BattleStats.RES_HP),
		"hp_lost": maxi(0, -packet.applied),
	})


## P04-4（A9）：伤害事件里实际格挡来源的键
const BLOCK_UID := &"block_uid"
## P07-L1-07：伤害事件里【藏身】抵消的生命（定点）
const WARDED := "warded"
## P04-4（A9）：伤害事件里「反击」的键
const COUNTER := &"counter"


## P04-4（A9）：现在结算的这一下是不是反击 —— 正在放的出手是连带（kind chain），触发它的那条是出手方自己挨的伤害。
## 只看因果链，不看物品写了什么：一件盾平时按冷却打出去的不算
static func is_counter(ctx: BattleContext) -> bool:
	var cause := ctx.current_cause()
	if cause.is_empty():
		return false
	var fire: Dictionary = ctx.event_meta.get(int(cause[0]), {})
	if String(fire.get("kind", "")) != String(RuleEngine.KIND_CHAIN):
		return false
	var parent: Dictionary = ctx.event_meta.get(int(fire.get("parent", -1)), {})
	return String(parent.get("name", "")) == String(BattleEvent.DAMAGE) and int(parent.get("side", -2)) == int(fire.get("side", -3))


## 发出 damage 事件。
##
## [b]不招致反应的类型也照发。[/b] 过滤发生在扳机那一侧（[DamageTrigger] 默认只认
## provokes 为真的类型），而不是这里不发 —— 不发的话「中毒时净化」「流失时耐力回复」
## 这类联动就永远没有接入点，而那正是我们想留的口子。
static func _notify(ctx: BattleContext, packet: DamagePacket, td: DamageTypeDef) -> void:
	var payload := {
		"type": String(packet.type),
		"raw": packet.raw,
		"absorbed": packet.absorbed,
		"block": packet.block,
		"aegis": packet.aegis,     # 411
		"amount": -packet.applied,
		"provokes": td.provokes and packet.origin != "brutus_toss",
		"source_side": packet.source_side,
		"uid": packet.source_uid,
		"crit": packet.crit,     # 104
		"direct": packet.direct,     # 106：直接 / 非直接（格挡只减直接伤害）；411 起就是「途径是攻击」
		"route": packet.route,     # 411：途径（[enum DamagePacket.Route]）
	}
	if packet.pierce_block:     # GEAR-01
		payload["pierce_block"] = true
	if packet.pure:
		payload["pure"] = true     # 279：真实伤害（战记写「真实」，不写伤害类型）
	if ctx.reacting > 0 and ctx.reaction != &"" and packet.source_uid == 0:
		payload["reaction"] = String(ctx.reaction)     # 301：反应打的（来源 = 引发方，不记到哪件道具）
	if packet.deferred > 0:
		payload["deferred"] = packet.deferred     # 388 痛觉残留
	if packet.warded > 0:
		payload[WARDED] = packet.warded     # P07-L1-07：【藏身】抵消的生命
	if packet.penetration:
		payload["penetration"] = true     # 309：穿透（跳过了护甲），战记照写
	if packet.cancelled:
		payload["cancelled"] = true     # 175 补充五：被取消的一下（「造成伤害后施加」不认它，[member DamageTrigger.landed_only]）
	if packet.origin != "":
		payload["origin"] = packet.origin     # 435：伤害统计按它分到状态 / 神牌 / 其他效果
	if packet.block > 0 and not packet.victim.block_layers.is_empty():
		payload[BLOCK_UID] = packet.block_by if packet.block_by != 0 else packet.victim.block_uid()     # P04-4（A9）：实际减掉这几点的是哪面盾（生效的最高那层；0 天生 / −1 临时）；P07-L1-20 协防胜出记主盾，只记一次
	if is_counter(ctx):
		payload[COUNTER] = true     # P04-4（A9）：这一下是「挨打后」连带出手打的（反击）
	if packet.element_immune:
		payload["immune"] = true     # 426：元素之躯免疫的（战斗画面飘「免疫」）
	if packet.pendulum != 0:
		payload["pendulum"] = packet.pendulum
		payload["pendulum_before"] = packet.pendulum_before
		payload["pendulum_after"] = packet.pendulum_after
	ctx.emit(BattleEvent.DAMAGE, packet.victim_side(), payload)


## 便捷入口：造一包伤害并当场结算。附火、反伤、以血为代价都走这里；要先改包（暴击旗）的 [DealDamage] 自己造包
static func deal(
	ctx: BattleContext, victim: CombatantRuntime, raw: int,
	type: StringName = DamageTypes.PHYSICAL,
	source_side: int = -1, source_uid: int = 0, route: int = DamagePacket.Route.EFFECT, origin: String = ""
) -> int:
	var p := DamagePacket.create(type, raw, victim, source_side, source_uid, route)
	p.origin = origin
	return resolve(ctx, p)
