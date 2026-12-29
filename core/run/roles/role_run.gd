## 角色在一局里的专属部分（报告 478，作者 2026-12-23）：一个角色一个文件，继承这里，只改自己用得上的时刻。
##
## **共用的代码只在固定的时刻叫一声 [code]RoleRun.of(run).…[/code]，不问是谁。** 默认什么都不做。
## 不存东西（全局共用一份）：要记的写进 [member GameMap.layout_meta] 或 [member LevelModule.god_state]，随存档走。
## 加一个角色 = 新文件 + [constant ALL] 一行；战斗里的那一半见 [RoleBattle]，单纯加伤害的牌见 [DamageAmp]
class_name RoleRun
extends RefCounted

const ALL := {
	&"brutus": "res://core/run/roles/brutus_run.gd",
	&"gambler": "res://core/run/roles/gambler_run.gd",
	&"merchant": "res://core/run/roles/merchant_run.gd",
	&"tamer": "res://core/run/roles/tamer_run.gd",
	&"gardener": "res://core/run/roles/gardener_run.gd",
	&"collector": "res://core/run/roles/collector_run.gd",
	&"scavenger": "res://core/run/roles/scavenger_run.gd",
	&"scholar": "res://core/run/roles/scholar_run.gd",
	&"astrologer": "res://core/run/roles/astrologer_run.gd",
	&"mechanist": "res://core/run/roles/mechanist_run.gd",
	&"marcus": "res://core/run/roles/marcus_run.gd",
}

static var _made: Dictionary = {}


## 这一局出征角色的那一份；还没搬过来的角色（和没有角色的局）拿到什么都不做的这个基类
static func of(run: RunState) -> RoleRun:
	return by_id(run.character_id if run != null else &"")


## 还没开局时（选人页）按角色编号拿
static func by_id(id: StringName) -> RoleRun:
	if not ALL.has(id):
		id = &""
	if not _made.has(id):
		_made[id] = load(ALL[id]).new() if ALL.has(id) else RoleRun.new()
	return _made[id]


## 自己的牌没有单独的图时用哪一张（美术目录里的名字）；空 = 没有
func card_art() -> String:
	return ""


## 选角色屏上写的随身家伙：{"active": 是不是主动, "name", "text"}（两样都是 zh / en 一对）。空 = 没有要写的
func kit_skill() -> Dictionary:
	return {}


## 初始包是不是原先每趟借给他、后来才改成首次见面礼的（老档要补发一次，见 [constant MetaState.KIT_BAGS]）
func bags_were_lent() -> bool:
	return false


#region 一局的头尾
## 选人页能不能选
func unlocked(_flow: GameFlow) -> bool:
	return true


## 正在从存档 [param d] 读回来，地图和棋盘还没建
func restoring(_d: Dictionary) -> void:
	pass


## 一局的模块都装好了（开局、读档都叫），自己要多装的在这里装
func installed(_run: RunState) -> void:
	pass


## 新的一趟刚站上出生点（读档不叫）
func departed(_run: RunState) -> void:
	pass


## 一局马上要结束（[param extracted] = 撤离成功），东西和钱还没结算
func ending(_run: RunState, _extracted: bool) -> void:
	pass


## 这一局回来以后，营地的老相识会为它说哪一句（[Regulars] 里那一句的编号）；空 = 没有专门的话
func talked_about(_extracted: bool) -> String:
	return ""


## 上回倒下的地方插着的棍子上绑的是什么（FELL-01）；没有自己的就是一卷绳
func fell_token() -> StringName:
	return &"rope_coil"


## 成功撤离的结算单：钱已经填好，带回的东西还没点
func closing(_run: RunState, _result: RunResult) -> void:
	pass


## 只有他碰得到的事件（[RoleEvents]），[param promised] = 上一趟约好了再来。空 = 没有
func own_events(_promised: bool) -> Array[StringName]:
	return []


## 改动一局的规则：物价、重量、上限（每次现算，见 [method RunState.buff_context]）
func modify(_run: RunState, _ctx: RunContext) -> void:
	pass
#endregion


#region 选牌
## 这张自己的牌现在出出来有没有用
func card_useful(_run: RunState, _card_id: StringName) -> bool:
	return true


## 想拿这一张：跟着牌一起来的东西在这里先收下。收不下返回 false，这张就不能选
func card_claimed(_run: RunState, _level: LevelModule, _card_id: StringName, _direction: int) -> bool:
	return true


## 就要拿下这一张，层数还没加；[param direction] = 玩家选的方向（−1 = 没有得选）
func card_chosen(_run: RunState, _card_id: StringName, _direction: int) -> void:
	pass


## 刚选下一张
func card_taken(_run: RunState, _card_id: StringName) -> void:
	pass


## 接在牌面后面的「现在有多少」，要空格自己带；空 = 不写
func card_note(_run: RunState, _card_id: StringName) -> String:
	return ""
#endregion


#region 开战
## 把牌编进玩家的战斗单位：[member CombatantSpec.amps]、[member CombatantSpec.role]、属性。预览也走这里，不许改一局的东西
func compile(_run: RunState, _spec: CombatantSpec) -> void:
	pass


## 真的要开打了（[param _type] = 这一场的类型）：只管用一次的在这里用掉
func fight_started(_run: RunState, _me: CombatantSpec, _type: StringName) -> void:
	pass


## 打输要失去 [param loss_cost] 点体力的一场，开打前最后看一眼
func fight_stake(_run: RunState, _me: CombatantSpec, _loss_cost: int) -> void:
	pass


## TECH-NEW-01【预演】：照真打的规矩把 [param me] 收拾好，这一局的东西一样都不动
func rehearse(run: RunState, me: CombatantSpec, _type: StringName, loss_cost: int) -> void:
	fight_stake(run, me, loss_cost)


## 打完了，战斗里欠下的在这里付
func fight_settled(_run: RunState, _result: BattleResult) -> void:
	pass


## 分出胜负了
func fight_finished(_run: RunState, _result: BattleResult, _won: bool) -> void:
	pass


## 打赢一场、军功也加完了（搜刮和选牌之前）；[param stage_before] = 加之前军功牌的阶
func honor_added(_run: RunState, _stage_before: int) -> void:
	pass


## 战利品要亮出来了；返回 true = 什么都没掉也照样给一屏
func loot_ready(_run: RunState, _corpse: GridInventory) -> bool:
	return false


## 待拾取换了容器，或者读档回来
func loot_moved(_run: RunState) -> void:
	pass


## 玩家点「全拿」：自己处理了就返回拿了几件，−1 = 照平常的来
func loot_take_all(_run: RunState) -> int:
	return -1


## 战利品屏收了
func loot_closed(_run: RunState) -> void:
	pass


## 增益栏里多出来的格子
func battle_notes(_run: RunState) -> Array[PassiveNote]:
	return []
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
## 刚动身：人已经挪过去、步数花了，猎手的回合和那个点的事都还没来
func set_out(_run: RunState) -> void:
	pass


## 地图上的一步预览：把自己的那几行填进 [param out]。只看不改
func step_forecast(_run: RunState, _intents: Array[MoveIntent], _out: Dictionary) -> void:
	pass


## 走完一步站定了；[param entered] = false：走到了但没进得去
func moved(_run: RunState, _intent: MoveIntent, _entered: bool) -> void:
	pass


## 头一回站上 [param _intent] 的终点（选牌模块停用时不叫）
func first_step(_run: RunState, _intent: MoveIntent) -> void:
	pass


## 头一回踩上的点马上要发生它的事
func node_opened(_run: RunState, _node: MapNode) -> void:
	pass


## 头几个指定的点走到不花倒计时（[method MapTravel._appointment_refund_data]）
func appointments(_run: RunState) -> int:
	return 0


## 正在用着、不能被别的效果挪走的点
func held_nodes(_run: RunState) -> Array[int]:
	return []


func search_opened(_run: RunState, _session: SearchSession) -> void:
	pass


## 搜索时哪样东西更容易翻到：直接改 [param weights]；[param ordinary] = 普通搜索（不是只找某一类）
func tilt_search(_run: RunState, _ids: Array[StringName], _weights: Array[float], _ordinary: bool) -> void:
	pass


## 普通搜索点随机翻到了 [param _got]：返回另外多翻到的几件；也可以往 [member SearchSession.choices] 摆几件任选其一
func search_drew(_run: RunState, _session: SearchSession, _got: Array[StringName]) -> Array[StringName]:
	return []


## 玩家从任选其一里挑了 [param _id]：把机会用掉；false = 已经没有机会了
func search_choice_taken(_run: RunState, _id: StringName) -> bool:
	return false


## 平安搜完一次、收获还没亮出来：可以往 [param result] 和 [param session] 里添东西。只有在 [method search_opened] 里登记过才叫
func searched(_run: RunState, _session: SearchSession, _result: Dictionary) -> void:
	pass


func shop_opened(_run: RunState, _node: MapNode, _session: ShopSession) -> void:
	pass


## 遇到猎手时，迎战和逃跑之外多出来的选项。选项会随时变，所以有的话每次重新合
func hunter_options(_run: RunState) -> Array[EventOption]:
	return []


## 用角色自己的办法（[param how]，见 [member EventContext.flee_skill]）摆脱猎手：1 成了，0 没成，−1 不是角色的办法
func flee_hunter(_run: RunState, _uid: int, _how: StringName) -> int:
	return -1


## 走进一个点、它的事还没发生：[param _fresh] = 这一步是新走的，[param _first_visit] = 头一回来
func arrived(_run: RunState, _intent: MoveIntent, _fresh: bool, _first_visit: bool) -> void:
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


#region 进食、体力与信仰
## 在休息点休息完
func rested(_run: RunState) -> void:
	pass


## 实际吃下一件（生吃、篝火边的一餐、当场端来的都算）。返回拨回了几点倒计时
func ate(_run: RunState) -> int:
	return 0


func vitality_spent(_run: RunState, _delta: int, _reason: StringName) -> void:
	pass


func vitality_restored(_run: RunState, _delta: int, _reason: StringName) -> void:
	pass


## 钱包动了一笔（[param delta] 负的是花）
func money_moved(_run: RunState, _delta: int, _reason: StringName) -> void:
	pass


## 选的或正生效的信仰变了
func faith_changed(_run: RunState) -> void:
	pass


## 改信会清掉整局累积（[member LevelModule.god_state]），属于角色自己的从这里留下来
func kept_on_convert(_god_state: Dictionary) -> Dictionary:
	return {}
#endregion
