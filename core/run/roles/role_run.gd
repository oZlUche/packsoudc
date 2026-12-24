## 角色在一局里的专属部分（报告 478，作者 2026-12-23）：一个角色一个文件，继承这里，只改自己用得上的时刻。
##
## **共用的代码只在固定的时刻叫一声 [code]RoleRun.of(run).…[/code]，不问是谁。** 默认什么都不做。
## 不存东西（全局共用一份）：要记的写进 [member GameMap.layout_meta] 或 [member LevelModule.god_state]，随存档走。
## 加一个角色 = 新文件 + [constant ALL] 一行；战斗里的那一半见 [RoleBattle]，单纯加伤害的牌见 [DamageAmp]
class_name RoleRun
extends RefCounted

const ALL := {
	&"brutus": "res://core/run/roles/brutus_run.gd",
	&"tamer": "res://core/run/roles/tamer_run.gd",
}

static var _made: Dictionary = {}


## 这一局出征角色的那一份；还没搬过来的角色（和没有角色的局）拿到什么都不做的这个基类
static func of(run: RunState) -> RoleRun:
	var id: StringName = run.character_id if run != null else &""
	if not ALL.has(id):
		id = &""
	if not _made.has(id):
		_made[id] = load(ALL[id]).new() if ALL.has(id) else RoleRun.new()
	return _made[id]


#region 开战
## 把牌编进玩家的战斗单位：[member CombatantSpec.amps]、[member CombatantSpec.role]、属性。预览也走这里，不许改一局的东西
func compile(_run: RunState, _spec: CombatantSpec) -> void:
	pass


## 真的要开打了：只管用一次的在这里用掉
func fight_started(_run: RunState, _me: CombatantSpec) -> void:
	pass


## 打输要失去 [param loss_cost] 点体力的一场，开打前最后看一眼
func fight_stake(_run: RunState, _me: CombatantSpec, _loss_cost: int) -> void:
	pass


## 打完了，战斗里欠下的在这里付
func fight_settled(_run: RunState, _result: BattleResult) -> void:
	pass
#endregion


#region 负重
## 负重少算多少；[param rules] 是一局里按标签打折的重量（[member RunContext.weight_pct]）
func weight_relief(_run: RunState, _rules: Array) -> int:
	return 0


## 接在「负重 23 / 28」后面的一截
func load_note(_run: RunState) -> String:
	return ""
#endregion


#region 走路
func arrived(_run: RunState, _intent: MoveIntent, _fresh: bool) -> void:
	pass


## 走这一步能拨回多少倒计时：返回一张凭据（空 = 没有），[param start]、[param end] 是走之前之后的行动点。只看不改
func step_quote(_run: RunState, _clock: CountdownModule, _intent: MoveIntent, _fresh: bool, _start: int, _end: int, _state: Dictionary) -> Dictionary:
	return {}


## 拨回倒计时的进度，预览拿去推演的一份副本
func step_state(_run: RunState) -> Dictionary:
	return {}


## 把凭据记进 [param state]，返回拨回几步（−1 = 凭据作废）
func step_commit(_state: Dictionary, _ticket: Dictionary) -> int:
	return -1


## 真的走了这一步：凭据记进这一局
func step_taken(_run: RunState, _ticket: Dictionary) -> void:
	pass


## 这一局一共拨回了几步
func steps_refunded(_run: RunState) -> int:
	return 0
#endregion


#region 体力与信仰
## 在休息点休息完
func rested(_run: RunState) -> void:
	pass


func vitality_spent(_run: RunState, _delta: int, _reason: StringName) -> void:
	pass


func vitality_restored(_run: RunState, _delta: int, _reason: StringName) -> void:
	pass


## 改信会清掉整局累积（[member LevelModule.god_state]），属于角色自己的从这里留下来
func kept_on_convert(_god_state: Dictionary) -> Dictionary:
	return {}
#endregion
