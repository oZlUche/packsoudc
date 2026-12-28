## 一局里「别人要调一局的某个能力」的那张表（101 第 3 刀，架构文档 7.5）。
##
## [NodeEvents] 与 [EventContext] 原来各挂十几个裸 `Callable` 字段：谁接、接的签名是什么、没接会怎样，
## 全靠注释说，接错一个参数的表现是运行时静默报错。这里把它们收成**带类型的方法**：
## 调用方写 `hooks.safe_open()`，拿到的一定是 `bool`；没人接就是这里写的那个默认值。
##
## 谁来接：一局的骨架（[RunState]）在 `_wire_events` 里接它自己的那几条（编译玩家、掉落上下文、撤离、传送……），
## 模块与机制在自己的 `install` 里接自己的那几条（[SafeModule] 的 `safe_open`、[BuffModule] 的三条地图 buff、
## [AltarModule] 的 `bless_substitute`、[HunterSystem] 的迎战 / 逃跑）。**[NodeEvents] 不认识任何模块**，只认这张表。
##
## 加一条 hook：[constant NAMES] 加一行 + 这里加一个带类型的方法 —— 名字写错 `register` 当场报错，不会默默不生效。
class_name RunHooks
extends RefCounted

## 认得的 hook 名字 → 这一条由谁接（只为出错时说清楚）
const NAMES := {
	&"battle_player_spec": "确认战斗专用",
	&"player_spec": "RunState：开战那一刻编译玩家的战斗单位",
	&"loot_context": "RunState：掉落上下文（难度、幸运、信仰）",
	&"run_context": "RunState：一局的规则被 buff 改成什么样",
	&"has_buff_tag": "RunState：身上 / 局内有带这个标签的 buff 吗",
	&"grant_map_buff": "BuffModule：给一个地图 buff",
	&"remove_map_buff": "BuffModule：去掉一个地图 buff",
	&"has_map_buff": "BuffModule：有这个地图 buff 吗",
	&"bracket": "HunterSystem / RunState：现在第几段位",
	&"unique_owned": "RunState：这件独一的道具本局或局外已经有了吗（305）",
	&"exit_cut": "RunState：下一次付费撤离少付多少（逃生者的背袋换来的）",
	&"fee_in_goods": "RuleRunModule：守着「身上没钱」时，撤离费拿几件散货抵（第二个参数真 = 当场交掉）；0 = 抵不了",
	&"request_extract": "RunState：从这个撤离点撤离（付不起返回 false）",
	&"jimie_ascend": "RunState：281 寂灭的献祭说完了，当场结算回基地",
	&"relocate": "RunState：把人挪到别处（清地上、给猎手一个回合）",
	&"safe_open": "SafeModule：保险箱还能开吗",
	&"entrust_open": "SafeModule：站在这个撤离点上能不能托付（287：免费、出口没关、托付没关）",
	&"extract_out_of_reach": "HullModule：船歪着，这处绳梯现在够不着（MAP07-A）",
	&"lantern_arrive": "LanternModule：踩上、回到一个没有人的摊子（或那儿的遇敌打完了）；返回这个点归不归它（AREA-01）",
	&"shop_open": "RunState：一家店要摆货了（营地大集那枚铜钱在这儿用掉，FAIR-01）",
	&"moving_arrive": "MovingModule：走进老房子的一间屋；返回这个点归不归它（AREA-02）",
	&"moving_leave": "MovingModule：要离开老房子了，还有账没结就先结账、返回 true（AREA-02）",
	&"well_arrive": "WellModule：到了井口或井下一层；返回这个点归不归它（AREA-03）",
	&"bee_arrive": "BeeModule：到了坡下或一只蜂箱；返回这个点归不归它（AREA-04）",
	&"extract_closed": "CountdownModule：这个撤离点被倒计时关掉了没（092）",
	&"rest_extra": "MendedPlaces：这个休息点多回几点体力（TRACE-01）",
	&"time_enough": "CountdownModule：再花几点倒计时还有剩的吗（MAP06-F）",
	&"move_rep": "RunState：一方的声望加减，返回真的动了多少（EVENT-MORE-02）",
	&"take_side": "RunState：两方争一件事时帮一边，返回两方声望各动了多少（DISPUTE-01）",
	&"side_search": "RunState：开了一次搜索，照以前帮过的那一边改（DISPUTE-01）",
	&"belt_use": "BeltModule：用腰带里的一个随身技能（147 / 160：空串 = 用了，否则是原因）",
	&"belt_grant": "BeltModule：往腰带里放几个随身技能（160 补一：事件发的；返回放进了几个）",
	&"has_faith": "RunState：现在奉着一位神（联系正常）",
	&"character_id": "RunState：这一局走的是哪个角色（EVENT-ROLE-01）",
	&"active_faith_id": "RunState：激活信仰的 id（空 = 没激活）",
	&"bless_substitute": "AltarModule：战利品 / 搜索里把道具换成赐福过的",
	&"before_battle": "RunState：开打前改双方的战斗单位（局内技能）",
	&"fight_stake": "RunState：开打前告诉角色这一场打输要失去几点体力（478）",
	&"fight_settled": "RunState：打完了，角色在战斗里欠下的现在付（478：燃命）",
	&"load_level": "RunState：玩家此刻的负重档（MAP04-C 秤砣巨像开战称包）",
	&"fight_span": "KnackModule：等着的那一场开打了（true）、打完了（false）（TECH-NEW-01 活结）",
	&"cold_level": "寒意规则（MAP05-B）：此刻的寒意级数（MAP05-D 霜冠战前敌情按它写开场层数）",
	&"water_searches": "天候（WEATHER-02）：水退了时这个搜索点多搜或少搜几次",
	&"search_sooner": "RunState：星轨【留白】让这个点的搜索少花几点时间（STAR-LINES-02）",
	&"root_cells": "根须规则（MAP06-B）：此刻背包里有几格根须（MAP06-C 树桩开战按它得护甲）",
	&"enemy_content": "RunState：这一场的敌人内容（ELITE-01 仿剑客学玩家最左上那把武器；返回副本，节点上的不动）",
	&"prepare_foe": "RunState：把敌人本事里要看玩家背包才知道的数填进去（HUNTER-02，战前敌情和开战同一份）",
	&"preview_spec": "RunState：只读编译一遍玩家（RIDGE-BOSS-03 战前那条线）",
	&"snatch_aim": "RunState：雷羽母鹫第一次会抓走哪一件的名字（RIDGE-BOSS-02 战前敌情）",
	&"snare_target": "RunState：合抱老树的枝条会缠哪把武器（MAP06-D 开战用）",
	&"snatch_plan": "RunState：那件被抓走之后别的东西差多少（RIDGE-BOSS-02 开战用）",
	&"catalog_plan": "RunState：几类东西被登记以后各少给多少加成（RUINS-BOSS-03 开战用）",
	&"fight_hunter": "HunterSystem：迎战追上来的猎手",
	&"flee_hunter": "HunterSystem：从猎手那里逃跑",
	&"hunter_hear": "HunterSystem：这个点有响动，最近的猎手过来；返回有没有猎手（CHEST-01）",
	&"errand_deal": "HunterSystem：和不追人的猎手说好一件事，返回结果页上的一句（HUNTER-04）",
	&"skill_ready": "RunState：局内技能现在能不能用（136：空串 = 能，否则是原因）",
	&"red_hold": "RunState：核心 BOSS 开战前掷红武劣化版持有（281，[RedSources]）",
	&"cursed": "RunState：首领、精英、最深一层的宝箱会不会多出一件有毛病的东西（CURSE-01）",
	&"night_more": "RunState：夜里打赢精英多给的那一件（NIGHT-02）",
	&"red_drop": "RunState：打赢了掷持有的劣化版掉不掉（281）",
	&"won_corpse": "RunState：打赢了交出的尸体（P07-L1-17：偷过的敌人给锁定的原批次去掉偷走的）",
	&"commission_can": "CommissionModule：这个撤离点能不能查验 / 交信（336）",
	&"commission_act": "CommissionModule：查验 / 交信，返回记上的那几份（336）",
	&"level_pray": "LevelModule：在这座神坛前祷告一次，返回加了几点经验值（372）",
	&"level_prayers_left": "LevelModule：这座神坛还能祷告几次（372）",
	&"level_gain": "LevelModule：事件直接给经验值，返回实际加了几点（372）",
	&"rescue_ready": "SpecialtyModule：随行救护在这处还能不能帮伤员、问出这种点的方位（FACTION-01）",
	&"free_search": "FoodModule：这次搜索免不免时间（DISH-01 发条糖；true = 当场用掉）",
	&"shelf_ready": "ShelfModule：公灶第几份饭现在能不能吃（FACTION-04）",
	&"shelf_eat": "ShelfModule：吃掉公灶第几份饭，返回成没成（FACTION-04）",
	&"owe_refusal": "BellModule：这个点上的这几点时间为什么不能先欠着（空串 = 能，BELL-01）",
	&"owe_time": "BellModule：先欠着这几点时间，返回成没成（BELL-01）",
	&"look_left": "TechModeModule：定搜这一局还剩几次（TECH-TREE-02）",
	&"look_two": "TechModeModule：在这个搜索点上定下两份，返回成没成（TECH-TREE-02）",
	&"chain_can": "RunState：附近有没有走得到的点能标后一段事件（CHAIN-01）",
	&"chain_mark": "RunState：把后一段事件标在地图上，返回标没标成（CHAIN-01）",
	&"old_map_refusal": "OldMapEvents：老图上的这件事现在做不做得成，空串 = 能（EVENT-MORE-03）",
	&"old_map_turn": "OldMapEvents：做老图上的这件事（EVENT-MORE-03）",
	&"sky_refusal": "SkyEvents：夜里、天候里的这件事现在做不做得成，空串 = 能（NIGHT-EVENT-01）",
	&"sky_turn": "SkyEvents：做夜里、天候里的这件事（NIGHT-EVENT-01）",
	&"spare_loss": "OldMapEvents：打输了这一次实际扣几点体力（EVENT-MORE-03）",
	&"later_promise": "LaterEvents：答应一件撤离时才知道结果的事（LATER-01）",
	&"role_event": "RoleEvents：这个点马上要弹一则事件，要不要换成这个角色自己的（ROLE-EVENT-01）",
	&"role_event_turn": "RoleEvents：做专属事件里的这件事（ROLE-EVENT-01）",
	&"rescue_give": "SpecialtyModule：帮伤员，返回成没成（FACTION-01）",
}

var _fns: Dictionary = {}


## 接一条。名字不在 [constant NAMES] 里就报错 —— 这正是裸 Callable 字段抓不到的那种错
func register(name: StringName, fn: Callable) -> void:
	if not NAMES.has(name):
		push_error("RunHooks：没有名叫 %s 的 hook（认得的见 RunHooks.NAMES）" % name)
		return
	if not fn.is_valid():
		_fns.erase(name)
		return
	_fns[name] = fn


## 236：全撤掉（[method RunState.dispose]：骨架接的那几条是抓着这一局的 lambda，不撤就和局成环）
func clear() -> void:
	_fns.clear()


## 这一条有人接吗（用来决定走默认那条路，比如没人接 `relocate` 就直接交给旅程）
func has(name: StringName) -> bool:
	var fn := _at(name)
	if not fn.is_valid():
		return false
	var owner := fn.get_object()
	if owner is HunterSystem:
		return not owner.paused()
	return not (owner is RunModule and owner.paused)


func _at(name: StringName) -> Callable:
	return _fns.get(name, Callable()) as Callable


#region 一局的骨架接的
func battle_player_spec() -> CombatantSpec:
	if has(&"battle_player_spec"):
		return _at(&"battle_player_spec").call() as CombatantSpec
	return player_spec()


func player_spec() -> CombatantSpec:
	if not has(&"player_spec"):
		return null
	return _at(&"player_spec").call() as CombatantSpec


func loot_context() -> LootContext:
	if not has(&"loot_context"):
		return null
	return _at(&"loot_context").call() as LootContext


## 一局的规则被 buff 改成什么样。没人接 = 一份默认的（沙盒、测试）
func run_context() -> RunContext:
	if not has(&"run_context"):
		return RunContext.new()
	return _at(&"run_context").call() as RunContext


func has_buff_tag(tag: StringName) -> bool:
	return bool(_at(&"has_buff_tag").call(tag)) if has(&"has_buff_tag") else false


func bracket() -> int:
	return int(_at(&"bracket").call()) if has(&"bracket") else -1


func request_extract() -> bool:
	return bool(_at(&"request_extract").call()) if has(&"request_extract") else false


func jimie_ascend() -> bool:
	return bool(_at(&"jimie_ascend").call()) if has(&"jimie_ascend") else false


func relocate(intent: MoveIntent) -> bool:
	return bool(_at(&"relocate").call(intent)) if has(&"relocate") else false


## 305：这件独一的道具哪儿已经有了（本局地上、托付、待拾取…与局外，[method UniqueItems.owned]）。没人接 = false
func unique_owned(id: StringName) -> bool:
	return bool(_at(&"unique_owned").call(id)) if has(&"unique_owned") else false


## 372：神坛祷告（没人接 = 不能祷告）
func level_pray(node: MapNode) -> int:
	return int(_at(&"level_pray").call(node)) if has(&"level_pray") else 0


func level_gain(amount: int) -> int:
	return int(_at(&"level_gain").call(amount)) if has(&"level_gain") else 0


func rescue_ready(node: MapNode, kind: StringName) -> bool:
	return has(&"rescue_ready") and bool(_at(&"rescue_ready").call(node, kind))


func rescue_give(node: MapNode, kind: StringName) -> bool:
	return has(&"rescue_give") and bool(_at(&"rescue_give").call(node, kind))


func shelf_ready(node: MapNode, slot: int) -> bool:
	return has(&"shelf_ready") and bool(_at(&"shelf_ready").call(node, slot))


func shelf_eat(node: MapNode, slot: int) -> bool:
	return has(&"shelf_eat") and bool(_at(&"shelf_eat").call(node, slot))


func owe_refusal(node: MapNode, actions: int) -> String:
	return String(_at(&"owe_refusal").call(node, actions)) if has(&"owe_refusal") else UiText.t("bell.no")


func owe_time(node: MapNode, actions: int) -> bool:
	return has(&"owe_time") and bool(_at(&"owe_time").call(node, actions))


## TECH-TREE-02：没人接 = 没有定搜
func look_left() -> int:
	return int(_at(&"look_left").call()) if has(&"look_left") else 0


func look_two(node: MapNode) -> bool:
	return has(&"look_two") and bool(_at(&"look_two").call(node))


func level_prayers_left(node: MapNode) -> int:
	return int(_at(&"level_prayers_left").call(node)) if has(&"level_prayers_left") else 0


func has_faith() -> bool:
	return bool(_at(&"has_faith").call()) if has(&"has_faith") else false


## EVENT-ROLE-01：没人接 = 空
func character_id() -> StringName:
	return StringName(String(_at(&"character_id").call())) if has(&"character_id") else &""


func active_faith_id() -> StringName:
	if not has(&"active_faith_id"):
		return &""
	return StringName(String(_at(&"active_faith_id").call()))


## 136：局内技能现在能不能用：空串 = 能。没人接 = 不能
func skill_ready(id: StringName) -> String:
	return String(_at(&"skill_ready").call(id)) if has(&"skill_ready") else UiText.t("log.no_skill")


## MAP05-D：此刻的寒意级数（没有寒意的章节、没人接 = 0）
func cold_level() -> int:
	return int(_at(&"cold_level").call()) if has(&"cold_level") else 0


## WEATHER-02 水退了：这个搜索点多搜（正）还是少搜（负）几次
func water_searches(node: MapNode) -> int:
	return int(_at(&"water_searches").call(node)) if has(&"water_searches") else 0


## STAR-LINES-02：在这个点搜索少花几点时间（最少还花 1 点）。没人接 = 0
func search_sooner(node: MapNode) -> int:
	return int(_at(&"search_sooner").call(node)) if has(&"search_sooner") else 0


## MAP06-B：此刻背包里有几格根须（没有根须的章节、没人接 = 0）
func root_cells() -> int:
	return int(_at(&"root_cells").call()) if has(&"root_cells") else 0


## CHAIN-01：没人接 = 标不了
func chain_can(event: StringName, within: int) -> bool:
	return has(&"chain_can") and bool(_at(&"chain_can").call(event, within))


func old_map_refusal(what: StringName) -> String:
	return String(_at(&"old_map_refusal").call(what)) if has(&"old_map_refusal") else ""


func old_map_turn(what: StringName, ctx: EventContext) -> void:
	if has(&"old_map_turn"):
		_at(&"old_map_turn").call(what, ctx)


func sky_refusal(what: StringName) -> String:
	return String(_at(&"sky_refusal").call(what)) if has(&"sky_refusal") else ""


func sky_turn(what: StringName, ctx: EventContext) -> void:
	if has(&"sky_turn"):
		_at(&"sky_turn").call(what, ctx)


## EVENT-MORE-03：这一次打输实际扣几点；真扣才问，问一次就用掉。没人接 = 原数
func spare_loss(cost: int) -> int:
	return int(_at(&"spare_loss").call(cost)) if has(&"spare_loss") else cost


func later_promise(o: LaterPromise, ctx: EventContext) -> void:
	if has(&"later_promise"):
		_at(&"later_promise").call(o, ctx)


func role_event(node: MapNode, type: StringName) -> void:
	if has(&"role_event"):
		_at(&"role_event").call(node, type)


func role_event_turn(o: RoleEventTurn) -> void:
	if has(&"role_event_turn"):
		_at(&"role_event_turn").call(o)


func chain_mark(event: StringName, within: int, label: String, labels: Dictionary) -> bool:
	return has(&"chain_mark") and bool(_at(&"chain_mark").call(event, within, label, labels))


## DISH-01：这次搜索免不免时间。[param commit] = 真的用掉一次；没人接 = 不免
func free_search(commit: bool = false) -> bool:
	return bool(_at(&"free_search").call(commit)) if has(&"free_search") else false


## MAP04-C：玩家此刻的负重档（0 = 没超重）。没人接 = 0
func load_level() -> int:
	return int(_at(&"load_level").call()) if has(&"load_level") else 0


## TECH-NEW-01：等着的那一场开打了、打完了
func fight_span(on: bool) -> void:
	if has(&"fight_span"):
		_at(&"fight_span").call(on)


## ELITE-01：这一场照哪份敌人内容打。没人接 = 原样
func enemy_content(content: Dictionary) -> Dictionary:
	return _at(&"enemy_content").call(content) as Dictionary if has(&"enemy_content") else content


## HUNTER-02：没人接 = 不填
func prepare_foe(foe: CombatantSpec) -> void:
	if foe != null and has(&"prepare_foe"):
		_at(&"prepare_foe").call(foe)


## RIDGE-BOSS-02：没人接 = 空
func preview_spec() -> CombatantSpec:
	return _at(&"preview_spec").call() as CombatantSpec if has(&"preview_spec") else null


func snatch_aim() -> String:
	return String(_at(&"snatch_aim").call()) if has(&"snatch_aim") else ""


## MAP06-D：合抱老树的枝条会缠玩家（[param me] = 开战那份编译）的哪把武器；没人接 = 0
func snare_target(me: CombatantSpec) -> int:
	return int(_at(&"snare_target").call(me)) if has(&"snare_target") else 0


func snatch_plan() -> Dictionary:
	return _at(&"snatch_plan").call() as Dictionary if has(&"snatch_plan") else {}


func catalog_plan() -> Array[Dictionary]:
	return _at(&"catalog_plan").call() as Array[Dictionary] if has(&"catalog_plan") else [] as Array[Dictionary]


func before_battle(me: CombatantSpec, enemy: CombatantSpec, type: StringName) -> void:
	if has(&"before_battle"):
		_at(&"before_battle").call(me, enemy, type)



## 478：没人接 = 没有角色专属的事
func fight_stake(me: CombatantSpec, loss_cost: int) -> void:
	if has(&"fight_stake"):
		_at(&"fight_stake").call(me, loss_cost)


func fight_settled(result: BattleResult) -> void:
	if has(&"fight_settled"):
		_at(&"fight_settled").call(result)


## 281：开战前（战前准备屏之前）掷红武劣化版持有，改的是 [param content] 本身。没人接 = 不掷
func red_hold(node: MapNode, type: StringName, content: Dictionary) -> void:
	if has(&"red_hold"):
		_at(&"red_hold").call(node, type, content)


## 281：打赢了掷持有的劣化版，掉了放进 [param rolled] 的 dropped。没人接 = 不掉
func cursed(node: MapNode, source: StringName) -> StringName:
	return _at(&"cursed").call(node, source) if has(&"cursed") else &""


func red_drop(node: MapNode, content: Dictionary, rolled: Dictionary) -> void:
	if has(&"red_drop"):
		_at(&"red_drop").call(node, content, rolled)


## NIGHT-02：没人接 = 不多给
func night_more(node: MapNode, content: Dictionary, dropped: Array) -> StringName:
	return StringName(_at(&"night_more").call(node, content, dropped)) if has(&"night_more") else &""


## P07-L1-17：打赢后交出的尸体（没接 = 原样）
func won_corpse(node: MapNode, corpse: GridInventory) -> GridInventory:
	return _at(&"won_corpse").call(node, corpse) as GridInventory if has(&"won_corpse") else corpse
#endregion


#region 模块接的
## 336：这个撤离点能不能做 [param action]（`inspect` 查验 / `deliver` 交信）。没装委托模块 = 不能
func commission_can(action: StringName, node: MapNode) -> bool:
	return bool(_at(&"commission_can").call(action, node)) if has(&"commission_can") else false


## 336：做 [param action]，返回记上的那几份（[method CommissionModule.inspect]）。没装 = 空
func commission_act(action: StringName, node: MapNode) -> Array:
	return _at(&"commission_act").call(action, node) as Array if has(&"commission_act") else []


## 保险箱还能开吗。没装保险箱模块 = 能（老路：踩上去就开）
func safe_open() -> bool:
	return bool(_at(&"safe_open").call()) if has(&"safe_open") else true


## 287：站在 [param node] 上能不能托付。没装保险箱模块 = 不能
func entrust_open(node: MapNode) -> bool:
	return bool(_at(&"entrust_open").call(node)) if has(&"entrust_open") else false


## 反馈 11-21：[param node] 这个撤离点关了没。没装倒计时模块 = 不会关
func exit_cut() -> int:
	return int(_at(&"exit_cut").call()) if has(&"exit_cut") else 0


func fee_in_goods(fee: int, pay := false) -> int:
	return int(_at(&"fee_in_goods").call(fee, pay)) if has(&"fee_in_goods") else 0


func extract_out_of_reach(node: MapNode) -> bool:
	return bool(_at(&"extract_out_of_reach").call(node)) if has(&"extract_out_of_reach") else false


## AREA-01：这个商店点是没有人的摊子就由它开，返回 true。[param fought] = 遇敌刚打完
## FAIR-01：随行商人、怪店不算头一家店
func shop_open(node: MapNode) -> void:
	if has(&"shop_open"):
		_at(&"shop_open").call(node)


func lantern_arrive(node: MapNode, fought: bool = false) -> bool:
	return bool(_at(&"lantern_arrive").call(node, fought)) if has(&"lantern_arrive") else false


## AREA-02：这个搜索点是老房子的屋子就由它开，返回 true
func moving_arrive(node: MapNode) -> bool:
	return bool(_at(&"moving_arrive").call(node)) if has(&"moving_arrive") else false


## AREA-02：离开老房子之前先结账。返回 true = 账还没结完，这一下先不走
func moving_leave() -> bool:
	return bool(_at(&"moving_leave").call()) if has(&"moving_leave") else false


## AREA-03：井口、井下的一层由它开，返回 true
func well_arrive(node: MapNode) -> bool:
	return bool(_at(&"well_arrive").call(node)) if has(&"well_arrive") else false


func bee_arrive(node: MapNode) -> bool:
	return bool(_at(&"bee_arrive").call(node)) if has(&"bee_arrive") else false


func extract_closed(node: MapNode) -> bool:
	return bool(_at(&"extract_closed").call(node)) if has(&"extract_closed") else false


## MAP06-F：再花几点倒计时还有剩的吗。没人接（没有倒计时）= 够
func time_enough(actions: int) -> bool:
	return bool(_at(&"time_enough").call(actions)) if has(&"time_enough") else true


## TRACE-01：这个休息点多回几点体力。没人接 = 0
func rest_extra(node: MapNode) -> int:
	return int(_at(&"rest_extra").call(node)) if has(&"rest_extra") else 0


## EVENT-MORE-02：一方的声望加减，返回真的动了多少。没人接 = 不动
func move_rep(faction: StringName, amount: int) -> int:
	return int(_at(&"move_rep").call(faction, amount)) if has(&"move_rep") else 0


func take_side(faction: StringName, against: StringName, gain: int, lose: int) -> Dictionary:
	return _at(&"take_side").call(faction, against, gain, lose) if has(&"take_side") else {}


func side_search(session: SearchSession) -> void:
	if has(&"side_search"):
		_at(&"side_search").call(session)


## 147：用腰带里的一个（160 补一：按随身技能 id）。空串 = 用了
func belt_use(skill_id: StringName) -> String:
	return String(_at(&"belt_use").call(skill_id)) if has(&"belt_use") else UiText.t("log.no_belt")


## 160 补一：往腰带里放 [param count] 个，返回放进了几个（没腰带 / 满了 = 0）
func belt_grant(skill_id: StringName, count: int) -> int:
	return int(_at(&"belt_grant").call(skill_id, count)) if has(&"belt_grant") else 0


func grant_map_buff(id: StringName) -> bool:
	return bool(_at(&"grant_map_buff").call(id)) if has(&"grant_map_buff") else false


func remove_map_buff(id: StringName) -> bool:
	return bool(_at(&"remove_map_buff").call(id)) if has(&"remove_map_buff") else false


func has_map_buff(id: StringName) -> bool:
	return bool(_at(&"has_map_buff").call(id)) if has(&"has_map_buff") else false


## 095：把要掉的 id 换成赐福过的。没装神坛模块 = 原样
func bless_substitute(ids: Array, chance_idle: float, chance_active: float, rng: RandomNumberGenerator) -> Array:
	if not has(&"bless_substitute"):
		return ids
	return _at(&"bless_substitute").call(ids, chance_idle, chance_active, rng) as Array


## 071：迎战 / 逃跑。没装猎手机制 = 这两件事不会发生
func fight_hunter(node: MapNode, uid: int, ctx: EventContext) -> bool:
	return bool(_at(&"fight_hunter").call(node, uid, ctx)) if has(&"fight_hunter") else false


func flee_hunter(node: MapNode, uid: int, ctx: EventContext) -> bool:
	return bool(_at(&"flee_hunter").call(node, uid, ctx)) if has(&"flee_hunter") else false


func hunter_hear(node_id: int) -> bool:
	return bool(_at(&"hunter_hear").call(node_id)) if has(&"hunter_hear") else false


func errand_deal(act: StringName) -> String:
	return String(_at(&"errand_deal").call(act)) if has(&"errand_deal") else ""
#endregion
