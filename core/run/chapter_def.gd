## 一章：地图从哪来，加上将来的侵蚀日程、敌人池与掉落表（架构文档 5.3 / 7）。
##
## 它是作者数据，走内容管线（10 节）：`data/authoring/chapters/*.json` 导入成
## `data/chapters/*.tres`。导入器不认识它 —— 反射填字段，和道具一样。
##
## 侵蚀日程（第 7 阶段）、掉落表（M4-2）到时候各加一个字段，导入器、导出器、编辑器一行不改 ——
## 敌人池（M4-1）就是这么加进来的。
class_name ChapterDef
extends Resource

## 218 补充一：[member coaches] 认的四个屏
const COACH_KINDS: Array[StringName] = [&"map", &"battle", &"bag", &"prebattle"]

@export var id: StringName = &""
@export var display_name: String = ""
## 088：别的语言的名字，`{"en": "Knife"}`；界面用 [method Names.of] 取（当前语言没有就用 display_name）
@export var display_names: Dictionary = {}

## 随机生成还是载入预设，见 5.3.1
@export var map_source: MapSource = null
## 313（试玩切片）：属于哪一档 —— 空 = 正式版；`slice` = 只在试玩切片里列；`shared` = 两档都列（统一教程的三段，[method GameFlow.load_chapters]）
@export var profile: StringName = &""
const SHARED := &"shared"

## 敌人池的 id（`data/enemy_pools/`，6.0）。空 = 这一章没有敌人（战斗点空着）。
## 按 id 引用而不是内联：几章共用一个池、只改难度是常态
@export var enemy_pool: StringName = &""

## 章节难度，0 起。敌人池的 [StrengthRule] 按它抬档位，掉落规则按它加掉落率；侵蚀将来也看它
@export var difficulty: int = 0

## 掉落规则的 id（`data/drop_rules/`，6.1）。空 = 这一章什么都不掉
@export var drop_rule: StringName = &""

## 126：敌人携带规则的 id（`data/carry_rules/`）：敌人身上随机带几件非战斗道具。空 = 不带（序章不带：教程敌人身上的东西是设计好的）
@export var carry_rule: StringName = &""
## 209：包池的 id（`data/bag_pools/`）：敌人开战背的包、死后第二段掉的包、商店的包槽都从这里抽。空 = 不掷包（序章：教程敌人的包是设计好的）
@export var bag_pool: StringName = &"standard"

## 129：负重规则的 id（`data/encumbrance_rules/`）：超重分几级、每级减什么、走路翻不翻倍。空 = 这一章不算负重（序章不算）
@export var encumbrance_rules: StringName = &""

## 节点规则的 id（`data/node_rules/`，6.2 / 7.1）：随机点变什么、搜索怎么搜、输了扣多少、休息回多少。
## 空 = 踩到点只标用过，什么都不发生
@export var node_rules: StringName = &""
## 303（事件方案 2026-11-11 §8.1）：这一章另加的事件，`{"类型": {"事件 id": 权重}}`，开局时并进节点规则的 events_by_type（同 id 覆盖权重）。
## 两张图共用 standard 节点规则，地图专属的事件写在这里，不复制整份规则
@export var chapter_events: Dictionary = {}

## 经济规则的 id（`data/economy_rules/`，6.6）：打赢给多少钱、商店、付费撤离点。空 = 这一章不算钱
@export var economy_rules: StringName = &""

@export_group("开局屏（083）")
## 开局屏上的先后（小的在前）；序章 0 ~ 2、自由模式 3
@export var order: int = 0
## 局外解锁 id（[MetaState.unlocks]）：没解锁不列。空 = 一直可选
@export var requires_unlock: StringName = &""
## 撤离成功给的局外解锁 id（序章通关解锁下一张、序章二解锁自由模式）。空 = 不给
@export var grants_unlock: StringName = &""
## 能选的角色 id；空 = 全部
@export var characters: Array[StringName] = []
## 拿到这个局外解锁之后就不再列（084：教程通关就收起，下一张教程图顶上来直接开）。空 = 一直列
@export var hidden_by_unlock: StringName = &""
## 这一章开局多给的体力（084：第二张教程图两场都输也死不了）
@export var vitality_bonus: int = 0
## 这一章开局发的道具 id（在角色的初始包之上；序章二发一把匕首）。放不进包的到地上
@export var starting_items: Array[StringName] = []
## HOUR-ITEM-01：章节特产 —— 标了「不进随机来源」的道具，在这一章的随机来源（搜索、宝箱、掉落、局内商店、敌人装备）里照稀有度出现，别的章不出。
## 写在这里的都得带 `no_random_source`（导入器查）
@export var local_items: Array[StringName] = []
## 作者 12-25：普通搜索点头一次搜，另有多大机会多翻到一只包（从这一章的包池按稀有度抽，随机数另起一条）。0 = 搜索点不出包
@export_range(0.0, 1.0) var search_bag_chance: float = 0.0
## 作者 12-25：这张图捡到的包少 —— 头一次在出征界面选到它，提醒一句自己多带包
@export var few_bags: bool = false
## HUNTER-02：这张图自己的猎手（敌人 id）；出现的猎手一半是他（[LocalHunter]）。空 = 全照猎手池抽
@export var local_hunter: StringName = &""
## 160 补一：这一章开局发的随身技能 id（写几次发几个；进腰带，不是道具）
@export var starting_belt: Array[StringName] = []
## 088（作者定）：这一章开局发的**特殊道具**（不进背包，只是文本通知 + 图鉴点亮；序章二发望远镜 → 节点浮窗）。记在局外，以后每一局都有
@export var starting_keepsakes: Array[StringName] = []
## 统一教程 B（方案 2026-11-18 §9.1）：这一段教程的固定奖励 —— 撤离成功或跳过都发一次（[TutorialRewards]）。金币进局外余额
@export var tutorial_funds: int = 0
## 固定奖励的道具 id（写几次发几件），进仓库
@export var tutorial_items: Array[StringName] = []
## true = 这一局自己带回来的同名道具抵掉奖励里的名额（原来序章三途中给信物用，377 删了那一章，现在没有章用）
@export var tutorial_items_carried: bool = false
## 教程的先后（085；统一教程起结算后一律回基地，不再直接开它）。空 = 最后一段
@export var next_chapter: StringName = &""
## 正式主图链。空值保留教程、切片和支线自己的入口。
@export var main_role: StringName = &"" # entry / stage
@export var main_successor: StringName = &""

## 开局能不能从仓库带东西进来（序章不能：教程从空包开始）
@export var allow_carry_in: bool = true
## 切片 v6.14 B02：这一章能挑的预设套（loadout id，按列的顺序）。空 = 照旧（全部能列的，见 [method GameFlow.presets]）；
## 写了就只列这几套，出发时后端也只认这几套
@export var presets: Array[StringName] = []
## 切片 v6.14 C：第一次背包和地上有一对能合的，标出两件、说一句怎么合（这个存档没合成过、没说过才说）
@export var fuse_hint: bool = false
## 285：打赢核心 BOSS 必掉的券（道具 id，带 `ticket` 标签；高级预设拿它换一套）。空 = 不掉（序章）
@export var boss_ticket: StringName = &""
## UNIQUE-01：这张图的精英、首领另外掷一次的专属掉落：道具 id → {"elite": 概率, "core": 概率}（0～1）
@export var map_drops: Dictionary = {}
## 开局直接站在第一个出生点上，不用挑（084：序章只有一条路、一个出生点）
@export var auto_spawn: bool = false
## 不走开局屏（084，作者：序章不要开局页面）：主菜单「新的一局」时只有这一章可选就直接开，角色取这一章列的第一个、种子随机
@export var skip_setup: bool = false
## 开局先过的事件（intro）：站到出生点之后、地图能动之前弹一屏事件（`data/events/` 里的 id）。空 = 不弹
@export var intro_event: StringName = &""
## 218（作者定）：这一章撤离成功之后、进结算之前弹的一屏收尾事件。只读不改局面，选项关掉进结算。空 = 不弹
@export var outro_event: StringName = &""
## 091（作者定 10.2 第 3 条）：这一章的「本图规则」卡（≤ 3 条）—— 第一次进图弹一页（局外记住看过了），暂停菜单里能再看。空 = 不弹
@export var rules: Array[String] = []
## [member rules] 的别的语言：`{语言: [一条一句]}`，条数和中文一样
@export var rule_texts: Dictionary = {}
## 166（作者定）/ 218 补充一（217 批三）：这一章的界面教程，按屏放 —— `{"map": 地图, "battle": 战斗回放, "bag": 背包窗, "prebattle": 战前准备}` → `data/authoring/coach/<id>.json` 的步骤
## （阴影里挖洞指着那一屏的控件，点哪都下一步）。各在那一屏第一次露出来时放一次（[member MetaState.coach_seen] 按教程 id 记），调试台能重放。
## 缺的键 = 那一屏不放；序章一四份都有，自由模式只有 `map`
@export var coaches: Dictionary = {}
## 218 补充一（作者定）：开局屏第一次按「出发」之前弹的一屏交代（`data/events/` 里的 id；[member MetaState.briefing_seen] 按事件 id 记一次）。空 = 不弹
@export var departure_event: StringName = &""
## 388（架构设计初值）：进入对局时先选一张质变牌；教程章节关掉（升级选牌的讲解挂在第一次升级上，开局先弹会抢在前面）
@export var opening_qual_pick: bool = true

## SEARCH-01：普通搜索点里换成架子、枯井、兽窝的份额（[PuzzleSpot]）；0 = 不换
@export var spot_share: float = 0.0

## HANDS-01：普通事件里换成要动手摆的四则的份额（[HandsTable]），每则一局至多一次；0 = 不换
@export var hands_share: float = 0.0
## EVENT-MORE-03：这张老图自己的那则事件这一局露不露面的机会（[OldMapEvents]）；0 = 不出
@export var old_event_share: float = 0.0
## NIGHT-EVENT-01：夜里、天候里的事件这一局露不露面的机会（[SkyEvents]）；0 = 不出
@export var sky_event_share: float = 0.0

## LINE-01：普通搜索点里换成流水线的份额（[LineTable]），一局至多一处；0 = 不换
@export var line_share: float = 0.0
## CHARM-ID-01：捡到蒙尘的护符的机会乘几倍（[OldCharmRun]）；0 = 没有。固定路线的测试把它关掉
@export var charm_share: float = 1.0

## LATER-01：这一局有一则普通事件换成撤离时才知道结果的那三则之一的机会（[LaterEvents]）；0 = 不换
@export var later_share: float = 0.0

## MAP-EVEN-01：这张图的搜索和宝箱按更深多少算（0 最外 ～ 1 最内，加在点自己的深度上）；0 = 照点的深度
@export var loot_depth: float = 0.0

@export_group("一局的模块（101）")
## 101 第 0 刀：这一局装哪些**本体模块**（[RunModule] 构件，各带参数）。空 = 用默认清单（[method RunModules.standard]）。
## 难度开的机制是另一层（[member DifficultyDef.mechanics]），两层叠加。加一种玩法 = 一个子类 + 注册表一行 + 这里一条
@export var modules: Array[RunModule] = []

@export_group("寒意与火堆（MAP05-B）")
## 这一章的寒意规则（几步升一级、开战带几层【寒冷】、火堆多大、什么能烧）。空 = 没有寒意，也没有火堆
@export var chill_rule: ChillRule = null

@export_group("根须（MAP06-B）")
## 这一章背包里长不长根须（几步一格、几步变老、拔了换什么、拖慢多少）。空 = 不长
@export var root_rule: RootRule = null
## MAP07-A：船身怎么歪；没写 = 这一章的地不会歪
@export var hull_rule: HullRule = null
## WAGON-01：驿站接活、修好货车再撤离；没写 = 这一章没有货车
@export var wagon_rule: WagonRule = null

@export_group("小型区域（AREA-01）")
## 这一章是小型区域：入口条件、隔几趟再开、推不推进主图。空 = 主图或教程
@export var side_area: SideAreaDef = null
## 没有人的集市的数。空 = 没有摊子
@export var lantern_rule: LanternRule = null
## 帮人搬家的数。空 = 没有板车（AREA-02）
@export var moving_rule: MovingRule = null
## 一口旧井的数。空 = 没有井（AREA-03）
@export var well_rule: WellRule = null
## 蜂坡的数。空 = 没有蜂箱（AREA-04）
@export var bee_rule: BeeRule = null

@export_group("全局倒计时与保险箱（092，作者定）")
## 全局倒计时：这一局一共能花多少行动点（每走一步 -1，边的 action_cost 大于 1 就多扣）；归零 = 行动失败（战败结算，只有保险箱里的带得出）。0 = 这一章没有倒计时。
## 倒计时和地图规模正相关：环形配置的每个规模（`scales[].step_limit`）写了就用它的，这里是兜底
@export var step_limit: int = 0
## 倒计时过半时关掉一个撤离点（离出生点最近的免费撤离点；地图上标着「倒计时剩 n 时关闭」）。要有 step_limit 才生效
@export var closing_extract: bool = true
## P04 构筑小样（docs/collaboration/P04.md）：这一章的新局在普通搜索和正常战利品里给新实物生成永久词条（[ItemAffixes]）、
## 发「大地守护」临时层（[TempLayers]）。开局时记进 [member RunState.build_sample]，旧局按旧路径
@export var build_sample: bool = false
## 154：宝箱屏的皮肤 id（`data/chest_skins/`）：背景、宝箱的纹路与材质跟着地图走
@export var chest_skin: StringName = &"ruins"
## 作者定：地图屏的手绘底图 id（`assets/maps/<id>.png`，[MapSkin]）—— 每章一种风格；没这张图照旧石板底
@export var map_skin: StringName = &"ruins"

@export_group("带入预算（094，作者定）")
## 从仓库带进这一局的道具**总价值**（ItemValue）预算；0 = 不限。预设 / 角色的初始包不算。规模档写了 carry_budget 就用规模档的
@export var carry_budget: int = 0
## 超预算换代价：每超这么多价值，全局倒计时 −1（0 = 超了也不罚，只提示）
@export var carry_over_cost: int = 50

@export_group("节点浮窗（084，第二章开放）")
## 鼠标移到节点上显示浮窗（敌人数据与背包 / 用过了 / 可能发生什么 / 值得搜）。默认关 —— 正式的开法是拿到带 `node_tooltips` 标签的
## 特殊道具（望远镜，088）；这个开关留给不想走道具那条路的章节
@export var node_tooltips: bool = false
## "default" 用内置模板；"custom" 用 [member tooltip_texts] 里按类别写的模板（缺的类别退回内置）
@export var tooltip_mode: String = "default"
## 类别 → 模板（占位符见 docs/text-placeholders.md：{battle_data}、{enemy_name}、{node_type}……）。类别：battle / visited / search / event / shop / rest / extract / random / other
@export var tooltip_texts: Dictionary = {}


## 这个角色在这一章能不能选
func allows_character(p_id: StringName) -> bool:
	return characters.is_empty() or characters.has(p_id)


## 218 补充一：[member coaches] 里这一屏的教程 id（[constant COACH_KINDS] 之一）；没有 = &""
func coach_for(kind: StringName) -> StringName:
	return StringName(String(coaches.get(String(kind), "")))


## 476：同一章，换成 [param path] 那张固定地图（副本，不动章节资产）。试玩和测试用
func on_fixed_map(path: String) -> ChapterDef:
	var out := duplicate() as ChapterDef
	out.map_source = MapSource.new()
	out.map_source.mode = MapSource.Mode.PRESET
	out.map_source.preset_path = path
	return out


## 现在这种语言的「本图规则」；没写的语言用中文
func rule_lines() -> Array:
	return rule_texts.get(UiText.lang, rules)
