## 局外（跨 run）的状态（架构文档 8.2、15 节第 4 项；058 第 4 / 6 / 7 条）：仓库、带回来的背包、图鉴、钱、累计分数、几局几撤几败、最近几局的账。
##
## 一局里的东西在 [RunState]，跨局的在这里 —— 两者互不引用：一局结束了由 [RunResult] 算账，本类的 [method absorb] 决定什么留下。
## **保留规则只在那一个方法里**：撤离 = 图鉴每件计一次、非包道具按原位置带回一块「带回来的棋盘」、钱全带出；战败 = 全失。
##
## 三处按作者定的：
## - **仓库是格子**（大小是 [MetaRules] 里的数，随局外成长变），不要求包 —— 所有格子默认可用；
## - **撤离不直接进仓库**：棋盘原样带回来（包统一换成「默认背景」= 不要求包的格子，东西位置照旧），玩家在结算屏 / 局外屏拖或一键置入，
##   放不下就停下来提示；带回来的棋盘没清空之前不能开下一局；
## - **包只计图鉴**：什么能存进局外由 [method keeps] 一处说了算，将来删掉「包」这个媒介就删那一个分支。
##   225 补充一（作者 18:27 定包架）：包不进仓库，但进**包架**（[member rack]，不占格）：撤离时包连同棋盘一起带回，置入时货进仓库、包进包架。
##
## 局外有自己的 uid 空间：每局的 uid 从 1 重来，进来时重新编号。
class_name MetaState
extends RefCounted

## 110：v3 多了局外科技的等级与上交记录（[member tech_levels] / [member tech_deposits]）
## 262：v4 科技「集市」「铁匠铺」改义为「高级货物」「高级配方」，最多两级（[MetaMigrations] 把 3 压到 2）
## 319：v5 科技分成数值树与机制树、机制树只花见识；幸运科技删了（退钱退材料）、讨价并成一级，见 [MetaMigrations]
## 342 B2：v6 委托声望改五档（旧值折算），老档的铁匠铺、科技、集市一直开着
## 342 B3：v7 苗圃；354：v8 万物之尘与「打造过的配方」（[method MetaMigrations._v7_to_v8]）
## P01：v10 继承旧地图入口并单独记录核心首胜。
## 466：v11 进阶阶梯换成契约铜板（ascension_N → pact_open、last_difficulty → last_pact、撤离过的最高点数 pact_best）
const SAVE_VERSION := 11
## 存档里有这一项 = 占星师、机关师的皮革包已经按「首次见面礼」发（[method RoleRun.bags_were_lent]）
const KIT_BAGS := "kit_bags"
## 319：记住最近结算过的几局（[member settled_runs]），重复结算不再发东西
const SETTLED_MAX := 64
## 262（作者 14:19）：集市、铁匠铺默认就有 —— 没点科技也是 1 级，科技每点一级铺子再升一级
const BASE_FACILITY_LEVEL := 1
const WAREHOUSE_ID := 100
const BOARD_ID := 101
## 225：包架的容器 id
const RACK_ID := 102
## 最近几局的账留几条
const HISTORY_MAX := 20
## 261：收藏最多几局 —— 永远留一个位置给最新一局
const PIN_MAX := 19

signal changed()

var rules: MetaRules = null
## 仓库：不要求包的格子，163 起分页（[Warehouse]，每页 [method warehouse_size] 大，页数由科技推算）
var warehouse: Warehouse = null
## 撤离带回来的棋盘（东西按原位置；225 起包也带回来、照旧铺着，这时它是要求包的棋盘）；null = 没有
var board: GridInventory = null
## 225：包架 —— 包 id → 几只（[BagRack]，不占格）。开局第二页从这里拿包，置入时包回到这里
var rack: BagRack = null
## 225：已经发过初始包的角色（第一次选这个角色时把 `starting_bags` 发进包架，像 [member MetaRules.first_kit]）
var bag_grants: Array[StringName] = []
## P06-2A：这档在包架免费领过旅人的旧背包（[method P06BagAccess.claim]）。没领过不写键
var old_pack_claimed: bool = false
## 图鉴：道具 id（字符串）→ 累计带出件数。点亮 = 计数 > 0
var codex: Dictionary = {}
## 305：玩家知道的合成配方与认识的道具（[Lore]；和图鉴计数分开）。一局学到的在局终并进来
var lore: Lore = Lore.new()
## P05-3 蓝档（Codex 执行单）：在局里实际探索发现过的定义（id → true）—— 普通搜索翻出、正常战利品。和图鉴、[member lore] 分开：
## 图鉴带出才点亮、打造也会点亮，lore 摆进背包、自己造也会记，都证明不了探索过。老档没有这份记录：不猜，按没发现过算（原有铁匠铺那条路不受影响）
var found_defs: Dictionary = {}
## P05-3 紫档（Codex 成功带出裁决）：认证过「局里找到并随身撤离带出」的定义（id → true）。只从 [member RunResult.extracted_found] 并进来；
## 旧档没有 = 没带出过（不按图鉴、发现、首制猜）。紫档门槛 extracted 查它（[method StandardCraft.gate_why]）
var extracted_defs: Dictionary = {}
## 175：引发过的元素反应（id）—— 百科的反应页点亮。打完一场由 [method note_reactions] 记
var reactions_seen: Array[StringName] = []
## 激活的局外 buff（id）。谁来改它不写死：现在是局外屏的开关列表占位，将来是任务系统、局外科技
var active_buffs: Array[StringName] = []
## 局外解锁（069）：难度、以后的角色 / 内容按 id 查。谁来解锁不写死：现在是局外屏的占位开关，将来是成长系统
var unlocks: Array[StringName] = []
## 088：拿到过的特殊道具（望远镜……）：不进背包、图鉴里点亮、代表一种能力。跟局外存档
var keepsakes: Array[StringName] = []
## 091：成就 —— id（字符串）→ 完成时刻（unix 秒）。完成给的解锁进 [member unlocks]
var achievements: Dictionary = {}
## 091：成就的条件顺手多记的数：按章节的撤离次数（章节 id 字符串 → 次）、击败核心的次数、打赢的场数
var chapter_extractions: Dictionary = {}
var boss_kills: int = 0
## P01：按章实证首胜与待确认的开图提示。旧档可以有入口而没有首胜。
var core_clears: Array[StringName] = []
## WEATHER-01：每张主图下一趟的天候 {图: 种类}，空串 = 晴天，没记 = 还没定过（也是晴天）
var weather: Dictionary = {}
## AREA-01：小型区域还要完成几次主图出征才又开（[SideAreas]），章节 id → 次数
var side_waits: Dictionary = {}
var pending_maps: Array[StringName] = []
var battles_won: int = 0
## ACH-01（[Feats]）：主图 id（字符串）→ 打赢过的核心首领 id 列表（补算出来、不知道是谁的是空列表）；撤离过的角色；做成的事 id → 最高一次的数
var core_kills: Dictionary = {}
## FORD-BOSS-03：第一次打赢冰下的人时背包的摆法 `{size, layout}`（[method RunState.layout_of]）；空 = 还没赢过
var twin_layout: Dictionary = {}
var extracted_faces: Array[StringName] = []
var feats: Dictionary = {}
## DISPUTE-01（[Sides]）：遇到过的「两边都有道理」：事件 id → 帮了哪一方（空串 = 没帮谁）
var sides: Dictionary = {}
## ACH-02：跨局攒的「不同的几样」，{组: [哪样]}，组见 [constant Feats.SETS]
var feat_marks: Dictionary = {}
## 091：看过「本图规则」卡的章节 id（第一次进图弹，之后不弹）
var seen_rules: Array[StringName] = []
## 166：看过的界面教程（[CoachOverlay] 的步骤 id，序章是 `prologue_map`）—— 每个存档位放一次，调试台里能重放
var coach_seen: Array[String] = []
## 统一教程 C（方案 2026-11-18 §3.2）：真做过的教学动作（[constant GameFlow.ACTION_FUSE] 这类）—— 和 [member coach_seen]（看过）分开记，
## 点「知道了」只算看过；做过的动作即使没看提示也算
var coach_done: Array[String] = []
## 218 补充一（作者定）：看过的出发前交代（[member ChapterDef.departure_event] 的事件 id）—— 每个存档位放一次，几章配同一个就只在先出发的那一章弹
var briefing_seen: Array[StringName] = []
## 091（计划书阶段 3）：剧情 / 事件的**局外旗标**（名字 → 数）。事件的条件 `has_flag` 看它、后果 `set_flag` 立它；跟局外存档。
## 「剧情推进到哪」「见过谁」就记在这里，营地对话、章节开场按它挑话
var flags: Dictionary = {}
## LETTER-01：守夜人的信（[WatchLetters]）—— {"came": 来过几封, "said": [每封选了哪种回法]}；没来过是空的
var letters: Dictionary = {}
## FAIR-01：营地大集（[CampFair]）。没来过、没撤离过是空的，不写键
var fair: Dictionary = {}
## AGAIN-01：四处各自最近一次怎么做的、做过几次（[SameAgain]）；没做过是空的，不写键
var same: Dictionary = {}
## PUZZLE-01：小题册做到哪了（[BenchPuzzles]）；没碰过是空的
var puzzles: Dictionary = {}
## ENDS-01：出征页【手头的事】上收起了哪几行（[LooseEnds]）；没收起过不写键
var ends_off: Array[String] = []
## ENDS-01：上次出发时的那张纸，出征页据此划掉做完的；一件都没有不写键
var ends_last: Array[Dictionary] = []
## SEEN-01：每则事件见过几次、上回选了什么（[SeenEvents]）；没见过不写键
var event_seen: Dictionary = {}
## CARGO-01：接了的那件难带的货（[Cargo]）—— {"id", "chapter": 送到哪张图}；没接是空的
var cargo: Dictionary = {}
## RELIC-01：旧物的碎块、桌上拼到哪、拼好了哪几件（[Relics]）；空 = 不写存档
var relics: Dictionary = {}
## GATE-01：营地门口的来客（[GateCallers]）；还没正式出征过 = 空、不写存档
var callers: Dictionary = {}
## SIGN-01（[RoadSigns]）：图 → 立着的牌子；一对角色 → 营地里那句话说过没有
var signs: Dictionary = {}
var sign_talks: Dictionary = {}
## TRACE-01：六张主图各修了多少（[MendedPlaces]）
var mended: Dictionary = {}
## FELL-01：每张主图上回倒下的那一次（[FellMark]）；空字典 = 看过了或撤离过
var fell: Dictionary = {}
## 110：局外科技等级 —— 科技 id（字符串）→ 已到第几级（没有 = 0）。怎么升见 [TechService]
var tech_levels: Dictionary = {}
## 110：上交中的材料 —— 科技 id（字符串）→ {道具 id（字符串）→ 已交件数}。上交即消耗；升级成功后清这一项
var tech_deposits: Dictionary = {}
## 118：科技给的局外 buff（id）—— 和开发开关的 [member active_buffs] 分开记，开局两份一起传给一局。谁加谁删见 [TechRunBuff]
var tech_buffs: Array[StringName] = []
## 118：科技给保险箱加的列 / 行（[TechSafeSize]），开局 `GameFlow.safe_size()` 加上
var safe_bonus: Vector2i = Vector2i.ZERO
## TECH-TREE-02：科技页上选了另一种的（科技 id → [member TechAlt.id]，都是字符串）；没写 = 标准的
var tech_modes: Dictionary = {}
## TECH-LAB-01【备料单】：现在给哪张配方留着料（空 = 没有；[PrepList]）。留的那几件自己身上记着
var prep: StringName = &""
## 同上，真的在用的那些（级数够了才算）。由 [method TechService.derive] 推算，不入档
var tech_alts_on: Dictionary = {}
## 同上，给一局的探索规则（[TechRunMode.mode] → 数）。推算出来的，不入档
var tech_run_modes: Dictionary = {}
## TECH-FOLD-01：折角背架几级（0 = 没研究，看不到折角）。由科技等级推算，不入档
var fold_level: int = 0
## TECH-TUNE-01：配重扣、转向衬板几级；同上
var ballast_level: int = 0
var lining_level: int = 0
## STACK-01：叠放工艺几级；同上
var stack_level: int = 0
## TECH-FOLD-01：做过的事（[member TechDef.deed]），做过一次就一直算；没有不写键
var deeds: Dictionary = {}
## 432：科技给局内角色棋盘加的列 / 行（[TechBoardSize]），开局 `GameFlow.character_board_size()` 加上。由科技等级推算，不入档
var board_bonus: Vector2i = Vector2i.ZERO
## 160 补一：科技每局开局往腰带里发的随身技能（id → 几个，[TechBeltGrant]），开局交给 [BeltModule]。由科技等级推算，不入档
var belt_grants: Dictionary = {}
## 251：基地铺子的级数（铺子 id → 级，[TechFacility]）。由科技等级推算，不入档
var facility_levels: Dictionary = {}
## 251：集市（270：散货摊）这一轮的货（每格 {"id": 道具 id 字符串, "sold": bool, "locked": bool}，[Market]）与上货用过几次种子；跟局外存档
var market_stock: Array[Dictionary] = []
var market_seed: int = 0
## 270：散货摊这次在家花钱换了几次货（换货价跟着涨，回一局归零）与集市页上次看的摊（[member StallDef.id]，空 = 第一个）
var market_refreshes: int = 0
## TECH-TREE-01：订货格要哪一类（[method Market.set_order]）；空 = 不订，不写键
var market_order: StringName = &""
var library_learned := false
var loft_learned := false     # HIDDEN-02：进过停摆夹层
var ice_road_learned := false     # HIDDEN-03：走过冰下的路
var bunkhouse_learned := false     # HIDDEN-04：进过老班房
var cloud_learned := false     # HIDDEN-05：进过云上驿站
var root_house_learned := false     # HIDDEN-06：进过根下人家
var rolling_hold_learned := false     # HIDDEN-07：进过晃货舱
var core_journal: Dictionary = {}
## RULE-RUN-01：陈列室墙上的刻痕（[RuleMarks]）；没有不写键
var rule_marks: Dictionary = {}
## TROPHY-01：带回过的大件 id → 几次（[Trophies]）
var trophies: Dictionary = {}
var core_clues := {}
## LINE-01：词条线索，词条编号 → 还有几条（[AffixClues]）
var affix_clues := {}
var market_wishes: Dictionary = {}
var market_stall: StringName = &""
## 282：NPC 最近说过的句（NPC id → 句 id 队列，旧的在前，最多 [constant NpcChatter.RECENT] 句）与做过的专属对话（id → true）
var npc_said: Dictionary = {}
var npc_done: Dictionary = {}
## NPC-01：三位老相识办到哪一段、说过哪几句（[Regulars]）；空 = 从第一段开始
var regulars: Dictionary = {}
## 423: what each talking opponent remembers of its last fight (speaker id -> {won: it beat the player, by: what beat it}; [BarkScript.remember])
var bark_memory: Dictionary = {}
## 撤离带出来的钱累计。局外货币怎么花（15 节第 4 项）还没定，先攒着
var funds: int = 0
## 累计背出去的价值（6.4）
var score: int = 0
var runs: int = 0
var extractions: int = 0
var deaths: int = 0
var best_value: int = 0
## 260：最佳一局的摘要（[method best_run_of]）；老存档没有 = 空。269：按总分挑（之前按带出价值）
var best_run: Dictionary = {}
## 264 §2.4：上回出征的角色（开局屏出发时和 last_map / last_scale / last_difficulty 旗标一起写）；没出发过 = 空。出征页「上回出征」木牌读它
var last_character: StringName = &""
## 466 契约难度：上回出发时铜板上的选择（`{选项 id: 级数}`，[method Pact.clean] 过的）；开局屏读它摆铜板，出发时写回
var last_pact: Dictionary = {}
## 466：撤离过的最高契约点数（没在契约下撤离过 = 0）。告示栏按它定最低难度门槛
var pact_best: int = 0
## 377：万神院里为下一局选的神（空 = 以人为本）；出征时照它定这一局的神（[Pantheon]）
var pantheon_choice: StringName = &""
## 377：这份存档奉过的神（出征时选过的；老档迁移按以前的记录补）。奉过的神在万神院里不论档位都能选
var gods_worshipped: Array[StringName] = []
## 396：万神院里解锁了的神殿（玩家自己选的先后；[method Pantheon.unlock]）。只有解锁了的神能奉
var temples: Array[StringName] = []
## 396 第十节：正在拜访的神殿（空 = 没有）。拜访用掉一次机会；下一局出征锁定奉这位神，那一局打完（胜负都算）就永久解锁（[method Pantheon.finish_visit]）
var visiting: StringName = &""
## 277 第 2 条：上回出发时从仓库带进去的道具 [{id, origin: [x, y], rot}] 与带入的现金（开局屏「照上回带」读它）；没出发过 = 空 / 0
var last_carry: Array = []
var last_carry_funds: int = 0
## BENCH-01 试阵台存下的那一套：{character, rows: [{uid, id, origin, rot}]}，先包后物；出征页【试阵台那套】读它。空 = 没存过，不写键
var bench_carry: Dictionary = {}
## BOOK-01 摆法册：记下来的摆法和「上次赢的」。空 = 不写键
const LayoutBook := preload("res://core/meta/layout_book.gd")
var layout_book := LayoutBook.new()
## STEWARD-01：上一趟怎么出的门（角色、图、规模、难度、信仰、预设、包与道具各在哪格），【照上回再来】照它摆（[RepeatTrip]）。没出发过 = 空，不写键
var last_trip: Dictionary = {}
## DAILY-01：今天的路、这周的路最近几次最好的分，和领过的头一次（[SameRoad]）
var roads: Dictionary = {}
## PACE-01：新东西分批露面走到第几趟（[Pace]）；空 = 不分批（老存档）
var pace: Dictionary = {}
## 【全部解锁】开着，分批先不算（[method GameFlow._sync_pace] 给，不进存档）
var pace_off := false
## 430（作者 2026-12-04）：仓库「整理」上回选的排法（[constant GridTidy.SORT_KIND] / SIZE / RARITY），默认按类型
var tidy_sort: int = 0
## RETURN-01：【收拾】每一类上回选的做法（[HomeTidy]，类 → 做法；放仓库不记）
var home_ways: Dictionary = {}
## CAMP-TIDY-01：后勤三处各停在哪一页、红点看过几样（[CampPages]）
var camp_pages: Dictionary = {}
## 265（作者 2026-10-29 16:43）：收藏的道具种类（id）。只做标记与筛选 —— 一键出售 / 出售同类跳过，仓库「只看收藏」、图鉴「收藏」档（[ItemFavorites]）
var favorites: Array[StringName] = []
## 最近几局的 [RunResult.to_dict]，新的在前
var history: Array[Dictionary] = []
## 图书馆陈列柜：玩家摆出来的几件（道具 id），最多 [constant SHOWCASE_SLOTS] 件
const SHOWCASE_SLOTS := 6
var showcase: Array[StringName] = []
## 神牌战绩：牌 id → [选过几次, 几局, 撤离几局, 打赢首领撤离几局]（[CardTally]）
var card_tally: Dictionary = {}
## 319：见识 —— 机制树的点数。每局结算按总分阶梯发（[ScoreRules]），撤离失败也发；余额跨局保留
var insight: int = 0
## 319：累计得到、花掉的见识（对账用：余额 = 得到 − 花掉）
var insight_earned: int = 0
var insight_spent: int = 0
## 319：结算过的局（[member RunState.run_id]，旧的在前，最多 [constant SETTLED_MAX] 条）—— 同一局再结算一次什么也不发
var settled_runs: Array[String] = []
## P07-1F：账号记得的大地「分担防护」：`{discovered: bool, prefer: bool}`（不加入 = prefer 假）。
## 旧档没有这个键 = 未发现、未加入；只看不写。战败、撤离都留着，不发物品货币属性（[P07EarthMemory]）
var earth_share: Dictionary = {}
## P07-L1-01：万神院「下次暂避」：`{神 id: [牌 id]}`（现在只有大地、最多一张）。出征确认时复制进本趟（[P07EarthAvoid]），
## 之后再改只管下一趟；旧档没有这个键 = 不暂避
var earth_avoid: Dictionary = {}
## P07-L1-03：账号记得的狩猎「分标」：同 [member earth_share] 的形状与存读（[P07HuntRun]）
var hunt_share: Dictionary = {}
## P07-L1-19：每趟借包的账号记录 `{"trips": {角色 id: 已出发趟数}}`（[P07ExpeditionBags]）；旧档没有 = 都没借过
var expedition_bags: Dictionary = {}
## P07-L1-05：账号记得的日神「借明」：同 [member earth_share] 的形状与存读（[P07SunRun]）
var sun_share: Dictionary = {}
## P07-L1-10：账号记得的蛮神「压怒」：同 [member earth_share] 的形状与存读（[P07BruteDelayRun]）
var brute_share: Dictionary = {}
## P07-L1-11：账号记得的自然「接枝」：同 [member earth_share] 的形状与存读（[P07NatureGraftRun]）
var nature_share: Dictionary = {}
## P07-L1-12：账号记得的技巧「让手」：同 [member earth_share] 的形状与存读（[P07SkillYieldRun]）
var skill_share: Dictionary = {}
## 测试报告 12-02 P1：最近一次出发成功的局（[member RunState.run_id]）。出发时先写局内档、再写这个，
## 出发时写的局内档（[member RunState.departed]）run_id 对不上就是出发没写完：那一局作废，局外照旧（扣款、拿走的道具都没落盘）
var departed_run: String = ""
## LINK-01：哪一局的第一张图已经记过账（接着走那一刻记，读档补记时认它，不重复给）
var linked_run: String = ""
## 新档还没出发过（[method GameFlow.new_meta] 写上）；空 = 老档没有出发记录；只有局内也没有出发标记才能继续
const NO_RUN := "-"
## 319：存档迁移做过的事（版本、退了什么），一版一条，只记不用
var migration_log: Array[Dictionary] = []
## 319 D：追踪的那一项科技（科技页【追踪】；结算小纸写「还差什么」）。没追踪 = 空
var tracked_tech: StringName = &""
## 统一教程 B（方案 2026-11-18 §9.2）：教程固定奖励的账本 —— 键 = [method TutorialRewards.key]，值 = {"state", "funds", "items"}；
## 同一个包只发一次（正常撤离和跳过共用）
var tutorial_ledger: Dictionary = {}
## 发到仓库放不下的固定奖励（加了临时页还放不下才会有）：已编了 uid，先存着，回基地时再试着放（[method store_pending]）
var reward_pending: Array[ItemInstance] = []
## P06-3 r2：每张正式地图一个遗失包裹（图 id → 一包，见 [P06MapParcels]）。没有不写键
var map_parcels: Dictionary = {}
## P06-3 r2：归属不明、暂缓核对的遗失品（原样留着，不进包、不丢、不能开）。没有不写键
var parcel_holds: Array = []
## P06-3 r2：旧记录、读不懂的包（保留核账，不能开、不补发、不挡新包）。没有不写键
var parcel_history: Array = []
## 336：阵营声望与委托（[CommissionBook]）。老档没有 = 全空（没接过委托、各方声望 0），不升版本
var commissions: CommissionBook = CommissionBook.new()
## 342 B3：河滩垦户社的苗圃（几畦地、最后推进过的那一局）
var nursery: Nursery = Nursery.new()
## VAULT-01：收藏家的营地宝库（待选的闭展、累计、机会、开出来没领的）
const CollectorVault := preload("res://core/meta/collector_vault.gd")
var vault := CollectorVault.new()
## GALLERY-01：营地陈列室（雕像、打赢过谁几次）
const Gallery := preload("res://core/meta/gallery.gd")
var gallery := Gallery.new()
## YARD-01：主界面门前的院子
const Yard := preload("res://core/meta/yard.gd")
var yard := Yard.new()
## STALL-01：门口的小摊
const FrontStall := preload("res://core/meta/front_stall.gd")
var stall := FrontStall.new()
## 354：万物之尘（[Alchemy]）—— 一个数，和金币一样不占格；老档 0
var dust: int = 0
## 作者 11-28「制式券之类的道具不该占据仓库格子数」：券（带 `ticket` 标签的道具）回了基地不进仓库棋盘，记成张数（道具 id → 张数），
## 像钱一样记账；局内照旧是 1 格的道具（得带出来）。[method pocket] 收、[method spend_ticket] 用
var tickets: Dictionary = {}
## 354：用铁匠铺打造过的配方 id（[method Smithy.forge] 记；用尘补料的那次也算）。358：v8 以前的老档迁移时按图鉴补（[method MetaMigrations._v8_to_v9]）
var forged_recipes: Array[StringName] = []
## P05-3：标准制作提交过几次（每次成功提交 +1；真料初始词条的随机按它派生，预览不动它）。0 不写键，老档逐字节不变
var craft_ops: int = 0
## P05-4：词条加工提交过几次（与 craft_ops 分开；刷新的随机按它派生，预览不动它）。0 不写键
var process_ops: int = 0
## P05-4：已付费、还没选「保留 / 换新」的那一笔刷新（[AffixRefresh]）；每个存档最多一笔，空 = 没有。不进奖励队列
var process_pending: Dictionary = {}
## P05-5：其中补槽成功几次（[AffixFill]；补槽的随机按它派生，刷新按 process_ops − fill_ops）。0 不写键，老档缺省 0；大于 process_ops 视为计数坏了，加工都拒绝
var fill_ops: int = 0
## P05-6：其中转移成功几次（[AffixTransfer]；刷新按 process_ops − fill_ops − transfer_ops 取种）。0 不写键，老档缺省 0
var transfer_ops: int = 0
## QA-Transfer-Session：这次读档的标识（第一次报价时随机生成，只在内存里，不存盘）。报价带上它：
## 换档、重读同一档（包括 1→2→1）都是新的 MetaState，旧报价对不上。空 = 还没生成
var save_id: String = ""
## 355：灰灯食堂 —— 食材仓库与锅（[Canteen]；没开放时空着，开放后 [method GameFlow.sync_canteen] 按档调大小）
var canteen: Canteen = Canteen.new()
var _next_uid: int = 1


func _init(p_rules: MetaRules = null) -> void:
	rules = p_rules
	warehouse = Warehouse.new(warehouse_size(), WAREHOUSE_ID)
	warehouse.accept_filter = keeps
	rack = BagRack.new(RACK_ID)
	if rules != null and rules.vault_per_chance > 0:
		vault.per_chance = rules.vault_per_chance


## 251：这间铺子几级；262：没点科技也是 [constant BASE_FACILITY_LEVEL] 级（[TechFacility] 写进来的是铺子级数）
func facility_level(id: StringName) -> int:
	return int(facility_levels.get(id, BASE_FACILITY_LEVEL))


## 一页仓库多大（163：扩建加页，页的大小不变）
func warehouse_size() -> Vector2i:
	return rules.warehouse_size if rules != null else MetaRules.DEFAULT_SIZE


## 什么能存进局外（仓库、带回来的棋盘）。现在：不是包 —— 作者定的「包只计图鉴」。
## 「包」只是当前的承载媒介，将来可能删掉；那时删这一个分支，别处不要再问 is_bag
static func keeps(def: ItemDef) -> bool:
	return def != null and (not def.is_bag or def.has_faith())     # 093：大地之神的护符是个 1 格的包，也是珍宝 —— 留


## 往仓库里发东西（局外的 uid 空间）：仓库空的第一局发第一套（[MetaRules.first_kit]）、将来的制作 / 教程关都走这里。
## 只收 [method keeps] 认的；放不下的丢掉。返回进了几件
func grant(defs: Array) -> int:
	var n := 0
	warehouse.begin_batch()
	for d in defs:
		var def := d as ItemDef
		if not keeps(def):
			continue
		var inst := ItemInstance.create(def, 0)
		if pocket(inst):
			n += 1
			continue
		inst.uid = _next_uid
		_next_uid += 1
		if warehouse.try_add(inst, true):
			n += 1
	warehouse.end_batch()
	if n > 0:
		changed.emit()
	return n


## 统一教程 B（方案 §9.2）：不丢东西地发 —— 按页序找空位、再临时加页（[method Warehouse.rescue]）；还放不下的记进
## [member reward_pending]（不丢、不折钱）。返回 {"stored": 进了仓库几件, "pending": 待入库几件}
func grant_lossless(defs: Array) -> Dictionary:
	var out := {"stored": 0, "pending": 0}
	warehouse.begin_batch()
	for d in defs:
		var def := d as ItemDef
		if not keeps(def):
			continue
		var inst := ItemInstance.create(def, 0)
		if pocket(inst):
			out["stored"] = int(out["stored"]) + 1
			continue
		inst.uid = allocate_uid()
		if warehouse.rescue(inst) >= 0:
			out["stored"] = int(out["stored"]) + 1
		else:
			reward_pending.append(inst)
			out["pending"] = int(out["pending"]) + 1
	warehouse.end_batch()
	changed.emit()
	return out


## 待入库的固定奖励再往仓库里放一次（腾出地方之后）。返回这次放进几件
func store_pending() -> int:
	if reward_pending.is_empty():
		return 0
	var n := 0
	var left: Array[ItemInstance] = []
	warehouse.begin_batch()
	for inst in reward_pending:
		if pocket(inst) or warehouse.rescue(inst) >= 0:
			n += 1
		else:
			left.append(inst)
	warehouse.end_batch()
	reward_pending = left
	if n > 0:
		changed.emit()
	return n


## 319：存档迁移退回的材料（`{"items": {道具 id: 件数}}`，[MetaMigrations] 写在字典里）放进仓库 —— 按页序找空位、再不行临时加页；
## 道具库里没有的、还放不下的按价值折进 funds 并记报告。钱在迁移那一步已经加进 funds 了
func _claim_refund(raw: Variant, items: ItemDatabase, report: SaveReport = null) -> void:
	if not (raw is Dictionary) or items == null:
		return
	var want: Dictionary = (raw as Dictionary).get("items", {}) if (raw as Dictionary).get("items", {}) is Dictionary else {}
	var keys := want.keys()
	keys.sort()
	for key in keys:
		var def := items.get_def(IdAliases.item(StringName(String(key))))
		for _i in maxi(0, int(want[key])):
			if def == null:
				continue
			var inst := ItemInstance.create(def, 0)
			inst.uid = allocate_uid()
			if keeps(def) and warehouse.rescue(inst) >= 0:
				continue
			var value := ItemValue.of_instance(inst)
			funds += value
			if report != null:
				report.refund(def.id, value, "warehouse")


## 173（待定 2 A）：因版本更新作废的那一局，捞出来的道具字典（[member SaveReport.salvage]）放回仓库 —— 只收 [method keeps] 认的
## （和撤离一样，包不带回），换局外的 uid，按页序找空位、再不行临时加页；还放不下的按价值折进 funds 并记报告。返回进了几件
func salvage(raws: Array, items: ItemDatabase, report: SaveReport = null) -> int:
	var n := 0
	var list: Array[ItemInstance] = []
	for raw in raws:
		var one := ItemInstance.from_dict(raw as Dictionary, items) if raw is Dictionary and items != null else null
		if one != null:
			list.append(one)
			list.append_array(LoanCase.members(one, items))     # 借来的箱子收回，封着的是玩家自己的东西
	MovedAffix.revert_all([list])     # SCAV-MOVE-01：离场复原
	warehouse.begin_batch()
	for inst in list:
		if not keeps(inst.def) or inst.is_issued():     # 展品、捎的货、借来的箱子：收回，不进仓库
			continue
		inst.uid = allocate_uid()
		if warehouse.rescue(inst) >= 0:
			n += 1
			continue
		var value := ItemValue.of_instance(inst)
		funds += value
		if report != null:
			report.refund(inst.def.id, value, "salvage")
	warehouse.end_batch()
	if n > 0:
		changed.emit()
	return n


## BENCH-01：读回来的数字还原成整数；坏的整份丢掉
static func _bench_carry_of(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not raw.get("rows") is Array:
		return {}
	var kept: Array = []
	for row in raw["rows"]:
		if not row is Dictionary or String(row.get("id", "")) == "" or not row.get("origin") is Array or (row["origin"] as Array).size() != 2:
			return {}
		kept.append({"uid": int(row.get("uid", 0)), "id": String(row["id"]), "origin": [int(row["origin"][0]), int(row["origin"][1])], "rot": int(row.get("rot", 0))})
	return {"character": String(raw.get("character", "")), "rows": kept} if not kept.is_empty() else {}


## 局外号段里的下一个 uid（开局屏给初始包编号，免得和仓库里的撞号）
func allocate_uid() -> int:
	_next_uid += 1
	return _next_uid - 1


## 把一件东西放回仓库（开局屏取消带入）。保留它的 uid；原来的空位被占了就临时加页，东西不丢（CHK-1225-12）
func take_back(inst: ItemInstance) -> bool:
	if inst == null or not keeps(inst.def):
		return false
	if pocket(inst):
		return true
	_next_uid = maxi(_next_uid, inst.uid + 1)
	return warehouse.try_add(inst, true) or warehouse.rescue(inst) >= 0

#region 包架（225）
## 包架上各种包几只：包 id（字符串）→ 只数
func bags() -> Dictionary:
	return rack.counts()


## TECH-FOLD-01：记一件做过的事（第一次才算变化）；返回是不是第一次
func note_deed(id: StringName) -> bool:
	if id == &"" or deeds.has(String(id)):
		return false
	deeds[String(id)] = true
	changed.emit()
	return true


## 往包架里发包（局外的 uid 空间）。只收 [method BagRack.holds] 认的；返回进了几只
func grant_bags(defs: Array) -> int:
	var n := 0
	rack.begin_batch()
	for d in defs:
		var def := d as ItemDef
		if not BagRack.holds(def):
			continue
		var inst := ItemInstance.create(def, 0)
		inst.uid = allocate_uid()
		if rack.insert(inst):
			n += 1
	rack.end_batch()
	if n > 0:
		changed.emit()
	return n


## 第一次选这个角色：把它的 `starting_bags` 发进包架（每个存档位每个角色一次）。返回发了几只
func grant_starting_bags(ch: CharacterDef, items: ItemDatabase) -> int:
	if ch == null or items == null or bag_grants.has(ch.id):
		return 0
	bag_grants.append(ch.id)
	var defs: Array = []
	for id in ch.starting_bags:
		defs.append(items.get_def(id))
	var n := grant_bags(defs)
	changed.emit()
	return n


## 一只包回包架（开局屏拖回、取消带入）。保留它的 uid；不是包架收的返回 false
func put_bag(inst: ItemInstance) -> bool:
	if inst == null or not BagRack.holds(inst.def):
		return false
	if P07ExpeditionBags.is_loan(inst):
		return true     # P07-L1-19：借包「回包架」= 还回去，不进包架
	_next_uid = maxi(_next_uid, inst.uid + 1)
	return rack.insert(inst)


## BAG-PACK-01：包架上能和 [param uid] 一起卖的另一只裂隙袋；没有 = null
func rack_twin(uid: int) -> ItemInstance:
	var inst := rack.get_item(uid)
	for it: ItemInstance in rack.items():
		if inst != null and it.uid != uid and it.def.id == inst.def.id and not it.is_locked_by_player():
			return it
	return null


## 卖包架上的一只（基地出售页双击）：按定价的 [param ratio] 进钱。返回得了多少；没这只 -1
func sell_bag(uid: int, ratio: float = 0.5) -> int:
	var inst := rack.get_item(uid)
	if inst == null or inst.is_locked_by_player() or P07ExpeditionBags.is_loan(inst) or inst.def.is_unique():     # P06-2：独一的包（旧背包）也不卖
		return -1
	var price := sell_price_of(inst, ratio)
	if PackRules.is_paired(inst.def):     # BAG-PACK-01：裂隙双袋两只一起卖
		var twin := rack_twin(uid)
		if twin == null:
			return -1
		price += sell_price_of(twin, ratio)
		rack.remove(twin.uid)
	rack.remove(uid)
	funds += price
	changed.emit()
	return price
#endregion


#region 一局结束
## 一局结束了进来。返回这次进了什么：{"items": 带回棋盘的件数, "value", "funds", "lit": 新点亮的图鉴条目数, "score": 这一局的总分（269）}
## 319：[param grant_insight] = 按总分阶梯发见识（试玩切片不发）；这一局结算过了（[member settled_runs]）返回 `{"duplicate": true}`，什么也不动
func absorb(result: RunResult, death_refund_percent: int = 0, grant_insight: bool = true, refund_least: int = 0) -> Dictionary:
	var got := {"items": 0, "value": 0, "funds": 0, "lit": 0, "safe": 0, "score": 0, "insight": 0}
	if result == null:
		return got
	if result.run_id != "":
		if settled_runs.has(result.run_id):
			push_warning("MetaState.absorb: %s 已经结算过，不再发" % result.run_id)
			return {"duplicate": true}
		settled_runs.append(result.run_id)
		while settled_runs.size() > SETTLED_MAX:
			settled_runs.remove_at(0)
	runs += 1
	battles_won += result.battles_won     # 接着走的两张图合在一起
	if result.boss_cleared:
		boss_kills += 1
	Feats.absorb(self, result)     # ACH-01
	lore.merge(result.lore)     # 305：死了也记得（知识不随东西丢）
	for id in result.found:     # P05-3 蓝档：发现也是死了也记得（没带出也算发现过）
		found_defs[String(id)] = true
	if result.is_extracted():
		for id in result.extracted_found:     # P05-3 紫档：只收认证过的
			extracted_defs[String(id)] = true
		extractions += 1
		CampFair.keep_pack(self, result)     # FAIR-01：画像要的，得在换编号、收包之前
		if result.chapter_id != &"":
			chapter_extractions[String(result.chapter_id)] = chapter_extractions_of(result.chapter_id) + 1
		# 图鉴：每件各计一次（包也算），第一次带出算点亮
		for inst in result.carried:
			if not P07ExpeditionBags.is_loan(inst):     # P07-L1-19：借包不补图鉴
				_record_codex(inst, got)
		# 棋盘原样带回，uid 重新编号。225：包也带回来、照旧铺着（这块棋盘就要求包），置入时包进包架；
		# 没带包回来的照旧是不要求包的格子
		var size := result.board_size if result.board_size.x > 0 and result.board_size.y > 0 else RunState.BOARD_SIZE
		var kept: Array[ItemInstance] = []
		for inst in result.carried:
			if pocket(inst):
				got["items"] = int(got["items"]) + 1
				continue
			if _adopt(inst):
				kept.append(inst)
		var with_bags := not result.lent_bags.is_empty() or kept.any(func(i: ItemInstance) -> bool: return BagRack.holds(i.def))
		kept.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.def.is_bag and not b.def.is_bag)     # 包先铺
		var back := GridInventory.new(size, BOARD_ID, with_bags)
		back.begin_batch()
		for bag in result.lent_bags:     # 随身包先摆回原位，里面的东西才有地方落
			var lent := ItemInstance.create(bag.def, bag.rotation)
			lent.uid = allocate_uid()
			lent.state = bag.state.duplicate(true)
			if not back.place(lent, bag.origin, bag.rotation):
				push_warning("MetaState.absorb: 随身包 %s 摆不回 %s" % [bag.def.id, bag.origin])
		for inst in kept:
			if back.place(inst, inst.origin, inst.rotation) or back.try_add(inst, true):
				got["items"] = int(got["items"]) + 1
			elif BagRack.holds(inst.def) and rack.insert(inst):
				got["items"] = int(got["items"]) + 1
			elif keeps(inst.def) and warehouse.rescue(inst) >= 0:
				got["items"] = int(got["items"]) + 1
				got["stored"] = int(got.get("stored", 0)) + 1     # 棋盘上看不到的，结算页说一声
			elif P07ExpeditionBags.is_loan(inst):
				pass     # P07-L1-19：铺不回的借包直接还回去（不进包架、仓库）
			elif _park(inst, got):     # QA-Entrust-Overflow：还放不下进待入库，不丢
				got["items"] = int(got["items"]) + 1
		back.end_batch()
		P07ExpeditionBags.sweep(back)     # P07-L1-19：空借包当场收回；装着东西的留着垫货，货搬走再收
		if has_pending_board():
			# 上一次带回来的还没清（正常流程不会：没清空开不了新局）；并进去，一件不丢
			InventoryService.transfer_all(board, back)
		board = back if back.item_count() > 0 else null
		funds += result.balance
		best_value = maxi(best_value, result.value)
		got["value"] = result.value
		got["funds"] = result.balance
		vault.add_closing(result.run_id, result.exhibit_total, result.exhibit_auction)     # VAULT-01：入藏还是拍卖由玩家选，选了才给
	else:
		deaths += 1
		# 2026-10-22（作者定）：行囊 —— 战败时保住钱包里**剩的**那几成（撤离走的是上面那条 funds += balance）。
		# 底是「战败那一刻剩下的钱」，不是带进来的原始金额：中途花掉的钱已经花掉了，按原始金额退等于凭空造钱
		var refund := floori(float(maxi(0, result.balance)) * clampf(float(death_refund_percent), 0.0, 100.0) / 100.0)
		refund = clampi(maxi(refund, refund_least), 0, maxi(0, result.balance))     # TECH-TREE-01【保小钱】：[method RunContext.death_refund] 算好的
		if refund > 0:
			funds += refund
			got["funds"] = refund
	for tid in result.tickets:     # 作者 11-28 选 B：局内掉的券不论胜负都进券夹
		add_ticket(StringName(String(tid)), int(result.tickets[tid]))
	WatchLetters.after_run(self, result.run_id)     # LETTER-01：胜负都算一次出征
	CampFair.after_run(self, result.run_id)     # FAIR-01：同上
	if result.star_funds > 0:     # 作者 11-26 日神【众星】：不论胜负
		funds += result.star_funds
		got["funds"] = int(got.get("funds", 0)) + result.star_funds
	if result.camp_coins > 0:     # LATER-01：押自己出不去，赢了
		funds += result.camp_coins
		got["funds"] = int(got.get("funds", 0)) + result.camp_coins
	# 092（作者定）：保险箱里的视为已带出 —— 战败也带得出。图鉴各计一次，进带回来的棋盘（没有就新开一块），放不下直接进仓库。
	# 224 补充二（作者 17:23）：战败没有置入那一页 —— 反过来，直接进仓库（包进包架），放不下的才进待置入的棋盘（基地「仓库」页清）
	if not result.safe_items.is_empty():
		var extracted := result.is_extracted()
		var size2 := result.board_size if result.board_size.x > 0 and result.board_size.y > 0 else RunState.BOARD_SIZE
		var back2 := board if board != null else GridInventory.new(size2, BOARD_ID, false)
		for inst in result.safe_items:
			if P07ExpeditionBags.is_loan(inst):
				continue     # P07-L1-19：借包不托付、不补图鉴（托付页本来就不收包，这里兜底）
			_record_codex(inst, got)
			if pocket(inst):
				got["items"] = int(got["items"]) + 1
				got["safe"] = int(got["safe"]) + 1
				continue
			if not _adopt(inst):
				continue
			var kept := (back2.try_add(inst, true) or warehouse.try_add(inst, true)) if extracted \
				else (BagRack.holds(inst.def) and rack.insert(inst) or warehouse.try_add(inst, true) or back2.try_add(inst, true))
			# QA-Entrust-Overflow：两处都满不能丢 —— 仓库临时加页，还放不下进待入库（腾位后领一次，原身份原样）
			if not kept:
				kept = warehouse.rescue(inst) >= 0 or _park(inst, got)
			got["items"] = int(got["items"]) + 1
			got["safe"] = int(got["safe"]) + 1
		board = back2 if back2.item_count() > 0 else null
		got["value"] = int(got["value"]) + result.safe_value
	# P06-2：牺牲匣送回的（只在战败）和回包架的旧背包：和战败的托付同一条路 —— 包进包架，其余进仓库，放不下的进待置入的棋盘
	for inst in result.sacrifice_items + result.homed_items:
		_record_codex(inst, got)
		if not _adopt(inst):
			continue
		var size3 := result.board_size if result.board_size.x > 0 and result.board_size.y > 0 else RunState.BOARD_SIZE
		var back3 := board if board != null else GridInventory.new(size3, BOARD_ID, false)
		if not (BagRack.holds(inst.def) and rack.insert(inst) or warehouse.try_add(inst, true) or back3.try_add(inst, true) or warehouse.rescue(inst) >= 0):
			_park(inst, got)     # CHK-1225-153：和托付一样，不丢
		got["items"] = int(got["items"]) + 1
		got["kept"] = int(got.get("kept", 0)) + 1
		board = back3 if back3.item_count() > 0 else null
	# 269（作者 10-31 定 A）：总分 = （战利 + 战绩 + 探索）× 难度，图鉴新点亮这时才知道 —— 补算一次，撤离 / 战败各加一次；
	# 「最佳一局」按总分挑（老的 best_run 没记分就按价值比，等新局超过）
	result.compute_score(int(got["lit"]) + int(result.first.get("lit", 0)))     # LINK-01：送回营那一刻点亮的也算这一趟的
	score += result.score
	got["score"] = result.score
	# 319：见识按最终总分的阶梯发（达到即领、每档一点；成功失败同一张表）
	if grant_insight:
		result.insight = ScoreRules.load_rules().insight_for(result.score)
		if result.insight > 0:
			insight += result.insight
			insight_earned += result.insight
		got["insight"] = result.insight
	if result.score > 0 and result.score > int(best_run.get("score", best_run.get("value", 0))):
		best_run = best_run_of(result, runs)
	var row := result.to_dict()
	row["run_no"] = runs
	row["pinned"] = false
	history.push_front(row)
	CardTally.add(card_tally, result, LevelRules.load_rules())
	_trim_history()
	changed.emit()
	return got


## 261：超过 [constant HISTORY_MAX] 条从尾部删最旧的未收藏那条（收藏的不删）
func _trim_history() -> void:
	var i := history.size() - 1
	while history.size() > HISTORY_MAX and i >= 0:
		if not bool(history[i].get("pinned", false)):
			history.remove_at(i)
		i -= 1


func pinned_count() -> int:
	var n := 0
	for row in history:
		if bool(row.get("pinned", false)):
			n += 1
	return n


## 261：收藏 / 取消收藏第 [param index] 条（0 = 最新）；收藏已满（[constant PIN_MAX]）或下标不对返回 false
func pin_run(index: int, on: bool) -> bool:
	if index < 0 or index >= history.size():
		return false
	if on and not bool(history[index].get("pinned", false)) and pinned_count() >= PIN_MAX:
		return false
	history[index]["pinned"] = on
	changed.emit()
	return true


## 260 补充一（作者 16:38）：仓库总价值 —— 仓库各页所有物件（锁住的也算）+ 包架上的包，按 [method ItemValue.of_instance]；不含钱
func warehouse_value() -> int:
	var total := 0
	for inst in warehouse.items():
		total += ItemValue.of_instance(inst as ItemInstance)
	if rack != null:
		for inst in rack.items():
			total += ItemValue.of_instance(inst as ItemInstance)
	return total


## 260：对局记录 / 最佳一局要的那一局：价值、章节、结局、角色、难度、第几局、几步、赢几场、几时结束
static func best_run_of(result: RunResult, run_no: int) -> Dictionary:
	var row := {"value": result.value, "score": result.score, "chapter": String(result.chapter_id), "outcome": String(result.outcome),
		"character": String(result.character_id), "difficulty": String(result.difficulty_id), "run_no": run_no,
		"steps": result.steps, "battles_won": result.battles_won, "ended_at": result.ended_at}
	if result.core_negotiated:
		row["negotiated"] = true     # ROLE-MERCHANT-01：谈判过关的这一局不补难度解锁
	if result.difficulty_points >= 0:
		row["pact_points"] = result.difficulty_points     # 466
	return row


## 图鉴登记一件：计数加一，第一次带出算点亮（记进 got["lit"]）
func _record_codex(inst: ItemInstance, got: Dictionary) -> void:
	if inst.def.is_token() or Relics.is_piece(inst.def):     # RELIC-01：旧物碎块图鉴另有一页
		return     # 175：铸牌不是常规道具，不进图鉴
	var key := String(inst.def.id)
	if int(codex.get(key, 0)) == 0:
		got["lit"] = int(got["lit"]) + 1
	codex[key] = int(codex.get(key, 0)) + 1


## 354：这张铁匠配方打造过没有（[member forged_recipes]）
func has_forged(recipe_id: StringName) -> bool:
	return forged_recipes.has(recipe_id)


## 354：记下打造过这张配方（重复的不记）
func mark_forged(recipe_id: StringName) -> void:
	if recipe_id != &"" and not forged_recipes.has(recipe_id):
		forged_recipes.append(recipe_id)


## 251：铁匠铺打出来的一件也点亮图鉴（和带出来同一套计数）
func light_codex(def: ItemDef) -> void:
	if def == null or def.is_token():
		return
	lore.meet(def.id)     # 305：自己打出来的也认识了
	codex[String(def.id)] = int(codex.get(String(def.id), 0)) + 1


## 一件东西要不要留进局外（[method keeps]；225：包架收的包也留）；留的换成局外号段的 uid。返回要不要留
## QA-Entrust-Overflow：结算时哪都放不下的实物记进 [member reward_pending]（原身份、数量、附魔都跟着实例走），
## 腾出地方后 [method store_pending] 放进仓库一次。返回 true（记下了）
## LINK-01：接着走之前送回营的几件 —— 点亮图鉴、进仓库（包进包架），放不下的临时加页、再不行进待入库。返回新点亮几件
func receive_home(list: Array[ItemInstance]) -> int:
	var got := {"lit": 0}
	for inst in list:
		_record_codex(inst, got)
		if pocket(inst) or not _adopt(inst):
			continue
		if not (BagRack.holds(inst.def) and rack.insert(inst)) and not warehouse.try_add(inst, true) and warehouse.rescue(inst) < 0:
			_park(inst, got)
	changed.emit()
	return int(got["lit"])


func _park(inst: ItemInstance, got: Dictionary) -> bool:
	reward_pending.append(inst)
	got["pending"] = int(got.get("pending", 0)) + 1
	return true


func _adopt(inst: ItemInstance) -> bool:
	if not keeps(inst.def) and not BagRack.holds(inst.def):
		return false
	if inst.is_issued():     # QA-Entrust-Gift：配发本体有记号就回收，不入账（没记号的旧东西照旧，不按定义删）
		return false
	GrowthProfile.on_leave(inst)     # 207：带回基地 = 离开了作战棋盘，长到哪一阶都清零（reset_on_leave）
	LivingBand.shrink(inst)     # MAP06-E：活根环缩回一格
	inst.state.erase(ItemInstance.RESERVED_KEY)     # FACTION-01：封存的口粮回了营地就是普通口粮
	inst.state.erase(TradeKits.TOUCHED)     # KIT-03：「换过」只管这一局；接穗标记留到种下
	if inst.prep_for() != prep:
		inst.state.erase(ItemInstance.PREP_KEY)     # TECH-LAB-01：那张已经打好、换掉了
	inst.set_benched(false)     # 244：「不参战」是这一局的事，回了基地就摘掉
	inst.close_run()     # 281：带进去过的法杖回了基地（撤离或保险箱）算一次完整进出
	inst.state.erase(ItemInstance.BASIS_KEY)     # 319：本金只在一局里有
	inst.uid = _next_uid
	_next_uid += 1
	return true


## 作者 11-28：券不占仓库格子 —— 是券就记一张（摞起来的按摞数），返回 true（调用方别再往棋盘里放）；不是券 false
## RELIC-01：旧物的碎块也不占，收进陈列室
func pocket(inst: ItemInstance) -> bool:
	if Relics.collect(self, inst):
		return true
	if inst == null or inst.def == null or not inst.def.is_ticket():
		return false
	add_ticket(inst.def.id, inst.stack_count())
	return true


func add_ticket(id: StringName, n: int = 1) -> void:
	if id == &"" or n <= 0:
		return
	tickets[String(id)] = ticket_count(id) + n
	changed.emit()


func ticket_count(id: StringName) -> int:
	return int(tickets.get(String(id), 0))


## 用掉一张（高级预设出发时）；没有返回 false
func spend_ticket(id: StringName) -> bool:
	var n := ticket_count(id)
	if n <= 0:
		return false
	if n == 1:
		tickets.erase(String(id))
	else:
		tickets[String(id)] = n - 1
	changed.emit()
	return true


## 有张数的券（id 排好序），界面列券夹用
func ticket_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for k in tickets:
		if int(tickets[k]) > 0:
			out.append(StringName(String(k)))
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return out


## 老档（11-28 之前）仓库、带回来的棋盘里摆着的券收进张数，腾出格子
func _pocket_placed() -> void:
	for c in [warehouse, board]:
		if c == null:
			continue
		for inst in (c.items() as Array).duplicate():
			var it := inst as ItemInstance
			if it.def != null and it.def.is_ticket():
				c.remove(it.uid)
				add_ticket(it.def.id, it.stack_count())
	if board != null and board.item_count() == 0:
		board = null


## CHK-1225-108：局外没有「折着的」—— 以前带回来还折着、锁着的，读档时展开；原处放不下就进仓库（满了临时加页）
func _unfold_stored() -> void:
	var homes: Array = [canteen.store, board]
	homes.append_array(warehouse.pages.duplicate())     # 临时加的页不用再看
	for c: GridInventory in homes:
		if c == null:
			continue
		for it: ItemInstance in c.items().filter(FoldedGoods.held):
			c.remove(it.uid)
			for unit in preload("res://core/run/scavenger_bundle.gd").unpack(it):
				if unit.uid != it.uid:
					unit.uid = allocate_uid()     # 成员的编号是那一局的
				if not c.try_add(unit, true) and warehouse.rescue(unit) < 0:
					reward_pending.append(unit)


## 带回来的棋盘还没清空：清空前不能开下一局（作者：提示玩家清空背包再配置）
func has_pending_board() -> bool:
	return not haul().is_empty()


## 带回来的棋盘上归玩家的东西；钉着的随身包只是摆着看，不算（[member RunResult.lent_bags]）
func haul() -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if board != null:
		for inst: ItemInstance in board.items():
			if not inst.is_pinned():
				out.append(inst)
	return out


## 一键置入：按栏位顺序逐件往仓库里放。177 补 1.1（作者 2026-10-16「当某个道具卡住时跳到下一个」）：放不下的跳过，后面的照放。
## 返回 {"moved": 放进几件, "left": 还剩几件, "stuck": 第一件放不下的名字（空 = 没卡）, "stuck_names": 全部放不下的名字（按栏位顺序、不重复）}
func store_all() -> Dictionary:
	var out := {"moved": 0, "left": 0, "stuck": "", "stuck_names": [] as Array[String]}
	if board == null:
		return out
	var order := haul()
	order.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		if a.def.is_bag != b.def.is_bag:
			return b.def.is_bag     # 225：货先走、包最后（包上的货搬空了包才收得起来）
		return a.origin.y < b.origin.y if a.origin.y != b.origin.y else a.origin.x < b.origin.x)
	for inst in order:
		var item := inst as ItemInstance
		if BagRack.holds(item.def):
			if board.is_bag_with_contents(item.uid):
				continue     # 上面的货没搬走（仓库满了），包留着垫它
			board.remove(item.uid)
			rack.insert(item)     # 225：包进包架
			out["moved"] = int(out["moved"]) + 1
		elif canteen_open() and Canteen.is_ingredient(item.def) and InventoryService.transfer_auto(board, item.uid, canteen.store):
			out["moved"] = int(out["moved"]) + 1     # 355：食材先进食材仓库，满了才进主仓库
		elif InventoryService.transfer_auto(board, item.uid, warehouse):
			out["moved"] = int(out["moved"]) + 1
		else:
			var name := Names.of_item(item)
			if String(out["stuck"]) == "":
				out["stuck"] = name
			if not (out["stuck_names"] as Array).has(name):
				(out["stuck_names"] as Array).append(name)
	out["left"] = haul().size()
	# 作者 2026-10-13（一键置入后左边的棋盘消失、仓库跳到左边）：搬空了棋盘也留着（空的），离开结算屏才丢（[method drop_empty_board]）
	changed.emit()
	return out


## 355：灰灯食堂开了没有（办成《开伙》）
func canteen_open() -> bool:
	return commissions != null and commissions.grants.has(String(Canteen.ID))


## 355：收一件进局外 —— 食堂开着、是食材就先进食材仓库，放不下（或不是食材）进主仓库。返回放没放下
func stash_item(inst: ItemInstance) -> bool:
	if pocket(inst):
		return true
	if canteen_open() and canteen.stash(inst):
		return true
	return warehouse.try_add(inst, true)


## 离开结算屏：带回来的棋盘搬空了就丢掉（还有东西的留着，局外屏照旧提示置入）
func drop_empty_board() -> void:
	if board != null and not has_pending_board():
		board = null
		changed.emit()


## 带回来的棋盘上剩下的不要了。225：包不白丢 —— 棋盘上的包收进包架，货才没了
func discard_board() -> void:
	if board != null:
		for inst in haul():
			if BagRack.holds((inst as ItemInstance).def):
				rack.insert(inst)
	board = null
	changed.emit()


func has_unlock(id: StringName) -> bool:
	return unlocks.has(id)


## 给一个局外解锁（序章通关解锁下一张 / 自由模式，083 / 114）。已经有的不重复；返回是不是新给的
func grant_unlock(id: StringName) -> bool:
	if id == &"" or unlocks.has(id):
		return false
	unlocks.append(id)
	changed.emit()
	return true


## 解锁 / 收回一个局外解锁（占位开关）。返回现在解没解锁
func toggle_unlock(id: StringName) -> bool:
	return _toggle(unlocks, id)


## 开 / 关一个局外 buff。返回现在开没开
func toggle_buff(id: StringName) -> bool:
	return _toggle(active_buffs, id)


## 有就去掉、没有就加上，发 changed；返回现在有没有
func _toggle(list: Array[StringName], id: StringName) -> bool:
	if list.has(id):
		list.erase(id)
	else:
		list.append(id)
	changed.emit()
	return list.has(id)


## 265：收藏 / 取消收藏一种道具；返回现在收藏着没有
func toggle_favorite(id: StringName) -> bool:
	return _toggle(favorites, id)


func is_favorite(id: StringName) -> bool:
	return favorites.has(id)


## 088：拿到一件特殊道具。已经有了返回 false
func grant_keepsake(id: StringName) -> bool:
	if id == &"" or keepsakes.has(id):
		return false
	keepsakes.append(id)
	changed.emit()
	return true


func has_keepsake(id: StringName) -> bool:
	return keepsakes.has(id)


## 423: the speaker of this fight remembers how it went (empty speaker = nobody talks, nothing kept)
func note_bark(speaker: StringName, memory: Dictionary) -> void:
	if speaker != &"" and not memory.is_empty():
		bark_memory[String(speaker)] = {"won": bool(memory.get("won", false)), "by": String(memory.get("by", ""))}


## 175：记下这一场引发过的反应，返回新记下几种
func note_reactions(ids: Array) -> int:
	var n := 0
	for id in ids:
		var key := StringName(String(id))
		if key != &"" and not reactions_seen.has(key):
			reactions_seen.append(key)
			n += 1
	return n


func reaction_seen(id: StringName) -> bool:
	return reactions_seen.has(id)


func codex_lit(id: StringName) -> bool:
	return int(codex.get(String(id), 0)) > 0


func codex_count(id: StringName) -> int:
	return int(codex.get(String(id), 0))


#region 成就与规则卡（091）
func chapter_extractions_of(chapter_id: StringName) -> int:
	var n := int(chapter_extractions.get(String(chapter_id), 0))
	for old in IdAliases.old_names(IdAliases.CHAPTERS, chapter_id):     # 114：改名前记的账也算
		n += int(chapter_extractions.get(String(old), 0))
	return n


func has_achievement(id: StringName) -> bool:
	return achievements.has(String(id))


## 记一枚成就完成（时刻 = 现在）。已经有了返回 false
func complete_achievement(id: StringName) -> bool:
	if id == &"" or achievements.has(String(id)):
		return false
	achievements[String(id)] = int(Time.get_unix_time_from_system())
	changed.emit()
	return true


## 完成时刻（unix 秒）；没完成 0
func achievement_time(id: StringName) -> int:
	return int(achievements.get(String(id), 0))


func has_seen_rules(chapter_id: StringName) -> bool:
	if seen_rules.has(chapter_id):
		return true
	for old in IdAliases.old_names(IdAliases.CHAPTERS, chapter_id):     # 114：改名前看过的也算
		if seen_rules.has(old):
			return true
	return false


func mark_rules_seen(chapter_id: StringName) -> void:
	if chapter_id != &"" and not seen_rules.has(chapter_id):
		seen_rules.append(chapter_id)


## 091（作者定）：基地商店 —— 卖掉仓库里的一件，按定价的 [param ratio] 进钱（钱现在还没处花，先攒着）。返回得了多少；没这件 -1
## RETURN-01：[param from] = 从哪儿卖（不给 = 仓库；【收拾】从带回来的棋盘上直接卖）
func sell_item(uid: int, ratio: float = 0.5, from: ItemContainer = null) -> int:
	var box: ItemContainer = from if from != null else warehouse
	var inst := box.get_item(uid)
	if inst == null or inst.is_locked_by_player() or inst.def.is_unique() or inst.def.is_ticket() or inst.def.is_commission() or P07ExpeditionBags.is_loan(inst):     # 230：锁住的不卖；281：独一的不卖
		return -1
	var price := sell_price_of(inst, ratio)
	box.remove(uid)
	funds += price
	changed.emit()
	return price


## 246 补充二：一件实例的回收价 —— 价值按实例算（[method ItemValue.of_instance]：碎了的魔晶石按低两档）。
## 244：金银按面值全额收（[param ratio] 对它不生效）；补充一：凡贵重品都是
static func sell_price_of(inst: ItemInstance, ratio: float = 0.5) -> int:
	if inst == null or inst.def == null:
		return 0
	var v := ItemValue.of_instance(inst)
	if inst.def.is_valuable() or inst.def.is_bullion():
		return v
	return maxi(0, floori(float(v) * ratio))


## 2026-10-22（作者定）：花掉一笔钱（带钱入局就这一个入口）。不够就一分不动、返回 false ——
## 和局内 [method Wallet.spend] 同一套语义，没有「透支一部分」这回事
func spend_funds(amount: int) -> bool:
	if amount <= 0:
		return true
	if amount > funds:
		return false
	funds -= amount
	changed.emit()
	return true


## 268：快速出售 —— 卖掉勾了的那几件（逐件 [method sell_item]）；锁着 / 收藏的跳过、记数。返回 {"count", "funds", "locked", "favorite"}
func sell_selected(uids: Array, ratio: float = 0.5) -> Dictionary:
	var out := {"count": 0, "funds": 0, "locked": 0, "favorite": 0}
	for uid in uids:
		var it := warehouse.get_item(int(uid))
		if it == null:
			continue
		if it.is_locked_by_player():
			out["locked"] = int(out["locked"]) + 1
			continue
		if is_favorite(it.def.id):
			out["favorite"] = int(out["favorite"]) + 1
			continue
		var got := sell_item(it.uid, ratio)
		if got >= 0:
			out["count"] = int(out["count"]) + 1
			out["funds"] = int(out["funds"]) + got
	return out


## 177 补 1.2（待定补 2 选 A）：一键出售的标签下拉列哪些 —— 仓库里现有道具带的、给玩家看的标签（内部标签不列），
## 按大类排（[constant TagRegistry.CATEGORY_ORDER]），类内按登记顺序
func sell_tags() -> Array:
	var seen := {}
	for inst in warehouse.items():
		for t in (inst as ItemInstance).def.tags:
			seen[t] = true
	var tags: Array = TagRegistry.shown(seen.keys())
	tags.sort_custom(func(a, b) -> bool:
		var ra := TagRegistry.category_rank(a)
		var rb := TagRegistry.category_rank(b)
		return ra < rb if ra != rb else TagRegistry.order_of(a) < TagRegistry.order_of(b))
	return tags


## 090（101 第 4 刀从开局屏搬来）：上一局带回来、还没置入的东西从带回来的棋盘挪进暂存那一栏，
## 记住各自原位（回主菜单时 [method return_stash] 原样放回）。返回 `uid → {"origin", "rot"}`。
## 225（补充二 §11.2）：包不倒地、直接进包架（`"rack": true`）—— 包不会白丢；回主菜单照样铺回原位
func take_board_to_stash(stash: ItemStash) -> Dictionary:
	var pending := {}
	if stash == null or board == null:
		return pending
	var order := haul()
	order.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return not a.def.is_bag and b.def.is_bag)     # 先拿货、再收包
	for inst in order:
		var it := inst as ItemInstance
		var origin := it.origin
		var rot := it.rotation
		if BagRack.holds(it.def):
			if board.remove(it.uid) != null and rack.insert(it):
				pending[it.uid] = {"origin": origin, "rot": rot, "rack": true}
		elif board.remove(it.uid) != null and stash.insert(it):
			pending[it.uid] = {"origin": origin, "rot": rot}
	return pending


## 090：回主菜单 —— 暂存那一栏里剩的按原位放回带回来的棋盘；原位放不下（不该发生）就找位置，再不行进仓库。
## 返回放不下也收不进仓库、只能丢掉的那几件的 id（正常是空）
func return_stash(stash: ItemStash, pending: Dictionary) -> Array[StringName]:
	var lost: Array[StringName] = []
	if stash == null:
		return lost
	for uid in pending:     # 225：先把收进包架的包铺回原位（还在包架上的才铺 —— 玩家拖上棋盘带走的就不管了）
		var rec: Dictionary = pending[uid]
		var bag := rack.get_item(int(uid)) if bool(rec.get("rack", false)) else null
		if bag == null:
			continue
		if board == null:
			board = GridInventory.new(RunState.BOARD_SIZE, BOARD_ID, true)
		rack.remove(bag.uid)
		if not board.place(bag, rec["origin"], int(rec.get("rot", 0))):
			rack.insert(bag)
	for inst in stash.items():
		var it := inst as ItemInstance
		stash.remove(it.uid)
		if board == null:
			board = GridInventory.new(RunState.BOARD_SIZE, BOARD_ID, false)
		var rec: Dictionary = pending.get(it.uid, {})
		var placed := rec.has("origin") and board.place(it, rec["origin"], int(rec.get("rot", 0)))
		if not placed and not board.try_add(it, true) and not take_back(it):
			lost.append(it.def.id)
	if board != null and board.item_count() == 0:
		board = null
	return lost


## 旗标现在的数；没立过 0
func flag(id: StringName) -> int:
	return int(flags.get(String(id), 0))


## 立 / 改一面旗；0 = 拔掉
func set_flag(id: StringName, value: int = 1) -> void:
	if id == &"":
		return
	if value == 0:
		flags.erase(String(id))
	else:
		flags[String(id)] = value
	changed.emit()


## 旗标加减；返回现在的数
func add_flag(id: StringName, delta: int) -> int:
	set_flag(id, flag(id) + delta)
	return flag(id)
#endregion
#endregion


## 319：花见识（机制树升级）。不够返回 false、什么也不动
func spend_insight(amount: int) -> bool:
	if amount <= 0:
		return true
	if insight < amount:
		return false
	insight -= amount
	insight_spent += amount
	return true


#region 存档
## P05-3 蓝档：发现过的定义 id，排好序（存档逐字节稳定）
func found_list() -> Array[String]:
	var out: Array[String] = []
	for k in found_defs:
		out.append(String(k))
	out.sort()
	return out


## P05-3 紫档：认证带出过的定义 id，排好序
func extracted_list() -> Array[String]:
	var out: Array[String] = []
	for k in extracted_defs:
		out.append(String(k))
	out.sort()
	return out



## QA-Transfer-Owner：编号 [param uid] 在局外各处一共有几件（仓库各页、局外棋盘、待领奖励、食堂仓库与锅）
func uid_count(uid: int) -> int:
	var n := 0
	var lists: Array = []
	if warehouse != null:
		lists.append(warehouse.items())
	if board != null:
		lists.append(board.items())
	lists.append(reward_pending)
	if canteen != null and canteen.store != null:
		lists.append(canteen.store.items())
	if canteen != null and canteen.pot != null:
		lists.append(canteen.pot.items())
	if canteen != null:
		lists.append(canteen.barrel.grid.items())     # BREW-01
	lists.append(stall.grid.items())     # STALL-01
	for arr in lists:
		for raw in arr:
			if raw is ItemInstance and (raw as ItemInstance).uid == uid:
				n += 1
	return n


## 这次读档的标识；还没有就生成一个（只在内存里，从不存盘）
func session_id() -> String:
	if save_id == "":
		save_id = Crypto.new().generate_random_bytes(12).hex_encode()
	return save_id


func to_dict() -> Dictionary:
	var board_dict: Variant = null     # 搬空了留着显示的空棋盘不存（读回来也是没有）
	if has_pending_board():
		board_dict = board.to_dict()
	var out := {
		"version": SAVE_VERSION,
		"warehouse": warehouse.to_dict(),
		"board": board_dict,
		"codex": codex.duplicate(),
		"discovered_fusion_recipes": lore.to_dict()["recipes"],
		"seen_item_ids": lore.to_dict()["items"],
		"active_buffs": _names_of(active_buffs),
		"unlocks": _names_of(unlocks),
		"core_clears": _names_of(core_clears),
		"pending_maps": _names_of(pending_maps),
		"keepsakes": _names_of(keepsakes),
		"bags": rack.to_save(),     # 225：包架只记包 id 与 uid
		"bag_grants": _names_of(bag_grants),
		KIT_BAGS: 1,
		"favorites": _names_of(favorites),     # 265
		"next_uid": _next_uid,
		"funds": funds, "score": score, "runs": runs, "extractions": extractions, "deaths": deaths,
		"best_value": best_value,
		"best_run": best_run.duplicate(true),
		"last_character": String(last_character),
		"last_pact": last_pact.duplicate(), "pact_best": pact_best,     # 466
		"last_carry": last_carry.duplicate(true), "last_carry_funds": last_carry_funds,     # 277
		"tidy_sort": tidy_sort,     # 430
		"history": history.duplicate(true),
		"achievements": achievements.duplicate(),
		"chapter_extractions": chapter_extractions.duplicate(),
		"boss_kills": boss_kills, "battles_won": battles_won,
		"seen_rules": _names_of(seen_rules),
		"reactions_seen": _names_of(reactions_seen),     # 175
		"coach_seen": coach_seen.duplicate(),
		"coach_done": coach_done.duplicate(),     # 统一教程 C
		"briefing_seen": _names_of(briefing_seen),     # 218 补充一
		"flags": flags.duplicate(),
		"weather": weather.duplicate(),     # WEATHER-01：只加带默认值的字段，不升版
		"tech_levels": tech_levels.duplicate(),
		"tech_deposits": tech_deposits.duplicate(true),
		"market_stock": market_stock.duplicate(true),     # 251
		"market_seed": market_seed,
		"market_refreshes": market_refreshes,     # 270
		"market_stall": String(market_stall),
		"npc_said": npc_said.duplicate(true),     # 282
		"bark_memory": bark_memory.duplicate(true),     # 423
		"npc_done": npc_done.duplicate(),
		"insight": insight, "insight_earned": insight_earned, "insight_spent": insight_spent,     # 319
		"settled_runs": settled_runs.duplicate(),
		"earth_share": earth_share.duplicate(),     # P07-1F
		"earth_avoid": earth_avoid.duplicate(true),     # P07-L1-01
		"hunt_share": hunt_share.duplicate(),     # P07-L1-03
		"sun_share": sun_share.duplicate(),     # P07-L1-05
		"brute_share": brute_share.duplicate(),     # P07-L1-10
		"nature_share": nature_share.duplicate(),     # P07-L1-11
		"skill_share": skill_share.duplicate(),     # P07-L1-12
		"expedition_bags": expedition_bags.duplicate(true),     # P07-L1-19
		"departed_run": departed_run,
		"linked_run": linked_run,
		"migration_log": migration_log.duplicate(true),
		"tracked_tech": String(tracked_tech),     # 319 D
		"tutorial_ledger": tutorial_ledger.duplicate(true),     # 统一教程 B
		"reward_pending": reward_pending.map(func(i: ItemInstance) -> Dictionary: return i.to_dict()),
		"commissions": commissions.to_dict(),     # 336
		"nursery": nursery.to_dict(),     # 342 B3
		"collector_vault": vault.to_dict(),     # VAULT-01：只加带默认值的字段，不升版
		"dust": dust, "tickets": tickets.duplicate(), "forged_recipes": _names_of(forged_recipes),     # 354
		"canteen": canteen.to_dict(),     # 355：只加带默认值的字段，不升版
		"pantheon_choice": String(pantheon_choice), "gods_worshipped": _names_of(gods_worshipped),     # 377：同上，不升版
		"temples": _names_of(temples),     # 396：同上
		"visiting": String(visiting),     # 396 第十节：同上
		# 120：tech_buffs、safe_bonus 和仓库页数（163）都由 tech_levels 推算，不入档（字段去掉、不升版本，098）
	}
	if prep != &"":
		out["prep"] = String(prep)     # TECH-LAB-01
	if not tech_modes.is_empty():
		out["tech_modes"] = tech_modes.duplicate()     # TECH-TREE-02：老存档没有这一键 = 全用标准的
	if not showcase.is_empty():
		out["showcase"] = _names_of(showcase)
	if not card_tally.is_empty():
		out["card_tally"] = card_tally.duplicate(true)
	if not gallery.untouched():
		out["gallery"] = gallery.to_dict()     # GALLERY-01：老存档没碰过就不写键
	if not yard.untouched():
		out["yard"] = yard.to_dict()     # YARD-01
	if not stall.untouched():
		out["stall"] = stall.to_dict()     # STALL-01
	if not mended.is_empty():
		out["mended"] = mended.duplicate(true)     # TRACE-01：没交过就不写键
	if not fell.is_empty():
		out["fell"] = fell.duplicate(true)     # FELL-01
	if not signs.is_empty():
		out["signs"] = signs.duplicate(true)     # SIGN-01
	if not sign_talks.is_empty():
		out["sign_talks"] = sign_talks.duplicate()
	if not letters.is_empty():
		out["letters"] = letters.duplicate(true)     # LETTER-01：没来过信就不写键
	if not fair.is_empty():
		out["fair"] = fair.duplicate(true)     # FAIR-01：同上
	if not same.is_empty():
		out["same"] = same.duplicate(true)     # AGAIN-01：同上
	if not puzzles.is_empty():
		out["puzzles"] = puzzles.duplicate(true)     # PUZZLE-01：同上
	if not cargo.is_empty():
		out["cargo"] = cargo.duplicate()     # CARGO-01
	if not ends_off.is_empty():
		out["ends_off"] = ends_off.duplicate()     # ENDS-01
	if not ends_last.is_empty():
		out["ends_last"] = LooseEnds.last_to_save(ends_last)
	if not event_seen.is_empty():
		out["event_seen"] = event_seen.duplicate(true)     # SEEN-01
	if not relics.is_empty():
		out["relics"] = relics.duplicate(true)     # RELIC-01
	if not callers.is_empty():
		out["callers"] = callers.duplicate(true)     # GATE-01
	if not camp_pages.is_empty():
		out["camp_pages"] = camp_pages.duplicate(true)     # CAMP-TIDY-01
	if not home_ways.is_empty():
		out["home_ways"] = home_ways.duplicate()     # RETURN-01：都放仓库就不写
	if not bench_carry.is_empty():
		out["bench_carry"] = bench_carry.duplicate(true)     # BENCH-01
	if not layout_book.untouched():
		out["layout_book"] = layout_book.to_dict()     # BOOK-01
	if library_learned:
		out["library_learned"] = true
	if loft_learned:
		out["loft_learned"] = true
	if not twin_layout.is_empty():
		out["twin_layout"] = twin_layout.duplicate(true)
	if not core_kills.is_empty():
		out["core_kills"] = core_kills.duplicate(true)     # ACH-01：只加带默认值的字段，不升版
	if not extracted_faces.is_empty():
		out["extracted_faces"] = _names_of(extracted_faces)
	if not feats.is_empty():
		out["feats"] = feats.duplicate()
	if not sides.is_empty():
		out["sides"] = sides.duplicate()     # DISPUTE-01
	if not side_waits.is_empty():
		out["side_waits"] = side_waits.duplicate()     # AREA-01
	if not feat_marks.is_empty():
		out["feat_marks"] = feat_marks.duplicate(true)
	if ice_road_learned:
		out["ice_road_learned"] = true
	if bunkhouse_learned:
		out["bunkhouse_learned"] = true
	if cloud_learned:
		out["cloud_learned"] = true
	if root_house_learned:
		out["root_house_learned"] = true
	if rolling_hold_learned:
		out["rolling_hold_learned"] = true
	if not core_clues.is_empty():
		out["core_clues"] = core_clues.duplicate()
	if not affix_clues.is_empty():
		out["affix_clues"] = affix_clues.duplicate()
	if not core_journal.is_empty():
		out["core_journal"] = core_journal.duplicate(true)
	if not rule_marks.is_empty():
		out["rule_marks"] = rule_marks.duplicate(true)     # RULE-RUN-01：同上
	if not trophies.is_empty():
		out["trophies"] = trophies.duplicate()     # TROPHY-01：同上
	if market_order != &"":
		out["market_order"] = String(market_order)     # TECH-TREE-01
	if not market_wishes.is_empty():
		out["market_wishes"] = market_wishes.duplicate()
	if craft_ops > 0:
		out["craft_ops"] = craft_ops     # P05-3：只加带默认值的字段，不升版
	if process_ops > 0:
		out["process_ops"] = process_ops     # P05-4：同上
	if fill_ops != 0:
		out["fill_ops"] = fill_ops     # P05-5：同上
	if transfer_ops != 0:
		out["transfer_ops"] = transfer_ops     # P05-6：同上
	if not process_pending.is_empty():
		out["process_pending"] = process_pending.duplicate(true)     # P05-4：同上
	if not found_defs.is_empty():
		out["found_defs"] = found_list()     # P05-3 蓝档：没有不写键（老档逐字节不变）
	if not extracted_defs.is_empty():
		out["extracted_defs"] = extracted_list()     # P05-3 紫档：同上
	if not regulars.is_empty():
		out["regulars"] = regulars.duplicate(true)     # NPC-01
	if not deeds.is_empty():
		out["deeds"] = deeds.duplicate()     # TECH-FOLD-01：同上
	var folds := rack.folds_to_save()
	if not folds.is_empty():
		out["bag_folds"] = folds     # TECH-FOLD-01：同上
	var tunes := rack.tunes_to_save()
	if not tunes.is_empty():
		out["bag_tunes"] = tunes     # TECH-TUNE-01：同上
	var locks := rack.locks_to_save()
	if not locks.is_empty():
		out["bag_locks"] = locks     # CHK-1225-155：同上
	if old_pack_claimed:
		out["old_pack_claimed"] = true     # P06-2A：只加带默认值的键，不升版
	if not roads.is_empty():
		out["roads"] = roads.duplicate(true)     # DAILY-01：走成过才写
	if not last_trip.is_empty():
		out["last_trip"] = last_trip.duplicate(true)     # STEWARD-01：同上
	if not pace.is_empty():
		out["pace"] = pace.duplicate(true)     # PACE-01：老存档没有这个键 = 全开着
	P06MapParcels.to_save(self, out)     # P06-3 r2
	return out


static func _names_of(ids: Array[StringName]) -> Array:
	var out: Array = []
	for id in ids:
		out.append(String(id))
	return out


## 413（作者 11-28）：删掉的科技 → 每一级花的洞察。点过的读档时自动退，从已学里拿掉（不弹窗）
## 434（作者 12-05 选 A）：【重选】只归万神院，科技 level_reroll 删掉、退洞察
## 作者 12-24：穿带改成默认效果，夹层去掉，换柄下线待重新设计
const RETIRED_TECHS := {"elite_bounty": [2], "boss_bounty": [3], "level_reroll": [1, 2, 3],
	"bag_strap": [1, 2, 3], "false_bottom": [1, 2], "spare_handles": [1, 2]}
## 错峰装填先关着（[member Stagger.enabled]）：同样退，重开以后重新研究
const CLOSED_STAGGER := {"stagger": [1, 2, 3]}


static func _refund_retired_techs(m: MetaState) -> void:
	var gone := RETIRED_TECHS if Stagger.enabled else RETIRED_TECHS.merged(CLOSED_STAGGER)
	for id in gone:
		if not m.tech_levels.has(id):
			continue
		var lv := int(m.tech_levels[id])
		var cost: Array = gone[id]
		var back := 0
		for i in clampi(lv, 0, cost.size()):
			back += int(cost[i])
		m.insight += back
		m.insight_spent = maxi(0, m.insight_spent - back)
		m.tech_levels.erase(id)
		m.tech_deposits.erase(id)


## 读回来。版本不对返回 null（局外存档还只有开发期的，旧的作废）；定义被删的道具由容器的 from_dict 告警后丢弃。
## 120（作者定）：**先读进度表、再算容量、最后装东西** —— 给了 [param tech_defs] 时先读 `tech_levels`，
## 在还空着的仓库上 [method TechService.derive] 出仓库页数（163）、保险箱、局外 buff，再按算出的页数把仓库物品放回去
## （原位放不下的按页序找空位，再不行临时加页，不丢；163 之前的单块老档按页切）。没给（测试直接读档）时按存档里的页数建，派生值留给调用方 derive
## 173：原位放不回的（形状 / 尺寸改了）—— 仓库里按页序找空位、再临时加页；带回的背包先在背包里找空位、再进仓库；
## 都不行按价值折进 funds。挪过的、折了的都记进 [param report]
static func from_dict(d: Dictionary, items: ItemDatabase, p_rules: MetaRules = null, tech_defs: Array = [],
		report: SaveReport = null) -> MetaState:
	if int(d.get("version", -1)) != SAVE_VERSION:
		return null
	var m := MetaState.new(p_rules)
	# 1. 进度表
	for key in d.get("tech_levels", {}):
		m.tech_levels[String(key)] = int((d["tech_levels"] as Dictionary)[key])
	m.prep = StringName(String(d.get("prep", "")))     # TECH-LAB-01
	var modes: Variant = d.get("tech_modes", {})     # TECH-TREE-02
	if modes is Dictionary:
		for key in modes:
			m.tech_modes[String(key)] = String(modes[key])
	for key in d.get("tech_deposits", {}):
		var got := {}
		var src = (d["tech_deposits"] as Dictionary)[key]
		if src is Dictionary:
			for item_id in src:
				got[String(item_id)] = int(src[item_id])
		m.tech_deposits[String(key)] = got
	# 2. 派生值（仓库还空着，长缩都不用顾忌）
	if not tech_defs.is_empty():
		for t in tech_defs:     # 级数减了（耐久 3 → 2，11-07）：老档的等级压到新的满级
			var td := t as TechDef
			if td != null and m.tech_levels.has(String(td.id)):
				m.tech_levels[String(td.id)] = mini(int(m.tech_levels[String(td.id)]), td.max_level())
		TechService.derive(m, tech_defs)
	# 3. 装东西
	var lost: Array = []     # 173：哪儿都放不下的，最后折钱
	var w = d.get("warehouse", null)
	if w is Dictionary:
		m.warehouse = Warehouse.from_dict(w, items, m.warehouse_size(), m.warehouse.page_count() if not tech_defs.is_empty() else 0,
			report, lost)
		m.warehouse.accept_filter = keeps
	var b = d.get("board", null)
	if b is Dictionary:
		var lost_board: Array = []
		m.board = GridInventory.from_dict(b, items, Vector2i.ZERO, lost_board)
		m.board.id = BOARD_ID
		for inst in lost_board:
			if inst.is_pinned():
				continue     # 随身包本来就要还
			if m.board.try_add(inst):
				if report != null:
					report.rehome(inst.def.id, "board", "board")
			elif keeps(inst.def) and m.warehouse.rescue(inst) >= 0:
				if report != null:
					report.rehome(inst.def.id, "board", "warehouse")
			else:
				lost.append(inst)
		if m.board.item_count() == 0:
			m.board = null
	# 原样读回的字段（存档的键 = 字段名）：id 列表、字符串 → 数的表、单个数
	for key in ["active_buffs", "unlocks", "core_clears", "pending_maps", "keepsakes", "bag_grants", "seen_rules", "briefing_seen", "reactions_seen", "forged_recipes", "gods_worshipped", "temples"]:
		for id in d.get(key, []):
			(m.get(key) as Array).append(StringName(String(id)))
	if not d.has(KIT_BAGS):     # 初始包原先每趟借、后来才改成送的角色：老档选过他也没领到，下次选他补发
		for id: StringName in RoleRun.ALL:
			if RoleRun.by_id(id).bags_were_lent():
				m.bag_grants.erase(id)
	for key in ["codex", "achievements", "chapter_extractions", "flags"]:
		for k in d.get(key, {}):
			(m.get(key) as Dictionary)[String(k)] = int((d[key] as Dictionary)[k])
	for k in d["side_waits"] if d.get("side_waits") is Dictionary else {}:
		if int(d["side_waits"][k]) > 0:
			m.side_waits[String(k)] = int(d["side_waits"][k])     # AREA-01
	for k in d["weather"] if d.get("weather") is Dictionary else {}:
		m.weather[String(k)] = String(d["weather"][k])     # WEATHER-01
	for key in ["score", "runs", "extractions", "deaths", "best_value", "boss_kills", "battles_won", "market_seed",
			"insight", "insight_earned", "insight_spent"]:
		m.set(key, int(d.get(key, 0)))
	_refund_retired_techs(m)     # 413：洞察读回来之后再退
	m._next_uid = int(d.get("next_uid", 1))
	for inst in m.warehouse.items():
		m._next_uid = maxi(m._next_uid, (inst as ItemInstance).uid + 1)
	if m.board != null:
		for inst in m.board.items():
			m._next_uid = maxi(m._next_uid, (inst as ItemInstance).uid + 1)
	var rack_lost: Array = []
	m.rack = BagRack.from_save(d.get("bags", {}) as Dictionary if d.get("bags", {}) is Dictionary else {}, items, m.allocate_uid, RACK_ID, rack_lost)
	for inst in m.rack.items():
		m._next_uid = maxi(m._next_uid, (inst as ItemInstance).uid + 1)
	m.rack.load_folds(d.get("bag_folds", null))     # TECH-FOLD-01
	m.rack.load_tunes(d.get("bag_tunes", null))     # TECH-TUNE-01
	m.rack.load_locks(d.get("bag_locks", null))     # CHK-1225-155
	if d.get("deeds", null) is Dictionary:
		for key in d["deeds"]:
			if d["deeds"][key] is bool and d["deeds"][key]:
				m.deeds[String(key)] = true
	for id in rack_lost:
		push_warning("MetaState.from_dict: 包架上的 %s 内容里已经没有，丢弃" % id)
	m.library_learned = d.get("library_learned") is bool and d.library_learned
	m.loft_learned = d.get("loft_learned") is bool and d.loft_learned
	m.ice_road_learned = d.get("ice_road_learned") is bool and d.ice_road_learned
	m.bunkhouse_learned = d.get("bunkhouse_learned") is bool and d.bunkhouse_learned
	m.cloud_learned = d.get("cloud_learned") is bool and d.cloud_learned
	m.root_house_learned = d.get("root_house_learned") is bool and d.root_house_learned
	m.rolling_hold_learned = d.get("rolling_hold_learned") is bool and d.rolling_hold_learned
	m.core_clues = CoreRewards.clean_clues(d.get("core_clues"))
	m.affix_clues = AffixClues.from_save(d.get("affix_clues"))
	m.core_journal = CoreEncounter.journal(d.get("core_journal"))
	m.rule_marks = RuleMarks.from_save(d.get("rule_marks"))
	m.trophies = Trophies.from_save(d.get("trophies"))
	m.core_kills = Feats.clean_kills(d.get("core_kills"))
	m.twin_layout = TwinPage.clean(d.get("twin_layout"))
	for id in d.get("extracted_faces", []):
		Feats._add_face(m, String(id))
	for id in d.get("feats", {}):
		m.feats[String(id)] = int(d["feats"][id])
	m.sides = Sides.read(d.get("sides"))
	m.feat_marks = Feats.clean_kills(d.get("feat_marks"))
	var wishes: Variant = d.get("market_wishes", {})
	if wishes is Dictionary:
		for key in wishes:
			var qty: Variant = wishes[key]
			if key is String and not key.is_empty() and (qty is int or qty is float) and qty >= 1 and qty <= Market.QTY_OPEN and qty == int(qty):
				m.market_wishes[key] = int(qty)
	for raw in d.get("favorites", []):     # 265：改了名的按新名（173），退役的丢掉
		var fid := IdAliases.item(StringName(String(raw)))
		if (items == null or items.get_def(fid) != null) and not m.favorites.has(fid):
			m.favorites.append(fid)
	m.funds = int(d.get("funds", 0))
	for inst in lost:
		var value := ItemValue.of_instance(inst as ItemInstance)
		m.funds += value
		if report != null:
			report.refund((inst as ItemInstance).def.id, value, "warehouse")
	m.best_run = MapGraph.normalize(d.get("best_run", {})) if d.get("best_run", {}) is Dictionary else {}
	m.last_character = StringName(String(d.get("last_character", "")))
	m.last_pact = Pact.clean(d.get("last_pact", {}))     # 466
	m.pact_best = maxi(0, int(d.get("pact_best", 0)))
	m.pantheon_choice = StringName(String(d.get("pantheon_choice", "")))     # 377
	m.visiting = StringName(String(d.get("visiting", "")))     # 396 第十节
	for e in d.get("last_carry", []):     # 277
		if e is Dictionary and (e as Dictionary).has("id"):
			var o: Array = (e as Dictionary).get("origin", [0, 0])
			m.last_carry.append({"id": String(e["id"]), "origin": [int(o[0]), int(o[1])] if o.size() >= 2 else [0, 0], "rot": int((e as Dictionary).get("rot", 0))})
	m.last_carry_funds = maxi(0, int(d.get("last_carry_funds", 0)))
	m.bench_carry = _bench_carry_of(d.get("bench_carry", {}))     # BENCH-01
	m.layout_book = LayoutBook.from_dict(d.get("layout_book"))     # BOOK-01
	m.last_trip = RepeatTrip.from_save(d.get("last_trip"))
	m.roads = SameRoad.read(d.get("roads"))
	m.pace = Pace.from_save(d.get("pace"))
	m.tidy_sort = clampi(int(d.get("tidy_sort", 0)), 0, 2)     # 430
	m.camp_pages = CampPages.from_save(d.get("camp_pages"))     # CAMP-TIDY-01
	m.home_ways = HomeTidy.ways_from_save(d.get("home_ways"))     # RETURN-01
	for id in d.get("showcase", []):
		var on_show := IdAliases.item(StringName(String(id)))
		if (items == null or items.get_def(on_show) != null) and not m.showcase.has(on_show) and m.showcase.size() < SHOWCASE_SLOTS:
			m.showcase.append(on_show)
	m.card_tally = CardTally.from_save(d.get("card_tally"))
	for id in d.get("coach_seen", []):
		m.coach_seen.append(String(id))
	for id in d.get("coach_done", []):
		m.coach_done.append(String(id))
	for row in d.get("history", []):
		if row is Dictionary:
			m.history.append(MapGraph.normalize(row))
	# 261 前记的局没有「第几局」：新的在前、一局不漏，按总局数倒推（游戏测试 v4.63）
	var total := int(d.get("runs", 0))
	for i in m.history.size():
		if not m.history[i].has("run_no"):
			m.history[i]["run_no"] = maxi(total - i, 1)
	# 251：集市的货 —— 173：改了名的按新名，退役的（道具库里没有了）那一格去掉
	for row in d.get("market_stock", []):
		if not (row is Dictionary):
			continue
		var id := IdAliases.item(StringName(String((row as Dictionary).get("id", ""))))
		if items != null and items.get_def(id) == null:
			continue
		m.market_stock.append({"id": String(id), "sold": bool((row as Dictionary).get("sold", false)), "locked": bool((row as Dictionary).get("locked", false))})     # 270：老档没锁
		if Regulars.is_extra(row):
			m.market_stock[-1]["regular"] = true     # NPC-01
		if (row as Dictionary).get("order", false) is bool and (row as Dictionary).get("order", false):
			m.market_stock[-1]["order"] = true     # TECH-TREE-01
	m.market_order = StringName(String(d.get("market_order", "")))
	m.market_refreshes = maxi(0, int(d.get("market_refreshes", 0)))
	m.departed_run = String(d.get("departed_run", ""))
	m.linked_run = String(d.get("linked_run", ""))
	m.old_pack_claimed = d.get("old_pack_claimed", false) is bool and bool(d.get("old_pack_claimed", false))     # P06-2A：只认 true
	for id in d.get("settled_runs", []):     # 319
		m.settled_runs.append(String(id))
	for id in d.get("found_defs", []):     # P05-3 蓝档：老档没有 = 没记过
		m.found_defs[String(id)] = true
	for id in d.get("extracted_defs", []):     # P05-3 紫档：老档没有 = 没带出过（不猜）
		m.extracted_defs[String(id)] = true
	m.earth_share = earth_share_of(d.get("earth_share", null))     # P07-1F：缺字段 / 坏值 = 未发现、未加入
	m.earth_avoid = P07EarthAvoid.prefs_of(d.get("earth_avoid", null))     # P07-L1-01：缺字段 / 坏值 = 不暂避
	m.hunt_share = earth_share_of(d.get("hunt_share", null))     # P07-L1-03：同一套取法
	m.sun_share = earth_share_of(d.get("sun_share", null))     # P07-L1-05：同一套取法
	m.brute_share = earth_share_of(d.get("brute_share", null))     # P07-L1-10：同一套取法
	m.nature_share = earth_share_of(d.get("nature_share", null))     # P07-L1-11：同一套取法
	m.skill_share = earth_share_of(d.get("skill_share", null))     # P07-L1-12：同一套取法
	m.expedition_bags = P07ExpeditionBags.load_state(d.get("expedition_bags", null))     # P07-L1-19：缺字段 / 坏值 = 没借过
	for row in d.get("migration_log", []):
		if row is Dictionary:
			m.migration_log.append(MapGraph.normalize(row))
	m._claim_refund(d.get("migration_refund", {}), items, report)
	m.market_stall = StringName(String(d.get("market_stall", "")))
	m.tracked_tech = StringName(String(d.get("tracked_tech", "")))     # 319 D
	var ledger = d.get("tutorial_ledger", {})     # 统一教程 B：老档没有 = 一个包都没记（[method GameFlow._migrate_tutorial_ledger] 补历史）
	if ledger is Dictionary:
		for k in ledger:
			if ledger[k] is Dictionary:
				m.tutorial_ledger[String(k)] = (ledger[k] as Dictionary).duplicate(true)
	for raw in d.get("reward_pending", []):
		var inst := ItemInstance.from_dict(raw as Dictionary, items) if raw is Dictionary and items != null else null
		if inst != null:
			m.reward_pending.append(inst)
			m._next_uid = maxi(m._next_uid, inst.uid + 1)
	P06MapParcels.from_save(m, d, items)     # P06-3 r2：老档没有 = 没有包，不凭空造；第一轮的遗失行囊按原图迁移一次
	m.commissions = CommissionBook.from_dict(d.get("commissions", null))     # 336：老档没有 = 全空
	m.mended = MendedPlaces.from_save(d.get("mended", null))     # TRACE-01
	m.fell = FellMark.from_save(d.get("fell", null))     # FELL-01
	m.signs = RoadSigns.from_save(d.get("signs", null))     # SIGN-01
	m.sign_talks = RoadSigns.talks_from_save(d.get("sign_talks", null))
	m.letters = WatchLetters.from_save(d.get("letters", null))     # LETTER-01：老存档从第一封开始
	m.fair = CampFair.from_save(d.get("fair"))     # FAIR-01
	m.same = SameAgain.from_save(d.get("same"))     # AGAIN-01
	m.puzzles = BenchPuzzles.from_save(d.get("puzzles"))     # PUZZLE-01
	m.cargo = Cargo.from_save(d.get("cargo", null))     # CARGO-01
	m.ends_off = LooseEnds.from_save(d.get("ends_off"))     # ENDS-01
	m.ends_last = LooseEnds.last_from_save(d.get("ends_last"))
	m.event_seen = SeenEvents.from_save(d.get("event_seen"))     # SEEN-01
	m.relics = Relics.from_save(d.get("relics", null))     # RELIC-01
	m.callers = GateCallers.from_save(d.get("callers", null))     # GATE-01
	m.vault = CollectorVault.from_dict(d.get("collector_vault", null), items, m.vault.per_chance)     # VAULT-01：老档没有 = 从零开始
	m.gallery = Gallery.from_dict(d.get("gallery", null), int(d.get("runs", 0)) == 0)     # GALLERY-01：老存档打开是空的
	m.yard = Yard.from_dict(d.get("yard", null))     # YARD-01
	m.stall = FrontStall.from_dict(d.get("stall", null), items)     # STALL-01
	for inst: ItemInstance in m.stall.grid.items():
		m._next_uid = maxi(m._next_uid, inst.uid + 1)
	m.nursery = Nursery.from_dict(d.get("nursery", null), items)     # 342 B3；作者 11-21：每片地是一块棋盘
	m.dust = maxi(0, int(d.get("dust", 0)))     # 354
	m.craft_ops = maxi(0, int(d.get("craft_ops", 0)))     # P05-3
	m.process_ops = maxi(0, int(d.get("process_ops", 0)))     # P05-4：老档没有 = 从未加工
	m.transfer_ops = int(d.get("transfer_ops", 0))     # P05-6：同上，不夹取
	m.fill_ops = int(d.get("fill_ops", 0))     # P05-5：老档没有 = 0；不夹取（坏值留给 [method AffixFill.counts_ok] 拒绝加工）
	var pend: Variant = d.get("process_pending", {})
	m.process_pending = AffixRefresh.ints(pend) if pend is Dictionary else {}     # 读回来的整数值是浮点，换回整数
	var tk = d.get("tickets", {})     # 作者 11-28：券记张数；老档没有 = 空，摆在仓库里的下面收进来
	if tk is Dictionary:
		for k in tk:
			var tid := IdAliases.item(StringName(String(k)))
			if int(tk[k]) > 0 and (items == null or items.get_def(tid) != null):
				m.tickets[String(tid)] = m.ticket_count(tid) + int(tk[k])
	if items != null:
		m._pocket_placed()
	var spilled: Array = []
	m.canteen = Canteen.from_dict(d.get("canteen", null), items, spilled)     # 355：老档没有 = 空的
	for inst: ItemInstance in spilled:     # CHK-1225-154：原位放不下的先找食材仓库，再进仓库
		m._next_uid = maxi(m._next_uid, inst.uid + 1)
		var to := "canteen" if m.canteen.stash(inst) else "warehouse"
		if to == "warehouse" and m.warehouse.rescue(inst) < 0:
			m.reward_pending.append(inst)
		if report != null:
			report.rehome(inst.def.id, "canteen", to)
	for inst in m.canteen.store.items() + m.canteen.pot.items() + m.canteen.wares + m.canteen.barrel.grid.items():
		m._next_uid = maxi(m._next_uid, (inst as ItemInstance).uid + 1)
	for g in m.nursery.fields:
		for inst in g.items():
			m._next_uid = maxi(m._next_uid, (inst as ItemInstance).uid + 1)
	m._unfold_stored()     # CHK-1225-108
	if items != null:
		m.nursery.adopt_legacy(m, items)     # 老档一畦一种：每畦摆一株进棋盘
	var said = d.get("npc_said", {})     # 282：老档没有 = 都没说过
	if said is Dictionary:
		for k in said:
			if said[k] is Array:
				m.npc_said[String(k)] = (said[k] as Array).map(func(x) -> String: return String(x)).slice(-NpcChatter.RECENT)
	var barks = d.get("bark_memory", {})     # 423: older saves have none = first meeting
	if barks is Dictionary:
		for k in barks:
			if barks[k] is Dictionary:
				m.bark_memory[String(k)] = {"won": bool((barks[k] as Dictionary).get("won", false)), "by": String((barks[k] as Dictionary).get("by", ""))}
	m.regulars = Regulars.read(d.get("regulars", {}))     # NPC-01
	var done_ = d.get("npc_done", {})
	if done_ is Dictionary:
		for k in done_:
			if bool(done_[k]):
				m.npc_done[String(k)] = true
	# 305：知识。老档没有「认识的道具」—— 按图鉴点亮的与手上真有的补上；配方不反推（有成品不等于自己合过）
	for id in d.get("discovered_fusion_recipes", []):
		m.lore.learn_recipe(StringName(String(id)))
	if d.has("seen_item_ids"):
		for id in d["seen_item_ids"]:
			m.lore.meet(IdAliases.item(StringName(String(id))))
	else:
		for k in m.codex:
			if int(m.codex[k]) > 0:
				m.lore.meet(IdAliases.item(StringName(k)))
		var held: Array = m.warehouse.items().duplicate()
		if m.board != null:
			held.append_array(m.board.items())
		for inst in held:
			if (inst as ItemInstance).def != null:
				m.lore.meet((inst as ItemInstance).def.id)
	AffixRefresh.reconcile(m)     # P05-4：保护标记只留在待选目标上
	ExhibitHall.reconcile(m)     # ENVOY-02
	return m
#endregion


## P07-1F：账号「分担防护」记录取干净：只认两个布尔；没发现就不能加入。坏值、缺字段一律当未发现
static func earth_share_of(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var d: Dictionary = raw
	if typeof(d.get("discovered")) != TYPE_BOOL or not bool(d["discovered"]):
		return {}
	return {"discovered": true, "prefer": typeof(d.get("prefer")) == TYPE_BOOL and bool(d["prefer"])}
