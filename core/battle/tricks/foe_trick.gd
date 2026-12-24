## 敌人自带的一手本事（HUNTER-02，设计稿 docs/plans/2026-12-23-hunters-and-ruins-foes.md）：一手一个文件，敌人数据里写 [member EnemyDef.trick] 就有。
##
## 这里是基类：战斗里几个会问到它的时刻，默认都不管。实例只活一场，状态写在自己身上。
## 开战前要看玩家才知道的数（背了几件材料、最下一行是谁）由一局那边填进 [member CombatantSpec.trick_value] / [member CombatantSpec.trick_uids]；
## 战前敌情用同一份算，写的就是打的。
class_name FoeTrick
extends RefCounted

const ALL := {
	&"spring_wind": "res://core/battle/tricks/spring_wind.gd",
	&"rope_cut": "res://core/battle/tricks/rope_cut.gd",
	&"cargo_weight": "res://core/battle/tricks/cargo_weight.gd",
	&"cold_bite": "res://core/battle/tricks/cold_bite.gd",
	&"two_hands": "res://core/battle/tricks/two_hands.gd",     # FOE-VARIANT-01
	&"split_teeth": "res://core/battle/tricks/split_teeth.gd",
	&"root_drink": "res://core/battle/tricks/root_drink.gd",     # MAP06-C
	&"echo_guard": "res://core/battle/tricks/echo_guard.gd",
	&"resin_coat": "res://core/battle/tricks/resin_coat.gd",
	&"coin_grab": "res://core/battle/tricks/coin_grab.gd",
	&"fourth_hit": "res://core/battle/tricks/fourth_hit.gd",
	&"door_guard": "res://core/battle/tricks/door_guard.gd",
	&"cage_song": "res://core/battle/tricks/cage_song.gd",
	&"ice_crack": "res://core/battle/tricks/ice_crack.gd",
	&"stamina_gnaw": "res://core/battle/tricks/stamina_gnaw.gd",     # MAP07-B
	&"ballast_load": "res://core/battle/tricks/ballast_load.gd",
	&"lamp_mend": "res://core/battle/tricks/lamp_mend.gd",
	&"lamp_dim": "res://core/battle/tricks/lamp_dim.gd",     # NIGHT-01
	&"ice_fall": "res://core/battle/tricks/ice_fall.gd",     # FORD-BOSS-03
	&"loop_snare": "res://core/battle/tricks/loop_snare.gd",     # HUNTER-03
	&"hollow_pack": "res://core/battle/tricks/hollow_pack.gd",
	&"anchor_drop": "res://core/battle/tricks/anchor_drop.gd",     # MAP07-D
	&"tide_rise": "res://core/battle/tricks/tide_rise.gd",
	&"lamp_sweep": "res://core/battle/tricks/lamp_sweep.gd",     # MINE-BOSS-03
	&"ring_count": "res://core/battle/tricks/ring_count.gd",     # WOOD-BOSS-03
	&"hull_choir": "res://core/battle/tricks/hull_choir.gd",     # HULK-BOSS-03
	&"nest_rob": "res://core/battle/tricks/nest_rob.gd",     # ELITE-04
	&"moss_regrow": "res://core/battle/tricks/moss_regrow.gd",
	&"crate_hide": "res://core/battle/tricks/crate_hide.gd",
	&"valley_echo": "res://core/battle/tricks/valley_echo.gd",     # RIDGE-BOSS-03
	&"candle_guard": "res://core/battle/tricks/candle_guard.gd",     # ELITE-05
	&"twin_dolls": "res://core/battle/tricks/twin_dolls.gd",
	&"rope_walk": "res://core/battle/tricks/rope_walk.gd",
	&"bag_catalog": "res://core/battle/tricks/bag_catalog.gd",     # RUINS-BOSS-03
	&"missing_hour": "res://core/battle/tricks/missing_hour.gd",     # HOUR-BOSS-03
	&"snow_sweep": "res://core/battle/tricks/snow_sweep.gd",     # FOE-NEW-01
	&"bell_dive": "res://core/battle/tricks/bell_dive.gd",
	&"seed_spit": "res://core/battle/tricks/seed_spit.gd",
	&"skin_shed": "res://core/battle/tricks/skin_shed.gd",
	&"barnacle_grow": "res://core/battle/tricks/barnacle_grow.gd",
	&"net_throw": "res://core/battle/tricks/net_throw.gd",
}
## 战记、战斗画面认这一条：效果名都是它，`trick` 写是哪一手
const EFFECT := &"foe_trick"

## 哪一手、哪一方的
var id: StringName = &""
var side := 1
var value := 0
var uids: Array[int] = []


static func from_spec(spec: CombatantSpec, p_side: int) -> FoeTrick:
	if spec.trick == &"" or not ALL.has(spec.trick):
		return null
	var t := (load(ALL[spec.trick]) as GDScript).new() as FoeTrick
	t.id = spec.trick
	t.side = p_side
	t.value = spec.trick_value
	t.uids = spec.trick_uids.duplicate()
	t.setup(spec)
	return t


## 战前敌情那一行（没有本事 = 空）
static func intel(spec: CombatantSpec) -> String:
	if spec == null:
		return ""
	var t := from_spec(spec, 1)
	return t.describe(spec) if t != null else ""


## 两边最早一次到点（没有 = -1）
static func next_due(ctx: BattleContext) -> int:
	var best := -1
	for s in ctx.sides:
		var t := (s as CombatantRuntime).trick
		if t != null and t.due() >= 0 and (best < 0 or t.due() < best):
			best = t.due()
	return best


static func resolve_due(ctx: BattleContext) -> void:
	for s in ctx.sides:
		var t := (s as CombatantRuntime).trick
		if t != null and t.due() >= 0 and t.due() <= ctx.now:
			t.resolve(ctx, s as CombatantRuntime)
			ctx.drain()


## 战记那一行；[param item] 把 uid 变成道具名
static func message(e: BattleEvent, item: Callable) -> String:
	var path: String = ALL.get(e.get_name(&"trick"), "")
	return ((load(path) as GDScript).new() as FoeTrick).line(e, item) if path != "" else ""


#region 每一手自己填
func setup(_spec: CombatantSpec) -> void:
	pass


func describe(_spec: CombatantSpec) -> String:
	return ""


func line(_e: BattleEvent, _item: Callable) -> String:
	return ""


## MINE-BOSS-03：两边都站好、第一轮冷却还没排：改对面的急速要赶在这时
func opening(_ctx: BattleContext, _owner: CombatantRuntime) -> void:
	pass


## 下一次自己到点的时刻（-1 = 没有）和到点做什么
func due() -> int:
	return -1


func resolve(_ctx: BattleContext, _owner: CombatantRuntime) -> void:
	pass


## 自己的武器打出去的一下：改 [member DamagePacket.raw]（受伤前效果、格挡都在它之后）
func strike(_ctx: BattleContext, _packet: DamagePacket) -> void:
	pass


## 自己的武器打中了（没被取消）
func landed(_ctx: BattleContext, _packet: DamagePacket) -> void:
	pass


## MAP06-C：挨到对面武器的一下，减伤算完、格挡之前（[param amount] = 这时还剩多少）；返回改过的量。真实伤害也问，但减不动
func struck(_ctx: BattleContext, _packet: DamagePacket, amount: int) -> int:
	return amount


## 自己挨到一下：返回真 = 这一下不算伤害
func shrug(_ctx: BattleContext, _packet: DamagePacket) -> bool:
	return false


## ELITE-04：对面的一下落过来时自己根本不在：返回真 = 打不中，真实伤害也问
func dodges(_ctx: BattleContext, _packet: DamagePacket) -> bool:
	return false


## ELITE-04：对面的生命实际回上了 [param amount]；[param direct] 假 = 每秒回血那一份
func foe_healed(_ctx: BattleContext, _amount: int, _direct: bool) -> void:
	pass


## 自己受到的伤害（格挡、易伤都算完，扣护甲之前）；真实伤害不问
func suffer(_ctx: BattleContext, amount: int) -> int:
	return amount


## MAP07-B：自己挨完一下（[param amount] = 减伤、格挡算完的量，含被护甲挡掉的；持续伤害、真实伤害都算）
func hurt(_ctx: BattleContext, _owner: CombatantRuntime, _amount: int) -> void:
	pass


## 自己的规则这一次的冷却
func period(_rc: RuleContext, base: int) -> int:
	return base


## HUNTER-03：对面的规则这一次的冷却
func hinder(_rc: RuleContext, base: int) -> int:
	return base


## HUNTER-03：对面的规则到点求值完，排下一次之前（这一轮的冷却在出手前就定好了，要改在这里补）
func foe_fired(_rc: RuleContext) -> void:
	pass


## 开战时那一轮冷却走多久（只问一次）
func first(_rc: RuleContext, base: int) -> int:
	return base


## 自己的规则到点求值完（[param fired] 假 = 付不起耐力），排下一次之前
func after_fire(_rc: RuleContext, _fired: bool) -> void:
	pass


## 场上有一件道具发动了（两方的都来问，出手事件发出那一刻；这一下的效果还没放）。要做什么记下来，用 [method due] 排在后面做
func item_fired(_ctx: BattleContext, _fired_side: int, _uid: int, _weapon: bool) -> void:
	pass


## WOOD-BOSS-03：有一方多打了一下，但不发出手事件（百器）
func extra_strike(_ctx: BattleContext, _fired_side: int) -> void:
	pass


## 自己有道具被停住了（[ItemHold]）
func halted(_ctx: BattleContext) -> void:
	pass
#endregion


## 挂在自己状态栏上的标记：只给人看，不可解除，不触发「施加状态」
static func make_mark(p_id: StringName, name_key: String, note_key: String) -> BuffDef:
	var d := BuffDef.new()
	d.id = p_id
	d.system = true
	d.display_name = UiText.TEXT[name_key]["zh"]
	d.display_names = {"en": UiText.TEXT[name_key]["en"]}
	d.description = UiText.TEXT[note_key]["zh"]
	d.descriptions = {"en": UiText.TEXT[note_key]["en"]}
	return d


## 标记的 id 都以 `foe_` 开头
static func is_mark(buff: StringName) -> bool:
	return String(buff).begins_with("foe_")


static func show_mark(ctx: BattleContext, owner: CombatantRuntime, def: BuffDef, n := 1) -> void:
	var added := owner.apply_buff(def, n, ctx.now)
	var payload := {"buff": String(def.id), "delta": added, "stacks": owner.stacks_of(def.id)}
	if def.duration_sec > 0.0:
		payload.merge(owner.find_buff(def.id).timer_payload())     # 有时限的标记，头上跟着倒数
	ctx.emit(BattleEvent.STATUS_STACKED, owner.side, payload)


static func hide_mark(ctx: BattleContext, owner: CombatantRuntime, mark: StringName) -> void:
	owner.decay_buff(ctx, owner.find_buff(mark), 0)


func note(ctx: BattleContext, at: int, data: Dictionary) -> void:
	var payload := {"effect": String(EFFECT), "trick": String(id)}
	payload.merge(data)
	ctx.emit(BattleEvent.EFFECT_RESOLVED, at, payload)
