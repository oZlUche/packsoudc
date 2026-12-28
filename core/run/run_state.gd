## 一局游戏的全部状态（架构文档 7 节，M5）：地图、旅程、体力、钱、棋盘、地上、节点事件、随机流。
##
## M4 结束时这些东西各自都能跑，只差一个装它们的壳 —— 这就是那个壳。它做三件事：
## 1. **开局**（[method start]）：从一章生成地图、放敌人、标付费撤离点、造棋盘与地上、把节点事件接到旅程上；
## 2. **接线**：打赢的战利品、搜到的东西、买到的东西、事件给的东西，都落到「待拾取」或地上；战败、撤离改阶段；
## 3. **存档**（[method to_dict] / [method from_dict]）：所有逻辑类都有 to_dict，这里只是把它们装进一个带版本号的字典。
##
## 纯 [RefCounted]，不是 autoload：核心逻辑层没有全局状态（1 节）。M6 的 GameDirector 持有它、给界面看。
## 内容库（道具、敌人、套装）由持有方给，存档里只写 id。
class_name RunState
extends RefCounted


## 存档从第一天就写版本号（7.2）
const SAVE_VERSION := 9
## 388（战斗拉到 10~20 秒）：敌我基础生命 ×3.5、耐力上限与回复 ×2。存档里写死的敌人数值（预设图的 `base_stats`、
## 停在战前屏的那一场）是按旧数写的，读老档时照同样的倍数换算（[method _rescale_battle_numbers]）
const BATTLE_SCALE := 388
const LEGACY_HP_SCALE := 3.5
const LEGACY_STAMINA_SCALE := 2.0
## 作战棋盘的尺寸（3.2：棋盘 + 包体）。占位，等角色系统
const BOARD_SIZE := Vector2i(8, 6)
const BOARD_ID := 1
const STORAGE_ID := 2

enum Phase { PICK_SPAWN, ON_MAP, DEFEATED, EXTRACTED }

signal phase_changed(phase: int, reason: StringName)
## 有东西等着拾取（尸体容器 / 搜索收获）。拿走或丢掉之前不会再来第二份
signal loot_pending(container: GridInventory)
signal loot_cleared()
## 140 R-23：猎手、侵蚀、技能、信力的信号不再转发 —— 界面直接接模块（`hunters.sensed / changed / player_expelled`、
## `travel.erosion.warned / advanced / applied / total_reached`、`skills.changed`、`faith_power.changed`）
## 129：负重级数变了（0 = 轻装）。HUD 与地图屏听
signal encumbrance_changed(level: int)

var run_seed: int = 0
var locked_store := {}
var store_enabled := false
## SCENE-01：这一局路上的特殊事件（[RescueParcel] 或 [ShrineFire] 的账；空 = 没有）
var scene: Dictionary = {}
## 出发时要奉的神（只在选特殊事件那一刻用，不存）
var starting_faith: StringName = &""
var race := {}
var library := {}
## HIDDEN-02 停摆夹层（[StillLoft]）；这一局没有为空
var loft := {}
## HIDDEN-05 云上驿站（[CloudStation]）；这一局没有为空
var cloud := {}
## HIDDEN-06 根下人家（[RootHouse]）；没拔出洞口为空
var root_house := {}
## HIDDEN-07 晃货舱（[RollingHold]）；没露出门、也没给过提示为空
var rolling_hold := {}
var library_destination := -1
var library_enabled := false
var library_learned := false
var loft_learned := false
## AREA-EVEN-01：离开前摆出来的三选一（[SidePick]）
var side_pick := {}
## HIDDEN-03 冰下的路（[IceRoad]）；这一局没有为空
var ice_road := {}
## 以前走过冰下的路：开局就认得入口。开局时由 [GameFlow] 传进来
var ice_road_learned := false
## HIDDEN-04 老班房（[Bunkhouse]）；这一局没有为空
var bunkhouse := {}
## 以前进过老班房：开局就认得入口。开局时由 [GameFlow] 传进来
var bunkhouse_learned := false
## 正在装的那一车（[method GameFlow.open_cart] 开着时才有）
var cart: MineCart = null
var cloud_learned := false
## MARK-01：玩家在这张图上插的旗、画的路
var pen := MapPen.new()
## EXTRACT-01：点着的信号烟（[SignalSmoke]）；没有为空
var smoke := {}
## 这一局有没有这两种离开的办法。开局时由 [GameFlow] 打开
var ways_out := false
## SHOP-KIND-01：这一局的商店会不会抽到怪店（正式局开，由 [GameFlow] 定）
var odd_shops := false
var _new_departure := false
## LINK-01：接着走的第二张图（[LinkedTrip]）；空 = 平常的一局
var link: Dictionary = {}
## 平衡检测方案（2026-11-10）§4.1：这一局的标识，开局生成、跟着存档走（读档接着打还是同一个）；同种子新开一局是新的。
## 只给记录关联用（快照、对局结果、每场战斗），不进任何随机数
var run_id: String = ""
## 测试报告 12-02 P1：出发时写的局内档（[method GameFlow._checkpoint_departure]）。带着它的档，局外记的出发局（[member MetaState.departed_run]）
## 对不上就是出发没写完、作废；老档没有这个标记，照旧读
var departed: bool = false
var chapter: ChapterDef = null
var items: ItemDatabase = null
var enemies: EnemyDatabase = null
var sets: SetDatabase = null

var map: MapGraph = null
var travel: MapTravel = null
var vitality: Vitality = null
var wallet: Wallet = null
## 作战棋盘：requires_bag，只有包里的东西参战（3.2）
var board: GridInventory = null
var star_core := preload("res://core/run/star_core_state.gd").new()
## 地上：一个列表，保留但不参战（3.4）
var storage: ItemStash = null
var rng: RunRNG = null
var events: NodeEvents = null
## 101 第 3 刀：别人（节点事件、事件的条件与后果）要调一局的能力都经这张带类型的表。
## 骨架自己的那几条在 [method _wire_events] 里接，模块与机制在自己的 `install` 里接
var hooks: RunHooks = RunHooks.new()
var tracker: SetTracker = null
## 玩家自带的基线属性（4.2）。开局给了角色就是角色的；没给用持有方的 / 默认的
var player_baseline: CombatantBaseline = null
## 这一局的角色 id（067）；跟着存档，读档后持有方按它找回基线。空 = 没按角色开（老路、测试）
var character_id: StringName = &""
## 这一局选的地图规模（085：随机一局可选）；空 = 章节配置里默认的。跟着存档
var map_scale: StringName = &""
## 角色定义（开局给；读档由持有方按 id 找回）。技能编进 buff_context
var character: CharacterDef = null
## 这一局的进阶难度（069）：id 跟着存档，定义由持有方按 id 找回；null = 普通
var difficulty_id: StringName = &""
var difficulty: DifficultyDef = null
## 320（方案 §7）：开局那一刻这一档难度的完整规则（[ResourceSnapshot]，序列化成一行字串存档）。读档按它重建，
## 改了难度数据也不影响进行中的这一局；旧档没有 = 空，读档时按 id 用现在的
var difficulty_rules: String = ""
# 只有首胜后独立抽选成功才登记。旧档不从图鉴或敌名追认。
var sign_node := -1
var sign_enemy := ""
var sign_shown := 0
var sign_done := -1
var _sign_arrival := -1
## Q115 沙漏校时台：本局唯一校时点 / 对应核心 / 已用；没有合法点保持 -1。
var hourglass_station_node := -1
var hourglass_station_core := -1
var hourglass_station_used := false
var hourglass_station_reason := ""
## Q115 废墟铆钉架：本局唯一卸扣点 / 对应核心 / 已用 / 到达事实；没有合法点保持 -1。
var guardian_rack_node := -1
var guardian_rack_core := -1
var guardian_rack_used := false
var guardian_rack_reason := ""
var rack_destination := false
var guardian_rack_invalid_save := false
## Q115 大钟排汽点：本局唯一排汽点 / 对应核心 / 已用 / 到达事实；没有合法点保持 -1。
var clock_vent_node := -1
var clock_vent_core := -1
var clock_vent_used := false
var clock_vent_reason := ""
var clock_vent_destination := false
var clock_vent_invalid_save := false
var magus_lamp_node := -1
var magus_lamp_core := -1
var magus_lamp_used := false
var magus_lamp_reason := ""
var magus_lamp_destination := false
var magus_lamp_invalid_save := false
## 仅供选出生点时校验战前最终配装，随即丢弃。
var guardian_original := {}
var guardian_reserve_reason := ""
## TECH-TUNE-01：配重扣这一趟抵过一次超重移动了
var ballast_spent := false
## GLOVE-01：这一图靴子用过几次（[BootsRun]）：{"felt": 毡靴少付过几次, "soft": 软底鞋走过去了}
var boots: Dictionary = {}
## CURSE-01：六件有毛病的东西这一局的账（[CursedRun]）
var cursed: Dictionary = {}
## 只在读档时标记 hourglass_station 字段非法/类型错误；无字段的旧档不警告。
var hourglass_station_invalid_save := false
var station_destination := false
## 本局实战记录，局终去重后才写入图鉴。
var core_encounter: Dictionary = {}
## LINE-01：这一局回炉看出来的词条线索（[AffixClues]），结算时并进营地
var affix_clues: Array[String] = []
var core_reward := {}
var core_reward_box: GridInventory
## 360 A11：揭示过敌情的点（id → true，跟着存档走）；[method intel_visible]
var intel_seen: Dictionary = {}
## 360 A11：上一次按落位揭示时站的点（跟着存档走；读回与脚下不符 = 旧档或漏记，按脚下补一次）
var _intel_at := -2
## WEATHER-01：这一趟的天候（空 = 晴天），进图时定下、整局不变；起雾时已经看清的点
var weather: StringName = &""
var fog_seen: Dictionary = {}
## NIGHT-01：夜里走的账（[Night]）；白天为空
var night: Dictionary = {}
## 320 A4：开局换了哪些点（诊断用，不进存档）
var advanced_report: Dictionary = {}
## 101 第 0 刀：这一局装了哪些模块（id → [RunModule]）。**本类不认识任何具体模块** —— 加一种玩法不用改这里。
## 取一个用 [method module]（各模块通常还给一个带类型的 `of(run)`）
var modules: Dictionary = {}

## 开局开关及中英文 ID 说明见 [member GameFlow.module_switches]。
## See [member GameFlow.module_switches] for the bilingual list of switch IDs.
const SWITCH_INPUT := &"module_switches"
var _switches: Dictionary = {}
# 暂停起点只在内存中有效。存档写累计跳过的行动点，读档后从当前时钟重新计。
var _paused: Dictionary = {}
var _skipped: Dictionary = {}
var _held_hunter: Dictionary = {}
var _resuming: Dictionary = {}
var _installed_ids: Dictionary = {}
signal module_enabled_changed(mid: StringName, enabled: bool)


## 开局时外面给模块的运行时输入（**不进存档**）：id → 字典。模块在 install 里读自己那份（[method module_input]）。
## 来源是局外规则、角色、开局屏（比如保险箱多大来自 [member MetaRules.safe_size]）；本类不解释里面的内容
var module_inputs: Dictionary = {}
## 读档拿到的各模块状态，等 install 时分发给它们
var modules_saved: Dictionary = {}
## MOD-07：主动技能、烤制两个新增独立键（开局与正式续玩按共享设置，回放按存档快照）
var mod07: Mod07Config = Mod07Config.from({})
## MOD-07：按点暂存停用（未装或暂停）时，离点遗留的实物按原整理流程留在该点，回来照常取回。不丢、不带走
var ground_kept: NodeStorageModule = null
## 本局开关表版本（MOD-04）。旧档读回为 0，按 v1 的 16 个 ID 解释；下一次存档写当前版本。
var module_manifest: int = RunModuleManifest.VERSION
## MOD-10 接 MOD-08：物品构筑开关的本趟快照（[Mod08ItemKeys]）。开局与正式续玩按共享设置，回放按存档快照
var mod08: Dictionary = Mod08ItemKeys.snapshot({})
## MOD-10 接 MOD-09：进度与辅助开关的本趟冻结配置（[Mod09Config]），同上
var mod09: Mod09Config = Mod09Config.from({})
## MOD-10：每场胜利的进度事件号（回放、统计只写一次），随本局存档
var mod09_ledger: Mod09Ledger = Mod09Ledger.new()
## MOD-186（接 MOD-175）：本局的战斗场次账：真实打完一场确认一个序号，同一结果重报沿用原号；随本局存档（与 [member mod09_ledger] 同次写）
var battle_order: Mod175Order = null
## MOD-10：存档里关着、这次续玩开着的物品键（生长从当前位置重建追踪，不补算停用期间的离板清零）
var mod08_resuming: Array[String] = []
## 101：要离开当前这个点了（走一步 / 被事件挪走，**在真正动之前**发）。模块订阅它做「走开就……」的事 ——
## 保险箱关上、留在这个点的东西留下。参数是正要离开的点
signal leaving(node_id: int)
## 101：花掉了行动点（走一步、被事件挪走、原地耗时，**这一步该发生的事都发生完之后**发）。
## 模块订阅它做「走完一步才算的」事 —— 倒计时看看归零没有、赐福掷一次。
## [param reason] 是花在什么上：&"step" 自己走一步、&"relocate" 被事件挪走、&"wait" 原地耗时
signal stepped(node_id: int, reason: StringName)
## 101：到了一个点（头一回踩上、或者回到走过的点，**在这个点的事发生之前**发）。
## 模块订阅它做「到了就……」的事 —— 留在这个点的东西回到地上、相邻的道具合成。
## [param first_time] = 头一回踩上这个点
signal arrived(node_id: int, first_time: bool)
## MAP05-B：人已经挪到新点、侵蚀与惩罚结算完，猎手的回合与这个点的事都还没开始
signal walking(intent: MoveIntent)
## WEATHER-02 暖冬：这条冰面走过以后断了
signal ice_broke(a: int, b: int)
## NIGHT-01：天亮了、灯暗了，[param key] 是要说的那一句
@warning_ignore("unused_signal")     # 由 Night 发
signal night_told(key: String)
## 320 A9：一件道具永久损毁了（侵蚀满值）
signal item_destroyed(inst: ItemInstance, reason: StringName)
## 信仰重构 A：选择或联系状态变了（改信、不奉神、主信物移出 / 放回 / 标了不参战）。HUD 与悬浮窗听
signal faith_changed()
## TRANSFORM-01：有东西变样了、口袋开了（[member change_news] 里多了一条）
signal item_changed()
## 猎手（069 / 071）：难度清单里的猎手机制装进来的系统；null = 这一局没有猎手。定义表由持有方给，存档里的状态读档时先放这儿等机制装
var retained_hunters: HunterSystem = null
var hunters: HunterSystem:
	get:
		return null if _paused.has("hunters") else retained_hunters
	set(value):
		retained_hunters = value
var hunter_defs: Dictionary = {}
## 地图上每个点画在哪（节点 id → 归一化坐标，单位 = 一层 / 一环的间距）：地图屏从布局算出来注入，core 不认识布局。
## 大地之神【穿行】按它量「几个点的距离」（不看路）。不存档；没注入（无头、沙盒）是空，量法退回图上的步数
var map_positions: Dictionary = {}
## EVENT-MORE-02：开局那一刻已经在营地的几方（没到的，它们的事件不进池子）。跟着存档；测试和工具直接开的局 = 谁都没到
var guests: Array[StringName] = []
## 这一局事件动过的声望，`{"阵营 id:+" / "阵营 id:-": 动了多少}`：同一方加一次、减一次为止
var rep_moves: Dictionary = {}
## DISPUTE-01：开局那一刻遇到过的「两边都有道理」和帮了谁（[member MetaState.sides] 的抄本，整局不变）
var sides: Dictionary = {}
## PACE-01：开局那一刻还没露面的几样（[Pace] 的 id，整局不变）；空 = 全开着
var unopened: Array[String] = []
## 信仰定义（8-4）：持有方给，名字与说明用；激活规则见 [FaithState]
var faith_defs: Dictionary = {}
## 信仰重构 A：玩家**显式选择**的信仰 id（空 = 不奉神）。只有 [method select_faith] 改它；拾取、移动、整理、交易、合成都不改。
## 跟着存档（`faith_selection`）。有效信仰是纯查询（[method active_faith_id]），不存
var selected_faith: StringName = &""
## 报告 377：这一局有没有信仰（万神院到了营地才有；教程章照旧有）。没有 = 掉落不出赐福道具、战利品不换赐福版。
## 开局由 [method GameFlow.begin] 经模块输入 [constant FAITH_INPUT] 给；老档、测试直接开的局默认有
var faith_enabled := true
## 报告 377 万神院四档：神坛上有没有「赐福」这一项（老档、测试默认有）
var faith_bless := true
## 报告 377 万神院三档：奉神的局经验值多给几成（0.1 = +10%；不奉神的局不加，[method LevelModule.mult]）
var faith_xp_bonus := 0.0
## 388：万神院五档 —— 开局那次质变选牌多出一张（初值，等作者定）
var opening_extra_choice := false
## 396：万神院 40 / 60 / 70 / 90 的节点 —— 这一局升级选牌多几次【重选】（和局外科技给的相加）、几次【跳过】
var faith_rerolls := 0
var faith_skips := 0
## 396 第五节：万神院 50 —— 这一局能不能在神坛改信（一次）；能改成哪几位（万神院解锁了的）；改过没有
var faith_convert := false
## FACTION-05：万神院【静思】【复诵】到了没有（[StillPick]）
var faith_still := false
var faith_late := false
var faith_temples: Array[StringName] = []
var faith_converted := false
## P07-L1-04：无信者这一趟的出征身份与专属牌记录（[P07FaithlessRun]）。空 = 旧档或没建（不猜成无信）
var faithless_run: Dictionary = {}
## EVENT-MORE-02：开局时在营地的几方，阵营 id 的数组
const GUEST_INPUT := &"guests"
## 报告 377：开局模块输入里信仰开关那一格的键（`{"enabled", "bless", "xp_bonus"}`）
const FAITH_INPUT := &"faith_access"
## 432：开局模块输入里科技给角色棋盘加的列、行（{"bonus": [列, 行]}，[method GameFlow.character_board_size]）
const BOARD_INPUT := &"board_bonus"
## 上一次通知时的 [选择, 有效信仰]（只为判断要不要发 [signal faith_changed]）
var _faith_seen: Array = [&"", &""]
## 局内技能的账（082）：定义在角色上，这里记次数、冷却、旗子；没角色也有一份空的
var skills: RunSkills = null
## 读档回来的技能账，等持有方按 id 找回角色（[method set_character]）再接上
var skills_saved: Dictionary = {}
## 信力（082）：每个信仰一个池子，只有激活的信仰收点；行为与阈值在信仰文件里
var faith_power: FaithPower = null
## 信仰重构 C：最近一场战斗的机制次数（[method battle_summary] 的 `mechanic`）。只给紧接着的掉落用，不存档
var last_mechanic: Dictionary = {}
## 104：对过账的道具实例（uid → true）：一件道具头一回出现在棋盘 / 地上 / 保险箱里发一次 `item_acquired`。只增不减，跟着存档
var owned_uids: Dictionary = {}
## 一次远征仍由 run_id 标识。来源按局内 uid 记，不写到物品 state，避免快照和下次出发继承旧账。
var item_sources: Dictionary = {}
## ITEM-STORY-01：每件装备这一局的账（[StoryLedger]）；没有不写键
var item_story: Dictionary = {}
var trades: Array = []
## P04：局内临时赐福层这次远征发过的（种类 → {uid, def}）。发过就不再发，摘掉不退。没有不写键
var temp_issued: Dictionary = {}
## P07-1D：这次远征真实战斗里大地守护实际传给邻盾的记录（事件键 → 事件，[P07EarthEvents]）。同一结果再收不重复记；没有不写键
var earth_events: Dictionary = {}
## P07-1E：这一局「分担防护」试用的二线 1B 状态（[P07EarthTrial]）。出发时候选开关开着才建；旧局没有 = 旧路径；没有不写键
var earth_trial: Dictionary = {}
## P07-L1-20：这一局有没有马库斯协防（出发时定，[P07MarcusGuardRun]；旧局没有这一键 = 原规则）
var marcus_guard: bool = false
## 这一局开没开拖盾预览、背包试摆（[method P07EarthTrial.set_tools]，出发时定）。空 = 两样跟着「分担防护」的状态走（拆开关之前的局）
var earth_tools: Dictionary = {}
## P07-1F：开局时拍下的「分担防护」偏好与这一趟的选用（[P07EarthMemory]）；没开偏好的局为空，不写档
var earth_pref: Dictionary = {}
## P07-L1-01：出征确认时复制的「本趟暂避」快照（[P07EarthAvoid]，1Q 的 Trip，不带每批流水）+ 最近一次判定 `last`。
## 本趟继续、读档不再读账号偏好；没有暂避的局为空，不写键（旧局原路）
var earth_avoid: Dictionary = {}
## P07-L1-03：这一局狩猎「分标」的线索与试用（[P07HuntRun]）。出发时候选开关开着才建；旧局没有 = 原路；没有不写键
var hunt_run: Dictionary = {}
## P07-L1-05：这一局日神「借明」的线索与试用（[P07SunRun]）。出发时候选开关开着才建；旧局没有 = 原路；没有不写键
var sun_run: Dictionary = {}
## P07-L1-10：这一局蛮神「压怒」的线索与试用（[P07BruteDelayRun]）。出发时候选开关开着才建；旧局没有 = 原路；没有不写键
var brute_delay_run: Dictionary = {}
## P07-L1-11：这一局自然「接枝」的线索与试用（[P07NatureGraftRun]）。出发时候选开关开着才建；旧局没有 = 原路；没有不写键
var nature_graft_run: Dictionary = {}
## P07-L1-12：这一局技巧「让手」的线索、试用与战前计划（[P07SkillYieldRun]）。出发时候选开关开着才建；旧局没有 = 原路；没有不写键
var skill_yield_run: Dictionary = {}
## P07-L1-15 战后金币实收（[P07BattleReceipt]）：候选开关开着出发才有；空 = 原路
var battle_receipt: Dictionary = {}
## P07-L1-16：战前行动（固定战点逃跑、留点再挑战、共享次数的账、「留一手」的升级记录，[P07EncounterActions]）。
## 出发时候选开关开着才建；旧局没有 = 原来的「退回」；没有不写键
var encounter_actions: Dictionary = {}
## P07-L1-17：偷取的原批次（每个偷过的敌人一份：锁定的尸体与 L2-15 原池，[P07TheftSettlement]）。同一开关；没有不写键
var theft_settlement: Dictionary = {}
## P07-L1-18：安德烈乌斯十牌的侦察（每个目标一份暗记、探头、是否已出手）与趁乱脱身的判定（[P07AndreusTen]）。同一开关；没有不写键
var andreus_ten: Dictionary = {}
## ROLE-COLLECTOR-01 收藏家巡展：金币 / 经验余数 `gold_rem` / `xp_rem`，发起移动时锁定的估值 `locked`（[CollectorExhibit]）。空 = 不写键
var exhibit: Dictionary = {}
## PAWN-01 店里的押台；没押过 = null，没东西押着不写键
var pawn: PawnBoard = null
## CHAIN-01：地图上标着的后一段事件（[EventChain]）；没有是空的
var event_chain: Dictionary = {}
## LATER-01：答应了、撤离时才知道结果的那件事（[LaterEvents]）；没有是空的，不写键
var later: Dictionary = {}
@warning_ignore("unused_signal")     # 由 LaterEvents 发
signal later_changed()
## 地图上每个点画在哪（点号 → [Vector2]），地图屏给；不存档
var map_spots: Callable = Callable()
## GARDENER-03：园丁的牌跟着这一局走的数（[GardenerCards]）。空的不写进存档
var gardener: Dictionary = {}
## FAIR-01：从营地大集带来的 {"sugar": 还能甜几场, "coin": 头一家店贵 1 / 便宜 -1}（[CampFair]）。空的不写键
var fair: Dictionary = {}
## GALLERY-01 营地陈列室要的：出发背包、打赢的战斗、每件打出的伤害（[code]core/meta/gallery_log.gd[/code]）。空 = 不写键
var gallery: Dictionary = {}
const GalleryLog := preload("res://core/meta/gallery_log.gd")
## ESCAPE-BAG-01：逃生者的背袋这一趟的账（[EscapeBag]）。没带过就是空的，不写键
var escape: Dictionary = {}
## COLLECTOR-05【一掷千金】这一场投几成（百分点）：战前屏按下「开战」时写，开打即清；不进存档
var collector_throw := 0
## P04：这一局开局时章节开着构筑小样（[member ChapterDef.build_sample]）。读档按存档里的，不看现在的章节。没开不写键
var build_sample: bool = false
## P04：开局写入的生成版本（[constant ItemAffixes.RULES_VERSION]）；0 = 旧局，存档缺键也是 0
var build_sample_version: int = 0
## P06-3 r2：出发时 P06 试验开着（结算按出发状态收尾：中途关了照样按真实失败覆盖同图包裹）。没开不写键
var p06_parcel: bool = false
## P06-4 r2：这一趟的遗失包裹（落点、是否已开，[P06ParcelTrip]）。出发时这张图没包为空、不写键
var parcel_trip: Dictionary = {}
## P06-4 r2：开过的包裹在这一局里的容器（不算玩家的东西：取出来的才是；离开本局余物清掉）。没开为 null、不写键
var parcel_box: GridInventory = null
## P04：正常战利品已经提交过几次（词条种子的「提交次数」）。没有不写键
var loot_commits: int = 0
## P06-2A：开局时开着候选来源（[method P06BagAccess.search_tiers]）—— 普通搜索额外放行的包 id → 加进的档位。
## 读档按存档里的，不看现在的配置；旧局、没开的局为空，不写键
var p06_bags: Dictionary = {}
## 104：这一局获得过 / 置入过棋盘的道具种类（定义 id → true），给载荷的 first_in_run。跟着存档
var acquired_ids: Dictionary = {}
var placed_ids: Dictionary = {}
## P05-3 蓝档（Codex 执行单 P05-3-blue.md）：这一局「实际探索发现」过的定义（id → true）—— 只有普通搜索真翻出来的实物、正常战利品新提交的那一份。
## 商店、制作、仓库带入、预览、回放、读档重提交都不算。局终（撤离、战败都算）由 [method MetaState.absorb] 并进 [member MetaState.found_defs]。跟着存档
var found_ids: Dictionary = {}
## P05-3 紫档（Codex 成功带出裁决）：按件记的发现 —— 编号（字符串）→ 记下时的定义 id。和 [member found_ids] 同一处记（普通搜索 last_new、正常战利品 fresh），
## 读档重挂不补记也不抹；卖给商人成交即作废，回购不恢复（[method _trade_committed]）。撤离结算按它认证「同一件随身带出」（[method RunResult.settle]）。跟着存档
var found_marks: Dictionary = {}
## 305：这一局学到的（合成成功的配方、进过背包或自己造出的道具）；局终由 [method MetaState.absorb] 并进局外。跟着存档
var lore: Lore = Lore.new()
var hunters_saved: Dictionary = {}
## QA-Entrust-Session：这一局本次载入的内存标识。开局和读档都会新建 RunState，各拿一个新的；不存档。
## 远程托付的确认钥匙带着它：换档、切回、重读之后旧确认一律不认
static var _session_seq := 0
var session_tag: String = RunState._next_session_tag()


static func _next_session_tag() -> String:
	_session_seq += 1
	return "%x-%x" % [Time.get_ticks_usec(), _session_seq]


## 侵蚀场的存档状态，读档时先放这儿等机制装（075）
var erosion_saved: Dictionary = {}

var pool: EnemyPool = null
var drop_rule: DropRule = null
## 126：敌人携带规则（章节引用；空 = 敌人不带非战斗道具）
var carry_rule: CarryRule = null
## 209：这一章的包池（[member ChapterDef.bag_pool]）；null = 不掷包
var bag_pool: BagPool = null
var node_rules: NodeRules = null
## 456（作者 12-05）：资源点上能不能自己选搜哪一种 —— 地图协会的「倾向」开了（出征那一刻定）才能选；没开 = 每次随机一种，不弹选项
var resource_pick: bool = false
var economy: EconomyRules = null
## 129：负重规则（章节引用；空 = 这一章不算负重）
var encumbrance: EncumbranceRules = null
var _encumbrance_level: int = 0

var phase: int = Phase.PICK_SPAWN
var end_reason: StringName = &""
## 087：核心点的 BOSS 打倒了（作者定：收完战利品直接撤离结算，[method extract_after_boss]）。跟存档
var boss_cleared: bool = false
## BOSS-STAY-01：打赢首领以后「暂不撤离」—— 首领那一格成了撤离点，走回去再问一次。跟存档
enum BossStay { ASK, AWAY, BACK }     # 还没选 / 留在图上 / 走回首领那儿了，等着问
var boss_stay := BossStay.ASK
## ROLE-MERCHANT-01：行商付钱与首领谈判过关（[MerchantRoute]）。同样开下一张主图、直接撤离；不算击杀、不发首领掉落与券、不推进难度。跟存档，没有不写键
var core_negotiated: bool = false
## 等着拾取的容器（尸体 / 搜索收获）；null = 没有
var pending_loot: GridInventory = null
## 173：读档时的修复报告（[RunSave.from_text] 给的；模块安置放不回原位的道具也记在这里）。null = 不记
var repair: SaveReport = null
## 159：搜索收获箱里哪件算「亮过」（uid → bool）—— 走开时开着的搜索只落亮过的，没亮的算没搜到（下次回来再搜还能亮）。
## [GameFlow] 接上它的 `seen_loot`；没接（纯核心）= 都算亮过
var loot_seen: Callable = Callable()
## ACH-01：这一场开战那一刻背包里几件（只在这一场里用，不入档）
var _bag_count_at_battle: int = -1
## 这一局的计数（给结算看）：打赢 / 打输几场；224 加其中精英 / 首领、翻过几个搜索点（同一个点只算一次）、合成几次。跟着存档走（旧档缺的键 = 0）
var tally: Dictionary = {"battles_won": 0, "battles_lost": 0, "elite_won": 0, "boss_won": 0, "searches": 0, "crafts": 0}
## 224：翻过的搜索点（点 id → true）—— tally.searches 同一个点只算一次。跟着存档走
var searched_nodes: Dictionary = {}
## buff（059）：定义表由持有方给（id → RunBuffDef，存档只写 id）；局外的在开局那一刻定下来跟着存档；
## 一局里的每条 {"id", "left"}（left = 还能走几步，-1 = 整局）
var buff_defs: Dictionary = {}
var meta_buffs: Array[StringName] = []
## 091：局外状态的引用（不存档；持有方 [GameFlow] 接上）—— 事件的条件 / 后果看、立局外旗标要用
var meta: MetaState = null:
	set(v):
		meta = v
		if events != null:
			events.meta = v
		if travel != null:
			travel.new_place_every = _new_place_every()     # PAGES-02：读档回来才接上局外，挎包变没变好这时才知道
## 事件层（063）：定义表由持有方给（id → EventDef，存档只写 id）。空表 = 每个点踩上去直接发生
var event_defs: Dictionary = {}:
	set(v):
		event_defs = v
		if events != null:
			events.event_defs = v


#region 开局
## 从一章开一局。生成不出图返回 null。[param kit] 是开局带的道具 id（包放棋盘，其余先放包里、放不下到地上）。
## [param p_character] 给了就按角色来（棋盘尺寸、体力上限、基线、初始包）；[param p_layout] 是开局屏摆好的棋盘
## （[method layout_of] 的产物：哪件、放哪、什么朝向），先按它摆，再发 kit
## [param p_carry_funds]：这一局开局带多少钱（2026-10-22 作者定：玩家自己从仓库带，不带就是 0）
static func start(
	p_chapter: ChapterDef, p_seed: int, p_items: ItemDatabase, p_enemies: EnemyDatabase,
	p_sets: SetDatabase = null, kit: Array[StringName] = [] as Array[StringName],
	p_buff_defs: Dictionary = {}, p_meta_buffs: Array[StringName] = [] as Array[StringName],
	p_character: CharacterDef = null, p_layout: Array = [], p_difficulty: DifficultyDef = null, p_hunter_defs: Dictionary = {},
	p_scale: StringName = &"", p_module_inputs: Dictionary = {}, p_carry_funds: int = 0,
	warehouse_items: Array[ItemInstance] = [], core_seen: Variant = null
) -> RunState:
	if p_chapter == null or p_chapter.map_source == null:
		return null
	var s := RunState.new()
	s.run_seed = p_seed
	s.run_id = ExperimentManifest.new_id("run")
	s.chapter = p_chapter
	s.build_sample = p_chapter.build_sample
	s.build_sample_version = ItemAffixes.RULES_VERSION if s.build_sample else 0
	s.items = p_items
	if p_items != null:
		p_items.set_local(p_chapter.local_items)     # HOUR-ITEM-01：这一章的特产进随机来源（别的章开局会盖掉）
		p_items.set_run_hidden([])     # 上一局藏起来的器具（KIT-01）不带进这一局：同一种子开几次都一样
	s.enemies = p_enemies
	s.sets = p_sets
	s.map_scale = p_scale
	s.module_inputs = p_module_inputs.duplicate(true)
	s._read_switches(p_module_inputs.get(SWITCH_INPUT))
	s.unopened = Pace.read(s.module_inputs.get(Pace.INPUT))     # PACE-01：要在定下图上有什么之前
	s.module_inputs.erase(Pace.INPUT)
	s.weather = StringName(String(p_module_inputs.get(Weather.INPUT, "")))
	s.link = p_module_inputs.get(LinkedTrip.INPUT, {})     # LINK-01：要在敌人、宝箱定下来之前
	s.module_inputs.erase(LinkedTrip.INPUT)
	if bool(p_module_inputs.get(Night.INPUT, false)):
		s.night = Night.fresh()
	s._read_faith_access(p_module_inputs.get(FAITH_INPUT, {}))
	s._read_guests(p_module_inputs.get(GUEST_INPUT))
	s.sides = Sides.read(p_module_inputs.get(Sides.INPUT))
	s._resolve_rules()
	if p_module_inputs.has(MapRubbing.INPUT):
		s.map = MapRubbing.build(p_module_inputs[MapRubbing.INPUT], p_chapter.map_source, p_seed)     # RUBBING-01：照拓本铺
		s.module_inputs.erase(MapRubbing.INPUT)
	else:
		s.map = p_chapter.map_source.resolve(int(p_module_inputs.get(AtlasPerks.MAP_SEED, p_seed)), p_scale)     # FACTION-04：选了第二份底图，只换图的种子
	if s.map == null:
		return null
	MendedPlaces.stamp(s, s.module_inputs.get(MendedPlaces.INPUT))     # TRACE-01：在下面装模块之前，倒计时要看
	s.module_inputs.erase(MendedPlaces.INPUT)
	RareNodes.roll(s.map, s.node_rules, p_difficulty.level if p_difficulty != null else 0, p_seed)     # 414：符文堆按难度掷名额
	ResourceNodes.unify(s.map, s.node_rules)     # 456：材料点合成「资源点」，写能搜的种类
	ItemInstance.reset_uid_counter()
	if s.pool != null:
		EnemyPlacer.fill(s.map, s.pool, p_enemies, p_items, p_chapter.difficulty, s.scale_id(), s.carry_rule, s.bag_pool,
			p_difficulty if p_chapter.profile == &"" else null)     # 360 第二批：A1 / A4 / A8 配装变好（有档案的章不吃）
		Weather.bring_herds(s, p_difficulty if p_chapter.profile == &"" else null)     # WEATHER-01：兽群过境。在首领、守卫之前，后面的照常改
		Night.bring_moths(s, p_difficulty if p_chapter.profile == &"" else null)     # NIGHT-01
		if p_chapter.id == MineCore.CHAPTER:
			MineCore.apply(s, p_difficulty)     # MAP04-C：首领由敌池二选一，这里只补入图迹象（不看见闻）
		elif p_chapter.id == FordCore.CHAPTER:
			FordCore.apply(s, p_difficulty)     # MAP05-D：同上，冰封渡口的两名首领
		elif p_chapter.id == WoodCore.CHAPTER:
			WoodCore.apply(s, p_difficulty)     # MAP06-D：同上，缠根林海的两名首领
		elif p_chapter.id == HulkCore.CHAPTER:
			HulkCore.apply(s, p_difficulty)     # MAP07-D：同上，搁浅船骸的两名首领
		elif p_chapter.id == RidgeCore.CHAPTER:
			RidgeCore.apply(s, p_difficulty)     # RIDGE-BOSS-02：同上
		if core_seen is Dictionary:
			if p_chapter.id == &"clockwork_hourglass":
				HourglassCore.apply(s, p_difficulty, core_seen)
			else:
				RuinsCore.apply(s, p_difficulty, core_seen)
		if p_chapter.profile == &"":
			DifficultyMap.upgrade_bosses(s.map, p_difficulty, p_items)     # 360 A10：首领强化版
		s.advanced_report = s.place_advanced(p_difficulty)     # 320 A4：在事件、宝箱之前，换的点只有敌人内容
		if p_chapter.profile == &"":
			DifficultyMap.place_guard(s.map, p_difficulty, s.pool, p_enemies, p_items, p_seed)     # 360 A12：守卫核心
		if p_module_inputs.has(AtlasPerks.MAP_SEED):
			var plain := p_module_inputs.duplicate()
			plain.erase(AtlasPerks.MAP_SEED)
			var uid := ItemInstance._next_uid
			var seen: Variant = (core_seen as Dictionary).duplicate(true) if core_seen is Dictionary else core_seen
			var first := start(p_chapter, p_seed, p_items, p_enemies, p_sets, [] as Array[StringName], p_buff_defs, p_meta_buffs, p_character, [], p_difficulty, p_hunter_defs, p_scale, plain, 0, [] as Array[ItemInstance], seen)
			AtlasPerks.same_boss(s, first)
			if first != null:
				first.dispose()
			ItemInstance._next_uid = uid
	EnemyPlacer.arrange_map(s.map, p_items)     # 165：预设图里没写位置的敌人道具（与相邻组）在这里摆一次、记进内容
	if s.pool != null:
		if Pace.on(s, "elite_origins"):
			EliteOrigin.roll_map(s)     # ELITE-MOD-01：点上是谁都定了、配装也摆好了再抽
		if Pace.on(s, "terrain"):
			TerrainRoll.roll_map(s)     # TERRAIN-01
	if not (p_difficulty != null and p_difficulty.no_paid_extract and p_chapter.profile == &""):
		PaidExtracts.mark(s.map, s.economy)     # 360 A5：不设付费撤离点
	if p_difficulty != null and p_chapter.profile == &"":
		DifficultyMap.trim_rests(s.map, p_difficulty.rest_keep_percent, p_seed)     # 360 A5：休息点变少
	Weather.light_altar(s)     # WEATHER-02：旧阵回光
	Sides.shape_map(s)     # DISPUTE-01：矿井最深一层的资源点
	Night.shut_shops(s)     # NIGHT-01
	Night.open_market(s)
	EventPlacer.fill(s.map, s.node_rules, s.faith_enabled)
	ChestPlacer.roll(s.map, s.node_rules.chest if s.node_rules != null else null, p_chapter.chest_skin, tempers_chests(p_chapter) and Pace.on(s, "odd_chests"), LinkedTrip.ring(s))     # 154：宝箱的稀有度与皮肤生成时就定
	s.rng = RunRNG.new(p_seed)
	# 局外 buff 在开局那一刻定下来：体力上限、开局钱按它们改（一局里的规则见 buff_context）
	s.buff_defs = p_buff_defs
	for id in p_meta_buffs:
		var def: RunBuffDef = p_buff_defs.get(id, null)
		if def != null and def.is_meta():
			s.meta_buffs.append(id)
	if p_difficulty != null:
		s.difficulty = p_difficulty
		s.difficulty_id = p_difficulty.id
		s.difficulty_rules = JSON.stringify(ResourceSnapshot.dump(p_difficulty))
	s.stamp_enemy_hp()
	s.hunter_defs = p_hunter_defs
	var vitality_max := Vitality.PLACEHOLDER_MAX
	var board_size := BOARD_SIZE
	var full_kit := kit.duplicate()
	if p_character != null:
		s.set_character(p_character)
		vitality_max = p_character.vitality_max
		board_size = p_character.board_size
		if p_layout.is_empty():
			full_kit = p_character.starting_bags + kit
	board_size += board_bonus_of(p_module_inputs)     # 432：科技加宽 / 加高背架（新列在右、新行在下）
	full_kit.append_array(supply_left(p_chapter, p_layout))     # 章节发的（序章二：一把匕首）；开局屏已经摆上棋盘的不再发（切片 v6.14 U02）
	var ctx := s.buff_context()     # 角色定了再算：技能的被动（体力上限、开局钱）也在里面（082）
	# 149：体力上限、开局钱按角色的基数乘科技的百分比再加加算；章节的体力加成在最后加
	s.vitality = Vitality.new(ctx.vitality_max_of(vitality_max) + p_chapter.vitality_bonus)
	# 2026-10-22（作者定）：开局的钱**全由玩家自己从仓库带**（[param p_carry_funds]），不再凭空发。
	# 原来那条水源（`EconomyRules.starting_balance` / `CharacterDef.starting_funds` / `starting_funds_bonus`）256 删了
	s.wallet = Wallet.new(maxi(0, p_carry_funds))
	s.board = GridInventory.new(board_size, BOARD_ID, true)
	s.board.stack_quota = BoardStack.quota_for(int((p_module_inputs.get(BOARD_INPUT, {}) as Dictionary).get("stack", 0)))
	if p_character != null:
		for inst in p_character.shape_board(s.board, p_items):     # 255：缺格与随身之物在开局屏的摆盘之前（它们不进 layout_of）
			if s.star_core.lent(inst):
				s.star_core.borrow(inst.uid)
	s.storage = ItemStash.new(STORAGE_ID, 0)
	s._bind_faith_watch()     # 信仰重构 A：新局默认不奉神（开局屏选的由 GameFlow.begin 接着奉）
	s._bind_tracker()
	place_layout(s.board, p_layout, p_items, s.storage, s)
	give_kit(s.board, full_kit, p_items, s.storage)
	# 仓库实物用独立副本试放，出发写入失败时原件的状态和坐标不受影响。
	for inst in warehouse_items:
		var copy := ItemInstance.create(inst.def, inst.rotation)
		copy.state = inst.state.duplicate(true)
		if not s.board.try_add(copy, true) and not s.storage.admit(copy):
			return null
		s.record_source(copy, "warehouse", [], inst.uid)
	if p_module_inputs.has(Sluice.INPUT) and not Sluice.apply(s.map, p_module_inputs[Sluice.INPUT]):
		return null     # SLUICE-01：点和内容都定了才改路；预览上那两条路对不上就不出发
	s.travel = MapTravel.new(s.map, ActionClock.new())
	s._start_pauses()
	s._wire_events()
	s.install_modules()     # 模块要接的东西（旅程、节点事件）都造好了才装
	if Night.chosen(s):
		Night.hand_lamp(s)     # NIGHT-01
	s._seed_owned()     # 104：带进来的不算「获得」
	# 084：章节说了「默认已经站在出生点上」（序章只有一个出生点，没什么可挑的）就直接站上去
	if not bool(s.map.layout_meta.get("two_sided", false)):
		s._trim_extracts()     # 360 A5（两头出生的图挑定出生点后在 _remark_extracts 里做）
	s._new_departure = true
	if p_chapter.auto_spawn and not s.map.entry_ids.is_empty():
		s.pick_spawn(s.map.entry_ids[0])
	return s


## 432：模块输入里科技给棋盘加的列、行（没给 = 不加；负数当 0）
static func board_bonus_of(inputs: Dictionary) -> Vector2i:
	var d: Variant = inputs.get(BOARD_INPUT, null)
	if not (d is Dictionary):
		return Vector2i.ZERO
	var raw: Variant = (d as Dictionary).get("bonus", [])
	if not (raw is Array) or (raw as Array).size() < 2:
		return Vector2i.ZERO
	return Vector2i(maxi(0, int((raw as Array)[0])), maxi(0, int((raw as Array)[1])))


## 360 A5：只剩一个半途关闭的撤离点 —— 别的撤离点变成路口（有档案的章、没开这一条不动）
func _trim_extracts() -> void:
	if difficulty == null or not difficulty.no_paid_extract or (chapter != null and chapter.profile != &""):
		return
	DifficultyMap.keep_one_extract(map)


## 站到出生点上开局。返回 false = 不是出生点，或不在挑出生点阶段
func pick_spawn(id: int) -> bool:
	if phase != Phase.PICK_SPAWN or map == null or not map.entry_ids.has(id):
		return false
	map.demote_entries(id)     # 182：没挑的入口变普通搜索点、路线只留这一条
	if bool(map.layout_meta.get("two_sided", false)):
		_remark_extracts()     # 281 §六：同侧撤离点没了，付费点与倒计时关的那个点在对侧重标
	travel.start_at(id)
	if _new_departure:
		FirstFights.settle(self, id)     # FIRST-FIGHTS-01：看见敌情之前
	MendedPlaces.settle(self)     # TRACE-01：桥从选的这个出生点附近架
	_reveal_intel()     # MOD-276：站上出生点就是落位。要在下面这些开局挂点之前：灾变前夜只挑看得见敌情的点
	if _new_departure and not SideAreas.advances(chapter):
		RoleRun.of(self).departed(self)     # AREA-01：小型区域不放主图上的那些特殊点
		_new_departure = false
	if _new_departure:
		var wagon := module(WagonModule.ID) as WagonModule
		if wagon != null:
			wagon.place()     # WAGON-01：先挑，后面的特殊点避开它
		if Pace.on(self, "caravan"):
			CaravanStop.register(self)
		if Pace.on(self, "disaster_eve"):
			DisasterEve.offer(self)
		if library_enabled and Pace.on(self, "hidden_places"):
			library = InvertedLibrary.offer(self, library_learned)
		if Pace.on(self, "supply_race"):
			race = SupplyRace.offer(self)
		HourglassStation.choose(self)
		GuardianRack.choose(self)
		ClockVentStation.choose(self)
		MagusLamp.choose(self)
		RoleRun.of(self).departed(self)     # 478
		if store_enabled:
			if Pace.on(self, "locked_store"):
				locked_store = LockedStore.offer(self)
			if Pace.on(self, "rescue_parcel"):
				RescueParcel.offer(self)     # SCENE-01
		if library_enabled and Pace.on(self, "hidden_places"):
			loft = StillLoft.offer(self, loft_learned)     # HIDDEN-02：最后挑，避开前面占了的点
			ice_road = IceRoad.offer(self, ice_road_learned)     # HIDDEN-03
			bunkhouse = Bunkhouse.offer(self, bunkhouse_learned)     # HIDDEN-04
			cloud = CloudStation.offer(self, cloud_learned)     # HIDDEN-05
		if Pace.on(self, "search_spots"):
			PuzzleSpot.place(self)     # SEARCH-01：最后换，避开前面占了的点
		if odd_shops and Pace.on(self, "odd_shops"):
			OddShop.place(self)     # SHOP-KIND-01：最后掷，避开前面占了的商店
		guardian_original = {}
		Sides.look_across(self)     # DISPUTE-01：最后看，前面占了的点已经定了
		_new_departure = false
	EventChain.settle(self)     # CHAIN-02
	_set_phase(Phase.ON_MAP, &"spawn")
	return true


## 281 §六：两头出生的图挑定出生点之后，对侧剩下的撤离点重新标付费与「倒计时过半关闭」
func _remark_extracts() -> void:
	for nid in map.node_ids():
		var n := map.get_node(nid)
		if n.type == &"extract":
			n.content.erase("fee")
			n.content.erase("closes_at")
	if difficulty == null or not difficulty.no_paid_extract or (chapter != null and chapter.profile != &""):
		PaidExtracts.mark(map, economy)
	var cd := CountdownModule.of(self)
	if cd != null and chapter != null and chapter.closing_extract:
		Weather.close_early(self, PaidExtracts.mark_closing(map, cd.limit()), cd.limit())
	_trim_extracts()


## 人在隐藏区里（停摆夹层、冰下的路、老班房）：大图上走不了，猎手也不动
func in_hideout() -> bool:
	return StillLoft.inside(self) or IceRoad.inside(self) or Bunkhouse.inside(self) or CloudStation.inside(self) or RootHouse.inside(self) or RollingHold.inside(self)


## 走一步。开着的商店 / 搜索先关掉（随时可以离开）；没拿的战利品、地上的东西都留在这个点上（3.4 / 084：离开就是清的时机）；
## 等着开打的一场没打不能走；不在图上走不了
func step_to(id: int, passing := false) -> bool:
	if phase != Phase.ON_MAP or not events.pending_battle.is_empty() or not events.pending_ransom.is_empty() or in_hideout():
		return false
	if not travel.accepts(MapNavigator.resolve_step(map, travel.current_id, id)):
		return travel.step_to(id)     # 让旅程自己拒绝、发 refused；走不成就不该清东西
	var was_visited := _leave_current(id)
	# 134：猎手的回合在进点之前（旅程的闸门 _arrival_gate 里）：够得着就先上猎手的事件屏、这个点的事挂起
	if not passing and ((not library.is_empty() and id in library.nodes) or id == race.get("target",-1)):
		library_destination = id
	station_destination = not passing and id == hourglass_station_node
	rack_destination = not passing and id == guardian_rack_node
	clock_vent_destination = not passing and id == clock_vent_node
	magus_lamp_destination = not passing and id == magus_lamp_node
	LockedStore.departing(self,locked_store,id,passing)
	var before := travel.distance
	EscapeBag.depart(self)
	LaterEvents.depart(self, id)     # LATER-01
	var ok := travel.step_to(id)
	if ok:
		star_core.travel(travel.distance - before)
		_after_move(was_visited, &"step")
	return ok


## 要离开现在这个点了（走一步 / 被事件挪走同一条路）：对账、关会话、丢待拾取、忘掉「发生过事的点」、发 [signal leaving]。
## 顺序不能动：leaving 必须在 _forget_handled 之后、真正动身之前。返回目的地 [param to_id] 走过没有
func _leave_current(to_id: int) -> bool:
	library_destination = -1
	rack_destination = false
	clock_vent_destination = false
	magus_lamp_destination = false
	station_destination = false
	settle_sign_arrival()
	_sign_arrival = -1
	SignalSmoke.put_out(self)     # EXTRACT-01：走开了，烟就作废
	reconcile_owned()     # 104：地上留下之前对账，这个点上拿到的都算获得
	_abandon_sessions()
	_forget_handled()
	leaving.emit(travel.current_id)     # 101：走开了 —— 模块自己接（保险箱关上、地上留在这个点）
	_keep_ground(travel.current_id)
	return map.has_node(to_id) and map.get_node(to_id).is_visited()


## 动完了（走到了 / 挪到了）：回到走过的点再发一次「到了」，技能走一步，发 [signal stepped]
func _after_move(was_visited: bool, reason: StringName) -> void:
	if was_visited and not travel.is_holding():
		_arrived_again(travel.current_id)
	skills.on_step()     # 冷却与躲避在猎手的回合之后减：躲 3 步就是 3 个猎手回合够不着（082）
	stepped.emit(travel.current_id, reason)     # 101：走完一步 —— 模块自己接（赐福、倒计时归零 = 行动失败）
	var bell := BellModule.of(self)
	if bell != null and bell.take_turn():
		events.waited.emit(current_node(), 0)     # BELL-01：欠着的那次等待，猎手和时效的一回合在这里补


## MOD-07：按点暂存没在工作时，地上还有实物 = 无合法归属，按原整理流程留在这个点
func _keep_ground(node_id: int) -> void:
	if storage == null or storage.item_count() == 0 or NodeStorageModule.of(self) != null:
		return
	if ground_kept == null:
		ground_kept = NodeStorageModule.new()
	ground_kept._run = self
	ground_kept._on_leaving(node_id)


## 把几件东西送到别的点的地上（HIDDEN-04 矿车）：走到那儿就回到地上
func leave_on_node(node_id: int, list: Array) -> void:
	var ns := NodeStorageModule.of(self)
	if ns == null:
		if ground_kept == null:
			ground_kept = NodeStorageModule.new()
			ground_kept._run = self
		ns = ground_kept
	ns.stow(node_id, list)


## 回到走过的点（头一回踩的在 _on_arrive 里已经发过）
func _arrived_again(id: int) -> void:
	if ground_kept != null:
		ground_kept._on_arrived(id, false)     # MOD-07：先还回遗留的实物，再交给模块（顺序同按点暂存）
	arrived.emit(id, false)
	if boss_stay == BossStay.AWAY and at_beaten_boss():
		boss_stay = BossStay.BACK
	# 作者 2026-10-12：上回选了「先回地图」的点：回来同一个事件再弹（门禁不能借走开跳过）
	if events != null and map.has_node(id) and bool(map.get_node(id).content.get("revisit_event", false)):
		map.get_node(id).content.erase("revisit_event")
		events.handle(map.get_node(id))
		return
	# 091（作者定）：商店可以回头再逛 —— 回到走过的商店点就把店再开起来；货架 / 刷新次数 / 卖掉的都记在节点内容里，刷新价不重置
	if events != null and map.has_node(id) and NodeEvents.effective_type(map.get_node(id)) == &"shop":
		events.reopen_shop(map.get_node(id))
		return
	# 404：精英打赢后留下没开的宝箱、CHEST-01 没撬的夹层 —— 回来再给看开锁画面
	if events != null and map.has_node(id) and ChestPlacer.stays(map.get_node(id)):
		events.offer_chest(map.get_node(id))


func _role_arrival(intent: MoveIntent, fresh: bool, first_visit: bool) -> void:
	EscapeBag.entered(self, intent, fresh)
	RoleRun.of(self).arrived(self, intent, fresh, first_visit)


## 134：旅程的进点闸门 —— 人已经挪到点上、步数花了、惩罚结算了，这个点的事发生之前：先过猎手的回合（出现、移动、感知、开打）。
## 有猎手够得着（开打前的事件屏排上了）就挂起这次进点，等那一场了结后 [method resume_arrival] 接着进；输给驱逐档的取消（视为没进）
func _arrival_gate(intent: MoveIntent, _first_visit: bool) -> bool:
	RoleRun.of(self).set_out(self)     # 478
	walking.emit(intent)
	if hunters == null or is_over():
		return false
	hunters.on_player_step()
	return events != null and int(events.pending.get("hunter", -1)) >= 0


## WEATHER-02 暖冬：走过的冰面断开
func _melt_ice(intent: MoveIntent, _fresh: bool, _first: bool) -> void:
	for e in Weather.melt(self, intent):
		ice_broke.emit(e.from_id, e.to_id)


## 134：有挂起的进点吗（猎手在进点之前追上了，这个点的事还没发生）
func has_pending_arrival() -> bool:
	return travel != null and travel.is_holding()


## 作者 12-05：猎手打完还有挂着没做的事吗 —— 挂起的进点，或被猎手打断的那个选项剩下的事（[member NodeEvents.held_option]）
func has_held_after_hunter() -> bool:
	return has_pending_arrival() or (events != null and not events.held_option.is_empty())


## 134：猎手那一场了结了（赢了、逃掉了、输了但是击退档）：接着进挂起的那个点 —— 这个点的事现在发生。
## 还有等着选的事件 / 等着开打的一场时不接（先处理那些）。返回接没接
func resume_arrival() -> bool:
	if not has_pending_arrival() or is_over() or phase != Phase.ON_MAP:
		return false
	if events != null and (not events.pending.is_empty() or not events.pending_battle.is_empty() or not events.pending_ransom.is_empty()):
		return false
	var first := bool(travel.held.get("first", false))
	if not travel.finish_arrival():
		return false
	if not first:
		_arrived_again(travel.current_id)
	return true


## 事件把人挪走（8-3 的传送后果）：不走边，但离开发生过事的点照样清地上、猎手照样得一个回合 —— 和走一步一样的壳，只是意图不同
func relocate(intent: MoveIntent) -> bool:
	if phase != Phase.ON_MAP or travel == null or not travel.accepts(intent):
		return false
	LockedStore.cancel(self,locked_store)
	var was_visited := _leave_current(intent.to_id)     # 101：事件把人挪走也算走开
	var ok := travel.apply(intent)     # 134：猎手的回合在闸门里，先于落地那个点的事
	if ok:
		_after_move(was_visited, &"relocate")
	return ok


## 玩家空下来了（叠层看完、会话关了）问一声猎手够不够得着；够得着就开打前的事件屏已经排上。
## Q44：原地耗时沿用移动等待的结算顺序：行动钟与侵蚀由 MapTravel.wait 结算，再给猎手一个回合并通知时效。
func wait_in_place(actions: int, reason: StringName = &"wait") -> void:
	if travel == null or travel.graph == null or actions <= 0:
		return
	travel.wait(actions, reason)
	events.waited.emit(current_node(), actions)


## 134：没有猎手要打、又有挂起的进点（猎手那一场了结了）就接着进那个点。返回有没有事发生
func poke_hunters() -> bool:
	if in_hideout():
		return false     # 隐藏区里没有猎手
	_sync_hunter_prompt()
	if hunters != null and hunters.check_engagement():
		return true
	if events != null and phase == Phase.ON_MAP and not is_over() and events.resume_held_option():
		return true     # 作者 12-05：选项耗时时被猎手追上 —— 打完接着做那个选项剩下的事（开搜索屏…）
	return resume_arrival()


## 按 id 取一个敌人池资产（猎手可以指定自己的池）
func pool_by_id(id: StringName) -> EnemyPool:
	return _rule_asset("enemy_pools", id) as EnemyPool


## 离开了就不再算「发生过事的点」：回头再路过一次不会又清一遍
func _forget_handled() -> void:
	if events != null and travel != null and events.last_handled_id == travel.current_id:
		events.last_handled_id = -1


## 原会话、战利品及猎手全部处理后，才确认这次主动到达。
func finish_library_visit() -> bool:
	if not race.is_empty() and hunters != null:
		hunters.sync_race()
	if (library.is_empty() and race.is_empty()) or phase != Phase.ON_MAP or library_destination != travel.current_id:
		return false
	if not events.pending.is_empty() or not events.pending_battle.is_empty() or not events.pending_ransom.is_empty():
		return false
	if has_held_after_hunter() or pending_loot != null or events.current_search != null or events.current_shop != null:
		return false
	var here := current_node()
	if not here.is_visited() or here.content.get("revisit_event", false):
		return false
	if not race.is_empty():
		library_destination = -1
		if here.id != race.target or not SupplyRace.claim(race):
			return false
		var crate := GridInventory.new(Vector2i(6,4),0,false)
		SupplyRace.add_to(crate, items, race)
		if hunters != null:
			hunters.sync_race()
		_offer_loot(crate)
		return true
	InvertedLibrary.settle(library, here.id)
	library_destination = -1
	var item := InvertedLibrary.reward(library)
	if item.is_empty():
		return false
	var box := GridInventory.new(Vector2i(6, 4), 0, false)
	if not box.try_add(ItemInstance.create(items.get_def(StringName(item)), 0), true):
		return false
	library.stage = 4
	_offer_loot(box)
	SidePick.offer(self, &"library")
	return true


func settle_sign_arrival() -> void:
	if sign_node < 0 or _sign_arrival < 0 or sign_done >= 0 or not map.has_node(_sign_arrival):
		return
	var n := map.get_node(_sign_arrival)
	if n.is_visited() and n.id == travel.current_id and not travel.is_holding() and n.id not in map.entry_ids and n.type not in [&"core", &"extract"]:
		sign_done = n.id
		_sign_arrival = -1


## 打赢了要交出去的尸体：偷过的去掉偷走的（P07-L1-17）；委托的猎获证明、专精认得的兽材跟着放进来（GUILD-01）
func _won_corpse(node: MapNode, corpse: GridInventory) -> GridInventory:
	var out := P07TheftSettlement.won_corpse(self, node, corpse)
	var comm := CommissionModule.of(self)
	if comm != null:
		comm.add_proof(node, out)
	var spec := SpecialtyModule.of(self)
	if spec != null and not spec.paused and spec.effect() != null:
		spec.effect().on_loot(spec, node, out)
	var guild := GuildModule.of(self)
	if guild != null:
		guild.on_loot(node, out)     # GUILD-02：完整剥取
	if hunters != null:
		hunters.on_loot(out)     # HUNTER-04
	return out


## 头一回踩上一个点：先发「到了」（按点暂存的东西回到地上），再结等着的合成（产物放不下就到地上），
## 再让那个点的事发生 —— 顺序不能反，不然合成的产物没地方去、事件给的东西看不见
func _on_arrive(node: MapNode) -> void:
	if node != null:
		RoleRun.of(self).node_opened(self, node)     # 478
	if sign_node >= 0 and sign_done < 0 and node != null and node.id not in map.entry_ids and node.type not in [&"core", &"extract"]:
		_sign_arrival = node.id
	if node != null:
		arrived.emit(node.id, true)     # 按点暂存先还回来，再合成（模块按清单顺序接线）—— 顺序不能反
	events.handle(node)


## 084：没拿完的战利品（尸体 / 搜索收获）留在这个点上 —— 收起战利品屏不算丢。
## 159（作者定）：走了也不丢 —— 倒到这个点的地上（和地上原来的东西一样跟着点走，回来再拿）；包先倒空、再放空包。
## [param skip] 里的 uid 不落（走开时开着的搜索里没亮过的：算没搜到）
func _drop_pending_loot(skip: Dictionary = {}) -> void:
	if pending_loot == null:
		return
	var loot := pending_loot
	for inst in _bags_last(loot):
		loot.remove(inst.uid)
		if not skip.has(inst.uid):
			storage.admit(inst)
	pending_loot = null
	RoleRun.of(self).loot_closed(self)     # 478
	loot_cleared.emit()


## 容器里的道具，包排最后（先倒空、再放空包）
static func _bags_last(src: ItemContainer) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var bags: Array[ItemInstance] = []
	for it in src.items():
		var inst := it as ItemInstance
		(bags if inst.def != null and inst.def.is_bag else out).append(inst)
	out.append_array(bags)
	return out


## 走开、撤离、失败都先做这两件：开着的会话关掉、没拿的战利品落到地上（159：原来是丢掉）
func _abandon_sessions() -> void:
	var unseen := _unseen_search_haul()     # 关会话之前记：关的时候收获箱整箱交出去、都记成见过
	close_sessions()
	_drop_pending_loot(unseen)


## 作者 2026-10-16（关搜索屏时左边的道具直接掉到地上；离开点不该再弹提醒）：搜索收获箱 [param haul] 里亮过的倒到这个点的地上
## （包最后放，同 [method _drop_pending_loot]）；没亮过的留在箱里 —— 还开着的会话下次再搜接着揭示，会话收了就算没搜到。
## 没接 [member loot_seen] = 都算亮过。返回倒了几件
func drop_seen_haul(haul: GridInventory, all_seen := false) -> int:
	if haul == null or storage == null:
		return 0
	var n := 0
	for inst in _bags_last(haul):
		if not all_seen and loot_seen.is_valid() and not bool(loot_seen.call(inst.uid)):
			continue
		haul.remove(inst.uid)
		storage.admit(inst)
		n += 1
	return n


## 159：开着的搜索收获箱里还没亮过的 uid（没接 [member loot_seen] = 都算亮过）
func _unseen_search_haul() -> Dictionary:
	var out := {}
	var session: SearchSession = events.current_search if events != null else null
	if session == null or not session.active or not loot_seen.is_valid():
		return out
	for it in session.haul_box.items():
		var uid := (it as ItemInstance).uid
		if not bool(loot_seen.call(uid)):
			out[uid] = true
	return out


## 离开正在搜的点 / 正在逛的店
func close_sessions() -> void:
	if events == null:
		return
	if events.current_search != null:
		events.current_search.leave()
	if events.current_shop != null:
		events.current_shop.leave()


func current_node() -> MapNode:
	return map.get_node(travel.current_id) if map != null and travel != null and travel.current_id >= 0 else null


## 在撤离点上撤离：付费的先付钱（付不起 false）。撤离结算（背出去的东西算价值、进 meta）是 M6 的事
func try_extract() -> bool:
	var node := current_node()
	if phase != Phase.ON_MAP or node == null or NodeEvents.effective_type(node) != &"extract":
		return false
	var cd := CountdownModule.of(self)
	if cd != null and cd.extract_closed(node):
		return false     # 092：倒计时过半关掉的撤离点
	if hooks.extract_out_of_reach(node):
		return false     # MAP07-A：船往右歪，绳梯够不着
	if hooks.moving_leave():
		return false     # AREA-02：先结账
	if SidePick.holds_home(self):
		return false     # AREA-EVEN-01：先挑一件
	if not events.pay_extract_fee(node):
		return false
	_abandon_sessions()
	_set_phase(Phase.EXTRACTED, &"extract")
	return true


## 087（作者定）：BOSS 倒下之后直接撤离结算 —— 不看站在哪、不付费。没打倒 BOSS / 已经结束返回 false
func extract_after_boss() -> bool:
	if not boss_way_out() or is_over():
		return false
	_abandon_sessions()
	_set_phase(Phase.EXTRACTED, &"negotiated" if core_negotiated and not boss_cleared else &"boss")
	return true


## 现在能不能从首领那儿撤离：打赢了、没搬着大件，留在图上的得先走回去
func boss_way_out() -> bool:
	return (boss_cleared or core_negotiated) and not TrophyModule.hauling(self) \
			and (boss_stay == BossStay.ASK or boss_stay == BossStay.BACK and at_beaten_boss())


func at_beaten_boss() -> bool:
	var here := current_node()
	return here != null and here.type == &"core" and here.is_visited() and not travel.is_holding()


## 能不能选「暂不撤离」。谈判过关、教程、演练、小型区域照旧直接撤离
func can_stay_after_boss() -> bool:
	return boss_cleared and not core_negotiated and boss_way_out() and phase == Phase.ON_MAP and chapter != null and not Feats.is_tutorial(chapter) \
			and not SideAreas.is_side(chapter) and not module_inputs.has(Mod06Run.INPUT)


func stay_after_boss() -> bool:
	if not can_stay_after_boss():
		return false
	boss_stay = BossStay.AWAY
	open_way_down()
	return true


## 雷鸣山径：上来的路都能往下走了，不然困在山顶
func open_way_down() -> void:
	if not HunterSystem.has_one_way_roads(map):
		return
	for e: MapEdge in map.edges:
		e.directed = false
	if hunters != null:
		hunters.setup(self, hunters.config, hunters.defs)     # 路变了，距离重算


## ESCAPE-BAG-01：扔掉逃生袋直接离章 —— 人不在撤离点上，付 [param exit_id] 那个撤离点的原价，照撤离结算。付不起 / 已经关了返回 false
func leave_by_bag(exit_id: int) -> bool:
	var node := map.get_node(exit_id) if map != null and map.has_node(exit_id) else null
	if phase != Phase.ON_MAP or not OneWayExits._usable_extract(self, node) or hooks.extract_out_of_reach(node):
		return false
	var fee := PaidExtracts.fee_of(node)
	if fee > 0 and not wallet.spend(fee, &"extract"):
		return false
	_abandon_sessions()
	_set_phase(Phase.EXTRACTED, &"extract")
	return true


## EXTRACT-01、WAGON-01：坐货车、等到信号烟 —— 人不在撤离点上，不收钱，照撤离结算。[param why] 进结算与战绩
func leave_early(why: StringName) -> bool:
	if phase != Phase.ON_MAP or (why == SideAreaDef.HOME and SidePick.holds_home(self)):
		return false
	_abandon_sessions()
	_set_phase(Phase.EXTRACTED, why)
	return true


## 281 寂灭的路（三）：神坛献祭、魔法之神的残余意识说完 —— 不看站在哪、不付费，当场撤离结算（结算屏第二页放黑洞）。已经结束返回 false
func extract_by_jimie() -> bool:
	if is_over():
		return false
	_abandon_sessions()
	_set_phase(Phase.EXTRACTED, JimiePath.REASON)
	return true


## **只给演示与测试用**（101 第 6 刀；原来是 `tools/demo_fill.gd` 的前身在导演里直接写 `phase` 与 `end_reason`）：
## 不看站在哪、不付费、不结算撤离点，直接把这一局记成撤离成功。正式游戏走 [method try_extract] / [method extract_after_boss]。
## 已经结束返回 false
func force_extract() -> bool:
	if is_over():
		return false
	_abandon_sessions()
	_set_phase(Phase.EXTRACTED, &"extract")
	return true


## 行动失败（101）：这一局当场结束 —— 开着的会话关掉、没拿的战利品丢掉、排着的事清掉，阶段进战败。
## 模块用它（倒计时归零就是这么失败的）；[param reason] 进结算与战绩。返回这次有没有真的失败
func fail(reason: StringName) -> bool:
	if is_over():
		return false
	_abandon_sessions()
	if events != null:
		events.pending_battle = {}
		events.pending = {}
		events.pending_ransom = {}
		events.held_option = {}
	_set_phase(Phase.DEFEATED, reason)
	return true


func is_over() -> bool:
	return phase == Phase.DEFEATED or phase == Phase.EXTRACTED
#endregion


#region buff
## 现在激活的 buff 定义：局外的 + 一局里的
func active_buff_defs() -> Array:
	var out: Array = []
	for id in meta_buffs:
		var def: RunBuffDef = buff_defs.get(id, null)
		if def != null:
			out.append(def)
	var buff := BuffModule.of(self)     # 101：一局里拿到的 buff 在模块里
	if buff != null:
		out.append_array(buff.defs())
	var lv := LevelModule.of(self)     # 372：升级拿的牌（一张一份）
	if lv != null:
		out.append_array(lv.defs())
	return out


## 一局的规则被 buff 改成了什么样（每次算，便宜）
func buff_context() -> RunContext:
	var ctx := RunBuffs.context(active_buff_defs())
	# 进阶难度的数值修饰、角色的被动技能走同一条路（069 / 072）
	if difficulty != null:
		for e in difficulty.run_effects():
			e.modify(ctx)
	if character != null:
		for e in character.run_effects():
			e.modify(ctx)
	var meal := MealModule.of(self)     # 355：灰灯食堂的那一锅（饱腹没了就不加）
	if meal != null:
		meal.modify(ctx)
	var food := FoodModule.of(self)     # DISH-01：地方菜的负重、眼力、休息
	if food != null:
		food.modify(ctx)
	RoleRun.of(self).modify(self, ctx)     # 478
	Weather.modify(self, ctx)     # WEATHER-01
	ctx.rest_bonus += UndeliveredLetter.rest_bonus(self)     # CHAIN-02
	Sides.modify(self, ctx)     # DISPUTE-01
	GateCallers.modify(self, ctx)     # GATE-01
	Night.modify(self, ctx)     # NIGHT-01
	return ctx


func _read_switches(raw: Variant) -> void:
	mod07 = Mod07Config.from(raw)
	mod08 = Mod08ItemKeys.snapshot(raw, {"modules": raw})
	mod09 = Mod09Config.from(raw)
	if raw is Dictionary:
		for key in raw:
			if (key is String or key is StringName) and not String(key).is_empty():
				_switches[String(key)] = raw[key] is bool and raw[key]


func _clock_total() -> int:
	return travel.clock.total if travel != null and travel.clock != null else 0


func _start_pauses() -> void:
	for key in _switches:
		if not _switches[key]:
			_paused[key] = _clock_total()


## 用于恢复时区分物品原本发生的变化和暂停期间的变化。
func resuming_module(mid: StringName) -> bool:
	return _resuming.has(String(mid))


func module_paused(mid: StringName) -> bool:
	return _paused.has(String(mid))


## MOD-10：这一趟某个物品构筑键（items.*）开没开；没登记的键沿用原基线（开）
func item_on(key: String) -> bool:
	return Mod08ItemKeys.on(mod08, key)


## MOD-10：这一趟某个进度与辅助键（progress.* / assist.*）开没开
func progress_on(key: StringName) -> bool:
	return mod09.on(key)


## MOD-10：普通经验（战斗、走深、祷告、事件）能不能加；信仰与祭品经验不归 progress.xp
func xp_allowed(source: StringName) -> bool:
	return progress_on(Mod09Keys.XP) or not [&"battle", &"depth", &"prayer", &"event"].has(source)


## 各机制用自己的有效行动点。共享时钟照走，连续存退也只扣一次暂停时长。
func module_actions(mid: StringName, total: int) -> int:
	var key := String(mid)
	return maxi(0, int(_paused.get(key, total)) - int(_skipped.get(key, 0)))


func _saved_skips() -> Dictionary:
	var out := _skipped.duplicate()
	for key in _paused:
		out[key] = _clock_total() - module_actions(key, _clock_total())
	return out


func module_status(mid: StringName) -> Dictionary:
	var configured: bool = _switches.get(String(mid), true)
	var installed := _installed_ids.has(mid)
	var reason := ""
	if not installed:
		reason = "not_installed" if configured else "disabled"
	elif module_paused(mid):
		reason = "paused"
	return {"configured": configured, "enabled": reason.is_empty(), "reason": reason,
		"can_pause": installed}


## false 暂停，true 原位恢复。未装过的模块只能从当前章节或难度清单首次启用。
## Pause with false or resume with true. Only the current roster can supply a missing module.
func set_module_enabled(mid: StringName, enabled: bool) -> bool:
	var key := String(mid)
	if mid == &"":
		return false
	var installed := _installed_ids.has(mid)
	var candidate: RunModule
	if not installed:
		candidate = _candidate(mid)
		if candidate == null:
			return false
	if enabled == (not module_paused(mid)) and (installed or not enabled):
		return true
	_switches[key] = enabled
	if enabled:
		if module_paused(mid):
			_skipped[key] = _clock_total() - module_actions(mid, _clock_total())
			_paused.erase(key)
		if not installed:
			install_module(candidate)
	elif not module_paused(mid):
		_paused[key] = _clock_total()
	var m := modules.get(mid) as RunModule
	if m != null and installed:
		m.paused = not enabled
		m.pause_changed()
	if mid == &"hunters":
		_sync_hunter_prompt()
	if travel != null:
		refresh_encumbrance()
	module_enabled_changed.emit(mid, enabled)
	return true


## 暂停时让出公共事件槽，进点或事件余下的动作由 poke_hunters 正常接续。
## 离开原地点后按实际距离重新检测遭遇，不能从旧地点强行拉回战斗。
func _sync_hunter_prompt() -> void:
	if events == null or travel == null:
		return
	if module_paused(&"hunters"):
		if events.pending.has("hunter"):
			_held_hunter = events.pending
			events.pending = {}
	elif not _held_hunter.is_empty() and events.pending.is_empty() and hunters != null:
		if int(_held_hunter.get("node", -1)) == travel.current_id:
			events.pending = _held_hunter
		_held_hunter = {}


func _candidate(mid: StringName) -> RunModule:
	if chapter == null:
		return null
	var body: Array = chapter.modules if not chapter.modules.is_empty() else RunModules.standard({}, mid)
	for m in body:
		if m != null and m.switch_id() == mid:
			return m
	if difficulty != null:
		for m in difficulty.mechanics:
			if m != null and m.switch_id() == mid:
				return m
	return null


## 101 第 0 刀：把这一局的模块接进来（开局与读档各一次；模块必须幂等）。三层叠加：
## 章节列的本体功能（没列就是 [method RunModules.standard]）+ 难度列的机制（069）+ 跑起来之后临时加的。
## 本类不认识任何具体模块，顺序就是清单顺序
func install_modules() -> void:
	# 旧模块即使暂停也要还原容器和实例号，首次关闭的模块不发开局物资。
	var filters := _switches.duplicate()
	for key in modules_saved:
		filters.erase(key)
	var body: Array = chapter.modules if chapter != null and not chapter.modules.is_empty() else RunModules.standard(filters)
	for m in body:
		install_module(m as RunModule)
	RoleRun.of(self).installed(self)     # 478
	if chapter != null and chapter.chill_rule != null:
		install_module(ChillModule.make(Weather.chill_rule(self, chapter.chill_rule)))     # MAP05-B：写了寒意规则的章节才有
		HandWarmer.attach(self)     # MAP05-E：手炉自动添火
	if chapter != null and chapter.root_rule != null:
		install_module(RootModule.make(Weather.root_rule(self, chapter.root_rule)))     # MAP06-B：写了根须规则的章节才有
	if board != null:
		board.stack_shut = chapter != null and chapter.hull_rule != null     # STACK-01：会歪的船上不能新叠
	if chapter != null and chapter.hull_rule != null:
		install_module(HullModule.make(chapter.hull_rule))     # MAP07-A：写了船身规则的章节才有
	if chapter != null and chapter.wagon_rule != null:
		install_module(WagonModule.make(chapter.wagon_rule))     # WAGON-01
	if chapter != null and chapter.lantern_rule != null:
		install_module(LanternModule.make(chapter.lantern_rule))     # AREA-01
	if chapter != null and chapter.moving_rule != null:
		install_module(MovingModule.make(chapter.moving_rule))     # AREA-02
	if chapter != null and chapter.well_rule != null:
		install_module(WellModule.make(chapter.well_rule))     # AREA-03
	if chapter != null and chapter.bee_rule != null:
		install_module(BeeModule.make(chapter.bee_rule))     # AREA-04
	if SideAreas.is_side(chapter):
		install_module(SideAreaModule.new())     # AREA-01：排在摊子后面，遇敌先掷完才看钟
	if SpecialtyModule.wanted(self):
		install_module(SpecialtyModule.new())     # FACTION-01：带了阵营专精才装
	if ShelfModule.wanted(self):
		install_module(ShelfModule.new())     # FACTION-04：公灶里有饭才装
	if RoadSketchModule.wanted(self):
		install_module(RoadSketchModule.new())     # FACTION-04：地图协会 75 声望才装
	if RouteQuoteModule.wanted(self):
		install_module(RouteQuoteModule.new())     # ENVOY-01：边境使团 50 声望才装
	if WaymarkModule.wanted(self):
		install_module(WaymarkModule.new())     # TECH-LAB-01：研究了路标拓印才装
	if StaggerModule.wanted(self):
		install_module(StaggerModule.new())     # STAGGER-01：研究了错峰装填才装
	if KnackModule.wanted(self):
		install_module(KnackModule.new())     # TECH-NEW-01：研究了预演、活结、换柄才装
	if AdvanceOrderModule.wanted(self):
		install_module(AdvanceOrderModule.new())     # ENVOY-02：边境使团 75 声望才装
	if BellModule.wanted(self):
		install_module(BellModule.new())     # BELL-01：魔法师协会 75 声望才装
	if JointModule.wanted(self):
		install_module(JointModule.new())     # JOINT-02：选了联合服务才装
	if GuildModule.wanted(self):
		install_module(GuildModule.new())     # GUILD-02：北境猎盟 50 声望才装
	if CargoModule.wanted(self):
		install_module(CargoModule.new())     # CARGO-01：带了难带的货才装
	if difficulty != null:
		for m in difficulty.mechanics:
			install_module(m as RunModule)
	if RuleRunModule.wanted(self):
		install_module(RuleRunModule.new())     # RULE-RUN-01：立了规矩才装
	if TrophyModule.wanted(self):
		install_module(TrophyModule.new())     # TROPHY-01：打赢首领、见过大件以后才有
	if TechModeModule.wanted(self):
		install_module(TechModeModule.new())     # TECH-TREE-02：科技换了选法才装；听风要猎手先装好
	_sync_hunter_prompt()
	if travel != null and _intel_at != travel.current_id:
		_reveal_intel()     # MOD-276：读回的档没记过脚下这一圈（旧档、旧代码到站没查询就存了）按脚下补；开局还没站上出生点不动
	var stored := NodeStorageModule.of(self)
	var kept: Array = []
	if stored != null:
		for contents in stored.nodes.values():
			kept.append_array(contents)
	backfill_issued(kept)     # QA-Entrust-Gift 退回：模块装好后托付格子、寄存点里的旧配发本体也补认


## 装一个模块：有存档就先交给它，再让它自己接进这一局。重复 id 不覆盖（幂等，读档会再调一遍）。返回装没装
func install_module(m: RunModule) -> bool:
	if m == null:
		return false
	var key := m.switch_id()
	if module_paused(key):
		if _installed_ids.has(key):
			return false
		var saved_state := modules_saved.has(String(key))
		if key == &"hunters":
			saved_state = not hunters_saved.is_empty()
		elif key == &"erosion":
			saved_state = not erosion_saved.is_empty()
		if not saved_state:
			return false
	var mid := m.id()
	if mid != &"":
		if modules.has(mid):
			modules[mid].install(self)     # 已经装过：再 install 一次（幂等），不换对象
			return false
		# 章节资源可被多局复用，运行时状态不能跨局共用。
		if m._used:
			m = m.duplicate(true) as RunModule
		m._used = true
		m.paused = module_paused(mid)
		var saved: Variant = modules_saved.get(String(mid), null)
		if saved is Dictionary:
			m.restore(saved as Dictionary)
		modules[mid] = m
	m.install(self)
	if key != &"":
		_installed_ids[key] = true
	return true


## 这一局装着的某个模块（没装返回 null）
func module(mid: StringName) -> RunModule:
	return null if _paused.has(String(mid)) else modules.get(mid, null)


## 外面给某个模块的运行时输入（没有就是空字典）
func module_input(mid: StringName) -> Dictionary:
	var d: Variant = module_inputs.get(mid, null)
	return d as Dictionary if d is Dictionary else {}


func _read_guests(raw: Variant) -> void:
	guests.clear()
	if raw is Array:
		for id in raw:
			guests.append(StringName(String(id)))


## EVENT-MORE-02：事件动一方的声望，当场写进局外的账。同一方这一局加过（减过）就不再加（减）；返回真的动了多少
func move_rep(faction: StringName, amount: int) -> int:
	var key := "%s:%s" % [faction, "+" if amount > 0 else "-"]
	if amount == 0 or rep_moves.has(key):
		return 0
	var got := Commissions.move_rep(events.meta, faction, amount, items)
	if got != 0:
		rep_moves[key] = got
	return got


## 激活的 buff 里有没有带这个标记的（事件选项的条件查它）
func has_buff_tag(tag: StringName) -> bool:
	return RunBuffs.has_tag(active_buff_defs(), tag)


#endregion


#region 背包与战利品
## 开战那一刻编译玩家（4.2 是纯函数；套装的战斗侧效果从 tracker 取，buff 的并进去；
## 082：技能的基线加成盖到基线上，信力的阶传给编译器解锁信仰道具的功能）
func compile_player(preview := false) -> CombatantSpec:
	return _compile_player(preview, false)


## RIDGE-BOSS-02：母鹫第一次会抓走哪一件的名字（没得抓 = 空）
func snatch_aim() -> String:
	var item := FeatherSnatch.target_of(battle_board())
	return Names.of_item(item) if item != null else ""


## 抓走它之后别的东西差多少（[method FeatherSnatch.plan]；编译都走只读那条，不动这一局）
func snatch_plan() -> Dictionary:
	return FeatherSnatch.plan(battle_board(), func(away: int) -> CombatantSpec: return _compile_player(true, false, away))


## RUINS-BOSS-03：编目的人每登记一类，别的东西少得多少加成
func catalog_plan() -> Array[Dictionary]:
	return BagCatalog.plan(battle_board(), func(away: int) -> CombatantSpec: return _compile_player(true, false, away))


## ELITE-01：这一场照哪份敌人内容打 —— 仿剑客拿到写着「学了哪把」的副本，别的敌人原样
func fought_content(content: Dictionary) -> Dictionary:
	if String(content.get("enemy", "")) == String(IceTwin.ENEMY):     # FORD-BOSS-03：照着此刻的背包翻一面
		return IceTwin.learn(content, battle_board())
	return TollKeeper.charge(MimicWeapon.learn(content, battle_board(), FaithTags.tag_of(active_faith_id())), wallet.balance)     # ELITE-02：收路钱的按现钱算护甲


## MAP07-A：编译期间按滑过以后的摆法读背包（[method battle_board]），编译完换回原来那块。没有船身的章节两块是同一块
func _compile_player(preview: bool, star_commit: bool, away := 0) -> CombatantSpec:
	var home := board
	board = battle_board()
	_board_is_slid = true
	_home_board = home
	var spec := _compile_on_board(preview, star_commit, away)
	_board_is_slid = false
	_home_board = null
	board = home
	return spec


## MAP07-A：这一刻开战时用的摆法 —— 船歪着时东西滑到低的一边（[BoardSlide]），战前敌情、战前准备和开战都问它。
## [param low] 不给 = 现在的船身；给了 = 看那一种（−1 左倾、0 放平、1 右倾）。船不会歪的章节就是背包本身。只读
func battle_board(low: int = NOW) -> GridInventory:
	if _board_is_slid:
		return board
	var hull := HullModule.of(self)
	var there := KnackModule.fight_board(self, board)     # TECH-NEW-01【活结】：先放地上的那件不在这一场里
	if hull == null:
		return there
	return BoardSlide.board_of(there, hull.low() if low == NOW else low, hull.rule.slide_limit)


## TECH-NEW-01：开战那一刻称包，先放地上的那件不算
func fight_load_level() -> int:
	return int(on_fight_board(battle_load_level))


## STAR-LINES-02：这一场负重实际按第几档算（星轨【压舱】会低一档）
func battle_load_level() -> int:
	return StarRoad.fight_level(self, encumbrance_level())


## 照这一场的背包（不含先放地上的那件）问一句只读的话
func on_fight_board(ask: Callable) -> Variant:
	var home := board
	board = KnackModule.fight_board(self, board)
	var out: Variant = ask.call()
	board = home
	return out


const NOW := 9
var _board_is_slid := false
var _home_board: GridInventory = null


func _compile_on_board(preview: bool, star_commit: bool, away := 0) -> CombatantSpec:
	var active := active_buff_defs()
	var sets_on := item_on(Mod08ItemKeys.SETS)     # MOD-10：套装关 = 不给套装修饰与规则（套装统计照旧）
	# 三元式里的 [] as Array[T] 只给空表定型，整个式子仍是无类型 Array：关套装 / 无 tracker 时赋值报错（QA-Entrust-Coverage#qa-2050）
	var mods: Array[StatModifier] = []
	var rules: Array[AbilityRule] = []
	if tracker != null and sets_on:
		mods.append_array(tracker.combat_mods())
		rules.append_array(tracker.combat_rules())
	mods.append_array(RunBuffs.combat_mods(active))
	rules.append_array(RunBuffs.combat_rules(active))
	if character != null:
		rules.append_array(character.combat_rules())     # 136：角色技能的战斗规则（布鲁图斯「坚韧」）
	var baseline := effective_baseline()
	var input := CompileInput.of(baseline, mods, rules)
	# 129：负重减益（急速给每件参战道具，耐力回复 / 上限按基线折成真值给基线；不碰伤害）
	var scale_on := encumbrance != null and RuleBreakers.active(board, RuleBreakers.SCALE) != null
	if encumbrance != null:
		var enc := encumbrance.combat_mods(battle_load_level(), baseline)
		if scale_on:     # UNIQUE-01【逆秤】
			enc["baseline"] = RuleBreakers.keep_regen(enc["baseline"])
		if light_regen() > 0:     # TRAVEL-LIGHT-01：没过负重线
			var light := StatModifier.new()
			light.stat = BattleStats.REGEN_STAMINA
			light.amount = baseline.value_of(light.stat, BattleStats.default_value(light.stat)) * light_regen() / 100.0
			(enc["baseline"] as Array[StatModifier]).append(light)
		input.mods.append_array(enc["items"])
		input.baseline_mods.append_array(enc["baseline"])
	# 105：按件随机挑选的种子。一局之内只随步数变，所以拖动预估挑的和真打挑的是同一批
	input.seed = hash("%d:compile:%d" % [run_seed, travel.clock.total if travel != null and travel.clock != null else 0])
	var ctx := buff_context()
	input.scoped.append_array(ctx.scoped)     # 256：一局被动的按件修饰（操练：武器耐力消耗 −20%）
	var pack_armor := PackRules.armor(board, wallet.balance if wallet != null else 0)     # BAG-PACK-01：百纳袋、贪婪之囊
	if pack_armor > 0:
		input.baseline_mods.append(StatModifier.make(BattleStats.MAX_ARMOR, StatModifier.Mode.ADD, float(pack_armor)))
	var boot_armor := BootsRun.armor(self)     # GLOVE-01 钉靴
	if boot_armor > 0:
		input.baseline_mods.append(StatModifier.make(BattleStats.MAX_ARMOR, StatModifier.Mode.ADD, float(boot_armor)))
	CursedRun.sync_heart(self)     # CURSE-01
	CursedRun.feed_weapons(self, input)
	if int(fair.get("sugar", 0)) > 0:     # FAIR-01：卖糖的
		input.baseline_mods.append(StatModifier.make(BattleStats.MAX_STAMINA, StatModifier.Mode.ADD, float(CampFair.SUGAR_STAMINA)))
	var warmth := GateCallers.warmth(self)     # GATE-01：唱曲的住了一晚
	if warmth > 0:
		input.baseline_mods.append(StatModifier.make(BattleStats.MAX_STAMINA, StatModifier.Mode.ADD, float(warmth)))
	var altar := AltarModule.of(self)     # 093：信仰级效果往编译器的入参里放东西（顺序 = 文件里的顺序）
	if altar != null:
		var bonus := altar.axes()     # 祈祷攒的轴层数（105）
		for axis in bonus:
			input.shift_axis(axis, int(bonus[axis]))
		for p in altar.perks():
			(p as FaithPerk).compile_into(input, board, self)
	var food := FoodModule.of(self)     # 458：食物吃了才给属性（带在包里不算），每份饱食加到基线上
	if food != null:
		input.skip_tags.append(FoodModule.TAG)
		food.compile_into(input)
	var garden := GardenModule.of(self)
	if garden != null:
		garden.compile_into(input)     # GARDENER-02：野炊料理、林海
	# 作者 12-12：水果的回血统一成 buff 层数 —— 固定值 = 【回春】（生命回复轴，每层每秒 +1），百分比 = 【再生】（每层每秒恢复生命上限的 1%）。
	# 那顿饭和生吃的水果先相加再取整
	var fruit_hp := Vector2.ZERO
	var meal := MealModule.of(self)
	if meal != null:
		fruit_hp += meal.regen_hp()
		if meal.armor_pct() > 0.0:     # MEAL-WORTH-01
			input.mods.append(StatModifier.make(BattleStats.MAX_ARMOR, StatModifier.Mode.MULT, meal.armor_pct()))
	if food != null:
		fruit_hp += food.regen_hp()
	if roundi(fruit_hp.x) > 0:
		input.shift_axis(StatAxes.REGEN_HP, roundi(fruit_hp.x))
	if roundi(fruit_hp.y) > 0:
		input.shift_axis(StatAxes.REGEN_HP_PCT, roundi(fruit_hp.y))
	var chill := ChillModule.of(self)
	if chill != null:
		chill.apply(input)     # MAP05-B：寒意每级开战带几层【寒冷】
	if HullModule.of(self) != null and _home_board != null:
		HullModule.compile_into(input, _home_board, board)     # MAP07-E：系缆棒
	var roots := RootModule.of(self)
	if roots != null:
		roots.compile_into(input)     # MAP06-B：挨着武器的根须拖慢它
	TrophyModule.compile_into(input, self)     # TROPHY-01：挨着雷打过的砧的金属
	input.taken_by_type = RainSnow.taken(Weather.now(self))     # RAIN-SNOW-02：对手那份在 [method FoePrepare.apply]
	OrganTraits.apply(input, self)     # 395：吃下的器官（蛮神直接吃的 + 那顿饭里的）
	input.faith = FaithTags.tag_of(active_faith_id())     # 信仰重构 A：有效信仰显式进编译输入
	star_core.compile_run(input, self, star_commit)
	input.adjacency_without = away     # RIDGE-BOSS-02
	if events != null:
		input.terrain = events.terrain_now()     # TERRAIN-01
	if P07EarthTrial.active(self):     # P07-1E：本趟接受了「分担防护」试用
		input.earth_share = P07EarthTrial.shared_grants
	# MOD-10：词条、独行、阶段加成任一关 = 编译一块克隆棋盘拿掉那层（原实例与扎根不动）
	var spec := BattleCompiler.compile(Mod08ItemHost.view_board(board, mod08) if board != null else board, input)
	if scale_on and RuleBreakers.heavy_pct(carry_weight(), carry_capacity()) > 0:
		spec.breakers[RuleBreakers.HEAVY] = RuleBreakers.heavy_pct(carry_weight(), carry_capacity())
	if active_faith_id() == &"skill":
		SkillMomentumPerk.graft_fist(self, spec, input, preview)     # 396 技巧之神【徒手大师】：没有武器就有【拳头】
		SkillHundredPerk.graft(self, spec)     # SKILL-HUNDRED-01【百器成招】：包里的东西轮流出招
	ItemChangeRun.read_books(self, spec)     # TRANSFORM-01
	CursedRun.finish(self, spec)     # CURSE-01
	spec.amps.append_array(ctx.amps)     # 478：牌、科技给的独立伤害加成
	RoleRun.of(self).compile(self, spec)     # 478
	star_core.put_lines(self, spec)     # STAR-LINES-01
	if not preview:
		P07SkillYieldRun.attach_armed(self, spec)     # P07-L1-12：开战锁定的「让手」放上这一方（只在真打；预览、估算不放）
	spec.passives = BattlePassives.of(self, input)     # 103：常驻加成也进 buff 栏（编译带的轴层数一起）
	StarLinesFill.finish(self, spec)
	P07MarcusGuardRun.attach(self, spec)     # P07-L1-20：马库斯协防（盾组与独立来源取高；预览与真打同一条）
	return spec


## 信仰重构 D（交接方案 §3.2）：打完生命低于上限这么多（%）算「低血打赢」，战斗账 `mechanic.low_hp_won`
const LOW_HP_WON_PERCENT := 35

## 093：一场战斗的账（喂给信力的行为）：{won, node_type, dealt: {类型: 量}, taken: {类型: 量}, healed, fired_total, fired_items: [{id, tags, cells, count}]}。
## 量是浮点（定点换回来）。dealt = 敌方受的伤（不管谁打的，反射也算）；taken = 我方受的；healed = 我方战斗内回的血；
## fired = 我方道具**真的出手**的次数（因耐力 / 资源不足跳过的那次不发 ITEM_FIRED，自然不算）
static func battle_summary(result: BattleResult, won: bool, p_board: GridInventory, node_type: StringName = &"") -> Dictionary:
	var out := {"won": won, "node_type": String(node_type), "dealt": {}, "taken": {}, "healed": 0.0, "fired_total": 0, "fired_items": [], "mechanic": {}}
	if result == null:
		return out
	var fired := {}
	var hp_last: Array = []     # 信仰重构 D：本方最后一次生命变化之后的 [当前, 上限]（低血打赢）
	for ev in result.log:
		var e := ev as BattleEvent
		if e == null:
			continue
		match e.name:
			BattleEvent.DAMAGE:
				var amt := StatMath.to_float(int(e.payload.get("amount", 0)))
				if amt <= 0.0:
					continue
				var type := String(e.payload.get("type", "physical"))
				var bucket: Dictionary = out["dealt"] if e.side == 1 else out["taken"]
				bucket[type] = float(bucket.get(type, 0.0)) + amt
			BattleEvent.RESOURCE_CHANGED:
				if e.side == 0 and String(e.payload.get("key", "")) == String(BattleStats.RES_HP):
					hp_last = [int(e.payload.get("current", 0)), int(e.payload.get("max", 0))]
				if e.side == 0 and String(e.payload.get("key", "")) == String(BattleStats.RES_HP) and String(e.payload.get("reason", "")) == String(BattleEvent.REASON_HEAL) and int(e.payload.get("delta", 0)) > 0:
					out["healed"] = float(out["healed"]) + StatMath.to_float(int(e.payload["delta"]))
			BattleEvent.STATUS_STACKED:     # 信仰重构 C / D：本方开战之后叠上的层数（开战那一刻送的不算）
				if e.side == 0 and e.time > 0 and int(e.payload.get("delta", 0)) > 0:
					var mech: Dictionary = out["mechanic"]
					var b := String(e.payload.get("buff", ""))
					mech[b] = int(mech.get(b, 0)) + int(e.payload["delta"])
			BattleEvent.EFFECT_RESOLVED:
				if e.side == 0 and String(e.payload.get("effect", "")) == SkillMomentum.MECHANIC:
					var mech2: Dictionary = out["mechanic"]
					var k := String(e.payload.get("key", ""))
					if k == String(HundredArms.HIT):     # 百器叠的那一层不算神明行为
						mech2[String(SkillMomentum.BUFF_ID)] = int(mech2.get(String(SkillMomentum.BUFF_ID), 0)) - 1
					mech2[k] = int(mech2.get(k, 0)) + int(e.payload.get("count", 1))     # 大地：一次写几件
			BattleEvent.ITEM_FIRED:
				if e.side == 0:
					var uid := int(e.payload.get("uid", 0))
					fired[uid] = int(fired.get(uid, 0)) + 1
					out["fired_total"] = int(out["fired_total"]) + 1
	if won and hp_last.size() == 2 and int(hp_last[1]) > 0 and int(hp_last[0]) * 100 < int(hp_last[1]) * LOW_HP_WON_PERCENT:
		(out["mechanic"] as Dictionary)["low_hp_won"] = 1
	for uid in fired:
		var inst := p_board.get_item(int(uid)) if p_board != null else null
		var tags: Array = []
		if inst != null and inst.def != null:
			for t in inst.def.tags:
				tags.append(String(t))
		(out["fired_items"] as Array).append({"id": String(inst.def.id) if inst != null and inst.def != null else "", "tags": tags,
			"cells": ItemVolume.cells_of(inst.def) if inst != null else 0, "count": int(fired[uid])})
	return out


#region 信仰（093）
## 现在奉着一位神、联系正常（作者 2026-11-30 删了信力等级：信仰只有「奉着 / 没奉」）
func has_active_faith() -> bool:
	return active_faith() != null
#endregion


## 388：神的牌攒下的整局基线加成（啖肉吮血吃下的血肉、生长 / 丰饶战后攒的），属性键 → 加算值。
## 战斗基线（[method effective_baseline]）、状态界面、战斗里的常驻加成栏都读这一份
func god_stat_bonus() -> Dictionary:
	var lv := LevelModule.of(self)
	var out := BruteRagePerk.run_bonus(lv)
	var organs := OrganTraits.stat_bonus(self)     # 395：器官的生命上限、每秒回复
	for k in organs:
		out[k] = float(out.get(k, 0.0)) + float(organs[k])
	var grown := NatureCyclePerk.run_bonus(lv)
	for k in grown:
		out[k] = float(out.get(k, 0.0)) + float(grown[k])
	return out


## 角色基线 + 技能 / buff 的基线加成。没有加成就是原来那份。
## 149：133 的公式 —— 角色面板 ×（1 + Σ乘算%）+ Σ加算（科技 / 技能的 stat_bonus，再加神坛的）；乘算之间相加不相乘
func effective_baseline() -> CombatantBaseline:
	var ctx := buff_context()
	var altar := AltarModule.of(self)
	var faith_stat_bonus: Dictionary = altar.stat_bonus if altar != null else {}
	var flesh := god_stat_bonus()
	if not flesh.is_empty():
		faith_stat_bonus = faith_stat_bonus.duplicate()
		for k in flesh:
			faith_stat_bonus[k] = float(faith_stat_bonus.get(k, 0.0)) + float(flesh[k])
	if ctx.stat_bonus.is_empty() and ctx.stat_mult.is_empty() and faith_stat_bonus.is_empty():
		return player_baseline
	var base := player_baseline if player_baseline != null else CombatantBaseline.default_baseline()
	var b := CombatantBaseline.new()
	b.base_stats = base.base_stats.duplicate()
	for key in ctx.stat_mult:
		var km := StringName(String(key))
		b.base_stats[km] = float(b.base_stats.get(km, BattleStats.default_value(km))) * (1.0 + float(ctx.stat_mult[key]) / 100.0)
	for key in ctx.stat_bonus:
		var k := StringName(String(key))
		b.base_stats[k] = float(b.base_stats.get(k, 0.0)) + float(ctx.stat_bonus[key])
	for key in faith_stat_bonus:     # 093：神坛特殊操作改的基线（倍率类属性从 1.0 起）
		var k2 := StringName(String(key))
		b.base_stats[k2] = float(b.base_stats.get(k2, BattleStats.default_value(k2))) + float(faith_stat_bonus[key])
	return b


## 按角色来：基线、技能的账（开局与读档各一次；读档回来的账在这里接上定义）
func set_character(ch: CharacterDef) -> void:
	character = ch
	character_id = ch.id if ch != null else &""
	player_baseline = ch.baseline() if ch != null else player_baseline
	_ensure_skills()
	skills.setup(self, ch.skills if ch != null else [] as Array[RunSkill])
	if not skills_saved.is_empty():
		skills.restore(skills_saved)
		skills_saved = {}
	skills.changed.emit()
	refresh_encumbrance()     # 129：上限跟着角色


#region 负重（129）
## 负重：作战棋盘上每件（含包本身）的重量之和。地上、保险箱、仓库不算。派生，不存档
func carry_weight() -> int:
	var rules := buff_context().weight_pct
	var discount := RoleRun.of(self).weight_relief(self, rules)
	discount += HaulRelief.total(board)     # BAG-HAUL-01：运输架、肩带
	discount += int(haul_frame()["total"])     # TECH-TREE-03【驮架】
	var roots := RootModule.of(self)
	if roots != null and board != null:
		discount -= roots.weight()     # MAP06-B
	return maxi(0, ItemWeight.total_scaled(board, rules) + EarthHeavenPerk.extra_weight(self) - discount)     # 256：操练的武器减重；大地之神【磐石】大地加重


## TECH-TREE-03【驮架】现在减了哪只包里的哪几件（[method HaulFrame.plan]）；没有这一项全是 0
func haul_frame() -> Dictionary:
	var ctx := buff_context()
	var base := character.weight_capacity if character != null else 0
	return HaulFrame.plan(board, floori(base * ctx.haul_frame_cap / 100.0), ctx.weight_pct)


## 负重上限 = 角色的 ×（1 + 科技的百分比）+ 加算（[method RunContext.carry_capacity_of]，149）。0 = 不算负重（没角色、角色没配）
func carry_capacity() -> int:
	if character == null or character.weight_capacity <= 0:
		return 0
	var cap := buff_context().carry_capacity_of(character.weight_capacity)
	return cap + floori(cap * StarRoad.capacity(self) / 100.0)     # STAR-LINES-02


## 现在第几级（0 = 轻装）。这一章没开负重恒为 0
func encumbrance_level() -> int:
	if encumbrance == null:
		return 0
	return encumbrance.level_of(carry_weight(), carry_capacity())


## TRAVEL-LIGHT-01：没过负重线时耐力回复多百分之几；过了线、这一章不算负重、没学扛重 = 0
func light_regen() -> int:
	return buff_context().light_regen if encumbrance != null and carry_capacity() > 0 and encumbrance_level() == 0 else 0


## 「负重 23 / 28　吃力」；这一章不算负重返回空
func encumbrance_line() -> String:
	if encumbrance == null or carry_capacity() <= 0:
		return ""
	var lv := encumbrance_level()
	var line := UiText.t("log.load_line") % [carry_weight(), carry_capacity(), encumbrance.name_of(lv)]
	line += RoleRun.of(self).load_note(self)
	if ballast_spent:     # TECH-TUNE-01
		line += " · %s：%s" % [UiText.t("tune.tab_ballast"), UiText.t("tune.spent")]
	return line


## 算超重耗时用的重量：护送夹袋护着的那件不算（BAG-PACK-03）。级数和携带上限照旧按 [method carry_weight]
func road_weight() -> int:
	return maxi(0, carry_weight() - HaulRelief.escort_weight(board, haul_frame()["cuts"]))


## 重算级数：写进走路的倍数，级数真变了才发 [signal encumbrance_changed]。棋盘变了、换了角色、开局 / 读档后调
func refresh_encumbrance() -> void:
	var lv := encumbrance_level()
	if travel != null:
		travel.action_cost_mult = encumbrance.travel_mult_of(encumbrance.level_of(road_weight(), carry_capacity())) if encumbrance != null else 1
		travel.free_step_every = buff_context().free_step_every     # 136：熟门熟路（角色定了、读档接上角色都会走这里）
		travel.step_mult = _step_mult
		travel.step_spare = _step_spare
		travel.spare_spent = _spend_spare
		travel.load_cuts = _load_cuts     # GLOVE-01
		travel.cut_spent = _spend_cut
		travel.backs_given = return_backs_left     # BAG-EVEN-02
		travel.back_spent = func() -> void: map.layout_meta[HaulRelief.BACKS_KEY] = int(map.layout_meta.get(HaulRelief.BACKS_KEY, 0)) + 1
		travel.star_step = func(intent: MoveIntent, mult: int, stars: int) -> Dictionary: return StarRoad.step(self, intent, mult, stars)     # STAR-LINES-02
		travel.star_taken = func(intent: MoveIntent, used: bool) -> void: StarRoad.stepped(self, intent, used)
		travel.new_place_every = _new_place_every()
	if lv != _encumbrance_level:
		_encumbrance_level = lv
		encumbrance_changed.emit(lv)


## TECH-TUNE-01：配重扣Ⅲ —— 有一只包平衡着、留着没减重时，从脚下走出的下一次超重移动不多花（每趟一次）
func _step_spare(intent: MoveIntent) -> bool:
	return not ballast_spent and intent != null and BagTune.spare_ready(board)


func _spend_spare() -> void:
	ballast_spent = true


## GLOVE-01：毡靴还能少付几次、用掉一次
func _load_cuts() -> int:
	return BootsRun.cuts_left(self)


func _spend_cut() -> void:
	BootsRun.spend_cut(self)


## PAGES-01：棋盘上带着的包里「每第几次走到新地方免一步」取最勤的那只（同时带两只没有第二份）；没带 0
func _new_place_every() -> int:
	var best := 0
	for bag in board.bags() if board != null else []:
		var n := LogPages.every_of((bag as ItemInstance).def, meta)     # PAGES-02
		if n > 0 and (best == 0 or n < best):
			best = n
	return best


## BAG-HAUL-01：折返包 —— 走回头路的这一步，袋内重量按一半算超重（携带上限照旧按全重）
func _step_mult(intent: MoveIntent) -> int:
	var base := travel.action_cost_mult if travel != null else 1
	if encumbrance == null or travel == null or not travel.walks_back(intent):
		return base
	if HaulRelief.return_half(board, haul_frame()["cuts"]) <= 0:
		return base
	return encumbrance.travel_mult_of(encumbrance.level_of(step_weight(intent), carry_capacity()))


## 这一步算超重用的重量：走回头路时折返包里的只算一半
func step_weight(intent: MoveIntent) -> int:
	var half := HaulRelief.return_half(board, haul_frame()["cuts"]) if travel.walks_back(intent) else 0
	return maxi(0, road_weight() - half)
#endregion


func _ensure_skills() -> void:
	if skills != null:
		return
	skills = RunSkills.new()
	skills.setup(self, [] as Array[RunSkill])


## 地图上用一个局内技能（082）。返回空串 = 用了；否则是不能用的原因
func use_skill(id: StringName) -> String:
	if phase != Phase.ON_MAP:
		return UiText.t("log.not_on_map")
	return skills.use(id)


#region 信仰选择（信仰重构 A，交接方案 §2）
## 现在**有效**的信仰：选了、且棋盘上有它的有效信物；不奉神 / 联系中断 = null
func active_faith() -> FaithDef:
	return faith_defs.get(active_faith_id(), null)


## 有效信仰的 id；不奉神返回空
func active_faith_id() -> StringName:
	return selected_faith if faith_connection() == FaithState.OK else &""


## 选的那位神的定义；不奉神 = null
func selected_faith_def() -> FaithDef:
	return faith_defs.get(selected_faith, null)


## 联系状态：[constant FaithState.NONE] / [constant FaithState.OK]（作者 2026-11-30 删了信物，选了就是奉着）
func faith_connection() -> StringName:
	return FaithState.connection(board, FaithTags.tag_of(selected_faith)) if board != null else FaithState.NONE


## 现在能不能改信；能 = 空串，不能 = 原因。空闲探索、看着事件选项、战前准备都随便改（免费、不加冷却）；
## 不在图上（挑出生点、已结束）、商店桌上有没成交的东西时不行。战斗模拟、事件后果、献祭都是同步结算，
## 结算过程中界面插不进改信；信力按事务开始时的信仰快照记（战斗读 [member CombatantSpec.faith]）
func faith_switch_refusal() -> String:
	if phase != Phase.ON_MAP:
		return UiText.t("act.faith_locked")
	if events != null and events.current_shop != null and not events.current_shop.table_empty():
		return UiText.t("act.faith_locked")
	return ""


## 奉 [param id] 为主信仰（空 = 不奉神）。返回空串 = 改了（或本来就是）；否则是原因。
## 不发信力、不触发首获 / 升级奖励；各神的信力各自留着
func select_faith(id: StringName) -> String:
	var fid := IdAliases.faith(id) if id != &"" else &""
	if fid == selected_faith:
		return ""
	var refused := faith_switch_refusal()
	if refused != "":
		return refused
	if fid != &"":
		if not faith_defs.is_empty() and not faith_defs.has(fid):
			return UiText.t("act.faith_unknown")
	selected_faith = fid
	_sync_faith_selection()
	return ""


## 开局配置显式选的神（[method GameFlow.begin]）：挑出生点之前也算，不过改信锁
func choose_starting_faith(id: StringName) -> void:
	selected_faith = IdAliases.faith(id) if id != &"" else &""
	_sync_faith_selection()


## 给 UI / 事件 / 神坛 / 预估的同一份快照
func faith_context() -> FaithContext:
	var c := FaithContext.new()
	c.selected = selected_faith
	c.connection = faith_connection()
	c.effective = selected_faith if c.connection == FaithState.OK else &""
	c.points = faith_power.points_of(selected_faith) if faith_power != null and selected_faith != &"" else 0
	return c


## 把选择镜像到棋盘（[constant FaithState.SELECTED_META]），再看要不要发 [signal faith_changed]
func _sync_faith_selection() -> void:
	if board != null:
		board.select_faith(FaithTags.tag_of(selected_faith))
	_check_faith_changed()


func _check_faith_changed() -> void:
	var now := [selected_faith, active_faith_id()]
	if now != _faith_seen:
		_faith_seen = now
		_drop_temp_on_convert()
		RoleRun.of(self).faith_changed(self)     # 478
		P07EarthTrial.on_faith(self)     # P07-1E：改信交 1B，旧确认失效
		P07HuntRun.on_faith(self)     # P07-L1-03：离开狩猎 = 本趟分标试用停用
		P07SunRun.on_faith(self)     # P07-L1-05：离开日神 = 本趟借明停用
		P07BruteDelayRun.on_faith(self)     # P07-L1-10：离开蛮神 = 本趟压怒停用
		P07NatureGraftRun.on_faith(self)     # P07-L1-11：离开自然 = 本趟接枝停用
		P07SkillYieldRun.on_faith(self)     # P07-L1-12：离开技巧 = 本趟让手与计划停用
		faith_changed.emit()


## 选择一变就发；不自动换神
func _bind_faith_watch() -> void:
	if board != null and not board.changed.is_connected(_check_faith_changed):
		board.changed.connect(_check_faith_changed)
	_sync_faith_selection()


## 读旧档（没有 `faith_selection`）：内容对账、实例恢复完之后按旧规则（棋盘上最后置入的有效信物）推一次，存进新字段。
## 只在这里用旧排序（交接方案 §8.2 第 2 条）
func _derive_legacy_faith() -> void:
	selected_faith = FaithTags.id_of_tag(FaithState.legacy_last_placed_tag(board))
	if selected_faith != &"" and not faith_defs.is_empty() and not faith_defs.has(selected_faith):
		selected_faith = &""
#endregion


## 给界面的一句：「信仰：暴力之神」/「信仰：无」；定义表里没有的按 id 写
func faith_line() -> String:
	var id := active_faith_id()
	if id == &"":
		return UiText.t("log.faith_none")
	var def := active_faith()
	return UiText.t("log.faith_line") % (Names.of(def) if def != null else String(id))


## 掉落上下文（6.1）：难度、buff 给的幸运；道具与套装的战利品效果（9.2）、buff 的掉落效果都施加上去
func _loot_context() -> LootContext:
	var ctx := LootContext.new()
	ctx.difficulty = chapter.difficulty if chapter != null else 0
	var active := active_buff_defs()
	ctx.luck = RunBuffs.context(active).luck_bonus
	if tracker != null:
		for e in tracker.effects_in_scope(EffectScope.LOOT):
			(e as LootEffect).modify(ctx)
	RunBuffs.apply_loot(active, ctx)
	if difficulty != null:
		ctx.apply_difficulty(difficulty)     # 360：持有物下限、精英额外稀有度
		for e in difficulty.loot_effects():
			e.modify(ctx)
	if character != null:
		for e in character.loot_effects():
			e.modify(ctx)
	var here := current_node()
	ctx.battle_notes = last_mechanic.duplicate()     # 信仰重构 C：刚打完那一场的机制次数
	var altar := AltarModule.of(self)
	if altar != null:
		for p in altar.perks():     # 093（日神 4 级）
			(p as FaithPerk).modify_loot(ctx, NodeEvents.effective_type(here) if here != null else &"")
	return ctx


## 从待拾取的容器里拿一件到地上
func take_loot(uid: int) -> bool:
	if pending_loot == null:
		return false
	var ok := InventoryService.transfer_auto(pending_loot, uid, storage)
	if pending_loot.item_count() == 0:
		discard_loot()
	return ok


## 全拿走，返回拿了几件。123：每件先试背包棋盘，放不下才到地上
func take_all_loot() -> int:
	if pending_loot == null:
		return 0
	var own := RoleRun.of(self).loot_take_all(self)     # 478
	if own >= 0:
		return own
	var got := InventoryService.transfer_all_prefer(pending_loot, board, storage)
	var n: int = got["board"] + got["storage"]
	discard_loot()
	return n


## 作者 2026-11-30（bug）：搜索里遇敌打赢，尸体的战利品屏没拿完就关 / 直接到了「再搜 / 走」—— 没拿的全落到这个点的地上
## （包最后放，同 [method _drop_pending_loot]），不再并进搜索的收获箱（原来会在下次搜索时又出现在同一个棋盘里）。
## 没有开着的搜索 / 没有待拾取返回 false
func drop_encounter_loot() -> bool:
	var session: SearchSession = events.current_search if events != null else null
	if pending_loot == null or session == null or not session.active:
		return false
	_drop_pending_loot()
	return true


## 没拿的都放到这个点的地上
func leave_loot() -> void:
	_drop_pending_loot()


## 剩下的不要了
func discard_loot() -> void:
	if pending_loot == null:
		return
	pending_loot = null
	RoleRun.of(self).loot_closed(self)     # 478
	loot_cleared.emit()


## 地上 → 棋盘（自动找位）
func equip(uid: int) -> bool:
	return InventoryService.transfer_auto(storage, uid, board)


## 棋盘 / 地上哪个装着这一件：棋盘有就是棋盘，否则地上有就是地上，都没有 null（神坛 / 保险箱「从棋盘或地上拿一件」用）
func holder_of(uid: int) -> ItemContainer:
	if board.has_item(uid):
		return board
	if storage.has_item(uid):
		return storage
	return null


## 普通搜索能翻到的包：这一章另掷的那只；开了构筑小样入口的新局额外放行的那几只
func _search_extras(n: MapNode, s: SearchSession) -> void:
	if chapter != null:
		s.bag_chance = chapter.search_bag_chance
		s.bag_pool = bag_pool
	if build_sample and s.kind == SearchSession.KIND_SEARCH and not s.detached and not ResourceNodes.is_resource(n) \
			and item_on(Mod08ItemKeys.EXTRA_BAGS):     # MOD-10：额外背包关只停新投放，随机流续抽仍看原开关
		s.extra_ids = ItemAffixes.search_bags()     # Q-P04-1：正式废墟新局普通搜索蓝档放行孤王行囊与铆钉挎包
		s.extra_tier = p06_bags.duplicate()     # P06-2A：信使背囊、牺牲匣同档等权（开局时开着来源才有）


## COLLECTOR-04 收买情报：在 [param node] 上头一次翻到的会是哪几件。只看不动
func peek_search(node: MapNode) -> Array[StringName]:
	return events.peek_search(node, func(s: SearchSession): _search_extras(node, s))


## TECH-TREE-02 定搜：[param node] 副本上的一个会话，和真开搜索时一样按角色调权重
func look_session(node: MapNode) -> SearchSession:
	return events.copy_session(node, func(s: SearchSession):
		_search_extras(node, s)
		s.sample_owner = weakref(self))     # 同 LevelModule._on_search_opened


## P04：一次普通搜索刚翻出来的实物。宝箱、发掘不算普通搜索（[member SearchSession.kind]）
func _search_found(found: Array[StringName], _met: Dictionary, node: MapNode) -> void:
	var session := events.current_search if events != null else null
	if session == null or session.kind != SearchSession.KIND_SEARCH:
		return
	StarRoad.found(self, session)     # STAR-LINES-02
	OldCharmRun.searched(self, session, node.id if node != null else -1, found)     # CHARM-ID-01
	for inst in session.last_new:
		record_source(inst, "search")
		note_found(inst)
	_stamp_new(session.last_new, "search", node.id if node != null else -1, session.searches_done - 1)


## SEARCH-01：兽窝打赢了，剩下的几件和搜出来的一样记来源、生成词条，落到脚下
func _spot_spoils(node: MapNode, ids: Array[StringName]) -> void:
	var box := LootPacker.add(GridInventory.new(Vector2i(6, 4), 0, false), ids, items)["board"] as GridInventory
	for inst in box.items():
		record_source(inst, "search")
		note_found(inst)
	_stamp_new(box.items(), "search", node.id, PuzzleSpot.WAKE.size())
	drop_seen_haul(box, true)


## P04：给这次提交的新实物各生成一次词条（只在构筑小样的新局里）。序号按摆放位置和定义排，不看编号
func _stamp_new(fresh: Array, source: String, node_id: int, commit: int) -> void:
	if not build_sample or items == null or not item_on(Mod08ItemKeys.AFFIX_NEW):
		return     # MOD-10：新词条关 = 新实物不打词条、不动词条随机流；旧词条不动
	var rows: Array = fresh.duplicate()
	rows.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		if a.origin.y != b.origin.y:
			return a.origin.y < b.origin.y
		if a.origin.x != b.origin.x:
			return a.origin.x < b.origin.x
		return String(a.def.id) < String(b.def.id))
	for i in rows.size():
		ItemAffixes.stamp(rows[i] as ItemInstance, ItemAffixes.seed_of(run_seed, source, node_id, commit, i), source, items)


func _offer_loot(container: GridInventory, fresh: bool = true) -> void:
	if container == null or container.item_count() == 0:
		return
	for item in container.items():
		record_source(item, "loot")
		if fresh:
			note_found(item)     # 只记新提交的那一份；读档时把搜索收获重新挂成待拾取（fresh = false）不算
	if fresh:
		_stamp_new(container.items(), "loot", travel.current_id if travel != null else -1, loot_commits)
		loot_commits += 1
	if pending_loot != null:
		# 上一份还没处理就来了新的（搜索收获 + 遭遇的尸体）：并成一份，一件都不丢。
		# 087：尸体容器可能是棋盘模式（包当背景），两边都往一块够大的自由容器里搬，放不下就加高
		# 反馈：两边高度直接相加会把界面撑出窗口。按搜索规则的收获箱大小起步，装不下一格一格加高；
		# 加到两倍还没装完仍接着加（一件都不丢）
		var haul := node_rules.search.haul_board if node_rules != null and node_rules.search != null else Vector2i(6, 4)
		var w := maxi(maxi(pending_loot.size.x, container.size.x), haul.x)
		var h := maxi(haul.y, 1)
		var merged := GridInventory.new(Vector2i(w, h), 0, false)
		InventoryService.transfer_all(pending_loot, merged)
		InventoryService.transfer_all(container, merged)
		var guard := 0
		while (pending_loot.item_count() > 0 or container.item_count() > 0) and guard < 64:
			guard += 1
			var bigger := GridInventory.new(merged.size + Vector2i(0, 1), 0, false)
			InventoryService.transfer_all(merged, bigger)
			merged = bigger
			InventoryService.transfer_all(pending_loot, merged)
			InventoryService.transfer_all(container, merged)
		container = merged
	pending_loot = container
	RoleRun.of(self).loot_moved(self)     # 478
	loot_pending.emit(container)


## 开局屏摆好的棋盘怎么记：一件一行（定义 id、落点、朝向）。不记实例：一局的 uid 从 1 重编，进来时重造
## 切片 v6.14 U02：开局屏把章节补给（[member ChapterDef.starting_items]）也摆上了棋盘，那几行带 `supply: true`。
## 开局时章节补给里还没摆的那些才另发 —— 预览和真开局同一份：摆了几件就少发几件，多标的不算
const SUPPLY_KEY := "supply"


static func supply_left(chapter_: ChapterDef, layout: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	if chapter_ == null:
		return out
	var placed := {}
	for row in layout:
		if row is Dictionary and bool((row as Dictionary).get(SUPPLY_KEY, false)):
			var id := StringName(String(row.get("id", "")))
			placed[id] = int(placed.get(id, 0)) + 1
	for id in chapter_.starting_items:
		if int(placed.get(id, 0)) > 0:
			placed[id] = int(placed[id]) - 1
		else:
			out.append(id)
	return out


## [param supply]：开局屏标成章节补给的 uid（uid → true），那几行写 `supply: true`
## 只有实际出发传入来源表。回放、预设和校准快照不会带走仓库身份。
static func layout_of(board_: GridInventory, supply: Dictionary = {}, departure: Dictionary = {}) -> Array:
	var out: Array = []
	if board_ == null:
		return out
	var rows: Array = []
	for inst in board_.items():
		if not (inst as ItemInstance).is_pinned():     # 255：随身之物由角色在开局时自己钉（[method CharacterDef.shape_board]）
			rows.append(inst)
	# 包先摆（普通物品要落在包里），叠在别人上面的最后，其余按 uid 顺序，稳定
	rows.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		if a.def.is_bag != b.def.is_bag:
			return a.def.is_bag
		if a.state.has(BoardStack.KEY) != b.state.has(BoardStack.KEY):
			return b.state.has(BoardStack.KEY)
		return a.uid < b.uid)
	for inst in rows:
		var it := inst as ItemInstance
		var row := {"id": String(it.def.id), "origin": [it.origin.x, it.origin.y], "rot": it.rotation}
		if departure.has(it.uid):
			row["source_uid"] = it.uid
			row["source"] = departure[it.uid]
		if supply.has(it.uid):
			row[SUPPLY_KEY] = true
		var st := it.state.duplicate(true)
		st.erase(ItemInstance.BASIS_KEY)     # 319：本金是一局里的账，开局时重记
		st.erase(TempLayers.MARK_KEY)     # P04：临时赐福层不进快照
		if st.erase(BoardStack.KEY):
			row["top"] = true     # STACK-01：摆回时号会换，只记「叠在上面」
		if not st.is_empty():
			row["state"] = st     # 148：魔晶石剩几次跟着带进来
		out.append(row)
	return out


## 按 [method layout_of] 的记录摆上棋盘（开局与校准快照 [CalibrationRecorder] 同一条路）：摆不回去的（棋盘换了、定义没了）先自动找位，
## 还放不下的到 [param overflow]（开局是地上；null = 丢掉）
static func place_layout(board_: GridInventory, layout: Array, items_: ItemDatabase, overflow: ItemContainer = null, owner: RunState = null) -> void:
	if items_ == null:
		return
	board_.begin_batch()
	board_.rehanging = true     # BAG-PACK-04：悬着的那件可能排在撑着它的前面
	for row in layout:
		if not (row is Dictionary):
			continue
		var d := items_.get_def(StringName(String(row.get("id", ""))))
		if d == null:
			continue
		var at: Array = row.get("origin", [0, 0])
		var inst := ItemInstance.create(d, 0)
		var saved_state: Variant = row.get("state", null)
		if saved_state is Dictionary:
			inst.state = (saved_state as Dictionary).duplicate(true)
			BagFold.restore(inst)     # TECH-FOLD-01：折过的包，形状跟着带进来
			BagTune.normalize(inst)
			Relics.restore(inst)     # RELIC-01：翻过来的那件
			OldCharm.restore(inst)     # CHARM-ID-01：占几格跟着带进来
			WeaponFold.restore(inst)
		if not BoardStack.put(board_, inst, Vector2i(int(at[0]), int(at[1])), int(row.get("rot", 0)), row.get("top") == true) and not board_.try_add(inst, true) and overflow != null:
			overflow.admit(inst)
		if owner != null:
			var source := "supply" if row.has(SUPPLY_KEY) else String(row.get("source", "layout"))
			owner.record_source(inst, source, [], int(row.get("source_uid", -1)))
	board_.rehanging = false
	board_.end_batch()


## 按清单发一套道具（开局的 kit 与校准的开局装备 [DummyBuilder] 同一条路）：包先上棋盘，其余按顺序自动找位、
## 放不下的到 [param overflow]（开局是地上；null = 丢掉）
static func give_kit(board_: GridInventory, kit: Array[StringName], items_: ItemDatabase, overflow: ItemContainer = null) -> void:
	if items_ == null:
		return
	var bags: Array[ItemDef] = []
	var rest: Array[ItemDef] = []
	for id in kit:
		var d := items_.get_def(id)
		if d == null:
			continue
		if d.is_bag:
			bags.append(d)
		else:
			rest.append(d)
	board_.begin_batch()
	for d in bags:
		board_.try_add(ItemInstance.create(d, 0), true)
	for d in rest:
		var inst := ItemInstance.create(d, 0)
		if not board_.try_add(inst, true) and overflow != null:
			overflow.admit(inst)
	board_.end_batch()
#endregion


#region 接线
func _resolve_rules() -> void:
	if enemies != null and chapter.enemy_pool != &"":
		pool = enemies.pool(chapter.enemy_pool)
	drop_rule = _rule_asset("drop_rules", chapter.drop_rule) as DropRule
	carry_rule = _rule_asset("carry_rules", chapter.carry_rule) as CarryRule
	bag_pool = _rule_asset("bag_pools", chapter.bag_pool) as BagPool
	encumbrance = _rule_asset("encumbrance_rules", chapter.encumbrance_rules) as EncumbranceRules
	node_rules = _rule_asset("node_rules", chapter.node_rules) as NodeRules
	if node_rules != null:
		node_rules = node_rules.with_chapter_events(chapter.chapter_events)     # 303：地图专属事件并进来（副本，不动共用的那份）
		node_rules = node_rules.without_absent(guests)     # EVENT-MORE-02
		node_rules = node_rules.without_events(sides)     # DISPUTE-01：遇到过的不再出
		if not unopened.is_empty():
			node_rules = node_rules.without_events(Pace.events_off(self))     # PACE-01
	economy = _rule_asset("economy_rules", chapter.economy_rules) as EconomyRules


static func _rule_asset(kind: String, id: StringName) -> Resource:
	return ContentPaths.load_asset(kind, String(id)) if id != &"" else null


## 这一章的规模 id（有规模模板的生成器才有）
func scale_id() -> StringName:
	if map_scale != &"":
		return map_scale
	var cfg: Resource = chapter.map_source.generator_config if chapter != null and chapter.map_source != null else null
	if cfg == null or not cfg.has_method("scale"):
		return &""
	var p = cfg.call("scale")
	return p.id if p != null else &""


func _bind_tracker() -> void:
	if sets == null:
		return
	tracker = SetTracker.create(sets)
	tracker.bind(board)


## 320 A9：统一的永久损毁入口 —— 从 [param from] 拿掉（棋盘会重算战斗、负重），不留残件；独一道具按扫描算，拿掉就不再算已有。
## 返回拿掉没有
func destroy_item(inst: ItemInstance, from: ItemContainer, reason: StringName = &"erosion") -> bool:
	if inst == null or from == null or from.remove(inst.uid) == null:
		return false
	item_destroyed.emit(inst, reason)
	return true


## 320 A4：开局把一部分普通战斗换成更强的一种（有档案的章不换）。返回 [method AdvancedPool.apply] 的回报
func place_advanced(d: DifficultyDef) -> Dictionary:
	if d == null or d.advanced_share() <= 0.0 or (chapter != null and chapter.profile != &""):
		return {}
	return AdvancedPool.apply(map, pool, enemies, items, d.advanced_share(), d.advanced_skip_first, run_seed, carry_rule, bag_pool)


## 320：读档时定这一局的难度：现在的定义和快照一样就用现在的（同一个对象）；不一样按快照重建；没快照 / 快照坏了用现在的
func resolve_difficulty(current: DifficultyDef) -> DifficultyDef:
	if difficulty_rules == "" or (current != null and JSON.stringify(ResourceSnapshot.dump(current)) == difficulty_rules):
		return current
	var snap := difficulty_from_snapshot()
	return snap if snap != null else current


## 320：按存档里的规则快照重建这一局的难度；没有快照、或快照读不出来返回 null
func difficulty_from_snapshot() -> DifficultyDef:
	if difficulty_rules == "":
		return null
	var data: Variant = JSON.parse_string(difficulty_rules)
	if not (data is Dictionary):
		return null
	var def := ResourceSnapshot.build(data) as DifficultyDef
	if def == null or def.id != difficulty_id:
		return null
	if not def.pact.is_empty():
		def.pact = Pact.clean(def.pact)     # 466：JSON 往返把级数变成小数，整回 {String: int}
	if ItemErosion.retired(self):
		for mech in def.mechanics:
			if mech is ErosionMechanic:
				var erosion_mech := mech as ErosionMechanic
				for i in range(erosion_mech.effects.size() - 1, -1, -1):
					if erosion_mech.effects[i] is ErodeItemLayer:
						erosion_mech.effects.remove_at(i)
	return def


## 360 A11：这个点的敌人具体是谁现在看不看得见。没开这一条（或有档案的章）一律看得见；
## 开了：揭示过的看得见（落位时离脚下 [member DifficultyDef.intel_range] + 侦察距离步以内的记进来）。
## MOD-276：只读 —— 查询（浮窗、预览）不改已见，揭示只在 [method _reveal_intel]（实际落位）
func intel_visible(id: int) -> bool:
	return not Weather.hidden(self, id) and intel_known(id)


## 不管天候，只看难度的敌情范围
func intel_known(id: int) -> bool:
	if not _intel_on():
		return true
	return intel_seen.has(id)


func _intel_on() -> bool:
	return difficulty != null and difficulty.intel_range > 0 and not (chapter != null and chapter.profile != &"")


## 360 A11 / MOD-276：实际落位（出生、走到 / 挪到并进了点）时按脚下记一圈（揭示只增不减）。
## 被挂起还没进的点（猎手先追上）不揭示，进了（[signal MapTravel.moved]）才揭示
## [param at] = 落的那个点（[signal MapTravel.moved] 给的目的地：进点的事当场又把人挪走时也不漏）；不给 = 脚下
func _reveal_intel(at: int = -1) -> void:
	if travel == null or map == null:
		return
	if at < 0:
		if travel.is_holding():
			return
		at = travel.current_id
	if at < 0 or not map.has_node(at):
		return
	Weather.look(self, at)
	if not _intel_on():
		return
	_intel_at = at
	var reach := difficulty.intel_range + int(floor(hooks.run_context().scout_range))
	var dist := MapNavigator.distance_map(map, at)
	for id in dist:
		if int(dist[id]) <= reach:
			intel_seen[int(id)] = true


## NIGHT-01：搜索点翻到的头一件高一档
func _night_search(s: SearchSession) -> void:
	if s != null and s.kind == SearchSession.KIND_SEARCH and not s.detached:
		s.lift = func(got: Array[StringName], from: SearchSession) -> void:
			Night.lift(self, from, got)
			Night.grope(self, from, got)


## NIGHT-01：背包里挪了东西，提灯照得远近变了
func _look_again() -> void:
	if Night.now(self) and phase == Phase.ON_MAP and travel != null and not travel.is_holding() and map.has_node(travel.current_id):
		Weather.look(self, travel.current_id)


## DISH-01：看得远了，站着的这个点再看一圈
func look_around() -> void:
	_reveal_intel()


## 320 A1：这一局普通敌人的生命倍率（有档案的章不吃）
func enemy_hp_mult() -> float:
	if chapter != null and chapter.profile != &"":
		return 1.0
	return (difficulty.enemy_hp_mult() if difficulty != null else 1.0) * LinkedTrip.hp_mult(self)


## 454：这一局敌人的耐力倍率（有档案的章不吃）
func enemy_stamina_mult() -> float:
	if difficulty == null or (chapter != null and chapter.profile != &""):
		return 1.0
	return difficulty.enemy_stamina_mult()


## 360 A6：首领（核心点）的生命倍率与速度倍率（有档案的章不吃）
func boss_hp_mult() -> float:
	if difficulty == null or (chapter != null and chapter.profile != &""):
		return 1.0
	return difficulty.boss_hp_mult()


func boss_speed_mult() -> float:
	if difficulty == null or (chapter != null and chapter.profile != &""):
		return 1.0
	return difficulty.boss_speed_mult()


## 图上已经放好的敌人都写上倍率（开局一次；之后现造的由 [NodeEvents] 写）。核心点再乘首领的（360 A6）
func stamp_enemy_hp() -> void:
	var k := enemy_hp_mult()
	var st := enemy_stamina_mult()
	if map == null:
		return
	for id in map.node_ids():
		var n := map.get_node(id)
		EnemyKit.stamp_stamina(n.content, st)     # 454
		if n.type == &"core":
			EnemyKit.stamp_hp(n.content, k * boss_hp_mult())
			EnemyKit.stamp_speed(n.content, boss_speed_mult())
		else:
			EnemyKit.stamp_hp(n.content, k * Night.foe_hp(self) if n.type == &"battle" else k)


## 456（作者 12-06 卡片 A）：保险箱节点类型删了（托付在撤离点上）—— 老档图上的保险箱点读进来改成岔路，托付出去的东西照旧算带出
static func _drop_safe_nodes(graph: MapGraph) -> void:
	if graph == null:
		return
	for id in graph.node_ids():
		var n := graph.get_node(id)
		if String(n.type) == "safe":
			n.type = &"junction"


## 456：资源点能不能自己选（出征那一刻）
func set_resource_pick(on: bool) -> void:
	resource_pick = on
	if events != null:
		events.resource_pick = on


## 377：信仰开关（开局输入、存档同一个形状；缺的键按老规矩：有信仰、有赐福、不加经验）
func _read_faith_access(raw: Variant) -> void:
	var fa: Dictionary = raw if raw is Dictionary else {}
	faith_enabled = bool(fa.get("enabled", true))
	faith_bless = bool(fa.get("bless", true))
	faith_xp_bonus = maxf(0.0, float(fa.get("xp_bonus", 0.0)))
	opening_extra_choice = bool(fa.get("opening_extra", false))
	faith_rerolls = maxi(0, int(fa.get("rerolls", 0)))
	faith_skips = maxi(0, int(fa.get("skips", 0)))
	faith_convert = bool(fa.get("convert", false))
	faith_still = bool(fa.get("still", false))
	faith_late = bool(fa.get("late", false))
	faith_temples.clear()
	for g in fa.get("temples", []):
		faith_temples.append(StringName(String(g)))
	faith_converted = bool(fa.get("converted", false))


## CHEST-01：这一章的宝箱会不会换成特别的 —— 教学图、固定地图不换
static func tempers_chests(p_chapter: ChapterDef) -> bool:
	return p_chapter != null and p_chapter.profile == &"" and not p_chapter.skip_setup \
		and p_chapter.map_source != null and p_chapter.map_source.mode == MapSource.Mode.RANDOM


## 不花钟的步子：上升风（WEATHER-02）、牌子上的「往前走」（SIGN-01）
func wire_free_steps() -> void:
	if weather == Weather.UPDRAFT:
		travel.climb_free = func(i: MoveIntent) -> bool: return Weather.climbs(self, i)
	if map.layout_meta.has(RoadSigns.KEY):
		travel.sign_free = func(i: MoveIntent) -> bool: return RoadSigns.free_step(self, i)
		travel.sign_spent = func(i: MoveIntent) -> void: RoadSigns.set_out(self, i)


func _wire_events() -> void:
	events = NodeEvents.new(map)
	travel.moved.connect(func(intent: MoveIntent, _first: bool): LockedStore.arrived(self,locked_store,intent))
	events.battle_skipped.connect(func(_n: MapNode): LockedStore.cancel(self,locked_store))
	events.battle_retreated.connect(func(_n: MapNode): LockedStore.cancel(self,locked_store))
	travel.arrival_cancelled.connect(func(_i: MoveIntent, _first: bool):
		LockedStore.cancel(self,locked_store)
		escape.erase("leaving")     # ESCAPE-BAG-01：被赶回去的这一步不算带着走过
		library_destination = -1
		rack_destination = false
		station_destination = false
		clock_vent_destination = false
		magus_lamp_destination = false)
	events.battle_skipped.connect(func(_n: MapNode): library_destination = -1)
	events.battle_retreated.connect(func(_n: MapNode): library_destination = -1)
	events.battle_skipped.connect(func(_n: MapNode): _sign_arrival = -1)
	events.battle_retreated.connect(func(_n: MapNode): _sign_arrival = -1)
	events.faith_enabled = faith_enabled     # 377
	events.vitality = vitality
	events.rules = node_rules
	events.chest_skin = chapter.chest_skin if chapter != null else &"ruins"     # 154
	events.chest_tempers = tempers_chests(chapter) and Pace.on(self, "odd_chests")
	events.pool = pool
	events.enemies = enemies
	events.items = items
	events.drop_rule = drop_rule
	events.carry_rule = carry_rule
	events.bag_pool = bag_pool
	events.boss_ticket = chapter.boss_ticket if chapter != null else &""     # 285
	events.map_drops = chapter.map_drops if chapter != null else {}     # UNIQUE-01
	events.difficulty_def = difficulty
	events.link_ring = LinkedTrip.ring(self)     # LINK-01
	events.link_depth = LinkedTrip.deeper(self)
	events.map_depth = chapter.loot_depth if chapter != null else 0.0
	events.enemy_hp_mult = enemy_hp_mult()
	events.enemy_stamina_mult = enemy_stamina_mult()     # 454
	events.battle_hp_mult = Night.foe_hp(self)     # NIGHT-01
	events.boss_hp_mult = boss_hp_mult()     # 360 A6
	events.boss_speed_mult = boss_speed_mult()
	events.gear_difficulty = difficulty if chapter == null or chapter.profile == &"" else null     # 360 第二批：现造的敌人配装
	events.resource_pick = resource_pick     # 456
	events.chapter_id = chapter.id if chapter != null else &""     # 事件方案 2026-11-11：主题奖励池按章节筛
	events.wallet = wallet
	events.economy = economy
	events.difficulty = chapter.difficulty
	events.scale_id = scale_id()
	events.event_defs = event_defs
	# 8-3：条件看容器，后果传送 / 耗时经这里走（清地上、猎手回合）
	events.board = board
	events.storage = storage
	events.hooks = hooks
	events.counted.connect(func(key: String, n: int) -> void: tally[key] = int(tally.get(key, 0)) + n)     # 319
	# 骨架接自己的那几条（模块与机制各接自己的，见 RunHooks.NAMES）
	hooks.register(&"player_spec", compile_player)
	hooks.register(&"battle_player_spec", _compile_player.bind(false, true))
	hooks.register(&"loot_context", _loot_context)
	hooks.register(&"run_context", buff_context)
	hooks.register(&"water_searches", func(node: MapNode) -> int: return Weather.water_searches(self, node))
	hooks.register(&"search_sooner", func(node: MapNode) -> int: return StarRoad.sooner(self, node))
	hooks.register(&"has_buff_tag", has_buff_tag)
	hooks.register(&"move_rep", move_rep)
	hooks.register(&"take_side", func(side: StringName, other: StringName, gain: int, lose: int) -> Dictionary: return Sides.take(events.meta, side, other, gain, lose, items))
	hooks.register(&"side_search", func(session: SearchSession) -> void: Sides.search(self, session))
	hooks.register(&"rest_extra", func(node: MapNode) -> int: return MendedPlaces.rest_extra(self, node))     # TRACE-01
	hooks.register(&"red_hold", func(node: MapNode, _type: StringName, content: Dictionary) -> void:
		RedSources.arm(content, self, events._rng_for(node, "red_hold")))
	hooks.register(&"cursed", func(node: MapNode, source: StringName) -> StringName: return CursedRun.at(self, node, source))     # CURSE-01
	hooks.register(&"night_more", func(node: MapNode, content: Dictionary, dropped: Array) -> StringName:     # NIGHT-02
		return Night.elite_more(self, node, content, dropped, events.drop_rule, events._rng_for(node, "night_more")))
	hooks.register(&"red_drop", func(node: MapNode, content: Dictionary, rolled: Dictionary) -> void:
		RedSources.roll_drop(content, self, events._rng_for(node, "red_drop"), rolled)
		JimiePath.reward(content, self, rolled))     # 281：寂灭的试炼打赢了给元素之核
	hooks.register(&"bracket", func() -> int: return hunters.bracket() if hunters != null else -1)
	hooks.register(&"relocate", relocate)
	hooks.register(&"chain_can", func(e: StringName, within: int) -> bool: return EventChain.can_mark(self, e, within))     # CHAIN-01
	hooks.register(&"chain_mark", func(e: StringName, within: int, label: String, labels: Dictionary) -> bool: return EventChain.mark(self, e, within, label, labels))
	hooks.register(&"old_map_refusal", func(what: StringName) -> String: return OldMapEvents.refusal(self, what))     # EVENT-MORE-03
	hooks.register(&"old_map_turn", func(what: StringName, ctx: EventContext) -> void: OldMapEvents.turn(self, what, ctx))
	hooks.register(&"sky_refusal", func(what: StringName) -> String: return SkyEvents.refusal(self, what))     # NIGHT-EVENT-01
	hooks.register(&"sky_turn", func(what: StringName, ctx: EventContext) -> void: SkyEvents.turn(self, what, ctx))
	hooks.register(&"spare_loss", func(cost: int) -> int: return OldMapEvents.spare_loss(self, cost))
	hooks.register(&"later_promise", func(o: LaterPromise, ctx: EventContext) -> void:     # LATER-01
		if o.what == &"open":
			LaterEvents.open_now(self, ctx)
		else:
			LaterEvents.promise(self, String(o.what), o.stake, o.prize))
	hooks.register(&"role_event", func(node: MapNode, type: StringName) -> void: RoleEvents.opening(self, node, type))     # ROLE-EVENT-01
	hooks.register(&"role_event_turn", func(o: RoleEventTurn) -> void: RoleEvents.turn(self, o))
	hooks.register(&"exit_cut", func() -> int: return EscapeBag.cut_of(self))     # ESCAPE-BAG-01
	hooks.register(&"request_extract", try_extract)     # 085：撤离点的对话里选「撤离」
	hooks.register(&"jimie_ascend", extract_by_jimie)     # 281
	hooks.register(&"unique_owned", func(id: StringName) -> bool: return UniqueItems.owned(id, meta, self))     # 305：寂灭献祭查遍本局
	hooks.register(&"has_faith", has_active_faith)     # 093：事件条件 faith_active
	hooks.register(&"active_faith_id", active_faith_id)
	hooks.register(&"character_id", func() -> StringName: return character_id)
	hooks.register(&"skill_ready", func(id: StringName) -> String: return skills.can_use(id) if skills != null else UiText.t("log.no_skill"))
	events.waited.connect(func(_n: MapNode, _actions: int):
		if hunters != null:
			hunters.on_player_step()
		stepped.emit(travel.current_id, &"wait"))
	events.battle_finished.connect(func(n: MapNode, r: BattleResult, won: bool):
		RoleRun.of(self).fight_finished(self, r, won)     # 478
		if mod09_ledger.claim(String(battle_seq(n, r, won)["key"]) + TALLY_TAG):     # MOD-186：同一场（场次序号）胜负只记一次
			_tally_battle(won)
			CampFair.on_battle(self)     # FAIR-01：吃了糖的又打完一场
			if won:
				Feats.on_tilted_win(self, events.last_battle, r)     # COMM-03
			GalleryLog.on_battle(self, r, won)
			FellMark.note_battle(self, r, won)     # FELL-01
		OldMapEvents.after_battle(self, r, won)     # EVENT-MORE-03
		if chapter != null and n != null and n.type == &"core" and map.get_node(n.id) == n:
			var record := CoreEncounter.observe(chapter.id, n, events.last_battle, r)
			if not record.is_empty() and enemies != null and enemies.enemy(StringName(record.enemy)) != null:
				core_encounter = record
				if won and CoreRewards.valid(self, core_reward) and not core_reward.spent and core_reward.node == n.id and core_reward.enemy == record.enemy:
					events.last_battle["core_reward"] = core_reward)
	events.battle_finished.connect(func(n: MapNode, _r: BattleResult, won: bool):
		if won:
			var rid := P07BattleReceipt.open(self, n, events.last_battle)     # P07-L1-15：打赢先锁定一笔「结算中」
			if rid != "":
				events.last_battle["receipt"] = rid)     # QA-Battle-Receipt：结算身份随这一场的支付交回
	events.battle_paid.connect(func(n: MapNode, paid: Dictionary): P07BattleReceipt.pay(self, n, paid))     # P07-L1-15：支付点交来的实收
	events.battle_pending.connect(func(n: MapNode, _t: StringName, _c: Dictionary): P07EncounterActions.on_pending(self, n))     # P07-L1-16
	events.battle_finished.connect(func(n: MapNode, _r: BattleResult, _won: bool): P07EncounterActions.on_battle(self, n))
	stepped.connect(func(_id: int, _why: StringName): P07EncounterActions.on_moved(self))
	leaving.connect(func(_id: int): EventChain.sync(self))     # CHAIN-01
	stepped.connect(func(_id: int, _why: StringName): EventChain.sync(self))
	arrived.connect(func(id: int, first: bool): EventChain.on_arrived(self, id, first))
	stepped.connect(func(id: int, why: StringName): P07AndreusTen.on_stepped(self, id, why))     # P07-L1-18：暗记看首次走到的点
	events.battle_finished.connect(func(n: MapNode, _r: BattleResult, _won: bool): P07AndreusTen.on_battle(self, n))
	hooks.register(&"won_corpse", func(n: MapNode, corpse: GridInventory) -> GridInventory: return _won_corpse(n, corpse))     # P07-L1-17
	events.rested.connect(func(_n: MapNode, _got: int): skills.on_rest())     # 256：偷袭在休息点补一次
	events.rested.connect(func(_n: MapNode, _got: int): RoleRun.of(self).rested(self))     # 478
	events.rested.connect(func(n: MapNode, _got: int): Sides.rested(self, n))     # DISPUTE-01
	events.resume_search_rng = build_sample     # P04-5 返修（A3，Codex 196e8d143）：搜索随机数接着抽只在开了入口的新局里；读档在 from_dict 读完开关后再设一次
	events.search_opened.connect(func(n: MapNode, s: SearchSession):
		if s != null:
			RoleRun.of(self).search_opened(self, s)     # 478
			StarRoad.open(self, s)     # STAR-LINES-02
			s.searched.connect(_search_found.bind(n))     # P04：普通搜索的新实物记来源、生成词条
			s.searched.connect(func(_got: Array[StringName], _met: Dictionary): StoryLedger.note_haul(self, events.current_search))     # ITEM-STORY-01
			_search_extras(n, s)
		if s == null or not s.detached:
			_tally_search(n))     # 发掘那一次不算搜过这个点
	events.loot_ready.connect(func(_n: MapNode, corpse: GridInventory):
		if events.last_battle.erase("core_reward_settled"):
			core_reward_box = corpse
		OldCharmRun.looted(self, corpse, _n.id if _n != null else -1)     # CHARM-ID-01
		var always := RoleRun.of(self).loot_ready(self, corpse)     # 478
		if always and corpse != null and corpse.item_count() == 0 and pending_loot == null:
			pending_loot = corpse
			loot_pending.emit(corpse)
		else:
			_offer_loot(corpse, not corpse.has_meta(P07TheftSettlement.STAMPED)))     # P07-L1-17：锁定的原批次早已编号、上过词条
	events.spot_cleared.connect(_spot_spoils)     # SEARCH-01
	events.search_closed.connect(func(_n: MapNode, haul: GridInventory, why: StringName): drop_seen_haul(haul, why == PuzzleSpot.REASON))     # 作者 2026-10-16：不再弹战利品屏
	events.battle_finished.connect(func(_n: MapNode, r: BattleResult, _won: bool): StoryLedger.note_battle(self, r))     # ITEM-STORY-01
	events.shop_opened.connect(func(shop_node: MapNode, session: ShopSession):
		if session != null:
			# 290：桌上退回的东西回自己的棋盘、放不下到地上
			session.home_board = board
			session.home_ground = storage
			session.dealt.connect(_trade_committed.bind(shop_node.id)))
	events.event_resolved.connect(func(_n: MapNode, _outcome: StringName, detail: Dictionary):
		# 157：收到地上的那几件 uid 记回 detail —— 事件结果页的「收获」行按它把这几件摆出来
		var uids: Array = []
		for id in detail.get("items", []):
			var d := items.get_def(StringName(String(id)))
			if UniqueItems.can_give(d, meta, self):     # 281：独一的已经有了就不再给
				var inst := ItemInstance.create(d, 0)
				if id in detail.get("trip_items", []):
					inst.state[ItemInstance.ISSUED_KEY] = "event"     # ROLE-EVENT-01：只管这一趟
				if storage.admit(inst):
					StoryLedger.note_from(self, inst, ItemStory.EVENT)     # ITEM-STORY-01
					uids.append(inst.uid)
		if not uids.is_empty():
			detail["item_uids"] = uids)
	events.defeated.connect(func(why: StringName): _set_phase(Phase.DEFEATED, why))
	events.boss_defeated.connect(func(_n: MapNode): boss_cleared = true)
	if Night.chosen(self):     # NIGHT-01
		events.boss_defeated.connect(func(_n: MapNode) -> void: Night.break_dawn(self))
		events.battle_finished.connect(func(_n: MapNode, r: BattleResult, _won: bool) -> void: Night.fought(self, r))
		events.search_opened.connect(func(_n: MapNode, s: SearchSession) -> void: _night_search(s))
		board.changed.connect(_look_again)
	events.bind(travel)
	# 进入的那一次检查插在节点事件前面（bind 把 handle 挂上了，这里再包一层）
	travel.on_node_event = _on_arrive
	travel.entering.connect(_role_arrival)
	if weather == Weather.MILD:
		travel.entering.connect(_melt_ice)     # WEATHER-02：被猎手拦在路上的不算走过
	wire_free_steps()
	travel.slow_every = RainSnow.slow_every(weather)     # RAIN-SNOW-01
	travel.steps_given = func() -> int: return SkyEvents.steps_given(self)     # NIGHT-EVENT-01
	travel.arrival_gate = _arrival_gate     # 134：猎手战插在进点的事件队列前面
	travel.moved.connect(func(i: MoveIntent, _first: bool):
		Night.stepped(self)
		pen.walked(i.to_id)     # MARK-01
		RoadSigns.moved(self, i)     # SIGN-01
		RoadSigns.arrive(self, i.to_id)
		_reveal_intel(i.to_id))
	travel.moved.connect(func(i: MoveIntent, _first: bool): RoleRun.of(self).moved(self, i, true))     # 478
	travel.arrival_cancelled.connect(func(i: MoveIntent, _first: bool): RoadSigns.turned_back(self, i))
	travel.arrival_cancelled.connect(func(i: MoveIntent, _first: bool): RoleRun.of(self).moved(self, i, false))
	events.shop_opened.connect(func(n: MapNode, s: ShopSession) -> void: RoleRun.of(self).shop_opened(self, n, s))
	# 082：技能与信力
	_ensure_skills()
	hooks.register(&"load_level", fight_load_level)     # MAP04-C：秤砣巨像开战称包
	hooks.register(&"fight_span", func(on: bool) -> void:     # TECH-NEW-01
		if KnackModule.of(self) != null:
			KnackModule.of(self).fight_span(on))
	hooks.register(&"prepare_foe", func(foe: CombatantSpec) -> void: FoePrepare.apply(self, foe))     # HUNTER-02
	hooks.register(&"snatch_aim", snatch_aim)     # RIDGE-BOSS-02：雷羽母鹫
	hooks.register(&"snatch_plan", snatch_plan)
	hooks.register(&"catalog_plan", catalog_plan)     # RUINS-BOSS-03
	hooks.register(&"preview_spec", compile_player.bind(true))     # RIDGE-BOSS-03
	hooks.register(&"snare_target", func(me: CombatantSpec) -> int: return BranchSnare.target_of(battle_board(), me))     # MAP06-D：合抱老树
	hooks.register(&"shop_open", func(node: MapNode) -> void:
		CampFair.on_shop(self, node)     # FAIR-01
		SkyEvents.on_shop(self, node))     # NIGHT-EVENT-01
	hooks.register(&"enemy_content", func(content: Dictionary) -> Dictionary: return SkyEvents.soften(self, Night.rush(self, fought_content(content))))     # NIGHT-02；ELITE-01：仿剑客学最左上那把
	hooks.register(&"fight_stake", func(me: CombatantSpec, loss_cost: int) -> void: RoleRun.of(self).fight_stake(self, me, loss_cost))     # 478
	hooks.register(&"fight_settled", func(result: BattleResult) -> void: RoleRun.of(self).fight_settled(self, result))
	hooks.register(&"before_battle", func(me: CombatantSpec, enemy: CombatantSpec, type: StringName) -> void:
		var raid := P07AndreusTen.ambush_boost(self, type)     # P07-L1-18：暗记让这一次偷袭多削（与基础合并只取整一次）
		_bag_count_at_battle = Feats.bag_count(self)
		if HullModule.of(self) != null:
			HullModule.of(self).note_fight()     # COMM-03
		StarRoad.fought(self)     # STAR-LINES-02
		RoleRun.of(self).fight_started(self, me, type)
		skills.prepare_battle(me, enemy)     # 开打前：立了旗的技能改双方的战斗单位
		P07AndreusTen.ambush_restore(self, raid)
		P07AndreusTen.before_battle(self, enemy, type)     # P07-L1-18：洞察让敌方首动推迟
		P07AndreusTen.dodge_before(self, me, type)     # P07-L1-18 A2：安德烈乌斯的【闪避】（假退、躲藏、先手准备、普通升级五张）
		FellMark.before_battle(self, me, events.fight_enemy, type)     # FELL-01
		OldMapEvents.before_battle(self, enemy, events.fight_enemy)     # EVENT-MORE-03
		EarthHeavenPerk.consume_jade(self))     # 大地之神【玉石俱焚】：伤害已经编进去了，这一下把那件消耗掉
	faith_power = FaithPower.new()
	faith_power.setup(self)
	_wire_faith_power()
	board.changed.connect(refresh_encumbrance)     # 129
	board.changed.connect(_watch_changes)     # TRANSFORM-01：腾出地方来了
	events.battle_finished.connect(func(_n: MapNode, r: BattleResult, won: bool): ItemChangeRun.on_battle(self, r, won))
	events.battle_finished.connect(func(_n: MapNode, r: BattleResult, _won: bool): OldCharmRun.on_battle(self, r))     # CHARM-ID-01
	travel.moved.connect(func(i: MoveIntent, _first: bool): ItemChangeRun.on_moved(self, i))
	stepped.connect(func(_id: int, _why: StringName): settle_changes())
	events.battle_finished.connect(func(_n: MapNode, r: BattleResult, _won: bool): CursedRun.on_battle(self, r))     # CURSE-01
	travel.moved.connect(func(_i: MoveIntent, _first: bool): CursedRun.on_moved(self))
	travel.moved.connect(func(_i: MoveIntent, _first: bool): LaterEvents.arrived(self, true))     # LATER-01
	travel.arrival_cancelled.connect(func(_i: MoveIntent, _first: bool): LaterEvents.arrived(self, false))
	stepped.connect(func(_id: int, _why: StringName): LaterEvents.stepped(self))
	events.battle_finished.connect(func(_n: MapNode, _r: BattleResult, _won: bool): LaterEvents.fought(self))
	board.changed.connect(_favor_outfits)     # SET-01
	_favor_outfits()
	_encumbrance_level = encumbrance_level()
	refresh_encumbrance()


## 信力的行为（082）：一局里的事喂给激活信仰的行为构件。哪些事、载荷长什么样见 [FaithDeed]
func _wire_faith_power() -> void:
	board.placed.connect(_placed)
	wallet.changed.connect(func(_b: int, delta: int, r: StringName): RoleRun.of(self).money_moved(self, delta, r))     # 478
	wallet.changed.connect(func(_b: int, delta: int, r: StringName):
		if r == &"bet" or r == PawnBoard.PAWN or r == PawnBoard.REDEEM or (r == FoePrepare.SNATCHED and delta < 0):
			return     # 赌桌、押台上来回的钱不算赚到、花掉
		if delta > 0:
			faith_power.credit(&"earn_money", {"amount": delta})
		elif delta < 0:
			faith_power.credit(&"spend_money", {"amount": -delta}))
	# 093：打完一场把这一场的账汇总喂进去（造成 / 受到的伤害按类型、回血、每件出手几次）
	# 猎手战不是节点类型，是插进当前点的事件：按 hunter 记，不按脚下那个点的类型
	events.battle_finished.connect(func(n: MapNode, r: BattleResult, won: bool):
		var t := StringName(String(events.last_battle.get("type", "")))
		if t != HunterSystem.TYPE:
			t = NodeEvents.effective_type(n) if n != null else &""
		# 信仰重构 A：记给开战那一刻的有效信仰（编译快照 [member CombatantSpec.faith]），不回头看此刻的背包
		var me: CombatantSpec = events.last_battle.get("player", null) as CombatantSpec
		var snap := FaithTags.id_of_tag(me.faith) if me != null else active_faith_id()
		var summary := battle_summary(r, won, board, t)
		last_mechanic = summary["mechanic"]     # 信仰重构 C：给紧接着的掉落看（狩猎三阶）；不存档
		# 信仰重构 D：秒杀不算打了一场 —— 不记战斗的经验值（不能拿跳过战斗换「打赢」那份）；372：祈愿删了
		if bool(events.last_battle.get("smite", false)):
			return
		faith_power.credit(&"battle", summary, snap))
	travel.moved.connect(func(i: MoveIntent, first: bool):
		var n := map.get_node(i.to_id) if map != null and map.has_node(i.to_id) else null
		faith_power.credit(&"travel", {"steps": travel.clock.total, "first_visit": first, "node_type": String(n.type) if n != null else ""}))
	# 134：输给驱逐档、视为没进：步数照算，进点不算（不带 first_visit —— 「进入节点」那条不认）
	travel.arrival_cancelled.connect(func(i: MoveIntent, _first: bool):
		var n := map.get_node(i.to_id) if map != null and map.has_node(i.to_id) else null
		faith_power.credit(&"travel", {"steps": travel.clock.total, "node_type": String(n.type) if n != null else ""}))
	vitality.spent_actual.connect(func(delta: int, reason: StringName): RoleRun.of(self).vitality_spent(self, delta, reason))
	vitality.spent_actual.connect(func(_delta: int, reason: StringName): FellMark.note_spent(self, reason))     # FELL-01
	vitality.changed.connect(func(_c: int, _m: int, delta: int, _r: StringName):
		if delta > 0:
			RoleRun.of(self).vitality_restored(self, delta, _r)
		if delta < 0:
			faith_power.credit(&"vitality_change", {"delta": delta}))
	events.search_opened.connect(func(_n: MapNode, session: SearchSession):
		if session != null:
			session.searched.connect(func(_found: Array[StringName], _enc: Dictionary): faith_power.credit(&"explore", {})))
	events.option_chosen.connect(func(n: MapNode, option: EventOption):
		Feats.on_choice(self, n)     # ACH-02
		var tags: Array = []
		for t in option.tags:
			tags.append(String(t))
		faith_power.credit(&"event_choice", {"tags": tags}))


## TRANSFORM-01：等着地图说一声的变样，一条 = {"inst": 变完的那件（口袋没有）, "was": 原来的定义, "gifts": 掉在地上的}。不进存档
var change_news: Array[Dictionary] = []


## 摆法变了：有够了数、在等地方的，等这一下拖放收尾再变
func _watch_changes() -> void:
	if ItemChangeRun.waiting(self):
		settle_changes.call_deferred()


func settle_changes() -> void:
	if ItemChangeRun.settle(self):
		item_changed.emit()


## SET-01：身上有一套旧行头里的一件，同一套的另外几件更容易出现
func _favor_outfits() -> void:
	if items != null:
		items.set_favored(Outfits.wanted(board))


func _placed(inst: ItemInstance) -> void:
	if inst == null or inst.def == null or _merchant_owns(inst.uid):
		return
	var shop := events.current_shop if events != null else null
	if shop != null and shop.returning:
		return
	_grant_temp(inst)
	var first := not placed_ids.has(String(inst.def.id))
	placed_ids[String(inst.def.id)] = true
	lore.meet(inst.def.id)
	faith_power.credit(&"place_item", {"value": ItemValue.of(inst.def), "id": String(inst.def.id), "tags": _tag_strings(inst.def),
		"rarity": inst.def.rarity, "first_in_run": first})


## P04：构筑小样的新局里，奉大地时首件经普通搜索或正常战利品取得、正式入包的清单盾挂上「大地守护」（每次远征一次）
func _grant_temp(inst: ItemInstance) -> void:
	if not build_sample or board == null or not board.has_item(inst.uid) or board.bag_of(inst.uid) == GridInventory.EMPTY_UID:
		return
	var source := String((item_sources.get(str(inst.uid), {}) as Dictionary).get("source", ""))
	TempLayers.grant(inst, TempLayers.EARTH_GUARD, source, active_faith_id(), temp_issued)


## P04：改信脱离大地，挂着的大地守护清掉，次数不退（有效信仰一时断开只是休眠，编译时不算，不清）
func _drop_temp_on_convert() -> void:
	if temp_issued.is_empty() or selected_faith == TempLayers.EARTH:
		return
	for inst in _owned_now() + (pawn.board.items() if pawn != null else []):
		TempLayers.clear(inst as ItemInstance)


func _merchant_owns(uid: int) -> bool:
	return events != null and events.current_shop != null and events.current_shop.is_merchants(uid)


## P05-3 蓝档：按定义记一次「探索发现」（[member found_ids]）
func note_found(item: ItemInstance) -> void:
	if item != null and item.def != null:
		found_ids[String(item.def.id)] = true
		found_marks[str(item.uid)] = String(item.def.id)
## QA-Entrust-Gift：来源账明确记着「试用配发」、且记下的定义和实物一致 —— 只认这一种，不按定义猜
func issued_by_record(inst: ItemInstance) -> bool:
	if inst == null or inst.def == null:
		return false
	var row := item_sources.get(str(inst.uid), {}) as Dictionary
	# 整合 P06-2：牺牲匣、旧背包也记 trial 来源，但它们按 P06-2 照常结算；只有能远程托付的信使背囊算配发本体
	return inst.def.bag_entrust_uses > 0 and String(row.get("source", "")) == "trial" and String(row.get("def", "")) == String(inst.def.id)


## 旧档补记号：棋盘、地上、托付格子里来源账认得出的配发本体打上 [constant ItemInstance.ISSUED_KEY]。
## 自己买的、捡的、来源不明的同款一件不动。返回补了几件
func backfill_issued(extra: Array = []) -> int:
	var n := 0
	var seen := _owned_now()
	seen.append_array(extra)
	for raw in seen:
		var inst := raw as ItemInstance
		if inst != null and not inst.is_issued() and issued_by_record(inst):
			inst.state[ItemInstance.ISSUED_KEY] = "trial"
			n += 1
	return n


## 来源不代表所有权。成交前即使已经拖到棋盘，货物也仍属于商人。
## P06-2A：存档里的放行名单 → id → 档位（0～4 的整数）。不是构筑小样的局、格式不对的条目一律不认
static func read_p06_bags(raw: Variant, sample: bool, p_items: ItemDatabase) -> Dictionary:
	if not sample:
		return {}
	return P06BagAccess.read_snapshot(raw, p_items)     # QA-Bag-Save：按配置名单与档位核对，异常项整份不认


func record_source(item: ItemInstance, source: String, parents: Array = [], source_uid: int = -1) -> void:
	var key := str(item.uid)
	if not item_sources.has(key):
		var row := {"source": source, "def": String(item.def.id)}
		if source_uid >= 0:
			row["source_uid"] = source_uid
		if not parents.is_empty():
			row["parents"] = parents.duplicate()
		item_sources[key] = row


func _trade_committed(got: Array, gave: Array, paid: int, change: int, node_id: int) -> void:
	var bought := []
	var sold := []
	for item: ItemInstance in got:
		record_source(item, "shop")
		bought.append(item.uid)
		if board.has_item(item.uid):
			_placed(item)
	for item: ItemInstance in gave:
		record_source(item, "found")
		found_marks.erase(str(item.uid))     # P05-3 紫档：卖出成交，这一件的带出资格作废（回购不恢复）
		StoryLedger.on_sold(self, item)     # ITEM-STORY-01：旧经历到此为止
		TempLayers.clear(item)     # P04：出售成交清除临时层；回购不重发（次数记在 temp_issued）
		sold.append(item.uid)
	trades.append({"index": trades.size() + 1, "node": node_id, "bought": bought, "sold": sold, "paid": paid, "change": change})


## 104：道具获得的对账 —— 棋盘 + 地上 + 保险箱里没对过账的实例各发一次 `item_acquired`（不逐个容器接信号，一处对账）。
## 离开一个点（走一步 / 被挪走）时调；测试也可以直接调。返回这次新对上的件数
func reconcile_owned() -> int:
	var fresh := 0
	for inst in _owned_now():
		var item := inst as ItemInstance
		if item == null or item.def == null or owned_uids.has(item.uid):
			continue
		if _merchant_owns(item.uid):
			continue
		record_source(item, "found")
		owned_uids[item.uid] = true
		fresh += 1
		var first := not acquired_ids.has(String(item.def.id))
		acquired_ids[String(item.def.id)] = true
		if faith_power != null:
			faith_power.credit(&"item_acquired", {"id": String(item.def.id), "tags": _tag_strings(item.def),
				"cells": ItemVolume.cells_of(item.def), "rarity": item.def.rarity, "first_in_run": first})
	return fresh


## 开局（或读一份没有这笔账的老存档）：身上已有的全记成对过账，不给点
func _seed_owned() -> void:
	for inst in _owned_now():
		var item := inst as ItemInstance
		if item != null and item.def != null:
			record_source(item, "departure")
			owned_uids[item.uid] = true
			acquired_ids[String(item.def.id)] = true
			item.mark_run_in()     # 281：带进来的法杖记一笔，带回基地才算一次进出
			item.set_basis(ItemValue.of_instance(item))     # 319：带进来的是本金，带出去不算战利分


## 305：知道这张合成配方吗 —— 这一局学到的，或局外早就知道的（[Lore]）
func knows_recipe(id: StringName) -> bool:
	return lore.knows_recipe(id) or (meta != null and meta.lore.knows_recipe(id))


## 305：认识这件道具吗（同上）。312：按原件家族认（认识普通件 = 认识它的赐福版，反过来也一样；方案 §4）
func has_met(id: StringName) -> bool:
	for f in FusionResolve.family(items, id, faith_defs.keys()):
		if lore.has_met(f) or (meta != null and meta.lore.has_met(f)):
			return true
	return false


func _owned_now() -> Array:
	var out: Array = []
	if board != null:
		out.append_array(board.items())
	if storage != null:
		out.append_array(storage.items())
	var safe := self.modules.get(SafeModule.ID) as SafeModule
	if safe != null and safe.inventory != null:
		out.append_array(safe.inventory.items())
	var chill := self.modules.get(ChillModule.ID) as ChillModule
	if chill != null and chill.pit != null:
		out.append_array(chill.pit.items())     # 放上火堆还没点的照样是手上的
	if cart != null:
		out.append_array(cart.bed.items())     # 车斗里还没推走的也是
	return out


static func _tag_strings(def: ItemDef) -> Array:
	var out: Array = []
	for t in def.tags:
		out.append(String(t))
	return out


func _set_phase(p: int, reason: StringName) -> void:
	if phase == p:
		return
	if not is_over() and p in [Phase.EXTRACTED, Phase.DEFEATED]:
		var bell := BellModule.of(self)
		if bell != null:
			bell.settle(true)     # BELL-01：欠着的时间算进这一趟
		RoleRun.of(self).ending(self, p == Phase.EXTRACTED)     # 478
		RoleEvents.ending(self)     # ROLE-EVENT-01
		var roots := module(RootModule.ID) as RootModule
		if roots != null:
			roots.settle(p == Phase.EXTRACTED)     # MAP06-B
	phase = p
	end_reason = reason if is_over() else &""
	phase_changed.emit(phase, reason)
#endregion


#region 存档
func to_dict() -> Dictionary:
	var store_data := LockedStore.snapshot(self,locked_store)
	# 审查 B1：开着的搜索会话不进存档（存档那一刻视为离开），离开时收获本来就交到待拾取 —— 存档这里照做，搜到的不丢
	var search_haul: Variant = null
	if events.current_search != null and events.current_search.haul() != null and events.current_search.haul().item_count() > 0:
		search_haul = events.current_search.haul().to_dict()
	var loot_dict: Variant = null
	if pending_loot != null:
		loot_dict = pending_loot.to_dict()
	var out := {
		"version": SAVE_VERSION,
		"seed": run_seed,
		"run_id": run_id,
		"departed": departed,
		"chapter": String(chapter.id),
		"character": String(character_id),
		"map_scale": String(map_scale),
		"resource_pick": resource_pick,
		"difficulty": String(difficulty_id),
		"difficulty_rules": difficulty_rules,
		"intel_seen": intel_seen.keys(),
		"intel_at": _intel_at,     # MOD-276
		"hunters": retained_hunters.to_dict() if retained_hunters != null else hunters_saved.duplicate(true),
		"erosion": travel.retained_erosion.to_dict() if travel != null and travel.retained_erosion != null else erosion_saved.duplicate(true),
		"phase": phase,
		"end_reason": String(end_reason),
		"map": map.to_dict(),
		"travel": travel.to_dict(),
		"vitality": vitality.to_dict(),
		"wallet": wallet.to_dict(),
		"board": board.to_dict(),
		"storage": storage.to_dict(),
		"rng": rng.to_dict(),
		"events": {"searches_closed": events.searches_closed, "last_handled": events.last_handled_id, "pending": events.pending.duplicate(), "losses_forgiven": events.losses_forgiven,
			"pending_battle": events.pending_battle.duplicate(true),
			"pending_ransom": events.pending_ransom.duplicate(true),     # 256：读档回来还在天平上
			"held_option": events.held_option.duplicate(true),     # 作者 12-05：被猎手打断的那个选项剩下的事
			"search_haul": search_haul},
		"skills": skills.to_dict(),
		"faith_selection": {"selected_id": String(selected_faith)},     # 信仰重构 A：只存选择，有效信仰读档后由棋盘重建
		"faith_access": {"enabled": faith_enabled, "bless": faith_bless, "xp_bonus": faith_xp_bonus, "opening_extra": opening_extra_choice,
			"rerolls": faith_rerolls, "skips": faith_skips, "convert": faith_convert, "still": faith_still, "late": faith_late,
			"temples": faith_temples.map(func(g: StringName) -> String: return String(g)), "converted": faith_converted},     # 377：只加带默认值的字段，不升版
		"faith_power": faith_power.to_dict(),     # 372：经验值在局内成长模块里（`modules.level`）；这里只剩没装模块时的后备池
		"faith_history": faith_power.history_to_array(),     # 104
		"owned_uids": owned_uids.keys(),
		"item_sources": item_sources.duplicate(true),
		"trades": trades.duplicate(true),
		"acquired_ids": acquired_ids.keys(),
		"placed_ids": placed_ids.keys(),
		"lore": lore.to_dict(),
		"pending_loot": loot_dict,
		"boss_cleared": boss_cleared,
		"tally": tally.duplicate(),
		"searched_nodes": searched_nodes.keys(),     # 224
		"buffs": {"meta": meta_buff_ids()},     # 一局里拿到的在 modules.buff 下（101）
		"battle_scale": BATTLE_SCALE,     # 388：战斗时长拉长那一版的数值；老档没有这个键 = 写死的敌人数值还是旧的
		"module_switches": _switches.duplicate(),
		"module_manifest": RunModuleManifest.VERSION,     # MOD-04：开关表版本；本局、续玩、回放读同一版
		"paused_modules": _paused.keys(),
		"held_hunter": _held_hunter.duplicate(true),
		"mod07": mod07.to_dict(),
		"mod08": mod08.duplicate(true),     # MOD-10：物品构筑开关快照
		"mod09": mod09.to_dict(),     # MOD-10：进度与辅助开关快照
		"mod09_ledger": mod09_ledger.to_dict(),     # MOD-10：本局已写过回放与统计的胜利事件号
		"mod175_order": battle_order.to_dict() if battle_order != null else {},     # MOD-186：场次序号（跨进程重试复用）
		"mod06": module_inputs.get(Mod06Run.INPUT, {}),     # MOD-07：地图开关这一趟的快照（建图时冻结）
		"ground_kept": ground_kept.to_dict() if ground_kept != null and not ground_kept.nodes.is_empty() else {},
		"module_skipped": _saved_skips(),
		"modules": _modules_to_dict(),     # 101：每个模块自己的状态；加模块 = 新键、带默认值，不升版
	}
	if weather != &"":
		out["weather"] = {"kind": String(weather), "seen": fog_seen.keys()}     # WEATHER-01：晴天不写键
	if not pen.is_empty():
		out["pen"] = pen.to_dict()     # MARK-01：没做过记号不写键
	if Night.chosen(self):
		out["night"] = Night.save(self)     # NIGHT-01：白天不写键
	if not gallery.is_empty():
		out["gallery"] = gallery.duplicate(true)
	if not fair.is_empty():
		out["fair"] = fair.duplicate()     # FAIR-01
	if not exhibit.is_empty():
		out["exhibit"] = exhibit.duplicate(true)
	if PawnBoard.left(self) > 0:
		out["pawn"] = pawn.to_dict()
	if not event_chain.is_empty():
		out["event_chain"] = event_chain.duplicate(true)     # CHAIN-01
	if not later.is_empty():
		out["later"] = later.duplicate(true)     # LATER-01
	if not gardener.is_empty():
		out["gardener"] = gardener.duplicate(true)
	if not escape.is_empty():
		out["escape_bag"] = escape.duplicate(true)     # ESCAPE-BAG-01
	if not temp_issued.is_empty():
		out["temp_issued"] = temp_issued.duplicate(true)     # P04：没有不写键，旧档逐字节不变
	if not earth_events.is_empty():
		out["earth_events"] = earth_events.duplicate(true)     # P07-1D：没有不写键
	if not earth_trial.is_empty():
		out["earth_trial"] = earth_trial.duplicate(true)     # P07-1E
	if marcus_guard:
		out["marcus_guard"] = true     # P07-L1-20
	if not earth_tools.is_empty():
		out["earth_tools"] = earth_tools.duplicate()     # 都没开的局不写键
	if not earth_pref.is_empty():
		out["earth_pref"] = earth_pref.duplicate(true)     # P07-1F
	if not earth_avoid.is_empty():
		out["earth_avoid"] = earth_avoid.duplicate(true)     # P07-L1-01
	if not hunt_run.is_empty():
		out["hunt_run"] = hunt_run.duplicate(true)     # P07-L1-03
	if not sun_run.is_empty():
		out["sun_run"] = sun_run.duplicate(true)     # P07-L1-05
	if not brute_delay_run.is_empty():
		out["brute_delay_run"] = brute_delay_run.duplicate(true)     # P07-L1-10
	if not nature_graft_run.is_empty():
		out["nature_graft_run"] = nature_graft_run.duplicate(true)     # P07-L1-11
	if not skill_yield_run.is_empty():
		out["skill_yield_run"] = skill_yield_run.duplicate(true)     # P07-L1-12
	if not battle_receipt.is_empty():
		out["battle_receipt"] = battle_receipt.duplicate(true)     # P07-L1-15
	if not encounter_actions.is_empty():
		out["encounter_actions"] = P07EncounterActions.save_of(self)     # P07-L1-16
	if not theft_settlement.is_empty():
		out["theft_settlement"] = P07TheftSettlement.save_of(self)     # P07-L1-17
	if not andreus_ten.is_empty():
		out["andreus_ten"] = P07AndreusTen.save_of(self)     # P07-L1-18
	if build_sample:
		out["build_sample"] = build_sample_version
	if not library.is_empty():
		out["library"] = library.duplicate(true)
		out["library_destination"] = library_destination
	if ballast_spent:
		out["ballast_spent"] = true     # TECH-TUNE-01：没用过不写键
	if not boots.is_empty():
		out["boots"] = boots.duplicate()     # GLOVE-01
	if not cursed.is_empty():
		out["cursed"] = cursed.duplicate(true)     # CURSE-01
	if not guests.is_empty():
		out["guests"] = guests.map(func(id: StringName) -> String: return String(id))     # EVENT-MORE-02
	if not rep_moves.is_empty():
		out["rep_moves"] = rep_moves.duplicate()
	if not sides.is_empty():
		out["sides"] = sides.duplicate()     # DISPUTE-01
	if not unopened.is_empty():
		out["unopened"] = unopened.duplicate()     # PACE-01
	if not loft.is_empty():
		out["loft"] = loft.duplicate(true)
	if not ice_road.is_empty():
		out["ice_road"] = ice_road.duplicate(true)
	if not bunkhouse.is_empty():
		out["bunkhouse"] = bunkhouse.duplicate(true)
	if cart != null and cart.bed.item_count() > 0:
		out["cart"] = cart.bed.to_dict()
	if not root_house.is_empty():
		out["root_house"] = root_house.duplicate(true)
	if not side_pick.is_empty():
		out["side_pick"] = side_pick.duplicate(true)
	if not rolling_hold.is_empty():
		out["rolling_hold"] = rolling_hold.duplicate(true)
	if not cloud.is_empty():
		out["cloud"] = cloud.duplicate(true)
	if not smoke.is_empty():
		out["smoke"] = smoke.duplicate(true)
	if ways_out:
		out["ways_out"] = true
	if boss_stay != BossStay.ASK:
		out["boss_stay"] = int(boss_stay)
	if odd_shops:
		out["odd_shops"] = true
	if not race.is_empty():
		var payload := race.duplicate(true)
		payload["destination"] = library_destination
		out["supply"] = payload
		out["supply_check"] = JSON.stringify(JSON.parse_string(JSON.stringify(payload))).sha256_text()
	if sign_node >= 0 and not is_over() and not boss_cleared:
		out["core_sign"] = [sign_node, sign_enemy, sign_shown, sign_done, _sign_arrival]
	if hourglass_station_node >= 0 and not is_over() and not boss_cleared:
		if station_destination:
			out["station_destination"] = true
		out["hourglass_station"] = [hourglass_station_node, hourglass_station_core, 1 if hourglass_station_used else 0]
	if guardian_rack_node >= 0 and not is_over() and not boss_cleared:
		if rack_destination:
			out["rack_destination"] = true
		out["guardian_rack"] = [guardian_rack_node, guardian_rack_core, 1 if guardian_rack_used else 0]
	if clock_vent_node >= 0 and not is_over() and not boss_cleared:
		if clock_vent_destination:
			out["clock_vent_destination"] = true
		out["clock_vent"] = [clock_vent_node, clock_vent_core, 1 if clock_vent_used else 0]
	if not store_data.is_empty():
		out["locked_store"] = store_data
	if not scene.is_empty():
		out["scene"] = scene.duplicate(true)     # SCENE-01
	if magus_lamp_node >= 0 and not is_over() and not boss_cleared:
		if magus_lamp_destination:
			out["magus_lamp_destination"] = true
		out["magus_lamp"] = [magus_lamp_node, magus_lamp_core, 1 if magus_lamp_used else 0]
	if not core_reward.is_empty():
		out["core_reward"] = core_reward.duplicate(true)
		out.core_reward.pending = pending_loot != null and pending_loot == core_reward_box
	if not core_encounter.is_empty():
		out["core_encounter"] = core_encounter.duplicate()
	if not affix_clues.is_empty():
		out["affix_clues"] = affix_clues.duplicate()
	if p06_parcel:
		out["p06_parcel"] = true     # P06-3 r2
	P06ParcelTrip.to_save(self, out)     # P06-4 r2
	if loot_commits > 0:
		out["loot_commits"] = loot_commits
	if not found_ids.is_empty():
		out["found_ids"] = found_ids.keys()     # P05-3 蓝档：没有不写键
	if not found_marks.is_empty():
		out["found_marks"] = found_marks.duplicate()     # P05-3 紫档：没有不写键
	if not item_story.is_empty():
		out["item_story"] = item_story.duplicate(true)     # ITEM-STORY-01：没有不写键
	if core_negotiated:
		out["core_negotiated"] = true     # ROLE-MERCHANT-01
	LinkedTrip.to_save(self, out)
	if not faithless_run.is_empty():
		out["faithless_run"] = faithless_run.duplicate(true)     # P07-L1-04：没有不写键，旧档逐字节不变
	if star_core.used():
		out["star_core"] = star_core.to_dict()
	if not p06_bags.is_empty():
		var bags := {}
		for id in p06_bags:
			bags[String(id)] = int(p06_bags[id])
		out["p06_bags"] = bags     # P06-2A
	return out


## 173 §3.2.2：读档时原位放不回的一件（形状 / 尺寸改了）—— 先在原容器 [param home] 里找个空位，再落到地上（暂存区 = 当前点的地，159），
## 都不行才按价值折进钱包。每一步都记进 [member repair]
func rehome(inst: ItemInstance, home: GridInventory, from: String) -> void:
	if inst == null or inst.def == null:
		return
	if home != null and home.try_add(inst):
		if repair != null:
			repair.rehome(inst.def.id, from, from)
		return
	if storage != null and storage.insert(inst):
		if repair != null:
			repair.rehome(inst.def.id, from, "storage")
		return
	var value := ItemValue.of_instance(inst)
	if wallet != null:
		wallet.earn(value, &"save_repair")
	if repair != null:
		repair.refund(inst.def.id, value, from)


## 388：老档图上每个点的写死敌人数值按新倍数换算
static func _rescale_battle_numbers(p_map: MapGraph) -> void:
	if p_map == null:
		return
	for id in p_map.node_ids():
		var node := p_map.get_node(id)
		if node != null:
			rescale_content(node.content)


## 388：一份节点内容里写死的 `base_stats`：生命上限 ×[constant LEGACY_HP_SCALE]（取整到 5），耐力上限与回复 ×[constant LEGACY_STAMINA_SCALE]
static func rescale_content(content: Dictionary) -> void:
	var over = content.get("base_stats", null)
	if not (over is Dictionary):
		return
	var b := over as Dictionary
	if b.has("max_hp"):
		b["max_hp"] = maxf(5.0, 5.0 * floorf(float(b["max_hp"]) * LEGACY_HP_SCALE / 5.0 + 0.5))
	for key in ["max_stamina", "regen_stamina"]:
		if b.has(key):
			b[key] = float(b[key]) * LEGACY_STAMINA_SCALE


## 显式清除一份未装载或未知模块的存档数据（MOD-04）。已装载的模块自己管状态，不能从这里删。
## 清除后再存读不会复活。
func drop_module_state(key: StringName) -> bool:
	if key == &"" or modules.has(key) or not modules_saved.has(String(key)):
		return false
	modules_saved.erase(String(key))
	return true


func _modules_to_dict() -> Dictionary:
	# 无法识别或暂时未装的模块也保留原始存档。
	var out := modules_saved.duplicate(true)
	for mid in modules:
		out[String(mid)] = (modules[mid] as RunModule).to_dict()
	return out


## 局外带进来的 buff id（字符串，存档与校准快照用）
func meta_buff_ids() -> Array:
	var out: Array = []
	for id in meta_buffs:
		out.append(String(id))
	return out


## 读回来。章节、内容库由调用方给（[RunSave] 按 id 取章节）。开着的商店 / 搜索会话不存：
## 存档那一刻视为离开了那个点（随时可以离开，5.4）
## 173：[param report] 给了就记下放不回原位、挪到地上（或折钱）的道具；模块读档时也用它（[member repair]）
## 290：节点里存着的商人棋盘和包架（[ShopSession] 的 v2 存档），把里面的 uid 都占上
static func _reserve_shop_uids(p_map: MapGraph) -> void:
	if p_map == null:
		return
	for k in p_map.nodes:
		var node := p_map.nodes[k] as MapNode
		for raw: Dictionary in ShopSession.saved_items(node.content.get("shop", null) if node != null else null):
			ItemInstance.reserve_uid_above(int(raw.get("uid", 0)))


static func from_dict(
	d: Dictionary, p_chapter: ChapterDef, p_items: ItemDatabase, p_enemies: EnemyDatabase, p_sets: SetDatabase = null,
	report: SaveReport = null, current_switches: Variant = null
) -> RunState:
	if int(d.get("version", -1)) != SAVE_VERSION or p_chapter == null:
		return null
	var s := RunState.new()
	s.run_seed = int(d.get("seed", 0))
	s.link = LinkedTrip.read(d.get("link"))     # LINK-01：敌人生命、掉落深度都看它，先读
	s.run_id = String(d.get("run_id", ""))
	if s.run_id == "":
		s.run_id = ExperimentManifest.new_id("run")     # 老存档没有：读档这一刻起有，之前的记录照旧没有
	s.departed = bool(d.get("departed", false))
	s.chapter = p_chapter
	var signs: Variant = d.get("core_sign")
	if signs is Array and signs.size() == 5 and signs[1] is String:
		var valid := true
		for i in [0,2,3,4]:
			if typeof(signs[i]) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(float(signs[i])) or float(signs[i]) != floorf(float(signs[i])):
				valid = false
		if valid and signs[0] >= 0 and signs[2] >= 0 and signs[2] <= 2:
			s.sign_node = int(signs[0])
			s.sign_enemy = signs[1]
			s.sign_shown = int(signs[2])
			s.sign_done = int(signs[3])
			s._sign_arrival = int(signs[4])
	var record := CoreEncounter.clean(d.get("core_encounter"))
	if not record.is_empty() and p_chapter != null and record.chapter == String(p_chapter.id):
		s.core_encounter = record
	for clue in d.get("affix_clues", []):
		s.affix_clues.append(String(clue))
	if d.has("hourglass_station"):
		var hourglass_station_raw: Variant = d.get("hourglass_station")
		if hourglass_station_raw is Array and (hourglass_station_raw as Array).size() == 3:
			var hourglass_station_ok := true
			var hourglass_station_vals: Array[int] = []
			for i in 3:
				var v: Variant = (hourglass_station_raw as Array)[i]
				if typeof(v) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(float(v)) or float(v) != floorf(float(v)):
					hourglass_station_ok = false
					break
				hourglass_station_vals.append(int(v))
			if not hourglass_station_ok or hourglass_station_vals[2] not in [0, 1]:
				s.hourglass_station_invalid_save = true
			else:
				s.hourglass_station_node = hourglass_station_vals[0]
				s.hourglass_station_core = hourglass_station_vals[1]
				s.hourglass_station_used = hourglass_station_vals[2] != 0
		else:
			s.hourglass_station_invalid_save = true
	if d.has("guardian_rack"):
		var guardian_rack_raw: Variant = d.get("guardian_rack")
		if guardian_rack_raw is Array and (guardian_rack_raw as Array).size() == 3:
			var guardian_rack_ok: bool = true
			var guardian_rack_vals: Array[int] = []
			for i in 3:
				var value: Variant = (guardian_rack_raw as Array)[i]
				if typeof(value) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(float(value)) or float(value) != floorf(float(value)):
					guardian_rack_ok = false
					break
				guardian_rack_vals.append(int(value))
			if not guardian_rack_ok or guardian_rack_vals[2] not in [0, 1]:
				s.guardian_rack_invalid_save = true
			else:
				s.guardian_rack_node = guardian_rack_vals[0]
				s.guardian_rack_core = guardian_rack_vals[1]
				s.guardian_rack_used = guardian_rack_vals[2] != 0
		else:
			s.guardian_rack_invalid_save = true
	if d.has("clock_vent"):
		var clock_vent_raw: Variant = d.get("clock_vent")
		if clock_vent_raw is Array and (clock_vent_raw as Array).size() == 3:
			var clock_vent_ok: bool = true
			var clock_vent_vals: Array[int] = []
			for i in 3:
				var value: Variant = (clock_vent_raw as Array)[i]
				if typeof(value) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(float(value)) or float(value) != floorf(float(value)):
					clock_vent_ok = false
					break
				clock_vent_vals.append(int(value))
			if not clock_vent_ok or clock_vent_vals[2] not in [0, 1]:
				s.clock_vent_invalid_save = true
			else:
				s.clock_vent_node = clock_vent_vals[0]
				s.clock_vent_core = clock_vent_vals[1]
				s.clock_vent_used = clock_vent_vals[2] != 0
		else:
			s.clock_vent_invalid_save = true
	if d.has("magus_lamp"):
		var magus_lamp_raw: Variant = d.get("magus_lamp")
		if magus_lamp_raw is Array and (magus_lamp_raw as Array).size() == 3:
			var magus_lamp_ok: bool = true
			var magus_lamp_vals: Array[int] = []
			for i in 3:
				var value: Variant = (magus_lamp_raw as Array)[i]
				if typeof(value) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(float(value)) or float(value) != floorf(float(value)):
					magus_lamp_ok = false
					break
				magus_lamp_vals.append(int(value))
			if not magus_lamp_ok or magus_lamp_vals[2] not in [0, 1]:
				s.magus_lamp_invalid_save = true
			else:
				s.magus_lamp_node = magus_lamp_vals[0]
				s.magus_lamp_core = magus_lamp_vals[1]
				s.magus_lamp_used = magus_lamp_vals[2] != 0
		else:
			s.magus_lamp_invalid_save = true
	s.character_id = StringName(String(d.get("character", "")))
	s.map_scale = StringName(String(d.get("map_scale", "")))
	s.resource_pick = bool(d.get("resource_pick", false))     # 456：老档没有 = 随机
	s.ballast_spent = d.get("ballast_spent") is bool and d.ballast_spent     # TECH-TUNE-01
	s.boots = BootsRun.from_save(d.get("boots", {}))     # GLOVE-01
	s.cursed = CursedRun.from_save(d.get("cursed", {}))     # CURSE-01
	# 作者 11-28：383 的出生点偏向（`spawn_bias`）删了，老档里有就忽略。456：出征倾向也删了，老档的 `material_bias` 读到就忽略
	s.difficulty_id = StringName(String(d.get("difficulty", "")))
	s.difficulty_rules = String(d.get("difficulty_rules", ""))
	s._read_faith_access(d.get("faith_access", {}))     # 377：老档没有 = 照旧有信仰、有赐福
	s.faithless_run = P07FaithlessRun.restore(d.get("faithless_run", null))     # P07-L1-04
	for raw in d.get("intel_seen", []):     # 360 A11；旧档没有 = 空（开局之后走一步就补上）
		s.intel_seen[int(raw)] = true
	if d.get("weather") is Dictionary and Weather.known(StringName(String(d.weather.get("kind", "")))):     # WEATHER-01
		s.weather = StringName(String(d.weather["kind"]))
		for raw in d.weather.get("seen", []):
			s.fog_seen[int(raw)] = true
	Night.read(s, d.get("night"))     # NIGHT-01
	s._intel_at = int(d.get("intel_at", -2))     # MOD-276：旧档没有 = -2（读完按脚下补）
	s.hunters_saved = d.get("hunters", {}) if d.get("hunters", {}) is Dictionary else {}
	s.erosion_saved = d.get("erosion", {}) if d.get("erosion", {}) is Dictionary else {}
	s.items = p_items
	if p_items != null:
		p_items.set_local(p_chapter.local_items if p_chapter != null else [])     # HOUR-ITEM-01：读档同开局
	s.enemies = p_enemies
	s.sets = p_sets
	s._read_guests(d.get("guests"))     # EVENT-MORE-02
	s.sides = Sides.read(d.get("sides"))
	s.unopened = Pace.read(d.get("unopened"))     # PACE-01：先于规则
	if d.get("rep_moves") is Dictionary:
		for key in d.rep_moves:
			s.rep_moves[String(key)] = int(d.rep_moves[key])
	s._resolve_rules()
	s.map = MapGraph.from_dict(d.get("map", {}))
	s.pen = MapPen.from_save(d.get("pen"), s.map)     # MARK-01
	_drop_safe_nodes(s.map)     # 456：保险箱点删了，老档里的改成岔路
	if int(d.get("battle_scale", 0)) < BATTLE_SCALE:
		_rescale_battle_numbers(s.map)
	_reserve_shop_uids(s.map)     # 290：开过的店，棋盘上的道具存在节点里 —— 之后新建的 uid 别和它们撞号
	RoleRun.by_id(StringName(String(d.get("character", "")))).restoring(d)     # 478
	s.travel = MapTravel.from_dict(d.get("travel", {}), s.map)
	HourglassStation.sanitize(s)
	if s.hourglass_station_node >= 0 and s.hourglass_station_node == s.travel.current_id:
		s.station_destination = d.get("station_destination") is bool and d.station_destination
	GuardianRack.sanitize(s)
	if s.guardian_rack_node >= 0 and s.guardian_rack_node == s.travel.current_id:
		s.rack_destination = d.get("rack_destination") is bool and d.rack_destination and GuardianRack.is_at_station(s)
	ClockVentStation.sanitize(s, d.get("core_reward"))
	if s.clock_vent_node >= 0 and s.clock_vent_node == s.travel.current_id:
		s.clock_vent_destination = d.get("clock_vent_destination") is bool and d.clock_vent_destination and ClockVentStation.is_at_station(s)
	MagusLamp.sanitize(s, d.get("core_reward"))
	if s.magus_lamp_node >= 0 and s.magus_lamp_node == s.travel.current_id:
		s.magus_lamp_destination = d.get("magus_lamp_destination") is bool and d.magus_lamp_destination and MagusLamp.is_at_station(s)
	if d.get("module_skipped") is Dictionary:
		for key in d.module_skipped:
			s._skipped[String(key)] = clampi(int(d.module_skipped[key]), 0, s._clock_total())
	s.vitality = Vitality.from_dict(d.get("vitality", {}))
	s.wallet = Wallet.from_dict(d.get("wallet", {}))
	s.repair = report
	var lost: Array = []     # 173：原位放不回的，等地上读回来再安置
	if d.get("star_core") is Dictionary:
		s.star_core.restore(d.star_core)
	s.board = GridInventory.from_dict(d.get("board", {}), p_items, Vector2i.ZERO, lost)
	s.storage = ItemStash.from_dict(d.get("storage", {}), p_items)
	s.pawn = PawnBoard.from_save(d.get("pawn", null), p_items, lost)
	for inst in lost:
		s.rehome(inst, s.board, "board")
	# 正式读档传当前配置（空表也有效）。未传配置的回放和工具按原快照还原。
	s._read_switches(current_switches if current_switches is Dictionary else d.get("module_switches"))
	if d.get("mod06") is Dictionary and not (d.mod06 as Dictionary).is_empty():
		s.module_inputs[Mod06Run.INPUT] = (d.mod06 as Dictionary).duplicate(true)
	if not current_switches is Dictionary and d.get("mod07") is Dictionary:
		s.mod07 = Mod07Config.from(d.mod07)
	if d.get("mod08") is Dictionary:
		if current_switches is Dictionary:
			for key in Mod08ItemKeys.keys():
				if not Mod08ItemKeys.on(d.mod08, key) and s.item_on(key):
					s.mod08_resuming.append(key)     # MOD-10：停用期间的位置变化不补算
		else:
			s.mod08 = (d.mod08 as Dictionary).duplicate(true)
			s.mod08["version"] = int(s.mod08.get("version", Mod08ItemKeys.VERSION))     # 读回的数是浮点：版本号还原成整数，再存逐字一致
	if not current_switches is Dictionary and d.get("mod09") is Dictionary:
		s.mod09 = Mod09Config.from_dict(d.mod09)
	if d.get("mod09_ledger") is Dictionary:
		s.mod09_ledger = Mod09Ledger.from_dict(d.mod09_ledger)
	if d.get("mod175_order") is Dictionary and not (d.mod175_order as Dictionary).is_empty():
		s.battle_order = Mod175Order.from_dict(d.mod175_order)     # MOD-186：旧档没有 = 下一场开账（开账前的旧收据只留着，不补认）
	if d.get("ground_kept") is Dictionary and not (d.ground_kept as Dictionary).is_empty():
		s.ground_kept = NodeStorageModule.new()
		s.ground_kept._run = s
		s.ground_kept._load(d.ground_kept, p_items)
	# 旧版关闭模块没有独立计时字段，未安装的计时机制从启用时开始。
	if not d.has("module_skipped") and d.get("module_switches") is Dictionary:
		for key in ["countdown", "hunters", "erosion"]:
			if not d.module_switches.get(key, true):
				s._skipped[key] = s._clock_total()
	if not current_switches is Dictionary and d.get("paused_modules") is Array:
		for key in d.paused_modules:
			if key is String:
				s._switches[key] = false
	s._start_pauses()
	s.module_manifest = int(d.get("module_manifest", 0))
	var mods_raw: Variant = d.get("modules", {})
	s.modules_saved = (mods_raw as Dictionary).duplicate(true) if mods_raw is Dictionary else {}
	s.rng = RunRNG.from_dict(d.get("rng", {}))
	# 信仰重构 A：选择按神 id 读回（别名规范化、不认识的当不奉神）；旧档（v4 迁移标了 derive）按旧规则推一次
	var fsel: Dictionary = d.get("faith_selection", {}) if d.get("faith_selection", {}) is Dictionary else {}
	if bool(fsel.get("derive", false)) or not d.has("faith_selection"):
		s._derive_legacy_faith()
	else:
		var sid := String(fsel.get("selected_id", "")) if fsel.get("selected_id", "") is String else ""
		s.selected_faith = IdAliases.faith(StringName(sid)) if sid != "" else &""
	s._bind_faith_watch()
	s._bind_tracker()
	s._wire_events()
	var ev: Dictionary = d.get("events", {})
	s.events.searches_closed = int(ev.get("searches_closed", 0))
	s.events.last_handled_id = int(ev.get("last_handled", -1))
	s.events.losses_forgiven = int(ev.get("losses_forgiven", 0))
	s.skills_saved = d.get("skills", {}) if d.get("skills", {}) is Dictionary else {}
	if d.get("faith_progress", null) is Dictionary:
		s.faith_power.restore_progress(d["faith_progress"])     # 没走迁移的手造档
	else:
		s.faith_power.restore(d.get("faith_power", {}) if d.get("faith_power", {}) is Dictionary else {})
	var pending = ev.get("pending", {})
	if pending is Dictionary and not (pending as Dictionary).is_empty():
		s.events.pending = {"node": int(pending.get("node", -1)), "event": String(pending.get("event", "")), "type": String(pending.get("type", ""))}
		if pending.has("hunter"):
			s.events.pending["hunter"] = int(pending["hunter"])
		# 审查 B1：搜索循环里的两种待选事件（遇敌 / 再搜或走）的旗子与遭遇内容跟着存档走
		for flag in ["search_stage", "search_encounter"]:
			if bool(pending.get(flag, false)):
				s.events.pending[flag] = true
		if pending.get("encounter", null) is Dictionary and not (pending["encounter"] as Dictionary).is_empty():
			s.events.pending["encounter"] = (pending["encounter"] as Dictionary).duplicate(true)
	var ho = ev.get("held_option", {})
	if ho is Dictionary and not (ho as Dictionary).is_empty() and ho.has("node"):
		s.events.held_option = (ho as Dictionary).duplicate(true)
		s.events.held_option["node"] = int(ho["node"])     # JSON 读回来是浮点
		s.events.held_option["teleport_to"] = int(ho.get("teleport_to", -1))
		s.events.held_option["teleport_cost"] = int(ho.get("teleport_cost", 0))
	# 084：读档回来还停在战前准备屏（开着的搜索会话不存，遭遇那一场打完只标点用过）
	var pb = ev.get("pending_battle", {})
	if pb is Dictionary and not (pb as Dictionary).is_empty() and pb.has("node"):
		var content = pb.get("content", {})
		s.events.pending_battle = {"node": int(pb["node"]), "type": String(pb.get("type", "battle")),
			"content": (content as Dictionary).duplicate(true) if content is Dictionary else {}, "kind": String(pb.get("kind", "node")),
			"loss_cost": int(pb.get("loss_cost", NodeEvents.LOSS_DEFAULT))}     # 审查 B1：搜索遇敌无代价（0）读档后不能变回默认
		HourglassStation.sync_held_content(s, int(pb["node"]), s.events.pending_battle.content)
		GuardianRack.sync_held_content(s, int(pb["node"]), s.events.pending_battle.content)
		ClockVentStation.sync_held_content(s, int(pb["node"]), s.events.pending_battle.content)
		MagusLamp.sync_held_content(s, int(pb["node"]), s.events.pending_battle.content)
	var pr = ev.get("pending_ransom", {})
	if pr is Dictionary and not (pr as Dictionary).is_empty() and pr.has("node"):
		var rc = pr.get("content", {})
		s.events.pending_ransom = {"node": int(pr["node"]), "type": String(pr.get("type", "battle")),
			"content": (rc as Dictionary).duplicate(true) if rc is Dictionary else {}, "cost": int(pr.get("cost", 1)), "price": int(pr.get("price", 0))}
	if pr is Dictionary and not s.events.pending_ransom.is_empty():
		# 修复线 12-16：战败原因与合并的第二笔新档老档都读（原先缩进在下面的旧档换算里，新档读回来就丢了）
		if pr.has(P07FaithlessRun.EVENT_KEY):
			s.events.pending_ransom[P07FaithlessRun.EVENT_KEY] = String(pr[P07FaithlessRun.EVENT_KEY])     # P07-L1-04：这张天平的事件号读档不重给
		if pr.has("defeat"):
			s.events.pending_ransom["defeat"] = String(pr["defeat"])
		var more = pr.get("more", [])
		if more is Array and not (more as Array).is_empty():
			s.events.pending_ransom["more"] = (more as Array).map(func(m) -> Dictionary: return {"type": String(m.get("type", "")), "cost": int(m.get("cost", 1))})
	if int(d.get("battle_scale", 0)) < BATTLE_SCALE:
		for held in [s.events.pending_battle, s.events.pending_ransom]:
			if (held as Dictionary).get("content", null) is Dictionary:
				rescale_content(held["content"])
	for key in d.get("tally", {}):
		s.tally[String(key)] = int((d["tally"] as Dictionary)[key])
	for id in d.get("searched_nodes", []):
		s.searched_nodes[int(id)] = true
	var buffs: Dictionary = d.get("buffs", {})
	for id in buffs.get("meta", []):
		s.meta_buffs.append(StringName(String(id)))
	# 283：出征倾向删了，老档的 material_bias 读到就忽略
	var loot = d.get("pending_loot", null)
	if loot is Dictionary:
		var lost_loot: Array = []
		s.pending_loot = GridInventory.from_dict(loot, p_items, Vector2i.ZERO, lost_loot)
		s.pending_loot.loose_cells = s.pending_loot.requires_bag     # 12-10：老档里的尸体容器也按新规则（空格能放）
		for inst in lost_loot:
			s.rehome(inst, s.pending_loot, "pending_loot")
		RoleRun.of(s).loot_moved(s)     # 478
	var haul = ev.get("search_haul", null)
	if haul is Dictionary:
		var lost_haul: Array = []
		var haul_grid := GridInventory.from_dict(haul, p_items, Vector2i.ZERO, lost_haul)
		for inst in lost_haul:
			s.rehome(inst, haul_grid, "search_haul")
		s._offer_loot(haul_grid, false)     # 审查 B1：存档时开着的搜索的收获 → 待拾取（和离开搜索一样）
	s.phase = int(d.get("phase", Phase.PICK_SPAWN))
	s.end_reason = StringName(String(d.get("end_reason", "")))
	s.boss_cleared = bool(d.get("boss_cleared", false))
	s.core_negotiated = d.get("core_negotiated", false) is bool and bool(d.get("core_negotiated", false))     # ROLE-MERCHANT-01
	CoreRewards.restore(s, d.get("core_reward"))
	# 101：模块（本体那一层）现在就装上，读回来的一局立刻能用；难度机制要等持有方按 id 找回难度，
	# 它会再调一次 install_modules（模块幂等）
	if d.get("held_hunter") is Dictionary:
		s._held_hunter = d.held_hunter.duplicate(true)
	s._sync_hunter_prompt()
	if current_switches is Dictionary and d.get("paused_modules") is Array:
		for key in d.paused_modules:
			if key is String and not s.module_paused(key):
				s._resuming[key] = true
	s.install_modules()
	for key in s._resuming:
		if s.module(key) != null:
			s.module(key).pause_changed()
	s._resuming.clear()
	# 104：获得 / 置入的账；老存档没有就把现在身上的记成对过账（不补点）
	s.faith_power.restore_history(d.get("faith_history", []))
	for k in d.get("acquired_ids", []):
		s.acquired_ids[String(k)] = true
	for k in d.get("placed_ids", []):
		s.placed_ids[String(k)] = true
	for k in d.get("found_ids", []):     # P05-3 蓝档：老档没有 = 这一局还没记过（不猜）
		s.found_ids[String(k)] = true
	var marks: Variant = d.get("found_marks", {})     # P05-3 紫档：老档没有 = 没有按件记过（不猜）
	if marks is Dictionary:
		for k in marks:
			s.found_marks[String(k)] = String(marks[k])
	s.lore = Lore.from_dict(d.get("lore", null))
	s.item_sources = d.get("item_sources", {}).duplicate(true)
	s.item_story = StoryLedger.read(d.get("item_story", null))
	s.trades = d.get("trades", []).duplicate(true)
	s.temp_issued = (d.get("temp_issued", {}) as Dictionary).duplicate(true)
	s.earth_events = P07EarthEvents.load_ledger(d.get("earth_events", {}))
	s.earth_trial = P07EarthTrial.load_state(d.get("earth_trial", {}))     # P07-1E
	s.marcus_guard = d.get("marcus_guard", false) is bool and bool(d.get("marcus_guard", false))     # P07-L1-20
	s.earth_avoid = P07EarthAvoid.load_state(d.get("earth_avoid", {}), LevelModule.of(s).rules() if LevelModule.of(s) != null else LevelRules.load_rules())     # P07-L1-01
	s.hunt_run = P07HuntRun.load_state(d.get("hunt_run", {}))     # P07-L1-03
	s.sun_run = P07SunRun.load_state(d.get("sun_run", {}))     # P07-L1-05
	s.brute_delay_run = P07BruteDelayRun.load_state(d.get("brute_delay_run", {}))     # P07-L1-10
	s.nature_graft_run = P07NatureGraftRun.load_state(d.get("nature_graft_run", {}))     # P07-L1-11
	s.skill_yield_run = P07SkillYieldRun.load_state(d.get("skill_yield_run", {}))     # P07-L1-12
	s.battle_receipt = P07BattleReceipt.load_state(d.get("battle_receipt", {}))     # P07-L1-15
	s.encounter_actions = P07EncounterActions.load_state(d.get("encounter_actions", {}))     # P07-L1-16
	s.theft_settlement = P07TheftSettlement.load_state(d.get("theft_settlement", {}))     # P07-L1-17
	s.andreus_ten = P07AndreusTen.load_state(d.get("andreus_ten", {}))     # P07-L1-18
	if P07AndreusTen.live(s) and not P07EncounterActions.on(s):
		P07EncounterActions.start(s, 0)     # LIVE-ANDREUS-01：出发时开关关着的无信旧档，偷袭与偷取从空账接手
	if P07AndreusTen.live(s) and not P07TheftSettlement.on(s):
		P07TheftSettlement.start(s)
	if s.andreus_ten.is_empty() and P07AndreusTen.live(s):
		P07AndreusTen.start(s)     # LIVE-ANDREUS-01：旧接法时的无信存档只读回牌号，十牌从空记录接手（不搬旧暗记）
	s.earth_tools = P07EarthTrial.load_tools(d.get("earth_tools", {}))
	s.earth_pref = P07EarthMemory.load_pref(d.get("earth_pref", {}), s.earth_trial) if not s.earth_trial.is_empty() else {}     # P07-1F
	s.escape = EscapeBag.from_save(d.get("escape_bag", {}))
	s.event_chain = EventChain.from_save(d.get("event_chain", null))     # CHAIN-01
	s.later = LaterEvents.from_save(d.get("later", null))
	s.exhibit = (d.get("exhibit", {}) as Dictionary).duplicate(true) if d.get("exhibit", {}) is Dictionary else {}
	s.fair = MapGraph.normalize(d["fair"]) if d.get("fair", null) is Dictionary else {}     # FAIR-01
	s.gardener = GardenerCards.read(d.get("gardener", {}))
	s.gallery = MapGraph.normalize(d["gallery"]) if d.get("gallery", null) is Dictionary else {}     # GALLERY-01
	for f: Dictionary in s.gallery.get("fights", []):     # 秒数是小数：整秒读回来别变成整数
		if f.has("sec"):
			f["sec"] = float(f["sec"])
	s.build_sample_version = maxi(0, int(d.get("build_sample", 0)))     # 早期 P04 分支存的是 true，读成版本 1
	s.build_sample = s.build_sample_version > 0
	s.p06_parcel = d.get("p06_parcel", false) == true     # P06-3 r2：只认 true
	P06ParcelTrip.from_save(s, d, p_items)     # P06-4 r2
	s.events.resume_search_rng = s.build_sample
	s.loot_commits = int(d.get("loot_commits", 0))
	s.p06_bags = read_p06_bags(d.get("p06_bags", {}), s.build_sample, s.items)
	for inst in s._owned_now() + (s.pawn.board.items() if s.pawn != null else []):
		var why := TempLayers.sanitize(inst as ItemInstance)
		if not why.is_empty():
			push_warning("RunState.from_dict: %s 的临时层%s" % [(inst as ItemInstance).def.id, why])
	for key in s.item_sources:
		ItemInstance.reserve_uid_above(int(key))
	s.backfill_issued()     # QA-Entrust-Gift 退回：修复前存的档，配发本体没有记号，按来源账补认
	if d.has("owned_uids"):
		for k in d.get("owned_uids", []):
			s.owned_uids[int(k)] = true
	else:
		s._seed_owned()
	if d.has("supply") and s.travel != null:
		s.race = SupplyRace.read(s,d)
		s.library_destination = s.race.get("destination",-1)
	if d.has("library") and s.travel != null:
		s.library = InvertedLibrary.read(s, d.library)
		var dest: Variant = d.get("library_destination")
		if not s.library.is_empty() and (dest is int or dest is float) and dest == s.travel.current_id and int(dest) in s.library.nodes:
			s.library_destination = int(dest)
	s.locked_store = LockedStore.read(s,d)
	if d.has("scene"):
		s.scene = RescueParcel.read(s, d["scene"])     # SCENE-01
	if d.has("loft"):
		s.loft = StillLoft.read(s, d.loft)
	if d.has("ice_road"):
		s.ice_road = IceRoad.read(s, d.ice_road)
	if d.has("bunkhouse"):
		s.bunkhouse = Bunkhouse.read(s, d.bunkhouse)
	if d.get("cart") is Dictionary:
		MineCart.give_back(s, d.cart)
	if d.has("root_house"):
		s.root_house = RootHouse.read(s, d.root_house)
	if d.has("rolling_hold"):
		s.rolling_hold = RollingHold.read(s, d.rolling_hold)
	if d.has("side_pick"):
		s.side_pick = SidePick.read(s, d.side_pick)
	if d.has("cloud"):
		s.cloud = CloudStation.read(s, d.cloud)
	if d.has("smoke"):
		s.smoke = SignalSmoke.read(s, d.smoke)
	s.ways_out = d.get("ways_out") is bool and d.ways_out
	s.boss_stay = clampi(int(d.get("boss_stay", 0)), 0, BossStay.BACK) as BossStay
	s.odd_shops = d.get("odd_shops") is bool and d.odd_shops
	LinkedTrip.resume(s)
	s.events.smoke_shop = s.ways_out and Pace.on(s, "ways_out")
	EarthHeavenPerk.free_misplaced_stones(s)     # 419（作者 11-30）：旧版分层算错时误选的基石，读档解锁
	return s
#endregion


const TALLY_TAG := ":tally"


## MOD-186：这一场的场次序号（{seq, fresh, key}）。同一个结果对象再问沿用原号（谁先问都一样）；序号随局存档。
## 点、步数、种子、battle_id 只作旁证：同一步里猎手拦截再接精英是两场、两个号
func battle_seq(node: MapNode, result: BattleResult, won: bool) -> Dictionary:
	if battle_order == null or battle_order.run_id != run_id:
		battle_order = Mod175Order.begin(self)
	var lb := events.last_battle if events != null else {}
	var bid := String(lb.get("battle_id", ""))
	var info := {"step": travel.history.size() if travel != null else 0, "node": node.id if node != null else -1,
		"seed": Mod175Desk.seed_of(node, bid), "battle_id": bid, "won": won, "kind": "smite" if bool(lb.get("smite", false)) else "fight"}
	var out := battle_order.confirm(result, info)
	out["key"] = Mod175Order.key_of(run_id, int(out["seq"]))
	return out


## 打完一场记一笔；224：赢了按这一场的点类型再记其中精英 / 首领（last_battle 在发信号前记好）
func _tally_battle(won: bool) -> void:
	var key := "battles_won" if won else "battles_lost"
	tally[key] = int(tally.get(key, 0)) + 1
	if not won:
		return
	Feats.on_won(self, events.last_battle, _bag_count_at_battle)
	var type := StringName(String(events.last_battle.get("type", "")))
	if type == &"elite":
		tally["elite_won"] = int(tally.get("elite_won", 0)) + 1
	elif type == &"core":
		tally["boss_won"] = int(tally.get("boss_won", 0)) + 1


## 224：翻过的搜索点（宝箱也算），同一个点只算一次
func _tally_search(n: MapNode) -> void:
	if n != null and not searched_nodes.has(n.id):
		searched_nodes[n.id] = true
		tally["searches"] = int(tally.get("searches", 0)) + 1
		tally[Feats.mark_key(MetaState.Yard.SPOT_GROUP, StringName(MetaState.Yard.spot_kind(n)))] = 1     # YARD-01


#region 放掉（236）
## 这一局不要了（[GameFlow] 开新局 / 读档盖掉之后的下一帧调）：只解环，不存档、不发信号。
## 局与模块、系统、hook 表互相抓着，[method _wire_events] 接在旅程 / 节点事件 / 棋盘 / 钱 / 体力上的 lambda 也抓着局 ——
## 引用计数放不掉成环的东西，不解开就每开一局漏一整份（模块、地图、道具实例）。
## 解完之后 `modules` 是空的、hook 全是默认值，这一局不能再玩、也不该再存
func dispose() -> void:
	hooks.clear()
	if ground_kept != null:
		ground_kept.dispose()
	for m in modules.values():
		(m as RunModule).dispose()
	modules.clear()
	_installed_ids.clear()
	for sys in [faith_power, skills, retained_hunters, travel.retained_erosion if travel != null else null]:
		if sys != null:
			sys.dispose()
	# 开着的搜索 / 商店会话也断：它们的信号接着抓了节点的 lambda，搜索屏开着时退出，不断就留到引擎收尾（进程在那里崩）
	for o in [self, events, events.current_search if events != null else null, events.current_shop if events != null else null,
			travel, travel.clock if travel != null else null, board, storage, wallet, vitality, pending_loot]:
		if o != null:
			_cut_signals(o)
	loot_seen = Callable()
	# 行进那头挂着的函数抓着这一局（压舱、免费步……）：不放手，这一局连图带道具一直留在内存里
	if travel != null:
		for p in travel.get_property_list():
			if p["type"] == TYPE_CALLABLE:
				travel.set(p["name"], Callable())


## 把 [param o] 身上所有信号的所有连接断掉
static func _cut_signals(o: Object) -> void:
	for sig in o.get_signal_list():
		for c in o.get_signal_connection_list(sig["name"]):
			o.disconnect(sig["name"], c["callable"])
#endregion


## BAG-EVEN-02：折返包这张图还有几步回头路不花行动点
func return_backs_left() -> int:
	return HaulRelief.backs_left(board, int(map.layout_meta.get(HaulRelief.BACKS_KEY, 0))) if map != null else 0
