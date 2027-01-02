## 场景流的状态机（架构文档 8 节，M6）。**纯逻辑**：它只说「现在该显示哪一屏、给它什么」，不认识任何 Node。
## `GameDirector`（ui/game）听 [signal screen_changed] 换场景；测试直接驱动它，一屏都不用画。
##
## 屏分两层：**底屏**（主菜单、开局、地图、结算、局外）互相替换；**叠层**（战斗回放、战利品、搜索、商店、事件、休息）
## 叠在地图上，地图和镜头都留着 —— 这就是 8 节说的「不用 change_scene_to_file」的原因。
##
## 节点事件是同步发生的：`step_to` 一步之内可能连着来「打了一场 → 掉了东西 → 进账」，各自一个信号。
## 这里把它们**排成队**（`_queue`），走完这一步按顺序一屏一屏给玩家看；叠层看完了调 [method resume] 看下一个，
## 队列空了回地图；一局结束了（战败 / 撤离）最后一定是结算屏。
class_name GameFlow
extends RefCounted

const GamblerTable := preload("res://core/run/roles/gambler_table.gd")
const PrivateShop := preload("res://core/run/roles/private_shop.gd")

enum Screen { MAIN_MENU, SETUP, MAP, BATTLE, LOOT, SEARCH, SHOP, EVENT, RESULT, META, SETTINGS, PREBATTLE, SLOTS, SAFE, ALTAR, ENCYCLOPEDIA, CHEST, FORGE, RANSOM, MESSENGER, FIRE, CART, SPOT, LINK, MOVING, HANDS, WELL, TROPHY, TENDER, BEES, SIDE_PICK, LINE, BUCKETS, BOSS_LEAVE }

signal screen_changed(screen: int, payload: Dictionary)
## 101 第 5 刀：当前的这一局换了（开局 / 读档 / 回主菜单时 `null`）。UI 据此把只属于一局的东西挂上 / 摘掉
## （[ItemTooltip] 的信仰探针就是这么接的 —— core 不认识 ui）
signal run_changed(state: RunState)
## 240：新存档第一章（序章一）读完开场事件、回到地图那一刻 —— 问一句要不要教程（一份存档只问一次，见 [method accept_tutorial] / [method decline_tutorial]）
signal tutorial_ask
## P04「试试留空」演示的体验状态记好并落盘了（[method EmptySlotOffer.settle]）：地图上还开着的入口卡收起
@warning_ignore("unused_signal")
signal empty_slot_settled

## 开局和续玩均按当前设置。修改后用 save_settings() 保存，局中切换用 set_module_enabled()。
## New and resumed runs follow current settings. Save edits with save_settings() or toggle live with set_module_enabled().
## false 禁用，true 或省略沿用章节与难度清单。请使用布尔值，字符串会被当作关闭。
## false disables a module. true or omission follows the chapter and difficulty. Strings disable it.
##
## 标准模块，均可暂停 / Standard modules, all pausable
## [code]safe[/code] 撤离点托付 / Extraction safekeeping[br]
## 托付的物品即使战败也能带回。 Entrusted items return to base even on defeat.
##
## [code]node_storage[/code] 节点地面暂存 / Ground storage by node[br]
## 重访时找回留在该点的物品，撤离时不会自动带出。 Items stay at that node for later visits and do not leave with you.
##
## [code]crafting[/code] 局内合成 / In-run crafting[br]
## 按配方将两件物品合成一件，锻造另计。 Combine two items using a recipe. Forging is separate.
##
## [code]altar[/code] 神坛与赐福 / Altars and blessings[br]
## 控制献祭、赐福和神坛处理的信仰效果，信仰选择另管。 Controls offerings, blessings and altar-based perks. Faith selection is separate.
##
## [code]countdown[/code] 出征倒计时 / Run time limit[br]
## 控制行动点耗尽判负和定时关闭撤离点，关闭后行动仍计步。 Controls timeout defeat and timed exit closures. Actions still advance the clock when off.
##
## [code]growth[/code] 自然生长 / Natural growth[br]
## 道具随行动点生长、扎根，战斗胜利加点见 honor。 Items grow and take root as actions pass. Victory points use honor.
##
## [code]commission[/code] 局内委托 / Commission tracking[br]
## 记录本局委托进度，包括撤离点查验和交信。 Tracks commission progress, including inspections and letter deliveries at exits.
##
## [code]meal[/code] 出征前用餐 / Pre-run canteen meal[br]
## 每到一个未访问过的节点，食堂餐的饱腹度减一，局内吃道具见 food。 Canteen satiety drops on first visits to new nodes. For edible items, see food.
##
## [code]level[/code] 局内升级 / In-run leveling[br]
## 管理本局经验、升级选牌和祷告，局外科技另管。 Controls run XP, level-up card choices and prayers. Base research is separate.
##
## 难度机制，均可暂停 / Difficulty mechanics, all pausable
## [code]hunters[/code] 猎手追击 / Hunter encounters[br]
## 控制难度配置的猎手生成、移动和遭遇，普通敌人另管。 Controls hunter spawns, movement and encounters for this difficulty. Regular enemies are separate.
##
## [code]erosion[/code] 地图侵蚀 / Map erosion[br]
## 控制侵蚀扩散、预警和受侵蚀节点效果，出征时限见 countdown。 Controls erosion spread, warnings and affected node effects. For the run limit, see countdown.
##
## 其他标准模块，均可暂停 / Other standard modules, all pausable
## [code]wear[/code] 战后耐久消耗 / Post-battle wear[br]
## 暂停时参战供给品不扣使用次数，已消耗的次数不返还。 Items used to supply a battle keep their remaining charges while paused. Spent charges stay spent.
##
## [code]honor[/code] 胜利军功 / Victory honors[br]
## 暂停时胜利不再给军功牌加点，已有点数和阶级保留。 Medals earn no points for victories while paused. Existing points and ranks remain.
##
## [code]belt[/code] 腰带随身技能 / Belt skills[br]
## 暂停时不能发放或使用腰带技能，已存次数保留。 Pausing blocks skill grants and use while preserving stored charges.
##
## [code]buff[/code] 地图增益 / Map buffs[br]
## 暂停时地图增益失效且剩余步数冻结，局外加成另管。 Pausing suspends map buffs and freezes their timers. Base bonuses are separate.
##
## [code]food[/code] 局内进食 / Eating during a run[br]
## 暂停时不能吃道具，已吃食物的效果暂停、剩余步数冻结。 Pausing blocks eating and suspends food effects without consuming their remaining action points.
var module_switches: Dictionary:
	get:
		return settings.module_switches
	set(value):
		settings.module_switches = value.duplicate()

var items: ItemDatabase = null
var enemies: EnemyDatabase = null
var sets: SetDatabase = null
## 265：换局外（读档、换位、删位）时把收藏的来源挂到 [ItemFavorites]（角标、悬浮窗丝带、出售跳过都从那里问）
var meta: MetaState = null:
	set(v):
		meta = v
		ItemFavorites.attach(v)
		_sync_pace()
var meta_rules: MetaRules = null
## 全部 buff 定义（id → RunBuffDef），开局给 RunState、读档后补上
var buff_defs: Dictionary = {}
## 全部事件定义（id → EventDef，063）。空表 = 没有事件层
var event_defs: Dictionary = {}
var chapters: Array[ChapterDef] = []
var loadouts: Array[LoadoutDef] = []
## 全部角色（067）。开局屏列出来挑；空 = 老路（按开局装备开）
var characters: Array[CharacterDef] = []
## 测试版只放开出征选人。不写进存档，也不打开设置中的「全部解锁」。
var playtest_all_characters: bool = ProjectSettings.get_setting("playtest/unlock_all_characters", false)
## 全部进阶难度（069），按档位排；空 = 只有普通
var difficulties: Array[DifficultyDef] = []
## 180：调试台指定的下一局种子（-1 = 开局屏第三页随机取）；出发一次就还原，不进存档
var next_run_seed: int = -1
## WEATHER-01：试用、测试点名下一局的天候（[method Weather.current]），开局用掉；空 = 照局外记的
var next_weather: StringName = &""
## 180 §4：开局第三页出发时写（预览的圆心、半径、圈距、环数），[method begin] 交给地图屏做入局转场，用一次就清。只是画面
var map_reveal: Dictionary = {}
## FACTION-04：这一趟走第二份底图（出征页选；开局那一刻读一次就清掉）
var second_map := false
## SLUICE-01：这一趟开的闸（[method Sluice.gates] 里的一道）；空 = 不开。[method begin] 取走就清
var sluice: Dictionary = {}
## RUBBING-01：这一趟用掉这张图的拓本（同上，读一次就清掉）
var use_rubbing := false
## NIGHT-01：这一趟夜里走（出征页写，开局那一刻读一次就清掉）；试用、测试用 [member next_night] 点名，不看能不能选
var night := false
var next_night := false
## 091：成就的定义（按 order 排）。什么时候算见 [method check_achievements]
var achievement_defs: Array[AchievementDef] = []
## 110：局外科技的定义（按 order 排）。等级与上交记录在 [MetaState]，逻辑在 [TechService]
var tech_defs: Array[TechDef] = []
## 114：百科手写的机制页；词条页按内容自动生成（[method encyclopedia]）
var help_pages: Array[HelpPageDef] = []
var _encyclopedia: Encyclopedia = null
var _encyclopedia_lang: String = ""
var _encyclopedia_pages := 0
var _encyclopedia_faith := true
## 101 第 4 刀：成就与解锁的逻辑在这个服务里（纯逻辑：看局外与内容算结果，不碰存盘与转屏）。
## 内容与「全部解锁」开关由 [method _sync_achievements] 同步过去
var achievements: Achievements = Achievements.new()
## 全部猎手定义（id → HunterDef，069 / 071）；猎手机制按它造猎手
var hunter_defs: Dictionary = {}
## 信仰定义（8-4）：id → FaithDef，给名字与说明用；机制只看标签（[FaithState]）
var faith_defs: Dictionary = {}
## 合成配方（084）：开局给 RunState、读档后补上
var recipes: Array[RecipeDef] = []
## 251：集市的规矩（没给 = 资产里的，再没有用默认）与铁匠铺配方
var market_rules: MarketRules = null
var smith_recipes: Array[SmithRecipeDef] = []
var save_path: String = RunSave.DEFAULT_PATH
var meta_path: String = MetaSave.DEFAULT_PATH
## 098：最近一次「读不出来、已备份」的局外存档文件路径（空 = 没发生过）。读取存档屏与主菜单各显示一句
var meta_backup: String = ""
## 098：同上，进行中的那一局
var run_backup: String = ""
## 173：这一位的读档修复报告那一句（读过就从文件里删了，这一次进程里还留着给读取存档屏 / 主菜单显示；换位时清掉）
var _repair_text: String = ""
## 当前位是更新版本的游戏存的（它的存档版本号；0 = 不是）。这时这一位只读：不读、不写、不备份、不能接着玩，
## 免得旧版本把新档当坏档备份掉、再存一份空的盖上去
var newer_slot: int = 0
## 089（作者定）：存档位。null = 老的单文件模式（测试、沙盒）；持有方给了就按位存：save_path / meta_path 指向当前位（[method use_slot]）
var slots: SaveSlots = null
var slot: int = 0
var settings_path: String = GameSettings.DEFAULT_PATH
## 玩家的设置（自动关战利品屏、底色、战斗倍速……）。持有方读进来；改了调 save_settings
var settings: GameSettings = GameSettings.new():
	set(v):
		settings = v
		_sync_numerals()
		_sync_pace()
## 玩家基线（4.2）。角色系统之前由持有方统一给；null = 编译器默认
var player_baseline: CombatantBaseline = null

var run: RunState = null
var result: RunResult = null
## 最近一次进 meta 的账（absorb 的返回：带回几件、值、钱、新点亮几条）
var last_absorbed: Dictionary = {}
## P07-1F：这一局结算时把「分担防护」新记进了账号
var last_earth_found: bool = false
## P07-L1-03：这一局结算时把「分标」新记进了账号
var last_hunt_found: bool = false
## P07-L1-05：最近一次结算时「借明」新记进了账号
var last_sun_found: bool = false
## P07-L1-10：这一次结算新记下了「压怒」
var last_brute_found: bool = false
## P07-L1-11：这一次结算新记下了「接枝」
var last_nature_found: bool = false
## P07-L1-12：这一次结算新记下了「让手」
var last_skill_found: bool = false
## 统一教程 B：这一局结算时发的教程固定奖励（[method TutorialRewards.claim] 的返回；没发 = 空），结算屏摆一张小纸
var last_tutorial_reward: Dictionary = {}
## 336：这一局并进局外的委托（[method Commissions.merge_run] 的返回 + `rows`：这一局记下的每条），结算屏的「委托」段读它
var last_commissions: Dictionary = {}
## 377：刚结算的这一局有哪几方来了营地（基地据此放到来的那一页）
var last_arrived: Array[StringName] = []
## RULE-RUN-01：这一局在哪条规矩底下划了一道（空 = 没有）
var last_mark: StringName = &""
## TROPHY-01：刚结算的这一局带回来的大件 {id, gold, first}；没有是空的
var last_trophy: Dictionary = {}
## SETTLE-01：这一局结算时新得的成就（结算页展开看；不存）
var last_feats: Array[AchievementDef] = []
## 396 第十节：这一局结算时拜访完、永久解锁的神（空 = 没有）
var last_visited: StringName = &""
var screen: int = Screen.MAIN_MENU
var last_payload: Dictionary = {}
## 待拾取里已经在搜索屏亮过的 uid（6.2 的揭示只做一次）。拾取完清空
var seen_loot: Dictionary = {}
## 校准记录（073）：装了就每走一步记一份玩家配置，木桩工具吃它；null = 不记
var recorder: CalibrationRecorder = null
## 313：这一档（[SliceProfile]）。空 = 正式版；持有方在装章节、存档位之前定
var profile: StringName = &""
var _queue: Array[Dictionary] = []
var _settled: bool = false
## 218 补充一：出发前的交代关掉之后接着做的事（开局屏的出发）；没在等 = 空
var _briefing_then: Callable = Callable()
## 218 补充一：弹交代之前在哪一屏（接着做的事没换屏时回到这里）
var _briefing_from: int = -1
## 196：营地里刚歇过 —— `{"node": 点 id, "restored": 这次一共回了几点}`，营地屏打开时读了冒一行字、清掉。没歇过是空
var camp_rest: Dictionary = {}
## 196：这一次 [method choose_event] 选的是营地屏上的选项（歇完不跳屏、结果页不弹）
var _camp_choice: bool = false
## 196：营地选项的后果里另回的体力（扎营的 restore_vitality），并进 [member camp_rest]
var _camp_extra: int = 0
## 游戏测试 v4.31：刚选的那个选项 —— 结果页标题是它的文字，`{flee_chance}` 这类占位符要按它自己的参数填（和选项按钮同一套）
var _chosen_option: EventOption = null


func _init(p_items: ItemDatabase = null, p_enemies: EnemyDatabase = null, p_sets: SetDatabase = null, p_meta: MetaState = null) -> void:
	items = p_items
	enemies = p_enemies
	sets = p_sets
	meta = p_meta if p_meta != null else MetaState.new()


static func is_overlay(s: int) -> bool:
	return s in [Screen.BATTLE, Screen.LOOT, Screen.SEARCH, Screen.SHOP, Screen.EVENT, Screen.PREBATTLE, Screen.SAFE, Screen.ALTAR, Screen.CHEST, Screen.FORGE, Screen.RANSOM, Screen.MESSENGER, Screen.FIRE, Screen.CART, Screen.SPOT, Screen.TENDER, Screen.LINE, Screen.BEES, Screen.SIDE_PICK, Screen.LINK, Screen.MOVING, Screen.HANDS, Screen.WELL, Screen.TROPHY, Screen.BUCKETS, Screen.BOSS_LEAVE]


#region 底屏之间
func to_main_menu() -> void:
	_reset_run()
	leave_road()
	yard_sync()
	run_changed.emit(null)     # 096：局外悬浮窗不按信仰状态上色（UI 摘掉探针）
	if slots == null or slots.exists(slot):
		save_meta()     # 测试报告 10-21 第 3 条：空位不落地，否则第一次启动就有「继续」「读取存档」
	_go(Screen.MAIN_MENU)


#region 存档位（089）
## 切到第 n 位：路径指过去、局外读进来（没有就一份新的，第一次存盘时才落地）、记进设置。当前的局丢掉（调用方先存）
func use_slot(n: int) -> void:
	if slots == null:
		return
	leave_road()
	# 101 第 4 刀：建目录、算路径、读局外、读不出来先备份（098）都在 SaveSlots.open 里；这里只管当前位与这一局
	var opened := slots.open(n, items, meta_rules, tech_defs)
	slot = int(opened["slot"])
	newer_slot = int(opened.get("newer", 0))
	save_path = String(opened["run_path"])
	meta_path = String(opened["meta_path"])
	if String(opened["backup"]) != "":
		meta_backup = String(opened["backup"])     # 界面上说一句，玩家知道老档还在
	_repair_text = ""
	var loaded := opened["meta"] as MetaState
	meta = loaded if loaded != null else new_meta(meta_rules)
	prev_guard = bool(opened.get("prev_used", false))     # MOD-266：这一位是从 .prev 读进来的 → 迁移、首存、重试都先保护它
	_open_legacy_slice()
	_migrate_tutorial_ledger()
	_migrate_pantheon()
	_backfill_main_successors()
	derive_techs()
	_reset_run()
	if settings != null and settings.save_slot != n:
		settings.save_slot = n
		save_settings()


## 当前位有没有存档（局外文件落过地）。单文件模式：有局内存档或教程打到中途才算
func profile_exists() -> bool:
	if slots != null:
		return slots.exists(slot)
	return has_save() or continue_target() != null


## 主菜单「继续」：读当前位接着玩 —— 有局内存档读档；没有就进基地（089 补充二）。
## 统一教程（方案 2026-11-18 §8.1）：教程打到中途也只进基地，下一段由玩家在出征页点出战
func continue_game() -> bool:
	if newer_slot > 0:
		return false
	if has_save():
		return continue_run()
	if not profile_exists():
		return false
	show_meta()     # 089 补充二（作者 2026-10-27）：没有局、没有教程 → 进基地（仓库常驻右半边），不再直接开新局
	return true


## 主菜单「新的游戏」：开一份新存档 —— 挑一个空位切过去再开局；三位都满了去读取存档屏（删一个再来）。单文件模式就是 new_run
func start_new_game() -> bool:
	if slots == null:
		new_run()
		return true
	var n := slots.first_empty()
	if n < 0:
		_go(Screen.SLOTS, {"full": true})
		return false
	return new_game_in(n)


## 在第 n 位开新存档（MOD-221）。[param ticket] = 确认那一刻的 [method slot_ticket]（绑定档位与文件摘要，含版本）；不给就当场取。
## 顺序：核凭据 → 跨位先存当前位 → 目标原有文件改名暂存（可恢复）→ 不切位，直接把新局外写进目标并读回 → 写设置 → 才切位、开局 → 清暂存。
## 任一步失败：内存、槽号、路径、settings.save_slot 及其落盘值都不动，目标还原；还原不了就留着暂存副本并明说。不自动重试、不回写空档。
## 更新版本的档不覆盖（旧版保护）。结果在 [member last_slot_op]，提示用 [method slot_op_notice]（关辅助提示只是不出提示，不影响保护）
func new_game_in(n: int, ticket: Dictionary = {}) -> bool:
	_slot_op_notice = ""
	if slots == null:
		new_run()
		return true
	var r := {"op": "new", "slot": n, "ok": false, "why": "", "source": "", "stash": "", "created": "", "settings": "", "rollback": ""}
	last_slot_op = r
	var tk := ticket if not ticket.is_empty() else slot_ticket(n, "replace")
	var bad := Mod198Slots._verify(self, tk, "replace") if String(tk.get("op", "")) == "replace" else "invalid"
	if bad == "" and int(tk.get("slot", -1)) != n:
		bad = "invalid"
	if bad == "" and String(tk.get("state", "")) == "newer":
		bad = "newer"
	if bad != "":
		return _slot_op_fail(r, bad)
	if n != slot and meta != null and writable():
		r["source"] = "ok" if save_meta() else "write_failed"
		if String(r["source"]) == "write_failed":
			return _slot_op_fail(r, "source_write_failed")
	var st := _stash_slot(n)
	r["stash"] = "ok" if bool(st["ok"]) else "failed"
	if not bool(st["ok"]):
		return _slot_op_fail(r, "stash_failed", st, n)
	var fresh := new_meta(meta_rules)
	slots.ensure_dir(n)
	var path := slots.meta_path(n)
	var wrote: bool = bool(slot_meta_writer.call(fresh, path)) if slot_meta_writer.is_valid() else MetaSave.write(fresh, path) == OK
	r["created"] = "created" if wrote and MetaSave.read(items, path, meta_rules, tech_defs) != null else "not_created"
	if String(r["created"]) != "created":
		return _slot_op_fail(r, "not_created", st, n)
	if settings != null and settings.save_slot != n:
		var prev_slot := settings.save_slot
		settings.save_slot = n
		var saved: bool = bool(slot_settings_writer.call()) if slot_settings_writer.is_valid() else save_settings()
		r["settings"] = "ok" if saved else "write_failed"
		if not saved:
			settings.save_slot = prev_slot
			return _slot_op_fail(r, "settings_write_failed", st, n)
	use_slot(n)
	r["stash_left"] = not _drop_stash(st["moved"])
	r["ok"] = true
	new_run()
	return true


## 221 G：把三张序章「打完」留下的东西补进这份局外 —— 各章的 `grants_unlock`、`starting_keepsakes`（望远镜），存盘。
## 统一教程 B（方案 §9）：还没领的固定奖励包按账本补发（[TutorialRewards]；领过的段不再发，金币进余额、道具进仓库）。
## 不补图鉴、教练看过与否；交代、自由模式教练、反应暂停照旧会来。返回局外存档写成了没有
func skip_prologue() -> bool:
	return _skip_all([])


## QA-Entrust-Coverage#qa-2050：跳过的一次提交 —— 先预检所有要发的包（[method skip_missing]），缺一项整次不跳、什么也不改；
## 再立 [param flags]、发、记账、存盘；存盘失败把这次立的旗、发的东西、记的账都退回（内存和磁盘一致，下次还能再跳）
func _skip_all(flags: Array[StringName]) -> bool:
	if meta == null:
		return false
	var lack := skip_missing()
	if not lack.is_empty():
		push_warning("GameFlow: 教程奖励缺道具定义 %s，这次不跳过" % [lack])
		return false
	var held := TutorialRewards.hold(meta)
	for f in flags:
		meta.set_flag(f)
	grant_first_kit()
	for c in tutorial_chapters():
		if c.grants_unlock != &"":
			meta.grant_unlock(c.grants_unlock)
		for id in c.starting_keepsakes:
			if items != null and items.get_def(id) != null:
				meta.grant_keepsake(id)
		TutorialRewards.claim(meta, c, items, TutorialRewards.SKIPPED)
	if save_meta():
		return true
	TutorialRewards.undo(meta, TutorialRewards.since(meta, held))
	return false


## QA-Entrust-Coverage#qa-2050：跳过这次要发的包里缺哪些定义（开局那套 + 还没领的每一段）；空 = 都能照表发
func skip_missing() -> Array[String]:
	var out := first_kit_missing()
	if meta == null:
		return out
	for c in tutorial_chapters():
		if not TutorialRewards.claimed(meta, c.id):
			out.append_array(TutorialRewards.missing(c, items))
	return out


## 统一教程 D（方案 §8.2）：基地出征页的「跳过剩余教程」—— 和开场一问的【不需要】同一个服务：补上没领的固定奖励、三段都算通了，
## 留在基地（不开局）。局里不走这里（局内的跳过还是 [method decline_tutorial]）。返回局外存档写成了没有。
## 游戏测试 v6.38：结算完回基地时 [member run] 还留着刚打完的那一局（账已记完）—— 那不算在局里，照样能跳
func skip_remaining_tutorials() -> bool:
	if meta == null or in_run() or tutorial_gate() == null:
		return false
	var saved := _skip_all([TUTORIAL_ASKED, PROLOGUE_SKIPPED])     # qa-2050：旗标和发放同一次提交，写不成一起退回
	show_meta()
	return saved


## 正在打的一局（还没结算）。结算完回基地时 [member run] 可能还留着打完的那一局，不算
func in_run() -> bool:
	return run != null and result == null and not run.is_over()


## 这一段是第几段教程（从 1 数）；不是教程 0
func tutorial_number(chapter: ChapterDef) -> int:
	return tutorial_chapters().find(chapter) + 1


## 统一教程 B（方案 §8.2）：跳过之前的清单 —— 还没领的段加起来补多少金币、哪些道具（[method TutorialRewards.preview]）
func skip_preview() -> Dictionary:
	return TutorialRewards.preview(meta, tutorial_chapters(), items)


## 统一教程 B（方案 §12.1）：统一教程之前的档 —— 已经打通（或跳过）的段当时按老规矩发过，记成 [constant TutorialRewards.LEGACY]、不补新奖励；
## 出过远征或仓库里有东西的，开局那套也算领过。新档什么也不记
## 377：老档的万神院迁移（只做一次，[method Pantheon.migrate_legacy]）；做了就存
func _migrate_pantheon() -> void:
	if meta == null:
		return
	var dirty := false
	if meta.flag(Pantheon.MIGRATED) == 0:
		var got := Pantheon.migrate_legacy(meta, items)
		if int(got.get("refund", 0)) > 0 or bool(got.get("arrived", false)) or not (got.get("gods", []) as Array).is_empty():
			meta.migration_log.append({"kind": "pantheon", "gods": (got["gods"] as Array).map(func(x): return String(x)), "refund": int(got["refund"])})
		dirty = true
	if meta.flag(Pantheon.TEMPLES_MIGRATED) == 0:     # 396：节点开神那一版能选的神算解锁了
		Pantheon.migrate_temples(meta)
		dirty = true
	if FactionGifts.sync(meta, items):     # GIFT-01：换表前的档 —— 万神院按现有声望一次补齐
		dirty = true
	if dirty and writable():
		save_meta()


## MAP03-A：已经首胜过的正式主图，后继却还没开的（后继是后来才加的，如沙漏 → 雷鸣山径），读档时补开。
## 只在真正补开的那一次记进「新地图」提示，之后已开就不再动；不补券、不补首杀
func _backfill_main_successors() -> void:
	if meta == null:
		return
	var granted := false
	for id in meta.core_clears:
		var ch := chapter_of(StringName(id))
		if ch == null or ch.main_successor == &"" or chapter_of(ch.main_successor) == null:
			continue
		if meta.grant_unlock(StringName("main:" + String(ch.main_successor))):
			if not meta.pending_maps.has(ch.main_successor):
				meta.pending_maps.append(ch.main_successor)
			granted = true
	if granted and writable():
		save_meta()


func _migrate_tutorial_ledger() -> void:
	if meta == null:
		return
	var owed: Array[ChapterDef] = []
	for c in tutorial_chapters():
		if c.hidden_by_unlock != &"" and meta.has_unlock(c.hidden_by_unlock):
			if TutorialRewards.state_of(meta, c.id) == TutorialRewards.STARTED:
				owed.append(c)     # qa-2050：统一教程之后通关、奖励没落地（缺件不发 / 写盘失败退回）的段不是老档，不记 legacy
			else:
				TutorialRewards.mark(meta, c.id, TutorialRewards.LEGACY)
	if meta.runs > 0 or meta.warehouse.item_count() > 0 or meta.has_pending_board():
		TutorialRewards.mark(meta, TutorialRewards.START, TutorialRewards.LEGACY)
	meta.store_pending()
	_claim_owed(owed)


## QA-Entrust-Coverage#qa-2050：通关了但固定奖励没落地的段，读档时按同一账本补领（领过的不再发；仍缺件就继续欠着）。
## 开了带回抵扣（[member ChapterDef.tutorial_items_carried]）的段：补领时不知道那一局带回了什么，不能把未知当零抵扣多发 —— 继续欠着，
## 由旧局档重新结算按实际带回发（主线答复 claim-2077）。写盘失败退回，下次读档再补
func _claim_owed(owed: Array[ChapterDef]) -> void:
	if owed.is_empty() or not writable():
		return
	var held := TutorialRewards.hold(meta)
	var any := false
	for c in owed:
		if c.tutorial_items_carried:
			continue
		if not TutorialRewards.claim(meta, c, items, TutorialRewards.COMPLETED).is_empty():
			any = true
	if any and not save_meta():
		TutorialRewards.undo(meta, TutorialRewards.since(meta, held))


## 统一教程（方案 2026-11-18 §12.1）：切片以前没有教程，玩过切片的老档不能因为加了教程就把常规出战锁上 ——
## 没问过教程、出过远征的切片档补上第三段的解锁（只开常规图，不发教程奖励、不算跳过），第一段教程仍列着可以体验
const SLICE_LEGACY := &"slice_legacy_open"


func _open_legacy_slice() -> void:
	if meta == null or profile != SliceProfile.SLICE or meta.runs <= 0 or meta.flag(TUTORIAL_ASKED) != 0 or meta.flag(SLICE_LEGACY) != 0:
		return
	for c in tutorial_chapters():
		if c.grants_unlock != &"" and c.next_chapter == &"":
			meta.grant_unlock(c.grants_unlock)
	meta.set_flag(SLICE_LEGACY)
	meta.set_flag(TUTORIAL_ASKED)


## 统一教程 F（方案 §12.1）：切片老档的「体验统一教程」—— 不锁出战，但最早一段没通的教程照样能打（打完照账本领固定奖励）；不是老档 / 都通了返回 null
func legacy_tutorial() -> ChapterDef:
	return next_tutorial() if meta != null and meta.flag(SLICE_LEGACY) != 0 else null


## 开 [method legacy_tutorial] 那一段（和出征一样直接进，不经开局屏）
func try_tutorial() -> bool:
	var c := legacy_tutorial()
	if c == null:
		return false
	grant_first_kit()
	save_meta()
	return begin_direct(c) != null


## 240：问过要不要教程的局外旗标（一份存档只问一次）
const TUTORIAL_ASKED := &"tutorial_asked"
## 测试报告 G04（作者 2026-11-10 选「单独开头」）：开场一问选了【不需要】—— 出发交代换成 `<交代>_skipped` 那一版（有的话）
const PROLOGUE_SKIPPED := &"prologue_skipped"
const SKIPPED_SUFFIX := "_skipped"


## 240：这一章的开场事件选完了该不该问 —— 是第一张教程、这份存档还没问过
func _wants_tutorial_ask(chapter: ChapterDef) -> bool:
	if meta == null or chapter == null or meta.flag(TUTORIAL_ASKED) != 0:
		return false
	var tuts := tutorial_chapters()
	return not tuts.is_empty() and tuts[0] == chapter


## 240：开场一问选【需要】—— 记下问过，教程照走
func accept_tutorial() -> void:
	if meta == null:
		return
	meta.set_flag(TUTORIAL_ASKED)
	save_meta()


## 240：开场一问选【不需要】—— 记下问过、补上三张序章留下的东西（[method skip_prologue]），这一局悄悄结束
## （不进结算、不记场次，局内存档删掉）。统一教程（方案 §8.2）：之后回基地，不再直接开下一局
func decline_tutorial() -> void:
	if meta == null:
		return
	var saved := _skip_all([TUTORIAL_ASKED, PROLOGUE_SKIPPED])     # 内含存局外；qa-2050：缺件不跳、写不成旗标和发放一起退回
	if saved and writable():     # 局外存档写成了才删这一局（写不成下次读档还能再跳一次，账本保证不重复发）
		RunSave.remove(save_path)
	_reset_run()
	run_changed.emit(null)
	show_meta()


## 读第 n 位：切过去，然后和「继续」一样。空位返回 false
## MOD-207：最近一次读取存档的结果（[method Mod192Switch.switch] 的字段，同位读取 why = same_slot）
var last_slot_switch: Dictionary = {}
## MOD-207：原档写入的临时入口（测试注入写错；() -> bool）。没接 = save_meta
var slot_switch_writer: Callable
var _slot_notice := ""


## MOD-207：读取第 n 位。跨位先写原档（[Mod192Switch]），写不进就留在原档、原局、原路径和设置，给一句可重试的提示；
## 写失败的拦截不看辅助开关（关掉 assist.slot_switch_guard 只是不出提示）。同一位不重开：不调 use_slot 清内存，走原菜单「继续」。
## 返回「真的打开了」：原档写入（source）、目标（target）、打开（opened）分别核，结果留在 [member last_slot_switch]
func load_slot(n: int) -> bool:
	_slot_notice = ""
	if slots == null or not slots.exists(n):
		last_slot_switch = {"ok": false, "why": "empty" if slots != null else "no_slots", "source": "none", "opened": false}
		return false
	if n == slot:
		var again := continue_game()
		last_slot_switch = {"ok": again, "why": "same_slot", "source": "none", "target": "same", "opened": again, "before": n, "after": n}
		return again
	var r := Mod192Switch.switch(self, n, "load", {}, slot_switch_writer)
	last_slot_switch = r
	var hint := bool(Mod192Keys.resolve(module_switches)["on"])
	if not bool(r["ok"]):
		if String(r["why"]) == "source_write_failed" and hint:
			_slot_notice = UiText.t("slots.write_failed") % slot
		return false
	var source_ok := ["ok", "readonly", "no_meta"].has(String(r["source"]))
	var target_ok := ["ok", "bad", "newer"].has(String(r["target"]))
	var opened := bool(r["opened"])
	if not opened and hint and backup_notice() == "":
		_slot_notice = UiText.t("slots.open_failed") % slot
	return source_ok and target_ok and opened


## MOD-207：读取存档没成时给读档页的一句（可重试）；读一次清一次
func slot_switch_notice() -> String:
	var t := _slot_notice
	_slot_notice = ""
	return t


## 342 B2：一份新档的局外 —— 记下「新档开始」，教程走完后设施要剧情开放
static func new_meta(rules: MetaRules) -> MetaState:
	var m := MetaState.new(rules)
	m.commissions.gated = true
	m.departed_run = MetaState.NO_RUN     # 测试报告 12-02 P1：新档第一次出发没写完也认得出来
	m.set_flag(Pantheon.MIGRATED)     # 377：新档不用做老档的万神院迁移
	m.set_flag(Pantheon.TEMPLES_MIGRATED)     # 396：同上
	m.pace = Pace.fresh()     # PACE-01：新东西一样一样来
	Pace.sync(m)
	return m


## 删第 n 位（MOD-221）。[param ticket] = 第一次点「删除」时的 [method slot_ticket]，第二次点时复核（档位、文件摘要、版本都对上才删）。
## 先把这一位的文件全部改名暂存：有一份挪不动就全部挪回、什么都不删、内存不动；全挪走了才算删掉，删的是当前位才换一份空的局外。
## 暂存副本清不掉只提示（不影响这一位已空）。返回删没删
func delete_slot(n: int, ticket: Dictionary = {}) -> bool:
	_slot_op_notice = ""
	var r := {"op": "delete", "slot": n, "ok": false, "why": "", "stash": "", "rollback": "", "reset": false}
	last_slot_op = r
	if slots == null:
		r["why"] = "no_slots"
		return false
	var tk := ticket if not ticket.is_empty() else slot_ticket(n, "delete")
	var bad := Mod198Slots._verify(self, tk, "delete") if String(tk.get("op", "")) == "delete" else "invalid"
	if bad == "" and int(tk.get("slot", -1)) != n:
		bad = "invalid"
	if bad == "" and String(tk.get("state", "")) == "empty":
		bad = "empty"
	if bad != "":
		return _slot_op_fail(r, bad)
	var st := _stash_slot(n)
	r["stash"] = "ok" if bool(st["ok"]) else "failed"
	if not bool(st["ok"]):
		return _slot_op_fail(r, "not_removed", st, n)
	if n == slot:
		newer_slot = 0
		meta = new_meta(meta_rules)
		_reset_run()
		r["reset"] = true
	r["ok"] = true
	if not _drop_stash(st["moved"]):
		r["stash_left"] = true
		if _slot_hint():
			_slot_op_notice = UiText.t("slots.stash_left") % n
	return true


#region MOD-221 新建与删除的暂存和还原
const STASH_SUFFIX := ".stash221"     # 暂存副本：原文件同目录改名，exists 不认它

## 最近一次新建 / 删除的结果（why：invalid / changed / newer / empty / source_write_failed / stash_failed / not_removed /
## not_created / settings_write_failed；rollback：ok / failed）
var last_slot_op: Dictionary = {}
## 测试入口（不给 = 真文件操作）：(from, to) -> Error 改名；(path) -> Error 删文件；(meta, path) -> bool 写新局外；() -> bool 写设置
var slot_file_mover: Callable
var slot_file_remover: Callable
var slot_meta_writer: Callable
var slot_settings_writer: Callable
var _slot_op_notice := ""


## 确认那一刻的凭据：档位、op（replace / delete）、这一位全部文件的摘要（含版本号所在的文件内容）、状态
func slot_ticket(n: int, op: String) -> Dictionary:
	return Mod198Slots.check(self, n, op)


## 新建 / 删除没成时读档页的一句；读一次清一次
func slot_op_notice() -> String:
	var t := _slot_op_notice
	_slot_op_notice = ""
	return t


func _slot_hint() -> bool:
	return bool(Mod198Keys.resolve(module_switches)["on"])


func _move_file(from: String, to: String) -> bool:
	var a := ProjectSettings.globalize_path(from)
	var b := ProjectSettings.globalize_path(to)
	var err: int = int(slot_file_mover.call(a, b)) if slot_file_mover.is_valid() else DirAccess.rename_absolute(a, b)
	return err == OK


## 这一位现有的文件逐个改名暂存。返回 {ok, moved: [[原, 暂存]], present: {暂存前就在的路径}}；
## 挪到一半失败时 moved 是已挪的（由调用方还原），没挪的原件还在原处
func _stash_slot(n: int) -> Dictionary:
	var moved: Array = []
	var present := {}
	var files: Array = Mod198Slots._files(slots, n) + [AtomicFile.tmp_path(slots.meta_path(n)), AtomicFile.tmp_path(slots.run_path(n))]
	for p in files:
		if FileAccess.file_exists(p):
			present[String(p)] = true
	for p in files:
		if not FileAccess.file_exists(p):
			continue
		var to := String(p) + STASH_SUFFIX
		if FileAccess.file_exists(to):
			return {"ok": false, "moved": moved, "present": present}     # 上次没还原的副本还在：不盖它
		if not _move_file(p, to):
			return {"ok": false, "moved": moved, "present": present}
		moved.append([p, to])
	return {"ok": true, "moved": moved, "present": present}


## 还原：先清掉目标位这次新写的文件（暂存前不在的），再把暂存挪回。全部挪回返回 true
func _unstash(st: Dictionary, n: int) -> bool:
	var present: Dictionary = st.get("present", {})
	var moved: Array = st.get("moved", [])
	for p in Mod198Slots._files(slots, n):
		if FileAccess.file_exists(p) and not present.has(String(p)):
			_remove_file(p)
	var ok := true
	for i in range(moved.size() - 1, -1, -1):
		var pair: Array = moved[i]
		if FileAccess.file_exists(pair[0]):
			_remove_file(pair[0])
		if not _move_file(pair[1], pair[0]):
			ok = false
	return ok


func _remove_file(p: String) -> bool:
	var a := ProjectSettings.globalize_path(p)
	var err: int = int(slot_file_remover.call(a)) if slot_file_remover.is_valid() else DirAccess.remove_absolute(a)
	return err == OK


func _drop_stash(moved: Array) -> bool:
	var ok := true
	for pair in moved:
		if FileAccess.file_exists(pair[1]) and not _remove_file(pair[1]):
			ok = false
	return ok


## 失败收尾：要还原的先还原（不成就留着暂存副本并明说），记原因、给提示，返回 false
func _slot_op_fail(r: Dictionary, why: String, st: Dictionary = {}, n: int = -1) -> bool:
	r["why"] = why
	if n > 0:
		r["rollback"] = "ok" if _unstash(st, n) else "failed"
	var slot_n := int(r.get("slot", -1))
	if not _slot_hint() and String(r.get("rollback", "")) != "failed":
		return false
	if String(r.get("rollback", "")) == "failed":
		_slot_op_notice = UiText.t("slots.rollback_failed") % [slot_n, STASH_SUFFIX]     # 还原不了：不看辅助开关，一定说
	else:
		match why:
			"source_write_failed": _slot_op_notice = UiText.t("slots.op_source_failed") % slot_n
			"changed": _slot_op_notice = UiText.t("slots.op_changed") % slot_n
			"newer": _slot_op_notice = UiText.t("slots.op_newer") % slot_n
			"not_removed": _slot_op_notice = UiText.t("slots.delete_failed") % slot_n
			"stash_failed", "not_created", "settings_write_failed": _slot_op_notice = UiText.t("slots.new_failed") % slot_n
	return false
#endregion


func show_slots() -> void:
	_go(Screen.SLOTS)
#endregion


## 当前的这一局丢掉（回主菜单、换存档位、删当前位）：局、结算、排着没看的屏都清掉
func _reset_run() -> void:
	if items != null:
		items.set_local([])     # HOUR-ITEM-01
		items.set_favored({})     # SET-01
	_drop_run(null)
	run = null
	result = null
	_queue.clear()
	seen_loot.clear()     # 237：局没了，「亮过」的记录也没意义（uid 是一局一排的）


func new_run(quick_depart: bool = false) -> void:
	grant_first_kit()
	save_meta()
	# 084（作者：序章不要开局页面）：教程直接开、不经开局屏 —— 角色取它列的第一个、种子随机；教程全通了才是开局屏（随机一局）
	var target := new_run_target()
	if target != null and begin_direct(target) != null:
		return
	_go(Screen.SETUP, {"quick_depart": true} if quick_depart else {})


## 「新的一局」会直接开哪一章（不经开局屏）；会走开局屏时返回 null。
## 统一教程（方案 2026-11-18 §8.1）：教程（带 `hidden_by_unlock` 的章）还没全通，就开**最早一张没通的**（[method next_tutorial]）——
## 同一份存档出战不再回第一段。教程全通了就看还能选的：只剩一章又 skip_setup 才直接开，否则开局屏
func new_run_target() -> ChapterDef:
	var nxt := tutorial_gate()
	if nxt != null:
		return nxt
	var chs := available_chapters()
	if chs.size() == 1 and chs[0].skip_setup:
		return chs[0]
	return null


## 教程打到中途（有通关的、还有没通关的）时的下一张没通关的教程；有局内存档、没打过、全通了都是 null。
## 只用来判断这一位「有没有进度」（主菜单显示「继续」）；统一教程起「继续」不再直接开它，进基地由玩家出战
func continue_target() -> ChapterDef:
	if has_save():
		return null
	var tuts := tutorial_chapters()
	if tuts.is_empty() or tutorials_done():
		return null
	var any_done := false
	for c in tuts:
		if meta != null and meta.has_unlock(c.hidden_by_unlock):
			any_done = true
			break
	if not any_done:
		return null
	for c in tuts:
		if not (meta != null and meta.has_unlock(c.hidden_by_unlock)):
			return c
	return null


#region MOD-07 接 MOD-05（营地服务开关）
## 营地服务的开关表：从共享设置里的 camp.* 键现读（营地是局外，即改即生效）。没写 = 全开，原路不变
func camp_snapshot() -> Dictionary:
	return Mod05CampKeys.snapshot(module_switches)


## 先问再交：允许 = 空串，否则是给玩家的原因。facts 同 [method Mod05CampRules.allow]
func camp_why(action: String, facts: Dictionary = {}) -> String:
	var r := Mod05CampRules.allow(camp_snapshot(), action, facts)
	return "" if bool(r["ok"]) else UiText.t("camp.off")


func camp_on(key: String) -> bool:
	return Mod05CampKeys.on(camp_snapshot(), key)


## 备餐可用、出发吃饭关着：备餐页常驻提示（acceptance#camp-map-progress MOD-05 A2 第 1 条）
func canteen_eat_note() -> String:
	if canteen_open() and camp_on(Mod05CampKeys.CANTEEN_COOK) and not camp_on(Mod05CampKeys.CANTEEN_EAT):
		return UiText.t("camp.no_meal_note")
	return ""
#endregion


#region MOD-07 接 MOD-06（地图开关）
## 上次开局被地图开关拒绝的点号与原因（[method Mod06Check.refuse]）；空 = 没拒绝
var mod06_refusal: Array = []


## 共享设置里写了 map.* 键才返回这一趟的地图开关；没写 = null，走原路（正式默认不变）
func mod06_config() -> Mod06Config:
	for k in module_switches:
		if Mod06Keys.has(StringName(String(k))):
			return Mod06Config.from(module_switches)
	return null


## 读档：地图开关是这一趟建图时冻结的，按存档快照重新套规则副本；负重关了去掉负重规则
func _restore_mod06(state: RunState) -> void:
	var snap: Variant = state.module_inputs.get(Mod06Run.INPUT)
	if not snap is Dictionary:
		return
	var cfg := Mod06Run.restore(state, snap)
	if state.events != null:
		state.events.no_elite_chest = not cfg.on(Mod06Keys.ELITE_CHEST)
	if not cfg.on(Mod06Keys.ENCUMBRANCE):
		state.encumbrance = null
		state.refresh_encumbrance()
#endregion


## 更新当前局与后续局共用的配置。保存失败时不改当前局。
## Persist the preference before changing the live run. An absent module stays absent.
func set_module_enabled(mid: StringName, enabled: bool) -> bool:
	if mid == &"":
		return false
	var known := RunRegistry.has_type(&"run_module", mid) or not RunModules.standard({}, mid).is_empty()
	if not known and (run == null or not run.modules.has(mid)):
		return false
	var previous := module_switches.duplicate()
	module_switches[String(mid)] = enabled
	if not save_settings():
		module_switches = previous
		return false
	if run != null and not run.is_over():
		var in_encounter := run.events != null and run.events.pending.has("hunter")
		run.set_module_enabled(mid, enabled)
		if mid == &"hunters" and ((not enabled and in_encounter and screen == Screen.EVENT) or (enabled and screen == Screen.MAP and run.events.pending.has("hunter"))):
			_flush()
		elif not enabled and ((mid == SafeModule.ID and screen == Screen.SAFE) or (mid == AltarModule.ID and screen == Screen.ALTAR)):
			hide_overlay()
	return true


## 有存档就读档接着玩；没有返回 false（统一教程：不再顺手开下一张教程）
func continue_run() -> bool:
	if newer_slot > 0:
		return false
	if RoadTrip.saved(self):
		road = RoadTrip.enter(self)     # DAILY-01
	var report := SaveReport.new()     # 173：对账、挪位、打捞 —— 记进这一位的 last_repair.json
	var state := RunSave.read(items, enemies, sets, save_path, report, module_switches)
	if state == null and RunSave.exists(save_path):
		var salvaged := road == null and _salvage_run(report)
		if road != null:
			run_backup = SaveSlots.backup_file(save_path)     # 清单 171：坏的是【今天的路】那一份，不动普通的一局；不挪开就永远卡在它上面
		elif slots != null:
			run_backup = slots.backup(slot, "run")     # 098：读不出来的一局也先备份，否则「继续」每次都撞同一面墙
		elif salvaged:
			run_backup = SaveSlots.backup_file(save_path)     # 单文件模式：捞过了就挪开，下次「继续」不会再捞一遍
	_note_repair(report)
	if state != null and meta != null and state.run_id != "" and meta.settled_runs.has(state.run_id):
		push_warning("GameFlow.continue_run: %s 已经结算过（局外存档写好了、这一局的档没删掉），删档不再继续" % state.run_id)     # 319
		RunSave.remove(save_path)
		state.dispose()
		state = null
	if state != null and meta != null and state.departed and meta.departed_run != state.run_id:
		push_warning("GameFlow.continue_run: %s 出发没写完（局外记的是 %s），这一局作废，局外照旧" % [state.run_id, meta.departed_run])     # 测试报告 12-02 P1
		RunSave.remove(save_path)
		state.dispose()
		state = null
	if state != null:
		_run_guard = save_path if report.prev_used else ""
		_restore_mod06(state)
		_adopt(state)
		if road != null:
			road.read(state)
		if MendedPlaces.reconcile(meta, state):
			save_meta()     # TRACE-01：交过的材料以局内档为准
		_commit_leg()     # LINK-01：换完图、局外还没写上就断了 —— 补上
		var fin := P06ParcelTrip.finish_on_load(state, meta)
		if fin == P06ParcelTrip.LOAD_FINISHED:
			save_meta()     # P06-4 r2：开到一半断电（局内已开、局外还留着同一包）、依据对得上 —— 补完取走
		elif fin != P06ParcelTrip.LOAD_NONE:
			save()     # QA-Recovery-Identity：只记了已开没有容器 → 退回开启前；对不上 → 这一趟暂缓（局外那一包都不动）
		elif not state.parcel_trip.is_empty() and state.phase != RunState.Phase.PICK_SPAWN and P06ParcelTrip.node_of(state) < 0:
			P06ParcelTrip.place(state)     # 旧档没记落点：这时候放
		_flush()     # 读档回来：等着选的事件还在这一屏；结束了的直接进结算；否则回地图
		return true
	leave_road()
	return false


## 173（待定 2 A）：读不回来的那一局作废前，棋盘 / 地上 / 保险箱里的道具放回仓库（钱包随这一局作废），存局外。返回捞了没有
func _salvage_run(report: SaveReport) -> bool:
	if report == null or meta == null or not writable():
		return false
	if report.salvage.is_empty() and report.salvage_funds <= 0:
		return false
	meta.salvage(report.salvage, items, report)
	meta.funds += report.salvage_funds
	report.salvaged = true
	report.salvage.clear()
	save_meta()
	return true


## 173：有要告诉玩家的就写进这一位的修复报告（界面读一次就删）
func _note_repair(report: SaveReport) -> void:
	if report == null or report.is_empty() or slots == null:
		return
	report.append_to(slots.repair_path(slot))
	_repair_text = ""     # 下次 repair_notice 重新读


## 173：读档修复的那一句（「存档修复：N 件道具已随版本更新折算为 X 钱……」）。从这一位的 last_repair.json 读一次、读完就删；
## 这次进程里留着，读取存档屏和主菜单都能显示。没有返回空串
func repair_notice() -> String:
	if slots == null:
		return _repair_text
	var path := slots.repair_path(slot)
	if FileAccess.file_exists(path):
		var r := SaveReport.consume(path)
		if r != null:
			_repair_text = r.summary()
	return _repair_text


## 教程章（有 `hidden_by_unlock` 的），按顺序
func tutorial_chapters() -> Array[ChapterDef]:
	var out: Array[ChapterDef] = []
	for c in chapters:
		if c.hidden_by_unlock != &"":
			out.append(c)
	out.sort_custom(_by_order)
	return out


## 内容按 order 再按 id 排（章节、科技、成就都这么排；难度按档位另算）
static func _by_order(a: Resource, b: Resource) -> bool:
	return a.order < b.order if a.order != b.order else String(a.id) < String(b.id)


## 统一教程：最早一张还没通的教程章；全通了（或没有教程章）null
func next_tutorial() -> ChapterDef:
	for c in tutorial_chapters():
		if not (meta != null and meta.has_unlock(c.hidden_by_unlock)):
			return c
	return null


## 统一教程：出战被锁在哪一段 —— 最早没通的教程；切片老档（[constant SLICE_LEGACY]）不锁
func tutorial_gate() -> ChapterDef:
	if meta != null and meta.flag(SLICE_LEGACY) != 0:
		return null
	return next_tutorial()


## 统一教程（方案 §8.1）：这一章现在能不能出 —— 教程没全通时只能出最早没通的那一段，别的章（后面的教程、常规图）都不行
func tutorial_allows(chapter: ChapterDef) -> bool:
	var nxt := tutorial_gate()
	return nxt == null or chapter == nxt or not chapters.has(chapter)


## 教程是不是全通了（没有教程章也算全通）
func tutorials_done() -> bool:
	for c in tutorial_chapters():
		if not (meta != null and meta.has_unlock(c.hidden_by_unlock)):
			return false
	return true


## 084：不经开局屏直接开一章：角色 = 这一章能选的第一个，种子随机；开了先过 intro 事件（配了的话）。开不了返回 null
func begin_direct(chapter: ChapterDef, p_seed: int = -1) -> RunState:
	if chapter == null:
		return null
	var chars := characters_for(chapter)
	var ch: CharacterDef = chars[0] if not chars.is_empty() else null
	var s := p_seed if p_seed >= 0 else (randi() % 1_000_000) + 1
	var state := begin(chapter, null, s, [] as Array[int], ch, [])
	if state == null:
		return null
	show_intro()
	return state


## 218 补充一（作者定）：这一章第一次按「出发」之前该弹的交代（[member ChapterDef.departure_event]，这个存档没看过、定义找得到）；不弹 null
func departure_briefing(chapter: ChapterDef) -> EventDef:
	if chapter == null or chapter.departure_event == &"" or event_defs == null:
		return null
	if meta != null and meta.briefing_seen.has(chapter.departure_event):
		return null
	var alt := StringName(String(chapter.departure_event) + SKIPPED_SUFFIX)
	if meta != null and meta.flag(PROLOGUE_SKIPPED) != 0 and event_defs.has(alt):
		return event_defs[alt]
	return event_defs.get(chapter.departure_event, null)


## 218 补充一：在当前这一屏上叠一层事件屏弹交代（没有节点、局还没开）；「知道了」之后记看过、接着做 [param then]
func show_briefing(def: EventDef, then: Callable) -> void:
	_briefing_then = then
	_briefing_from = screen
	_go(Screen.EVENT, {"def": def, "briefing": true})


## 218 补充一：交代屏上点了「知道了」—— 记看过、存局外，接着出发；出发没换屏（开不了局）就回到原来那一屏
func close_briefing() -> void:
	var def: EventDef = last_payload.get("def", null) if bool(last_payload.get("briefing", false)) else null
	if def != null and meta != null:
		var seen := StringName(String(def.id).trim_suffix(SKIPPED_SUFFIX))     # 跳过版看过 = 这条交代看过
		if not meta.briefing_seen.has(seen):
			meta.briefing_seen.append(seen)
			save_meta()
	var then := _briefing_then
	_briefing_then = Callable()
	if then.is_valid():
		then.call()
	if screen == Screen.EVENT and _briefing_from >= 0:
		_go(_briefing_from, {})


## 084：章节的开场事件（`ChapterDef.intro_event`）：站在出生点上先弹一屏。没配、没站上去、找不到定义都不弹；返回弹了没有
func show_intro() -> bool:
	if run == null or run.chapter == null or run.chapter.intro_event == &"" or run.travel == null or run.travel.current_id < 0:
		return false
	var def := run.events.def_by_id(run.chapter.intro_event)
	var node := run.current_node()
	if def == null or node == null:
		return false
	run.events.set_pending(node, def, node.type)
	_flush()
	return true


## 084：这一章开了节点浮窗没有（第二章开放的功能，做成章节开关）；设置里的「预览」开了就不看章节
func tooltips_enabled() -> bool:
	if run == null:
		return false
	if settings != null and settings.node_tooltips_preview:
		return true
	if has_ability(&"node_tooltips"):
		return true     # 088：拿到过望远镜（能力 node_tooltips 的特殊道具）
	return run.chapter != null and run.chapter.node_tooltips


## 088：局外拿到过的特殊道具里有没有带这个标签的（能力由标签说明）
func has_ability(tag: StringName) -> bool:
	if meta == null or items == null:
		return false
	for id in meta.keepsakes:
		var def := items.get_def(id)
		if def != null and def.keepsake_abilities.has(tag):     # 250：能力写在 keepsake_abilities，不再借标签
			return true
	return false


## 088：开局发这一章的特殊道具：记进局外、存盘，攒一句通知给地图屏（[method take_notes]）。返回新拿到的
func _grant_keepsakes(chapter: ChapterDef) -> Array[ItemDef]:
	var got: Array[ItemDef] = []
	if chapter == null or meta == null or items == null:
		return got
	for id in chapter.starting_keepsakes:
		var def := items.get_def(id)
		if def == null or not meta.grant_keepsake(id):
			continue
		got.append(def)
		_notes.append(UiText.t("log.keepsake") % [Names.of(def), UiText.t("log.keepsake_tooltips") if def.keepsake_abilities.has(&"node_tooltips") else ""])
	return got


## 攒着的通知（地图屏开的时候取走打进日志）
var _notes: Array[String] = []


func take_notes() -> Array[String]:
	var out := _notes.duplicate()
	_notes.clear()
	return out


#region 成就与解锁（091；101 第 4 刀：逻辑在 Achievements 服务里，这里只管同步、存盘与转屏）
## 把现在的局外、内容与「全部解锁」开关交给服务（它不认识 GameFlow / GameSettings）
func _sync_achievements() -> Achievements:
	achievements.meta = meta
	achievements.defs = achievement_defs
	achievements.items = items
	achievements.chapters = chapters
	achievements.difficulties = difficulties
	achievements.unlock_all = settings != null and settings.unlock_all
	return achievements


## 看有没有新完成的成就（完成了记进局外、给它许诺的解锁、攒一句通知）；改了就存。返回新完成的。
## 「全部解锁」开着不计（作者定 10.2 第 4 条）；一局结算之后与读档之后各算一次
func check_achievements() -> Array[AchievementDef]:
	var got: Array[AchievementDef] = []
	if road != null:
		return got     # DAILY-01：不算成就
	Feats.backfill(meta, chapters, enemies)     # ACH-01：老存档有据可查的补上（幂等）
	yard_sync()
	if settle_on(Mod10Settle.KEY_ACHIEVEMENTS):     # MOD-10：成就关 = 不检查、不授予；补发难度解锁照常
		var ach := _sync_achievements()
		if not settle_on(Mod10Settle.KEY_CODEX):
			ach.defs = achievement_defs.filter(func(d: AchievementDef) -> bool: return d != null and not Mod09Keys.CODEX_KINDS.has(d.kind))     # 图鉴关：要图鉴事实的成就暂停
		got = ach.check()
		ach.defs = achievement_defs
	var dishes := DishRoad.learn(meta, recipes)     # DISH-01：撤离过的图各教一道菜，老存档在这里补上
	for r in dishes:
		_notes.append(UiText.t("dish.learned") % Names.of(r))
	if (not backfill_difficulty_unlocks().is_empty() or not dishes.is_empty()) and got.is_empty():
		save_meta()
	if not got.is_empty():
		_notes.append_array(achievements.notes)
		achievements.notes.clear()
		save_meta()
	return got


## 320 F：补发难度解锁（幂等）。466：只补 [constant Pact.UNLOCK] 和撤离过的最高点数 —— 对局记录（最近几局、最佳一局）里
## 在契约局（记了 `pact_points`）或旧进阶撤离过，铜板没开就开、最高点数没记到就补。记录里没有就不补。返回补了哪些（改了最高点数记 `pact_best`）
func backfill_difficulty_unlocks() -> Array[StringName]:
	var out: Array[StringName] = []
	if meta == null:
		return out
	for row in meta.history + [meta.best_run]:
		var r := row as Dictionary
		if String(r.get("outcome", "")) != "extracted" or bool(r.get("negotiated", false)) or bool(r.get("wagon", false)) \
				or String(r.get("reason", "")) in ["negotiated", String(WagonModule.OLD_REASON)]:     # 谈判过关、搭旧版顺路货车走的不推进难度（对局记录写 reason，最佳一局写记号）
			continue
		var pts := pact_points_of(String(r.get("difficulty", "")), int(r.get("pact_points", -1)))
		if pts <= 0:
			continue
		if meta.grant_unlock(Pact.UNLOCK):
			out.append(Pact.UNLOCK)
		if pts > meta.pact_best:
			meta.pact_best = pts
			if not out.has(&"pact_best"):
				out.append(&"pact_best")
	return out


## 466：走通一张图，记下最高契约点数；0 点不记
func _bank_pact(points: int) -> void:
	if points > 0:
		meta.grant_unlock(Pact.UNLOCK)
		meta.pact_best = maxi(meta.pact_best, points)


## 466：一局的难度折成契约点数：契约局看记下的点数，旧进阶 N 按对应选择算，普通 0
static func pact_points_of(difficulty_id: String, points: int) -> int:
	if points >= 0:
		return points
	if difficulty_id.begins_with("ascension_") and difficulty_id.substr(10).is_valid_int():
		return Pact.points(Pact.legacy(int(difficulty_id.substr(10))))
	return 0


## 哪一枚成就给这个解锁 id；没有 null
func achievement_granting(unlock_id: StringName) -> AchievementDef:
	return _sync_achievements().granting(unlock_id)


## 这个解锁 id 开的是什么（成就页写「解锁：道具 X、地图 Y、难度 Z」）
func unlock_names(unlock_id: StringName) -> Array[String]:
	return _sync_achievements().unlock_names(unlock_id)


## 现在锁着的道具（requires_unlock 还没解锁）
func locked_item_ids() -> Array:
	return _sync_achievements().locked_item_ids()


## 把锁着的道具设进道具库（搜索 / 掉落 / 商店 / 敌人的池都从 ids() 拿）。开局前调；设置改了也调
func apply_item_locks() -> void:
	_sync_achievements().apply_item_locks()
	if items != null and meta != null and not faith_open():     # 377：没有信仰的存档，随机来源里不出信物与赐福道具
		var locked: Array = _sync_achievements().locked_item_ids()
		for id in items.ids_where(func(d: ItemDef) -> bool: return d.has_faith()):
			if not locked.has(id):
				locked.append(id)
		items.set_locked(locked)


## 091：老手的「全部解锁」开关。返回现在开没开
func toggle_unlock_all() -> bool:
	if settings == null:
		return false
	settings.unlock_all = not settings.unlock_all
	_sync_pace()
	save_settings()
	apply_item_locks()
	return settings.unlock_all


## 091（10.2 第 3 条）：这一局的章节有「本图规则」卡、而且还没看过 → 地图屏第一次打开时弹
func rules_card_pending() -> bool:
	return run != null and _sync_achievements().rules_card_pending(run.chapter)


func mark_rules_seen() -> void:
	if run != null and _sync_achievements().mark_rules_seen(run.chapter):
		save_meta()
#endregion


## 新档发一次开局那套（[MetaRules.first_kit]）。统一教程 B（方案 §9.1）：记在教程账本上（[constant TutorialRewards.START]），
## 不再按「仓库空不空」判断 —— 卖空了仓库也不再发第二套；仓库里已经有东西的（老档、测试摆好的）记成领过。发了返回件数，否则 0
func grant_first_kit() -> int:
	if meta == null or meta_rules == null or meta_rules.first_kit == &"" or items == null:
		return 0
	if TutorialRewards.claimed(meta, TutorialRewards.START):
		return 0
	if meta.warehouse.item_count() > 0 or meta.has_pending_board():
		TutorialRewards.mark(meta, TutorialRewards.START, TutorialRewards.LEGACY)
		return 0
	if not first_kit_missing().is_empty():     # qa-2050：套里缺定义就整套不发、不记账，补回定义后照发
		push_warning("GameFlow: 开局那套缺道具定义 %s，先不发" % [first_kit_missing()])
		return 0
	var kit := loadout_of(meta_rules.first_kit)
	if kit == null:
		return 0
	var defs: Array = []
	for id in kit.items:
		var def := items.get_def(id)
		if def != null:
			defs.append(def)
	var got := meta.grant_lossless(defs)
	meta.tutorial_ledger[TutorialRewards.key(TutorialRewards.START)] = {"state": TutorialRewards.COMPLETED, "funds": 0,
		"items": defs.map(func(d: ItemDef) -> String: return String(d.id))}
	return int(got["stored"]) + int(got["pending"])


## QA-Entrust-Coverage#qa-2050：开局那套这次该发、但缺定义（套本身、套里的道具或道具库）—— 列出缺的；不用发或能全发返回空
func first_kit_missing() -> Array[String]:
	var out: Array[String] = []
	if meta == null or meta_rules == null or meta_rules.first_kit == &"" or TutorialRewards.claimed(meta, TutorialRewards.START):
		return out
	if meta.warehouse.item_count() > 0 or meta.has_pending_board():
		return out
	var kit := loadout_of(meta_rules.first_kit)
	if kit == null:
		out.append(String(meta_rules.first_kit))
		return out
	for id in kit.items:
		if items == null or items.get_def(id) == null:
			out.append(String(id))
	return out


func loadout_of(id: StringName) -> LoadoutDef:
	return _by_id(loadouts, id) as LoadoutDef


func character_of(id: StringName) -> CharacterDef:
	return _by_id(characters, id) as CharacterDef


func difficulty_of(id: StringName) -> DifficultyDef:
	return _by_id(difficulties, id) as DifficultyDef


## 内容表里按 id 找一份定义（章节、角色、难度、开局装备都是「有 id 的资源」的数组）；没有 null
static func _by_id(list: Array, id: StringName) -> Resource:
	for d in list:
		if d.id == id:
			return d
	return null


## 091：这个解锁 id 现在算不算解锁了 —— 空 = 一直开着；设置里「全部解锁」开着什么都算；否则看局外
func unlocked(id: StringName) -> bool:
	return _sync_achievements().unlocked(id)


## 466：契约铜板开没开（[constant Pact.UNLOCK]；「全部解锁」开着也算）
func pact_open() -> bool:
	return unlocked(Pact.UNLOCK)


## 这个玩家现在能选的难度：没有解锁要求的，和已解锁的（作者：局外解锁的特殊选项）
func available_difficulties() -> Array[DifficultyDef]:
	var out: Array[DifficultyDef] = []
	for d in difficulties:
		if unlocked(d.requires_unlock):
			out.append(d)
	return out


## 老手的「全部解锁」仍可临时直达，不写入永久入口。
func main_map_open(chapter: ChapterDef) -> bool:
	if SideAreas.is_side(chapter):     # AREA-01：小型区域各有各的入口条件
		return SideAreas.open(meta, chapter, unlocked(StringName("side:" + String(chapter.id))))
	return chapter.main_role != &"stage" or unlocked(StringName("main:" + String(chapter.id)))


## 开局屏按 order 再按 id 排。兜底时仍检查正式主图的开图条件。
## 统一教程（方案 §8.1）：教程没全通时只列最早没通的那一段，「全列」的兜底也不绕过它
func available_chapters() -> Array[ChapterDef]:
	var nxt := tutorial_gate()
	if nxt != null:
		return [nxt] as Array[ChapterDef]
	var out: Array[ChapterDef] = []
	for c in chapters:
		if c.hidden_by_unlock != &"" and meta != null and meta.has_unlock(c.hidden_by_unlock):
			continue     # 084：通关了的教程收起（只看真解锁：「全部解锁」不该把教程藏掉）
		if unlocked(c.requires_unlock) and main_map_open(c):
			out.append(c)
	if out.is_empty():
		out.assign(chapters.filter(main_map_open))
	out.sort_custom(_by_order)
	return out


## 测试版的选人页列出所有已加载角色。直接开局的教学章仍取剧情指定角色。
func characters_for(chapter: ChapterDef) -> Array[CharacterDef]:
	var playtest := _playtest_roster(chapter)
	var out: Array[CharacterDef] = []
	for ch in characters:
		# 测试版全角色（playtest/unlock_all_characters）连园丁的苗圃解锁也一并放开；正式版照旧要先播种
		if (chapter == null or playtest or chapter.allows_character(ch.id)) and (playtest or _character_available(ch)):
			out.append(ch)
	return out


## 测试版全角色在这一章生效（跳过选人页、隐藏章节不算）
func _playtest_roster(chapter: ChapterDef) -> bool:
	return chapter != null and playtest_all_characters and not chapter.skip_setup and chapter.hidden_by_unlock == &""


func _character_available(character: CharacterDef) -> bool:
	return road != null or RoleRun.by_id(character.id).unlocked(self)     # 478


## 098：读不出来、已经备份下来的那一句（没发生过返回空）。读取存档屏与主菜单各显示一次
func backup_notice() -> String:
	if newer_slot > 0:
		return UiText.t("slots.newer") % [newer_slot, maxi(MetaState.SAVE_VERSION, RunState.SAVE_VERSION)]
	if meta_backup != "":
		return UiText.t("slots.backed_up") % meta_backup.get_file()
	if run_backup != "":
		return UiText.t("slots.run_backed_up") % run_backup.get_file()
	return ""


func save_meta() -> bool:
	return meta != null and writable() and _write_meta()


## MOD-266（QA-Entrust-Coverage#decision-266-295）：当前位的局外档是从 `.prev` 读进来的 —— 新主档落盘并读回核对成功之前，
## 每次写都不轮换（坏主档不顶掉唯一能读的 `.prev`）；写成了才放开，写失败、只改内存都不放开。切位时由 [method use_slot] 重判
var prev_guard := false


func _write_meta() -> bool:
	var ok := MetaSave.write(meta, meta_path, prev_guard) == OK
	if ok:
		prev_guard = false
	return ok


## 当前位能不能写（更新版本的存档只读）
func writable() -> bool:
	return newer_slot <= 0


#region 局外科技（110）
## TECH-FOLD-01：记一件做过的事，第一次就存档
func note_deed(id: StringName) -> void:
	if meta != null and meta.note_deed(id):
		save_meta()


## 按 id 找科技定义；没有 null
func tech_of(id: StringName) -> TechDef:
	return TechService.find(tech_defs, id)


## 120：由进度表推算科技派生值（仓库行数、保险箱、局外 buff），见 [method TechService.derive]
func derive_techs() -> void:
	# MOD-07：科技效果按科技 ID 关停（同科技整组一起停），等级不动；暂停和恢复都走这一个编译入口
	var keep: Dictionary = meta.tech_levels
	meta.tech_levels = Mod05CampRules.levels_for_effects(camp_snapshot(), keep)
	TechService.derive(meta, tech_defs)
	meta.tech_levels = keep


## 上交一件（上交即消耗）：成了就存
func submit_tech(id: StringName, uid: int) -> bool:
	if camp_why("tech.submit") != "":
		return false
	var ok := TechService.submit(meta, tech_of(id), uid)
	if ok:
		save_meta()
	return ok


## 升一级：成了就存
func upgrade_tech(id: StringName) -> bool:
	if camp_why("tech.upgrade") != "":
		return false
	var ok := TechService.upgrade(meta, tech_of(id))
	if ok:
		_facility_changed(id)
		save_meta()
	return ok


## TECH-TREE-02：科技页上换一种选法（[param alt] 空 = 标准的）。一局还没了结时换不了；换了就存
func choose_tech(id: StringName, alt: StringName) -> bool:
	if tech_choice_locked() or camp_why("tech.upgrade") != "" or not TechService.choose(meta, tech_of(id), alt):
		return false
	derive_techs()
	meta.changed.emit()
	save_meta()
	return true


## 出征后锁定：这一局带走的是出发那一刻的选法
func tech_choice_locked() -> bool:
	return run != null and not run.is_over()


## 319 D：追踪一项科技（再点同一项 = 取消；空 = 取消）。没这项返回 false
func track_tech(id: StringName) -> bool:
	if id != &"" and tech_of(id) == null:
		return false
	meta.tracked_tech = &"" if id == meta.tracked_tech else id
	save_meta()
	meta.changed.emit()
	return true


## 319 D：结算小纸上那一行「目标：……还差……」；没追踪 / 满级 = 空
func tech_target_line() -> String:
	return TechTarget.line(meta, tech_defs, items, TechTarget.search_kinds(chapters))


## 251：升的 / 改的是集市 —— 立刻重新上货（多出来的格马上有东西；改回 0 级就清空）
func _facility_changed(id: StringName) -> void:
	var def := tech_of(id)
	if def != null and def.effect is TechFacility and (def.effect as TechFacility).facility == Market.ID:
		restock_market()
#endregion


#region 基地铺子（251）
func market() -> MarketRules:
	if market_rules == null:
		market_rules = SliceBase.market_rules(Market.load_rules(), profile)     # 统一教程 D2：切片只卖清单里的货
	return market_rules


func restock_market() -> void:
	Market.restock(meta, market(), items, BagPool.standard())


## 一局结束回到基地：散货摊免费换一次货（262：集市默认就有；270：锁着的不换，换货价从头算）
func after_run_market() -> void:
	meta.market_refreshes = 0
	if camp_why("barter.after_run") == "" and settle_runs(Mod10Settle.BARTER_AFTER_RUN):     # MOD-07：换货或集市关 = 不补货、不动集市随机流（MOD-10 同一判断）
		restock_market()


## 270：散货摊花钱换货；返回空串 = 换了（存盘），否则是原因
func refresh_market() -> String:
	var why := camp_why("barter.paid")     # MOD-07：换货关或集市关 = 不扣费、不抽
	if why != "":
		return why
	why = Market.can_refresh(meta, market(), items)
	if why == "" and not Market.refresh(meta, market(), items, BagPool.standard()):
		why = UiText.t("market.refresh_poor")
	if why == "":
		save_meta()
	return why


## TECH-TREE-01：给订货格定大类（存盘；存不上退回去）。没货的类定不了
func order_market(kind: StringName) -> bool:
	var before := meta.market_order
	if not Market.order_on(meta) or not Market.set_order(meta, market(), items, kind):
		return false
	if save_meta():
		return true
	meta.market_order = before
	return false


## 270：锁上 / 解开散货摊第 i 格（存盘）；返回现在锁没锁
func toggle_market_lock(i: int) -> bool:
	var on := Market.toggle_lock(meta, i)
	save_meta()
	return on


## 270：买固定摊 [param stall] 的一件；返回空串 = 买了（存盘），否则是原因
func buy_listed(stall: StringName, id: StringName) -> String:
	var st := Market.stall(stall)
	var why := camp_why("market.buy")
	if why != "":
		return why
	why = Market.can_buy_listed(meta, market(), items, st, id)
	if why == "" and Market.buy_listed(meta, market(), items, st, id) == null:
		why = UiText.t("market.full")
	if why == "":
		_note_bought(id, 1)
		save_meta()
	return why


## 按数量买固定摊的一件：一次买 [param n] 件；返回买到几件（0 = 一件没买成）。买到了存一次档
func buy_listed_n(stall: StringName, id: StringName, n: int) -> int:
	if camp_why("market.buy") != "":
		return 0
	var got := Market.buy_listed_n(meta, market(), items, Market.stall(stall), id, n)
	if got > 0:
		_note_bought(id, got)
		save_meta()
	return got


func _note_bought(id: StringName, n: int) -> void:
	if SameAgain.staple(items.get_def(id)):
		SameAgain.note_buy(meta.same, id, n, BrewBarrel.now(meta))     # AGAIN-01


## 老档、开发区：有集市却没货就上一次
func ensure_market() -> void:
	if Market.ensure(meta, market(), items, BagPool.standard()):
		save_meta()


## 买集市第 i 格；返回空串 = 买了（存盘），否则是原因
func buy_market(i: int) -> String:
	var why := camp_why("market.buy")
	if why != "":
		return why
	why = Market.can_buy(meta, market(), items, i)
	if why == "" and Market.buy(meta, market(), items, i) == null:
		why = UiText.t("market.full")
	if why == "":
		_note_bought(Market.def_at(meta, items, i).id, 1)
		save_meta()
	return why


## 铁匠铺配方：按会打的级数、再按 id
func sorted_smith_recipes() -> Array[SmithRecipeDef]:
	var out := smith_recipes.duplicate()
	out.sort_custom(func(a: SmithRecipeDef, b: SmithRecipeDef) -> bool:
		if a.level != b.level:
			return a.level < b.level
		var ra := _output_rarity(a)
		var rb := _output_rarity(b)
		if ra != rb:     # 游戏测试 v4.45：同级里按产物档次（魔导杖在大魔导杖前），不按文件名
			return ra < rb
		return String(a.id) < String(b.id))
	return out


func _output_rarity(r: SmithRecipeDef) -> int:
	var d: ItemDef = items.get_def(r.output) if items != null else null
	return d.rarity if d != null else 0


## 打一张配方；返回空串 = 打了（存盘），否则是原因。354：[param dust] 见 [method Smithy.can_forge]
func forge(id: StringName, dust: Dictionary = {}, picks: Dictionary = {}) -> String:     # 作者 2026-11-27：picks = 玩家挑的料（键 → uid）
	var why := forge_one(SmithRecipeDef.find(smith_recipes, id), dust, picks)
	if why == "":
		save_meta()
	return why


## [method forge] 不存盘的那一半
func forge_one(r: SmithRecipeDef, dust: Dictionary = {}, picks: Dictionary = {}) -> String:
	var why := camp_why("smithy.forge")
	if why != "":
		return why
	why = Smithy.can_forge(meta, r, items, dust)
	if why == "" and not picks.is_empty() and not Smithy.picks_ok(meta, r, picks, dust):
		why = UiText.t("smithy.missing")
	var made: ItemInstance = null
	if why == "":
		made = Smithy.forge(meta, r, items, dust, picks)
		if made == null:
			why = UiText.t("smithy.full")
	if why == "":
		if camp_on(Mod05CampKeys.COMMISSIONS):
			_credit_forge(r.id, made)     # 336：配方实验（MOD-07：委托关了不写旁路进度）
		if SameAgain.forgeable(made.def):
			SameAgain.note_forge(meta.same, r.id, dust, BrewBarrel.now(meta))     # AGAIN-01
	return why


## 做一步局外的事再存盘：[param step] 返回 false、存不上都整份退回去。返回空串 = 成了
func camp_step(step: Callable) -> String:
	var before := _smith_snapshot()
	if not step.call():
		_smith_restore(before)
		return UiText.t("same.changed")
	if save_meta():
		return ""
	_smith_restore(before)
	return UiText.t("brew.why_save")


## P05-3 标准制作（清单里开放的白绿配方）：[param mode] = [constant StandardCraft.MODE_DUST] / REAL / MIXED，真料按价值最低补满（[method StandardCraft.auto_picks]）。
## 返回空串 = 做了（存盘），否则是原因；报价和提交共用 [method StandardCraft.plan]。
## U2 / U3（Codex 答复）：[param quote] = 玩家看到的那份报价的指纹（[method StandardCraft.quote_key]）。提交时重读，指纹变了（要扣的实物、件数、工钱、尘不一样）
## 就不提交、返回 craft.quote_changed，界面刷新报价让玩家再看一眼。
## B9（Codex 裁定）：同一份确认只成交一次 —— 指纹带配方、成交序号和这次读档的标识，做成后再交旧确认对不上，什么也不动；
## 换档、重读同一档后的旧确认返回 process.expired。空报价不授权：做不了照样给原因，做得了也不成交（返回 craft.quote_changed）。
## 存盘失败：整份局外回到提交前（钱、尘、仓库原物原位、制作次数、首制记录、委托进度），读档标识不变（条件没变可用同一份报价重试），返回 craft.save_failed
func standard_craft(id: StringName, mode: String, quote: String = "") -> String:
	var r := SmithRecipeDef.find(smith_recipes, id)
	if r == null:
		return UiText.t("smithy.no_recipe")
	var p := StandardCraft.plan(meta, r, mode, items)
	var why := String(p["why"])
	if StandardCraft.quote_key(p) != quote:
		if quote == "" and why != "":
			return why     # 空报价只用来问「为什么做不了」
		return UiText.t("process.expired" if StandardCraft.foreign(meta, quote) else "craft.quote_changed")
	if why != "":
		return why
	var before := _smith_snapshot()
	var made := StandardCraft.craft(meta, r, mode, items)
	if made == null:
		return UiText.t("smithy.full")
	_credit_forge(id, made)
	if save_meta():
		return ""
	_smith_restore(before)
	return UiText.t("craft.save_failed")


## 打造前整份局外进度的样子，写不进存档时给 [method _smith_restore] 用
func _smith_snapshot() -> Dictionary:
	var kept := {}
	for inst in meta.warehouse.items():
		var it := inst as ItemInstance
		kept[it.uid] = {"inst": it, "origin": it.origin, "rotation": it.rotation, "page": meta.warehouse.page_of(it.uid), "prep": it.prep_for()}
	# QA-Craft-Order：放回去的会排到末尾、重盖序号 —— 撤回时连顺序一起还原
	return {"sid": meta.session_id(), "meta": meta.to_dict(), "kept": kept, "order": meta.warehouse.order_snapshot()}


## 回到提交前。仓库对象留着（界面绑着它），拿走做出来的、把吃掉的原物放回原格
func _smith_restore(snap: Dictionary) -> void:
	var warehouse := meta.warehouse
	var kept: Dictionary = snap["kept"]
	warehouse.begin_batch()
	for inst in warehouse.items().duplicate():
		var uid_ := (inst as ItemInstance).uid
		if not kept.has(uid_) or kept[uid_]["inst"] != inst:     # 做出来的可能接着用吃掉那件的编号
			warehouse.remove(uid_)
	for uid in kept:
		var e: Dictionary = kept[uid]
		if warehouse.get_item(int(uid)) == null:
			warehouse.place(e["inst"], e["origin"], int(e["rotation"]), int(e["page"]))
		if e["prep"] != &"":
			(e["inst"] as ItemInstance).state[ItemInstance.PREP_KEY] = String(e["prep"])     # TECH-LAB-01：打成时收了单，撤回也还回去
	warehouse.restore_order(snap["order"])
	warehouse.end_batch()
	meta = MetaState.from_dict(snap["meta"], items, meta_rules, tech_defs)
	meta.warehouse = warehouse
	meta.save_id = snap["sid"]     # B9：还是这次读档（标识只在内存里，from_dict 不带）—— 条件没变，同一份报价可以重试
	meta.changed.emit()


## TECH-TREE-03【按需冶炼】的报价（[method SmeltShort.quote]）：不差秘银锭、不会炼时 n = 0
func smelt_quote(id: StringName, dust: Dictionary = {}, mode: String = "", picks: Dictionary = {}) -> Dictionary:
	var r := SmithRecipeDef.find(smith_recipes, id)
	if SmeltShort.count(meta, r, smith_recipes, dust, mode) <= 0:
		return {"n": 0, "silver": 0, "funds": 0, "smelt_why": "", "why": "", "plan": {}, "picks": {}}
	var copy := MetaState.from_dict(meta.to_dict(), items, meta_rules, tech_defs)
	copy.save_id = meta.session_id()
	return SmeltShort.quote(copy, r, smith_recipes, items, dust, mode, picks)


## TECH-TREE-03：把缺的秘银锭现炼出来，同一次打好这一张。返回空串 = 都做了（存盘），否则是原因，一样也没动。
## [param mode] 非空 = 标准制作，[param seen] 是玩家看到的那份报价的指纹
func forge_smelting(id: StringName, dust: Dictionary = {}, picks: Dictionary = {}, mode: String = "", seen: String = "") -> String:
	var why := camp_why("smithy.forge")
	if why != "":
		return why
	var r := SmithRecipeDef.find(smith_recipes, id)
	var q := smelt_quote(id, dust, mode, picks)
	if int(q["n"]) <= 0:
		return standard_craft(id, mode, seen) if mode != "" else forge(id, dust, picks)
	if mode != "" and StandardCraft.quote_key(q["plan"]) != seen:
		return UiText.t("process.expired" if StandardCraft.foreign(meta, seen) else "craft.quote_changed")
	if String(q["why"]) != "":
		return String(q["why"])
	var before := _smith_snapshot()
	var made := SmeltShort.smelt(meta, SmeltShort.ingot(meta, smith_recipes), items, int(q["n"]), picks)
	var out: ItemInstance = null
	if made.size() == int(q["n"]):
		out = StandardCraft.craft(meta, r, mode, items) if mode != "" else Smithy.forge(meta, r, items, dust, q["picks"])
	if out == null:
		_smith_restore(before)
		return UiText.t("smithy.missing")
	if camp_on(Mod05CampKeys.COMMISSIONS):
		for it in made:
			_credit_forge(SmeltShort.RECIPE, it)
		_credit_forge(id, out)
	if save_meta():
		return ""
	_smith_restore(before)
	return UiText.t("craft.save_failed")


## TECH-LAB-01【备料单】：给这一张留料（[param on] 假 = 放开）。留了、放开了返回空串并存盘，否则是原因
func set_prep(id: StringName, on: bool) -> String:
	var why := camp_why("smithy.forge")
	if why != "":
		return why
	if not on:
		PrepList.clear(meta)
	elif not PrepList.start(meta, SmithRecipeDef.find(smith_recipes, id)):
		return UiText.t("smithy.no_recipe")
	meta.warehouse.changed.emit()
	save_meta()
	return ""


## TECH-LAB-01：仓库进了新东西，给备料单补留
func top_up_prep() -> int:
	return PrepList.top_up(meta, SmithRecipeDef.find(smith_recipes, meta.prep)) if meta != null and meta.prep != &"" else 0


## TECH-LAB-01【替代料】的报价：在局外进度的副本里抵上 [param keys] 那几样再报一遍。{why, plan（标准制作）, picks（补上抵的那几份；没挑料为空）}
func swap_quote(id: StringName, keys: Array[String], dust: Dictionary = {}, mode: String = "", picks: Dictionary = {}) -> Dictionary:
	var r := SmithRecipeDef.find(smith_recipes, id)
	var copy := MetaState.from_dict(meta.to_dict(), items, meta_rules, tech_defs)
	copy.save_id = meta.session_id()
	var out := {"why": "", "plan": {}, "picks": {}}
	var made := CraftSwap.apply(copy, r, items, keys, mode, picks)
	if made.is_empty():
		out["why"] = UiText.t("swap.short")
	elif mode != "":
		out["plan"] = StandardCraft.plan(copy, r, mode, items)
		out["why"] = out["plan"]["why"]
	else:
		out["why"] = Smithy.can_forge(copy, r, items, dust)
		if not picks.is_empty():
			out["picks"] = CraftSwap.with_made(picks, made)
			if String(out["why"]) == "" and not Smithy.picks_ok(copy, r, out["picks"], dust):
				out["why"] = UiText.t("smithy.missing")
	return out


## TECH-LAB-01：用替代料抵上再打这一张，同一次做完。返回空串 = 做了（存盘），否则是原因，一样也没动。参数同 [method forge_smelting]
func forge_swapping(id: StringName, keys: Array[String], dust: Dictionary = {}, picks: Dictionary = {}, mode: String = "", seen: String = "") -> String:
	var why := camp_why("smithy.forge")
	if why != "":
		return why
	if keys.is_empty():
		return standard_craft(id, mode, seen) if mode != "" else forge(id, dust, picks)
	var q := swap_quote(id, keys, dust, mode, picks)
	if mode != "" and not (q["plan"] as Dictionary).is_empty() and StandardCraft.quote_key(q["plan"]) != seen:
		return UiText.t("process.expired" if StandardCraft.foreign(meta, seen) else "craft.quote_changed")
	if String(q["why"]) != "":
		return String(q["why"])
	var r := SmithRecipeDef.find(smith_recipes, id)
	var before := _smith_snapshot()
	var out: ItemInstance = null
	var made := CraftSwap.apply(meta, r, items, keys, mode, picks)
	if not made.is_empty():
		out = StandardCraft.craft(meta, r, mode, items) if mode != "" else Smithy.forge(meta, r, items, dust, CraftSwap.with_made(picks, made))
	if out == null:
		_smith_restore(before)
		return UiText.t("smithy.missing")
	if camp_on(Mod05CampKeys.COMMISSIONS):
		_credit_forge(id, out)
	if save_meta():
		return ""
	_smith_restore(before)
	return UiText.t("craft.save_failed")


## P05-4 单槽刷新（[AffixRefresh]）：付费重抽仓库里 [param uid] 的第 [param at] 位。[param quote] = 玩家看到的报价指纹（[method AffixRefresh.plan]）。
## 返回空串 = 已付费、待选已存盘（[member MetaState.process_pending]）；否则原因，什么也没动。
## 同一请求再交一次（双击、读档重交）：返回空串，沿用已存待选，不重抽不重扣。存盘失败：钱、尘、锁位、操作号、待选、目标词条回到提交前
## FACTION-05：[param twin] = 用上【对照试验】
func refresh_affix(uid: int, at: int, quote: String, twin := false, clue := "") -> String:
	if meta == null:
		return UiText.t("refresh.no_item")
	var pend := meta.process_pending
	# QA-Refresh-Quote：重交只认提交时那份完整报价（精确相等）；别的报价、截断前缀都按「还有待选」拒绝
	if not pend.is_empty() and int(pend.get("uid", -1)) == uid and int(pend.get("slot", -1)) == at \
			and quote != "" and quote == String(pend.get("key", "")):
		return ""
	var inst := meta.warehouse.get_item(uid)
	var keep := _refresh_snapshot(inst)
	var why := AffixRefresh.submit(meta, uid, at, quote, items, ItemAffixes.rules(), twin, clue)
	if why != "":
		return why
	if save_meta():
		return ""
	_refresh_restore(inst, keep)
	return UiText.t("refresh.save_failed")


#region 集市的鉴定摊（CHARM-ID-01）
## 仓库和身上背包里蒙尘的护符；付过钱还没挑的在前
func dusty_charms() -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for it: ItemInstance in meta.warehouse.items() + (meta.board.items() if meta.board != null else []):
		if OldCharm.is_dusty(it.def):
			out.append(it)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		var pa := OldCharm.data(a).has("paid")
		return pa if pa != OldCharm.data(b).has("paid") else a.uid < b.uid)
	return out


func _dusty_charm(uid: int) -> ItemInstance:
	for it in dusty_charms():
		if it.uid == uid:
			return it
	return null


## 付钱开两枚。存不上就当没付。返回为什么不行
func pay_charm(uid: int) -> String:
	var inst := _dusty_charm(uid)
	if inst == null or OldCharm.data(inst).has("paid"):
		return UiText.t("old_charm.none")
	var fee: int = OldCharm.FEES[inst.def.rarity]
	if meta.funds < fee:
		return UiText.t("old_charm.poor")
	var was := inst.state.duplicate(true)
	OldCharm.seed_it(inst, hash([meta.market_seed, uid, meta.extractions]), false)
	var d := OldCharm.data(inst).duplicate()
	d["paid"] = true
	inst.state[OldCharm.KEY] = d
	meta.funds -= fee
	if save_meta():
		meta.changed.emit()
		return ""
	meta.funds += fee
	inst.state = was
	return UiText.t("old_charm.save_failed")


## 两枚里留第 [param i] 枚
func keep_charm(uid: int, i: int) -> String:
	var inst := _dusty_charm(uid)
	if inst == null or not OldCharm.data(inst).has("paid") or i < 0 or i >= OldCharm.OFFERS:
		return UiText.t("old_charm.none")
	var was := inst.state.duplicate(true)
	var def := inst.def
	var worn := meta.board != null and meta.board.get_item(uid) == inst
	OldCharm.identify(meta.board if worn else meta.warehouse.page(meta.warehouse.page_of(uid)), inst, OldCharm.offer(inst, i), items)
	if save_meta():
		meta.changed.emit()
		return ""
	inst.state = was
	inst.def = def
	return UiText.t("old_charm.save_failed")
#endregion


#region 营地陈列室（GALLERY-01）
const GalleryLog := preload("res://core/meta/gallery_log.gd")
## 这一局结算时能做成雕像的（[method GalleryLog.candidates]）：结算页列出来挑
var statue_options: Dictionary = {}


## 打赢过任意一张图的核心、或者六处都修好了（TRACE-01：木牌挂在这儿）才有这一页
func gallery_listed() -> bool:
	return profile != SliceProfile.SLICE and meta != null and (meta.boss_kills > 0 or Relics.any(meta) or MendedPlaces.all_done(meta))     # RELIC-01：有碎块就得有桌子


## 试阵台（BENCH-01）：协会到 50 声望才有这一页
const ArrayBench := preload("res://core/run/array_bench.gd")


func bench_listed() -> bool:
	return profile != SliceProfile.SLICE and meta != null and not characters.is_empty() and ArrayBench.open_in(meta)


## 试阵台两套各自最近一场的回放放哪；没有存档位就不留
func bench_dir(side: int) -> String:
	return "%s/%d/bench/%d" % [slots.root, slot, side] if slots != null else ""


## 小题册（PUZZLE-01）：从头就在，试玩切片不列
func puzzles_listed() -> bool:
	return profile != SliceProfile.SLICE and meta != null and items != null and Pace.open(meta, "puzzles")


#region 营地大集（FAIR-01）
## 营地有没有大集这回事：试玩切片没有，分批露面的存档得轮到它
func fair_listed() -> bool:
	return profile != SliceProfile.SLICE and items != null and Pace.open(meta, "camp_fair")


## 大集开着没有
func fair_open() -> bool:
	return fair_listed() and CampFair.is_open(meta)


## 在大集上做一件事（[CampFair] 的一个方法，返回空串 = 成了），当场存盘；存不上整份退回去
func fair_step(step: Callable) -> String:
	if not fair_open():
		return UiText.t("fair.gone")
	var keep := {"fair": meta.fair.duplicate(true), "funds": meta.funds, "tickets": meta.tickets.duplicate(), "codex": meta.codex.duplicate(),
		"met": meta.lore.items.duplicate(), "known": meta.lore.recipes.duplicate(), "pending": meta.reward_pending.duplicate(), "portraits": meta.gallery.portraits.duplicate(true)}
	var ware := _fair_spots(meta.warehouse.items(), true)
	var store := _fair_spots(meta.canteen.store.items(), false) if meta.canteen.store != null else {}
	var bags := meta.rack.items().map(func(i: ItemInstance) -> int: return i.uid)
	var why := String(step.call())
	if why == "" and not save_meta():
		meta.fair = keep["fair"]
		meta.funds = keep["funds"]
		meta.tickets = keep["tickets"]
		meta.codex = keep["codex"]
		meta.lore.items = keep["met"]
		meta.lore.recipes = keep["known"]
		meta.reward_pending = keep["pending"]
		meta.gallery.portraits = keep["portraits"]
		_fair_back(meta.warehouse, ware)
		if meta.canteen.store != null:
			_fair_back(meta.canteen.store, store)
		for inst: ItemInstance in meta.rack.items():
			if not bags.has(inst.uid):
				meta.rack.remove(inst.uid)
		why = UiText.t("fair.unsaved")
	meta.changed.emit()
	return why


func _fair_spots(list: Array, paged: bool) -> Dictionary:
	var out := {}
	for inst: ItemInstance in list:
		out[inst.uid] = [inst, inst.origin, inst.rotation, meta.warehouse.page_of(inst.uid) if paged else 0, inst.state.duplicate(true), inst.placed_seq]
	return out


func _fair_back(from: ItemContainer, spots: Dictionary) -> void:
	for inst: ItemInstance in from.items():
		if not spots.has(inst.uid):
			from.remove(inst.uid)
	for uid: int in spots:
		var row: Array = spots[uid]
		(row[0] as ItemInstance).state = row[4]
		if from.has_item(uid):
			continue
		if from is Warehouse:
			(from as Warehouse).place(row[0], row[1], row[2], row[3])
		else:
			(from as GridInventory).place(row[0], row[1], row[2])
		(row[0] as ItemInstance).placed_seq = row[5]
#endregion


## 小题最近一场的回放放哪；没有存档位就不留
func puzzle_dir() -> String:
	return "%s/%d/puzzle" % [slots.root, slot] if slots != null else ""


## 做成了一道：记星、给东西，当场存盘。返回同 [method BenchPuzzles.settle]
func settle_puzzle(p: Dictionary, n: int) -> Dictionary:
	var got := BenchPuzzles.settle(meta, p, n, items)
	save_meta()
	return got


## 结算页给不给「做成雕像」
func statue_open() -> bool:
	return gallery_listed() and meta.boss_kills > 0 and result != null and result.run_id != "" and not meta.gallery.made(result.run_id) \
			and not (statue_options.get("items", []) + statue_options.get("enemies", [])).is_empty()


## 把 [param from]（[member statue_options] 里的一个）做成雕像。空串 = 做好、付了钱、存上了；存不上全退回去
func make_statue(from: Dictionary) -> String:
	if not statue_open():
		return UiText.t("gallery.failed")
	var price: int = meta.gallery.cost()
	if meta.funds < price:
		return UiText.t("gallery.poor") % price
	var replay := _statue_replay(from)
	var why := _gallery_step(func() -> bool:
		var s: Dictionary = meta.gallery.make(from)
		if s.is_empty():
			return false
		if replay != "":
			s["replay"] = replay
		return meta.spend_funds(price) if price > 0 else true)
	if why != "" and replay != "":
		RunReplays.wipe(gallery_dir(replay))
	return why


## 敌人雕像把那一场的回放另存一份（对局的回放簿开下一局就清）。返回放在哪个目录；没有回放的返回空
func _statue_replay(from: Dictionary) -> String:
	if from["kind"] != MetaState.Gallery.ENEMY or replays_dir() == "":
		return ""
	for row in RunReplays.list(replays_dir()):
		if bool(row.get("won", false)) and String((row.get("enemy_content", {}) as Dictionary).get("enemy", "")) == from["ref"]:
			var key := String(from["run"]).validate_filename()
			return key if RunReplays.save_copy(String(row["path"]), gallery_dir(key)) else ""
	return ""


func gallery_dir(key: String) -> String:
	return "%s/%d/gallery/%s" % [slots.root, slot, key] if slots != null else ""


## 在地台上摆（换位置、转向）
func place_statue(id: int, at: Vector2i, rot: int) -> String:
	return _gallery_step(func() -> bool: return meta.gallery.place(id, at, rot))


## 从柜里拿出来，自己找空位
func put_statue(id: int) -> String:
	var spot: Dictionary = meta.gallery.find_spot(meta.gallery.statue(id))
	return place_statue(id, spot["at"], spot["rot"]) if not spot.is_empty() else UiText.t("gallery.full")


func shelve_statue(id: int) -> String:
	return _gallery_step(func() -> bool: return meta.gallery.shelve(id))


## 做一步、当场存盘；存不上退回去
func _gallery_step(step: Callable) -> String:
	var keep: Dictionary = meta.gallery.to_dict()
	var funds := meta.funds
	if not step.call():
		meta.gallery = MetaState.Gallery.from_dict(keep, false)
		return UiText.t("gallery.failed")
	if save_meta():
		check_achievements()     # COMM-02【满座】
		meta.changed.emit()
		return ""
	meta.gallery = MetaState.Gallery.from_dict(keep, false)
	meta.funds = funds
	meta.changed.emit()
	return UiText.t("gallery.failed")
#endregion


#region 门前的院子（YARD-01）
## 主界面画不画院子：有存档才有
func yard_open() -> bool:
	return profile != SliceProfile.SLICE and meta != null and newer_slot <= 0 and profile_exists() and Pace.open(meta, "yard")


## 该有的都进棚子（只改内存，跟着下一次存盘落地；没落地的下次照样算得出来）
func yard_sync() -> void:
	if meta != null:
		meta.yard.backfill(meta, items, chapters)
		meta.yard.sync(meta)


## 摆到一格、转向；[param at] 是 (-1, -1) = 收进棚子。做不成、存不上返回假，院子照旧
func yard_put(id: int, at: Vector2i, rot: int = 0) -> bool:
	return _yard_step(func() -> bool: return meta.yard.shelve(id) if at == Vector2i(-1, -1) else meta.yard.place(id, at, rot))


## BOARD-SAME-01：院子照 [param rows]（[method Yard.rows]）摆回去
func yard_lay(rows: Dictionary) -> bool:
	return _yard_step(func() -> bool: return meta.yard.lay(rows))


## 主界面上演了一种动静：头一回记进图鉴
func yard_seen(id: String) -> bool:
	return _yard_step(func() -> bool: return meta.yard.note_seen(id))


## PAGES-03：坐一下门口那把椅子，坐过就归院子了。椅子不在、存不上返回假
func yard_sit() -> bool:
	if not LogPages.chair_out(meta):
		return false
	return _yard_step(func() -> bool:
		meta.set_flag(LogPages.CHAIR)
		meta.yard.sync(meta)
		return true, func() -> void: meta.flags.erase(String(LogPages.CHAIR)))


func _yard_step(step: Callable, undo: Callable = Callable()) -> bool:
	var keep: Dictionary = meta.yard.to_dict()
	if step.call() and save_meta():
		return true
	meta.yard = MetaState.Yard.from_dict(keep)
	if undo.is_valid():
		undo.call()
	return false
#endregion


#region 门口的小摊（STALL-01）
## 刚回来时小摊卖了几件、收了多少（营地说过一句就清）
var stall_sold := Vector2i.ZERO


func stall_open() -> bool:
	return profile != SliceProfile.SLICE and MetaState.FrontStall.open(meta)


## AGAIN-01：小摊照上回摆，缺的空着；存不上原样放回去
func stall_again() -> bool:
	if not AgainDesk.open(self, SameAgain.STALL):
		return false
	var before := BrewBarrel.spots_of(meta, meta.stall.grid)
	var pending := meta.reward_pending.duplicate()
	meta.stall.lay_out(meta, AgainDesk.cells(self, SameAgain.STALL))
	var saved := save_meta()
	if not saved:
		BrewBarrel.spots_back(meta, meta.stall.grid, before)
		meta.reward_pending.assign(pending)
	meta.changed.emit()
	return saved
#endregion


#region 收藏家的营地宝库（VAULT-01）
func vault_listed() -> bool:
	return profile != SliceProfile.SLICE and meta != null and meta.vault.known()


## 最早那笔闭展入藏还是拍卖（[code]CollectorVault.PATH_*[/code]）。空串 = 选好并存上了；存不上就退回没选
func settle_closing(path: String) -> String:
	return _vault_step(func() -> bool:
		var paid := meta.vault.settle_closing(path)
		if paid > 0:
			meta.funds += paid
		return paid >= 0)


## 看 [param times] 次货。空串 = 开出来并存上了
func open_vault(times: int = 1) -> String:
	var why: String = meta.vault.why_not(items, times)
	if why != "":
		return UiText.t("vault.why_" + why)
	return _vault_step(func() -> bool: return meta.vault.open(items, times))


## VAULT-02 委托寻珍：指定一类金色。空串 = 找到并存上了
func seek_vault(kind: String, sub: StringName = &"") -> String:
	var why: String = meta.vault.why_not_seek(items, kind, sub)
	if why != "":
		return UiText.t("vault.why_" + why)
	return _vault_step(func() -> bool: return meta.vault.seek(items, kind, sub))


## 领第 [param at] 批里的第 [param pick] 件。仓库放不下就留着
func claim_vault(at: int, pick: int) -> String:
	var got: Array[ItemInstance] = []
	var why := _vault_step(func() -> bool:
		var inst: ItemInstance = meta.vault.claim(meta, items, at, pick)
		if inst != null:
			got.append(inst)
		return inst != null, got)
	return why


## 做一步、当场存盘；存不上就全退回去。[param got] = 这一步放进仓库的（退的时候拿出来）
func _vault_step(step: Callable, got: Array[ItemInstance] = []) -> String:
	var keep: Dictionary = meta.vault.to_dict()
	var funds := meta.funds
	if not step.call():
		return UiText.t("vault.full") if not meta.vault.rows.is_empty() else UiText.t("vault.failed")
	if save_meta():
		meta.changed.emit()
		return ""
	meta.vault = MetaState.CollectorVault.from_dict(keep, items, meta.vault.per_chance)
	meta.funds = funds
	for inst in got:
		if meta.warehouse.remove(inst.uid) == null and meta.canteen != null and meta.canteen.store != null:
			meta.canteen.store.remove(inst.uid)
	meta.changed.emit()
	return UiText.t("vault.failed")
#endregion


## P05-4：选「换用新词条」（[param take_new]）或「保留原词条」。核验操作号、物品、快照；写失败回到原待选（留旧不退费、不解锁）
func choose_refresh(op: int, take_new: bool, alt := false) -> String:
	if meta == null:
		return UiText.t("refresh.no_pending")
	var inst := AffixRefresh.pending_target(meta)
	var keep := _refresh_snapshot(inst)
	var why := AffixRefresh.choose(meta, op, take_new, items, alt)
	if why != "":
		return why
	if save_meta():
		return ""
	_refresh_restore(inst, keep)
	return UiText.t("refresh.save_failed")


func _refresh_snapshot(inst: ItemInstance) -> Dictionary:
	var holds := {}     # 所有件上的待选保护（冲突时凭据可能在别的件上：写失败要一并恢复）
	for raw in meta.warehouse.items():
		var it := raw as ItemInstance
		if it != null and (it.state.has(AffixRefresh.HOLD_KEY) or it.state.has(AffixRefresh.GUARD_KEY)):
			holds[it.uid] = {"hold": it.state.get(AffixRefresh.HOLD_KEY), "guard": it.state.has(AffixRefresh.GUARD_KEY), "has": it.state.has(AffixRefresh.HOLD_KEY)}
	return {"funds": meta.funds, "dust": meta.dust, "ops": meta.process_ops, "pending": meta.process_pending.duplicate(true),
		"state": inst.state.duplicate(true) if inst != null else {}, "holds": holds, "perks": meta.commissions.perks.duplicate(true)}


func _refresh_restore(inst: ItemInstance, keep: Dictionary) -> void:
	meta.funds = int(keep["funds"])
	meta.dust = int(keep["dust"])
	meta.process_ops = int(keep["ops"])
	meta.process_pending = keep["pending"]
	meta.commissions.perks = keep["perks"]
	if inst != null:
		inst.state = keep["state"]
	var holds: Dictionary = keep.get("holds", {})
	for raw in meta.warehouse.items():
		var it := raw as ItemInstance
		if it == null or it == inst:
			continue
		it.state.erase(AffixRefresh.HOLD_KEY)
		it.state.erase(AffixRefresh.GUARD_KEY)
		if holds.has(it.uid):
			var h: Dictionary = holds[it.uid]
			if bool(h["has"]):
				it.state[AffixRefresh.HOLD_KEY] = h["hold"].duplicate(true) if h["hold"] is Dictionary else h["hold"]
			if bool(h["guard"]):
				it.state[AffixRefresh.GUARD_KEY] = true
	meta.changed.emit()


## P05-5 补空槽（[AffixFill]）：付费给仓库里 [param uid] 末尾随机追加一条，直接生效。[param quote] = 玩家看到的报价指纹（[method AffixFill.plan]）。
## 返回 {why（空 = 已补上并存盘）, roll {id, value, src}, at}。不成什么也没动；已落盘的旧请求再交（双击、读档重交）报「已经做过了」，不重扣不续补。
## 存盘失败：钱、尘、两个计数、这件的词条回到提交前（同一报价再交抽到同一条）
func fill_affix(uid: int, quote: String) -> Dictionary:
	if meta == null:
		return {"why": UiText.t("refresh.no_item")}
	var inst := meta.warehouse.get_item(uid)
	var keep := {"funds": meta.funds, "dust": meta.dust, "ops": meta.process_ops, "fills": meta.fill_ops,
		"state": inst.state.duplicate(true) if inst != null else {}}
	var out := AffixFill.submit(meta, uid, quote, items)
	if String(out["why"]) != "":
		return out
	if save_meta():
		return out
	meta.funds = int(keep["funds"])
	meta.dust = int(keep["dust"])
	meta.process_ops = int(keep["ops"])
	meta.fill_ops = int(keep["fills"])
	inst.state = keep["state"]
	meta.changed.emit()
	return {"why": UiText.t("refresh.save_failed")}

## P05-6 词条转移（[AffixTransfer]）：把仓库里 [param source_uid] 第 [param s] 条换进 [param target_uid] 第 [param t] 位，来源整件消耗。
## [param quote] = 玩家看到的报价指纹（[method AffixTransfer.plan]）。返回 {why（空 = 已转并存盘）, old, new, at}；不成什么也没动。
## 存盘失败：余额、计数、目标状态、来源实物（原页、原位、原朝向）、仓库顺序与置入序号全回原态，不生成替代件
func transfer_affix(target_uid: int, t: int, source_uid: int, s: int, quote: String) -> Dictionary:
	if meta == null:
		return {"why": UiText.t("refresh.no_item")}
	var target := meta.warehouse.get_item(target_uid)
	var source := meta.warehouse.get_item(source_uid)
	var keep := {"funds": meta.funds, "dust": meta.dust, "ops": meta.process_ops, "transfers": meta.transfer_ops,
		"target": target.state.duplicate(true) if target != null else {}, "order": meta.warehouse.order_snapshot(),
		"page": meta.warehouse.page_of(source_uid), "origin": source.origin if source != null else Vector2i.ZERO,
		"rot": source.rotation if source != null else 0}
	var out := AffixTransfer.submit(meta, target_uid, t, source_uid, s, quote, items)
	if String(out["why"]) != "":
		return out
	if save_meta():
		return out
	meta.funds = int(keep["funds"])
	meta.dust = int(keep["dust"])
	meta.process_ops = int(keep["ops"])
	meta.transfer_ops = int(keep["transfers"])
	target.state = keep["target"]
	if not meta.warehouse.has_item(source_uid):
		meta.warehouse.place(source, keep["origin"], int(keep["rot"]), int(keep["page"]))
	meta.warehouse.restore_order(keep["order"])
	meta.changed.emit()
	return {"why": UiText.t("refresh.save_failed")}

## 453：铁匠铺【补箭】—— 补满仓库里的一捆箭（[param uid]）；返回空串 = 补了（存盘），否则是原因
func refill_arrows(uid: int) -> String:
	var why := camp_why("fletch.refill")
	if why != "":
		return why
	why = Fletching.refill(meta, market(), uid)
	if why == "":
		save_meta()
	return why


## 453：全部补满（钱不够那捆起停）；见 [method Fletching.refill_all]
func refill_all_arrows() -> Dictionary:
	if camp_why("fletch.refill") != "":
		return {"count": 0, "spent": 0, "left": 0}
	var out := Fletching.refill_all(meta, market())
	if int(out["count"]) > 0:
		save_meta()
	return out
#endregion


#region NPC-01 三位老相识（[Regulars]）
## 这位现在有没有自己的事可说：教程走完了才有；教程图的店里没有
func regulars_on() -> bool:
	return commissions_visible() and Pace.open(meta, "regulars") and (run == null or not tutorial_chapters().has(run.chapter))


## 听他说这一段
func hear_regular(npc: StringName) -> bool:
	var ok := regulars_on() and Regulars.hear(meta, npc, run if in_run() else null)
	if ok:
		save_meta()
	return ok


## 点【完成】；局外先落盘，局里给的东西再跟着这一局存
func finish_regular(npc: StringName, pick: Variant = null) -> Dictionary:
	if not regulars_on():
		return {"ok": false}
	var out := Regulars.finish(meta, npc, pick, run if in_run() else null)
	if bool(out["ok"]):
		save_meta()
		if in_run():
			save()
	return out


## 见面该说的那句，说一次
func recall_regular(npc: StringName) -> String:
	var said := Regulars.recall(meta, npc, items) if regulars_on() else ""
	if said != "":
		save_meta()
	return said


## 散货摊多摆的那一件要哪一类；下次换货起
func choose_extra_kind(kind: StringName) -> bool:
	if not Regulars.has_perk(meta, NpcDef.SHOPKEEPER) or (kind != &"" and not Market.order_kinds(market()).has(kind)):
		return false
	Regulars.set_extra_kind(meta, kind)
	return save_meta()
#endregion


#region GATE-01 营地门口的来客（[GateCallers]）
## 猫放下的那件，回营地弹一次「获得」（[MetaScreen] 弹完清掉）
var cat_left: ItemDef = null


## 去得了的主图
func caller_maps() -> Array[StringName]:
	var out: Array[StringName] = []
	for c in chapters:
		if c.main_role != &"" and not SideAreas.is_side(c) and not tutorial_chapters().has(c) and main_map_open(c):
			out.append(c.id)
	return out


func caller() -> StringName:
	return GateCallers.who(meta) if commissions_visible() and Pace.open(meta, "callers") and (run == null or run.is_over()) else &""


## 选一项，当场结清、存盘（返回见 [method GateCallers.answer]）
func answer_caller(key: String, uid: int = ItemInstance.NONE) -> Dictionary:
	var out := GateCallers.answer(meta, items, key, uid) if caller() != &"" else {"ok": false}
	if out["ok"]:
		save_meta()
	return out


func guess_twin(side: int) -> Dictionary:
	var out := GateCallers.guess(meta, side) if caller() == GateCallers.TWINS else {}
	if not out.is_empty():
		save_meta()
	return out
#endregion


#region 336：委托（阵营与委托，报告 335 / 336）
## 委托簿露不露：统一教程走完了、不是试玩切片
func commissions_visible() -> bool:
	return meta != null and profile != SliceProfile.SLICE and tutorials_done()


## 出征带进去的委托快照（[CommissionModule]）：接着的那几份、现在第几步、接单时选的。教程章 / 切片不带
func commission_snapshot(chapter: ChapterDef) -> Array:
	var out: Array = []
	if not commissions_visible() or tutorial_chapters().has(chapter):
		return out
	Commissions.active = meta.commissions
	for cid in meta.commissions.taken():
		var d := Commissions.def(cid)
		if d == null or (not d.chapters.is_empty() and chapter != null and not d.chapters.has(chapter.id)):
			continue
		var e := meta.commissions.entry(cid)
		if d.stages.any(func(st: CommissionStage) -> bool: return st.where != CommissionStage.CAMP):
			var row := {"id": String(cid), "stage": int(e.get("stage", 0)), "pick": String(e.get("pick", "")), "done": int(e.get("progress", 0))}     # 336 修：小牌带上之前几局的进度
			var maps := Commissions.maps_done(meta.commissions, d)
			if not maps.is_empty():
				row["maps"] = maps     # COMM-01：打过的图再打不重复记
			out.append(row)
	return out


## COMM-01：开局屏打开时先挑好这张图（委托卡的【前往】写，开局屏读一次就清）
var wanted_chapter: StringName = &""


## COMM-01：这份委托要去的图里最先没开放的那一张，和要先打通的前一张。都开着返回空
func commission_locked(d: CommissionDef) -> Array[ChapterDef]:
	for c in _commission_maps(d):
		if not main_map_open(c):
			for before in chapters:
				if before.main_successor == c.id:
					return [c, before]
	return []


## COMM-01：现在能去做这份委托的那张图：开着、这一步还没在那里办过。没指定图、没有能去的 = null
func commission_map(d: CommissionDef) -> ChapterDef:
	var done := Commissions.maps_done(meta.commissions, d)
	for c in _commission_maps(d):
		if main_map_open(c) and not done.has(String(c.id)):
			return c
	return null


func _commission_maps(d: CommissionDef) -> Array[ChapterDef]:
	var out: Array[ChapterDef] = []
	for id in (d.chapters if d != null else [] as Array[StringName]):
		var c := chapter_of(id)
		if c != null:
			out.append(c)
	var s := Commissions.current_stage(meta.commissions, d.id) if d != null else -1
	if s >= 0 and bool(d.stages[s].params.get("side", false)):     # NOTE-04：去小型区域，哪一处都行
		out.append_array(chapters.filter(SideAreas.is_side))
	return out


## 出征：带进来的委托这一步要发的任务道具（任务信）发进背包，放不下落在地上
func _issue_commission_items(state: RunState) -> void:
	var mod := CommissionModule.of(state)
	if mod == null or items == null:
		return
	for t in mod.tracked:
		var d := Commissions.def(StringName(String(t["id"])))
		var s := int(t["stage"])
		if d == null or s < 0 or s >= d.stages.size() or d.stages[s].item == &"":
			continue
		var def := items.get_def(d.stages[s].item)
		if def == null:
			continue
		var inst := ItemInstance.create(def, 0)
		if state.board.try_add(inst, true):
			continue
		if state.storage != null and state.storage.insert(inst):
			_notes.append(UiText.t("commission.item_on_ground") % Names.of(def))


## 能拿来做配方实验的铁匠配方：学会了、铁匠铺级数够（作者 2026-11-21 选 A：先接单、后凑料，料够不够不影响接）
func commission_picks() -> Array[StringName]:
	var out: Array[StringName] = []
	if meta == null:
		return out
	for r in sorted_smith_recipes():
		if items != null and items.get_def(r.output) != null and Smithy.knows(meta, r) and r.level <= Smithy.level(meta):
			out.append(r.id)
	return out


## 接一份委托（配方实验要给 [param pick]）。返回空串 = 接了（存盘），否则是原因（[constant Commissions.WHY_HIDDEN] 这些）
func take_commission(id: StringName, pick: StringName = &"") -> String:
	var d := Commissions.def(id)
	var picks := commission_picks()
	var why := camp_why("commission.take")     # MOD-07：委托关 = 不接新信
	if why == "":
		why = Commissions.why_not(meta.commissions, d, pick, picks) if commissions_visible() else Commissions.WHY_HIDDEN
	if why == "" and Commissions.take(meta.commissions, d, pick, picks):
		save_meta()
		meta.changed.emit()
	return why


## FACTION-03 回程车：把一张后勤纸条改成运输单（改了存档）
func cart_commission(id: StringName) -> bool:
	if not commissions_visible() or camp_why("commission.take") != "" or not LogisticsDeals.to_cart(meta, id):
		return false
	save_meta()
	return true


## FACTION-03 拼单：下一笔打造用不用
func set_share_order(on: bool) -> void:
	LogisticsDeals.set_share(meta, on)


## RUBBING-01：把刚走过的路拓下来；存不上就退回没拓的样子
func buy_rubbing() -> bool:
	var before := meta.commissions.perks.duplicate(true)
	var funds := meta.funds
	if not MapRubbing.buy(meta):
		return false
	if writable() and not _write_meta():
		meta.commissions.perks = before
		meta.funds = funds
		return false
	return true


## 342 B2：基地设施（`smithy` / `tech` / `market`）开没开。试玩切片、教程没走完、不是新档开始的进度（老档）都开着；
## 其余要办成开它的那份剧情（[member CommissionDef.opens]）
func facility_open(facility: StringName) -> bool:
	if not _facility_base(facility):
		return false
	var snap := camp_snapshot()
	if facility == &"smithy" and not Mod05CampKeys.on(snap, Mod05CampKeys.SMITHY):
		return Mod05CampKeys.on(snap, Mod05CampKeys.FLETCHING)     # MOD-07：锻造关、补箭开 = 只看补箭；都关不留空入口
	for row in Mod05CampKeys.KEYS:
		if row["facility"] == String(facility) and Mod05CampRules.CLOSES.has(row["key"]) and not Mod05CampKeys.on(snap, row["key"]):
			return false
	return true


## 原资格（不看营地开关）
func _facility_base(facility: StringName) -> bool:
	if Commissions.FEATURES.has(facility):     # 342 B3：材料倾向、种地 —— 老档也要办成才开，切片没有
		return meta != null and commissions_visible() and meta.commissions.grants.has(String(facility))
	if meta == null or profile == SliceProfile.SLICE or not tutorials_done() or not meta.commissions.gated:
		return true
	return meta.commissions.grants.has(String(facility))


## USE-01：一种道具在营地里哪里用得到（悬浮窗的图标行、展开的那一列）；没有局外 = null
func item_uses() -> ItemUses:
	if meta == null or items == null:
		return null
	var on := commissions_visible()
	return ItemUses.new(meta, tech_defs, smith_recipes, items, {"smithy": facility_open(Smithy.ID), "tech": facility_open(&"tech"),
		"canteen": canteen_open(), "alchemy": alchemy_open(), "commissions": on})


## 377：这份存档有没有信仰（万神院到了营地；试玩切片没有）。测试直接建、没走过迁移的老式局外照旧有
func faith_open() -> bool:
	if meta == null or profile == SliceProfile.SLICE:
		return false
	return Pantheon.arrived(meta) or (not meta.commissions.gated and meta.flag(Pantheon.MIGRATED) == 0)


## 377：万神院在不在营地（后勤里那一页列不列）
func pantheon_listed() -> bool:
	return profile != SliceProfile.SLICE and Pantheon.arrived(meta)


## P07-L1-06（裁定 B）：这一档另外认定就绪的神，显式传给 [Pantheon] 的就绪、拜访、选择、出发与局内可改信范围。
## 现在只有狩猎：狩猎没有专属牌（[method Pantheon.temple_ready] 原规则不认），实战靠原拆解能力 + 普通选牌附「分标」。
## 定义缺失、牌表显式关掉（`closed_gods`）都不给；候选开关开着才给新的；开关关着只给本档已确认、还没结清的狩猎拜访（续本次，不开新的）
func faith_ready() -> Array[StringName]:
	var out: Array[StringName] = []
	if meta == null or not faith_defs.has(P07HuntRun.HUNT) or LevelRules.load_rules().closed_gods.has(P07HuntRun.HUNT):
		return out
	if (settings != null and settings.p07_faith_runs) or meta.visiting == P07HuntRun.HUNT:
		out.append(P07HuntRun.HUNT)
	return out


## 以下几个是 [Pantheon] 带本档资格的读法（界面与执行都用它们，切档 / 关开关后自然重核）
func temple_ready(faith_id: StringName) -> bool:
	return Pantheon.temple_ready(faith_id, faith_ready())


func god_open(faith_id: StringName) -> bool:
	return Pantheon.god_open(meta, faith_id, faith_ready())


func faith_choice() -> StringName:
	return Pantheon.choice(meta, faith_ready())


func can_visit(faith_id: StringName) -> bool:
	return meta != null and Pantheon.can_unlock(meta, faith_id, faith_ready())


func can_visit_any() -> bool:
	return meta != null and Pantheon.can_unlock_any(meta, faith_ready())


## 【确认拜访】（执行时按当前档重核）
func visit_god(faith_id: StringName) -> bool:
	return meta != null and Pantheon.visit(meta, faith_id, faith_ready())


## P07-L1-06：本档有一趟已确认的狩猎拜访，但现在奉不了（定义缺了 / 显式关了）：不让出发（拜访与占用的机会照留，恢复后接着走）
func visit_blocked() -> bool:
	return meta != null and meta.visiting == P07HuntRun.HUNT and Pantheon.arrived(meta) and not god_open(meta.visiting)


## 377：在万神院选下一局奉谁（空 = 以人为本）。返回选没选上（选上就存）
func choose_god(faith_id: StringName) -> bool:
	if not pantheon_listed() or not Pantheon.choose(meta, faith_id, faith_ready()):
		return false
	P07FaithlessRun.note_choice(meta, faith_id)     # P07-L1-04：记下这次是不是明确选了无信者
	save_meta()
	return true


## 342 B3：刚结算的这一局算不算「有实际探索的正式出征」：委托簿露着、不是教程章、真走出了起点
## P06-4 r2：当前点上的遗失包裹能不能开（空串 = 能；[constant P06ParcelTrip.WHY_NONE] 等）
func parcel_open_why() -> String:
	return P06ParcelTrip.open_why(run, meta)


## P06-4 r2：当前点上要不要露出「开启遗失包裹」（到过落点、还没开）
func parcel_visible() -> bool:
	return P06ParcelTrip.visible_here(run, meta)


## P06-4 r2：地图协会的追索线索（只读；见 [method P06ParcelTrip.clue]）。切片 / 教程这一趟本来就没有包裹
func parcel_clue() -> Dictionary:
	return P06ParcelTrip.clue(run, meta)


## P06-4 r2：当前点上有开过的、还没拿完的本局容器
func parcel_box_here() -> bool:
	return P06ParcelTrip.box_here(run)


## P06-4 r2：弹窗那一刻的请求身份（界面保存原样，确认 / 重访时交回；不在确认时按现状重造）
func parcel_request(kind: String = P06ParcelOpen.CONFIRM) -> Dictionary:
	return P06ParcelTrip.request(run, kind, settings.save_slot if settings != null else 0)


## P06-4 r2（4B 接线）：玩家此刻站的点能不能接一个操作。确认框本身不算；战斗、等着选的事件、转场队列、
## 别的屏开着都不行。满包、普通搜索用完不影响
func parcel_operable() -> bool:
	if run == null or run.is_over() or run.phase != RunState.Phase.ON_MAP or screen != Screen.MAP or not _queue.is_empty():
		return false
	var here := run.current_node()
	return P06ParcelTrip.explored(run, here) and run.events.pending_event() == null and run.events.pending_battle.is_empty()


## 最近一次交给 4B 的判定（测试与交接样例看；不存档）
var last_parcel_decision: Dictionary = {}


## P06-4 r2 + 4B：带着原请求交判定。先核存档槽，再交 [method P06ParcelOpen.decide]；空 [param req] = 此刻现取（只给直接调用的测试 / 工具）
func _parcel_decide(req: Dictionary, kind: String) -> Dictionary:
	if req.is_empty():
		req = parcel_request(kind)
	if req.is_empty() or settings == null or int(req.get(P06ParcelTrip.SLOT, -1)) != settings.save_slot:
		last_parcel_decision = {"reason": "slot", "action": P06ParcelOpen.REJECT}
		return last_parcel_decision
	last_parcel_decision = P06ParcelTrip.decide(run, meta, parcel_map(), req, parcel_operable())
	return last_parcel_decision


## P06-4 r2：确认开启（[param req] = 弹窗时记下的原请求）。4B 判 OPEN 才由这里提交：先在只读下装箱、逐件核对，
## 全部装下才取走局外那一包、本局容器装好、记已开 + 凭据；先写局内档再写局外档，任一步写不进整笔退回
## （包还在局外、没有容器、不露内容）。4B 判 RESTORE（这一趟已开过）给看原容器，不再注入。返回空串 = 开了 / 给看了；
## 否则 [constant P06ParcelTrip.WHY_SAVE_FAILED]（已退回）/ [constant P06ParcelTrip.WHY_HELD]（待核）/ [constant P06ParcelTrip.WHY_STALE]（旧请求）等
func open_parcel(req: Dictionary = {}) -> String:
	if run == null or run.parcel_trip.is_empty():
		return P06ParcelTrip.WHY_NONE
	if bool(run.parcel_trip.get(P06ParcelTrip.HELD, false)):
		return P06ParcelTrip.WHY_HELD     # 这一趟读档时对不上：暂缓，不交判定
	var got := _parcel_decide(req, P06ParcelOpen.CONFIRM)
	match String(got["action"]):
		P06ParcelOpen.RESTORE:
			_go(Screen.LOOT, {"container": run.parcel_box})     # 已开过：同一个容器，不注入
			return ""
		P06ParcelOpen.HOLD:
			return P06ParcelTrip.WHY_UNREADABLE if String(got["reason"]) == P06ParcelOpen.BAD_ITEMS else P06ParcelTrip.WHY_HELD
		P06ParcelOpen.OPEN:
			return _commit_parcel(got["plan"])
	return P06ParcelTrip.WHY_STALE


func _commit_parcel(plan: Dictionary) -> String:
	var trip := run.parcel_trip
	var map_id := StringName(String(plan[P06ParcelOpen.MAP]))
	var parcel := P06MapParcels.of(meta, map_id)     # 先只读：装好、核对完才取走（QA-Recovery-Identity）
	if String(parcel.get("event", "")) != String(plan[P06ParcelOpen.EVENT]) or P06ParcelTrip.keys_of(parcel) != (plan["keys"] as Array):
		return P06ParcelTrip.WHY_STALE
	if P06ParcelTrip.contents_why(parcel, items) != "":
		return P06ParcelTrip.WHY_UNREADABLE
	var src := P06MapParcels.instances(parcel, items)
	if src.size() != (parcel.get("items", []) as Array).size():
		return P06ParcelTrip.WHY_UNREADABLE     # 有读不出的条目：不开，原样留着
	var fresh: Array[ItemInstance] = []
	for inst in src:
		var made := ItemInstance.create(inst.def, 0)     # 这一局的编号
		made.state = inst.state.duplicate(true)
		if made.state.has("bundle_members"):     # CHK-1225-159：旧包裹里还打着捆的，成员也换成这一局的编号
			made.state["bundle_members"] = (made.state["bundle_members"] as Array).map(func(_u: Variant) -> int: return ItemInstance.create(inst.def, 0).uid)
		fresh.append(made)
	var width := run.node_rules.search.haul_board.x if run.node_rules != null and run.node_rules.search != null else 6
	var box := P06ParcelTrip.box_of(fresh, width)
	if box == null or P06ParcelTrip.box_count(box) != P06MapParcels.count_of(parcel):
		return P06ParcelTrip.WHY_BOX     # 装不下全部：不开，原样留着
	P06MapParcels.take(meta, map_id, String(plan[P06ParcelOpen.EVENT]))
	run.parcel_box = box
	trip[P06ParcelTrip.OPENED] = true
	trip[P06ParcelTrip.BOX] = String(plan["receipt"][P06ParcelOpen.CONTAINER])     # 凭据：本局容器编号
	var uids: Array = []
	for inst in fresh:
		uids.append(inst.uid)     # 第 i 条装成了容器里哪一件（和 keys 同序；检验线 QA-Recovery-Identity 7ff68a294）
	trip[P06ParcelTrip.TX] = {"keys": P06ParcelTrip.keys_of(parcel), "count": P06ParcelTrip.box_count(box), "uids": uids}     # 核对依据，和局内档一起写
	for inst in box.items():
		run.record_source(inst, "parcel")
	var run_ok := save()
	if not run_ok or not save_meta():
		trip[P06ParcelTrip.OPENED] = false     # 整笔退回
		trip.erase(P06ParcelTrip.TX)
		trip.erase(P06ParcelTrip.BOX)
		run.parcel_box = null
		for inst in box.items():
			run.item_sources.erase(str((inst as ItemInstance).uid))
		meta.map_parcels[String(map_id)] = parcel
		if run_ok:
			save()     # 局内档退回开启前
		return P06ParcelTrip.WHY_SAVE_FAILED
	_go(Screen.LOOT, {"container": box})
	return ""


## P06-4 r2：回到开过的本局容器（[param req] = 弹窗时记下的原请求；站在那个点上、4B 判 RESTORE 才给看）
func open_parcel_box(req: Dictionary = {}) -> bool:
	if run == null or run.parcel_trip.is_empty() or bool(run.parcel_trip.get(P06ParcelTrip.HELD, false)) or not _parcel_restore(req):     # 待核：不交出容器
		return false     # 4B 判 RESTORE 才给看（凭据、容器、当点都对得上；取空了的容器也还是它）
	_go(Screen.LOOT, {"container": run.parcel_box})
	return true


## 重访原容器前交 4B 核对（凭据、容器、当点）；只有 RESTORE 才算
func _parcel_restore(req: Dictionary = {}) -> bool:
	return String(_parcel_decide(req, P06ParcelOpen.VIEW)["action"]) == P06ParcelOpen.RESTORE


## P06-3 r2：这一局算哪张正式地图的包裹（教程、试玩切片返回 &""）
func parcel_map() -> StringName:
	return P06MapParcels.map_of(run.chapter if run != null else null, tutorial_chapters())


func formal_run() -> bool:
	return commissions_visible() and run != null and result != null and not tutorial_chapters().has(run.chapter) and result.steps > 0


## 342 B3：苗圃播种一株（后勤「苗圃」页；[param at] 没给 = 第一个摆得下的地方）。返回原因（空 = 种上了，存档）
func sow_crop(plot: int, crop: StringName, at: Vector2i = Vector2i(-1, -1), rot: int = 0) -> String:
	if not facility_open(&"nursery"):
		return Nursery.WHY_UNKNOWN
	if camp_why("nursery.sow") != "":
		return camp_why("nursery.sow")     # MOD-07：苗圃停用只读
	var before := SecondNotes.before_sow(meta.nursery, plot)
	var why := Nursery.sow(meta, plot, crop, items, at, rot)
	if why == "":
		if camp_on(Mod05CampKeys.COMMISSIONS):
			SecondNotes.sown(meta, plot, before, crop, items)     # NOTE-02：换季
		_credit_nursery(&"nursery_plant", crop)
		save_meta()
	return why


## 一键播种：这一种在这一片种到摆不下、没种苗或付不起为止，只存一次档。返回种了几株
func sow_fill(plot: int, crop: StringName) -> int:
	if not facility_open(&"nursery") or camp_why("nursery.sow") != "" or meta.nursery.field(plot) == null:
		return 0
	var before := SecondNotes.before_sow(meta.nursery, plot)
	var n := 0
	while Nursery.sow(meta, plot, crop, items) == "":
		n += 1
		if n == 1 and camp_on(Mod05CampKeys.COMMISSIONS):
			SecondNotes.sown(meta, plot, before, crop, items)     # NOTE-02：换季
		_credit_nursery(&"nursery_plant", crop)
	if n > 0:
		save_meta()
	return n


## 作者 11-28：拖进苗圃地里的【可播种】种苗就地种下（[method Nursery.plant_dropped]）。返回种下了几株（种了存档）
func plant_dropped() -> int:
	if meta == null or not facility_open(&"nursery") or camp_why("nursery.sow") != "":
		return 0
	var n := meta.nursery
	var before := range(n.fields.size()).map(func(i: int) -> Array[StringName]: return SecondNotes.before_sow(n, i))
	var grown: Array = n.growth.keys()
	var crops := Nursery.plant_dropped(meta)
	if camp_on(Mod05CampKeys.COMMISSIONS):
		for i in n.fields.size():
			for it in n.plants(i):
				if not grown.has(it.uid):
					SecondNotes.sown(meta, i, before[i], n.crop_of(it.uid), items)     # NOTE-02：换季
	for c in crops:
		_credit_nursery(&"nursery_plant", c)
	if not crops.is_empty():
		save_meta()
	return crops.size()


## 342 B3：苗圃收获：全进仓库才收。返回 [method Nursery.harvest] 的结果（收了存档）
func harvest_crop(plot: int, compost: Dictionary = {}) -> Dictionary:
	if not facility_open(&"nursery"):
		return {"why": Nursery.WHY_UNKNOWN, "crop": "", "items": 0}
	if camp_why("nursery.harvest") != "":
		return {"why": camp_why("nursery.harvest"), "crop": "", "items": 0}
	var got := Nursery.harvest(meta, plot, items, compost)
	if String(got["why"]) == "":
		for c in got["crops"]:
			_credit_nursery(&"nursery_harvest", StringName(String(c)))
		meta.yard.harvests += 1     # YARD-01
		save_meta()
	return got


## FACTION-03：苗圃的留种、催熟、轮作（[NurseryPerks]）。做了就存档
func nursery_perk(act: StringName, plot: int = -1) -> bool:
	if meta == null or not facility_open(&"nursery") or camp_why("nursery.sow") != "":
		return false
	var ok := false
	match act:
		&"keep": ok = NurseryPerks.toggle_keep(meta, plot)
		&"release": ok = NurseryPerks.release_seed(meta, items)
		&"hasten": ok = NurseryPerks.hasten(meta, plot)
		&"rotate": ok = NurseryPerks.toggle_rotate(meta, plot)
		&"swap":
			ok = NurseryPerks.rotate_plot(meta.nursery) == plot
			if ok:
				NurseryPerks.set_swap(meta, not NurseryPerks.swap_on(meta.nursery))
	if ok:
		save_meta()
	return ok


## FIELD-01：田里的摆件（[FieldGear]）—— 买、摆、收，做了就存档；存不上全退回去。返回原因（空 = 成了）
func field_gear(act: StringName, id: StringName, plot: int, uid: int = 0, at: Vector2i = Vector2i(-1, -1), rot: int = 0) -> String:
	if meta == null or not facility_open(&"nursery"):
		return FieldGear.WHY_LOCKED
	if camp_why("nursery.sow") != "":
		return camp_why("nursery.sow")
	var keep := meta.nursery.to_dict()
	var funds := meta.funds
	var why := FieldGear.WHY_NONE
	match act:
		&"buy": why = FieldGear.buy(meta, id)
		&"put": why = FieldGear.put(meta, plot, id, at, rot)
		&"stow": why = FieldGear.stow(meta, uid)
	if why == "" and not save_meta():
		meta.nursery = Nursery.from_dict(keep, items)
		meta.funds = funds
		meta.changed.emit()
		return FieldGear.WHY_SAVE
	return why


## Q15 只在副本上收种。写成前不发布容器信号，失败时不碰原档或已绑定的棋盘。
func harvest_replant(plot: int, expected: Dictionary, compost: Dictionary = {}) -> Dictionary:
	if not writable():
		return {"why": "readonly"}
	if meta == null or not facility_open(&"nursery") or meta.nursery.field(plot) == null:
		return {"why": Nursery.WHY_UNKNOWN}
	var draft := MetaState.new(meta.rules)
	draft._next_uid = meta._next_uid
	draft.commissions = CommissionBook.from_dict(meta.commissions.to_dict().duplicate(true))
	draft.commissions.entries = meta.commissions.entries.duplicate(true)
	draft.commissions.receipts = meta.commissions.receipts.duplicate(true)
	draft.nursery.fields = meta.nursery.fields.duplicate()
	draft.nursery.fields[plot] = meta.nursery.field(plot).layout_copy()
	draft.nursery.growth = meta.nursery.growth.duplicate(true)
	draft.nursery.seq = meta.nursery.seq
	draft.nursery.last_run = meta.nursery.last_run
	draft.nursery.perks = meta.nursery.perks.duplicate(true)
	draft.nursery.gear = meta.nursery.gear.duplicate(true)
	draft.nursery.shed = meta.nursery.shed.duplicate(true)
	draft.warehouse.pages.clear()
	for page in meta.warehouse.pages:
		draft.warehouse.pages.append(page.layout_copy())
	draft.canteen.store = meta.canteen.store.layout_copy()
	draft.funds = meta.funds
	var got := Nursery.apply_replant(draft, plot, items, expected, compost)
	if got["why"] != "":
		return got
	# 与普通收获一次、再依次播种的流水号相同。
	draft.nursery.seq = meta.nursery.seq + 1
	for crop in got["crops"]:
		_credit_nursery(&"nursery_harvest", StringName(crop), draft)
	for row in expected["rows"]:
		draft.nursery.seq += 1
		_credit_nursery(&"nursery_plant", row["crop"], draft)
	# 同一批只写一次，序列化时保留其他局外状态和原容器设置。
	var pages := meta.warehouse.pages
	var store := meta.canteen.store
	var nursery := meta.nursery
	var book := meta.commissions
	var next_uid := meta._next_uid
	var funds := meta.funds
	meta.funds = draft.funds
	meta.warehouse.pages = draft.warehouse.pages
	meta.canteen.store = draft.canteen.store
	meta.nursery = draft.nursery
	meta.commissions = draft.commissions
	meta._next_uid = draft._next_uid
	var saved := save_meta()
	meta.warehouse.pages = pages
	meta.canteen.store = store
	meta.nursery = nursery
	meta.commissions = book
	if not saved:
		meta._next_uid = next_uid
		meta.funds = funds
		return {"why": "save"}
	book.entries = draft.commissions.entries
	book.receipts = draft.commissions.receipts
	nursery.growth = draft.nursery.growth
	nursery.seq = draft.nursery.seq
	nursery.perks = draft.nursery.perks
	nursery.gear = draft.nursery.gear
	var targets := pages.duplicate()
	targets.append_array([store, nursery.field(plot)])
	var sources := draft.warehouse.pages.duplicate()
	sources.append_array([draft.canteen.store, draft.nursery.field(plot)])
	for k in targets.size():
		Nursery.publish_grid(targets[k], sources[k])
	for grid in targets:
		grid.touch()
	meta.changed.emit()
	return got


## 342 B3：苗圃里种了 / 收了一畦 —— 正停在这一步的剧情记一次（流水号去重）
func _credit_nursery(goal: StringName, crop: StringName, draft: MetaState = null) -> void:
	_credit_camp(goal, "nursery:%d" % (draft if draft != null else meta).nursery.seq, crop, draft)


## 营地里做的一步：带着的 [param goal] 各记一次（`params.crop` 写了哪种就只认 [param crop] 是那种）
func _credit_camp(goal: StringName, key: String, crop: StringName = &"", draft: MetaState = null) -> void:
	if not camp_on(Mod05CampKeys.COMMISSIONS):
		return     # MOD-07：委托关了不写播种 / 收获的旁路进度
	var target := draft if draft != null else meta
	for cid in target.commissions.taken():
		var d := Commissions.def(cid)
		var s := Commissions.current_stage(target.commissions, cid)
		if d == null or s < 0 or s >= d.stages.size() or d.stages[s].goal != goal:
			continue
		var want := String(d.stages[s].params.get("crop", ""))
		if want != "" and want != String(crop):
			continue
		Commissions.credit(target, d, s, key, items)
	if draft == null:
		sync_commissions()


## 355：苗圃按垦户社的声望节点补地（只加不减）。返回动没动（动了存档）
func sync_nursery() -> bool:
	if meta == null or not facility_open(&"nursery"):
		return false
	if not meta.nursery.fit(Nursery.plots_for(meta.commissions)):
		return false
	save_meta()
	return true


## 342 B3：苗圃里有熟了的（后勤页签挂「可收获」）
func nursery_ripe() -> bool:
	return facility_open(&"nursery") and meta.nursery.ripe_count() > 0


## 354：炼金开了没有（魔法师协会 50 声望的剧情《万物可分》办成）
func alchemy_open() -> bool:
	return facility_open(Alchemy.ID)


## 354：后勤列不列「炼金」键：委托簿露着，且协会到了开炼金那份剧情要的声望（或已经开了）
func alchemy_listed() -> bool:
	if not commissions_visible():
		return false
	if alchemy_open():
		return true
	var d := Commissions.opener_of(Alchemy.ID)
	return d != null and meta.commissions.rep_of(d.faction) >= Commissions.required_rep(d)


## 354：这几件丢进炼金台会得多少尘（[method Alchemy.preview]）
func alchemy_preview(uids: Array) -> Dictionary:
	if camp_why("alchemy.preview") != "":
		return {"count": 0, "dust": 0}
	return Alchemy.preview(meta, uids, sell_ratio(), null, items)


## 354：分解（后勤「炼金」页）。返回 {"count", "dust"}（分了存档；没开 = 什么也不动）
func dissolve_items(uids: Array) -> Dictionary:
	if not alchemy_open() or camp_why("alchemy.dissolve") != "":
		return {"count": 0, "dust": 0}
	var got := Alchemy.dissolve(meta, uids, null, items)
	if int(got["count"]) > 0:
		save_meta()
	return got


## 炼金「转换」（[Transmute]）：和炼化同一个开关。返回换来的几件（空 = 没做），做了就存档
func transmute_items(uids: Array) -> Array[ItemInstance]:
	if not alchemy_open() or camp_why("alchemy.dissolve") != "":
		return []
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var got := Transmute.run(meta, uids, items, rng)
	if not got.is_empty():
		save_meta()
	return got


## 355：灰灯食堂开了没有（灰灯 25 声望、办成《开伙》）
func canteen_open() -> bool:
	return facility_open(Canteen.ID)


## 355：后勤列不列「食堂」键：委托簿露着、灰灯到了开食堂那份剧情要的声望（或已经开了），和炼金一样。没办《开伙》点进去是说明板
func canteen_listed() -> bool:
	if not commissions_visible():
		return false
	if canteen_open():
		return true
	var d := Commissions.opener_of(Canteen.ID)
	return d != null and meta.commissions.rep_of(d.faction) >= Commissions.required_rep(d)


## 355：食堂开着时，锅和食材仓库按灰灯的声望节点调大小；旧档里已有的食材（薄荷叶束、蜂蜜罐）从主仓库搬进食材仓库一次。
## 返回动没动（动了存档）
func sync_canteen() -> bool:
	if meta == null or not canteen_open():
		return false
	var c := meta.canteen
	var touched := false
	var old_store := c.store
	var old_pot := c.pot
	for inst in c.fit(Canteen.sizes(meta)):
		if not meta.warehouse.try_add(inst, true):
			meta.reward_pending.append(inst)     # 不丢：进待入库
	touched = c.store != old_store or c.pot != old_pot
	if not c.moved_legacy:
		c.moved_legacy = true
		touched = true
		for inst in meta.warehouse.items():
			var it := inst as ItemInstance
			if Canteen.is_ingredient(it.def) and not it.is_locked_by_player() and c.store.can_admit(it.def):
				var at := it.origin
				var page := meta.warehouse.page_of(it.uid)
				var rot := it.rotation
				meta.warehouse.remove(it.uid)
				if not c.store.try_add(it, true):     # 食材仓库满了：放回原处
					if not meta.warehouse.place(it, at, rot, maxi(0, page)) and not meta.warehouse.try_add(it, true):
						meta.reward_pending.append(it)
	if touched:
		save_meta()
		meta.changed.emit()
	return touched


## 355：锅里现在这一锅的汇总（[method Canteen.meal_of]）
func canteen_meal() -> Dictionary:
	return plate_meal(meta.canteen.current_meal()) if meta != null else {}


## 355：提示窗、食堂页按谁算终值：上回出征的那位，没有就名单第一位
func canteen_viewer() -> CharacterDef:
	var ch := character_of(meta.last_character) if meta != null and meta.last_character != &"" else null
	if ch == null and not characters.is_empty():
		ch = characters[0] as CharacterDef
	return ch


## 355 第二批：收藏菜单的四个动作（食堂页、开局屏第四页共用），动了就存档
## 收藏锅里这一锅：成了返回第几份，满了 / 锅空 = -1
func canteen_save_menu(p_name: String = "") -> int:
	if not canteen_open():
		return -1
	var i := meta.canteen.save_menu(p_name)
	if i >= 0:
		save_meta()
	return i


## 一键重做第 [param i] 份：返回缺料的那几格
func canteen_load_menu(i: int) -> Array[Dictionary]:
	var gaps: Array[Dictionary] = []
	if not canteen_open() or i < 0 or i >= meta.canteen.menus.size() or meta.canteen.eaten:     # 383：吃过了不能换
		return gaps
	gaps = meta.canteen.load_menu(i)
	save_meta()
	return gaps


## AGAIN-01：锅照上一趟吃的那样摆，缺的空着
func canteen_again() -> bool:
	if not AgainDesk.open(self, SameAgain.POT):
		return false
	meta.canteen.load_cells(AgainDesk.cells(self, SameAgain.POT))
	save_meta()
	return true


## 383：食堂页的【开饭】：这一锅算吃下了，留到下一次出征
func canteen_eat() -> bool:
	if not canteen_open() or not meta.canteen.eat():
		return false
	save_meta()
	return true


## POT-01：锅具（[Cookware]）—— 买、摆、收，做了就存档；存不上全退回去。返回原因（空 = 成了）
func cookware(act: StringName, id: StringName, uid: int = 0) -> String:
	if not canteen_open() or camp_why("canteen.edit") != "":
		return Cookware.WHY_LOCKED
	var c := meta.canteen
	var funds := meta.funds
	var keep := c.wares.duplicate()
	var spots := {}     # 摆着的锅具 → 原来在哪
	for it in c.wares:
		if c.pot.has_item(it.uid):
			spots[it.uid] = [it.origin, it.rotation, it.placed_seq]
	var seq := c.pot.place_seq
	var why := Cookware.WHY_NONE
	match act:
		&"buy": why = Cookware.buy(meta, id)
		&"put": why = Cookware.put(c, id)
		&"stow": why = Cookware.stow(c, uid)
	if why == "" and not save_meta():
		meta.funds = funds
		for it in c.wares:
			if c.pot.has_item(it.uid) and not spots.has(it.uid):
				c.pot.remove(it.uid)
			elif spots.has(it.uid) and not c.pot.has_item(it.uid):
				c.pot.place(it, spots[it.uid][0], spots[it.uid][1])
				it.placed_seq = spots[it.uid][2]
		c.pot.place_seq = seq
		c.wares.assign(keep)
		meta.changed.emit()
		return Cookware.WHY_SAVE
	return why


func brew_open() -> bool:
	return Pace.open(meta, "brewing")


## BREW-01：酿桶（[BrewBarrel]）——【放进】(uid)、【拿出】(uid)、照方子摆（种类）、封、开。做了就存档，存不上整份退回去。
## 返回 {"why": 原因（空 = 成了）, "got": 开出来的那几瓶 [method BrewBarrel.yields]}
func brew(act: StringName, arg: Variant = null) -> Dictionary:
	if not canteen_open() or not brew_open() or camp_why("canteen.edit") != "":
		return {"why": BrewBarrel.WHY_LOCKED, "got": {}}
	var b := meta.canteen.barrel
	var before := b.snapshot(meta)
	var kept := meta.same.duplicate(true)
	var why := BrewBarrel.WHY_EMPTY
	var got := {}
	match act:
		&"put": why = b.put(meta, int(arg))
		&"take": why = b.take(meta, int(arg))
		&"relay": why = b.relay(meta, StringName(String(arg)))
		&"again": why = b.lay_out(meta, AgainDesk.cells(self, SameAgain.BREW)) if AgainDesk.open(self, SameAgain.BREW) else BrewBarrel.WHY_SHORT
		&"seal":
			why = b.seal(meta)
			if why == "":
				SameAgain.note_brew(meta.same, b.layout())     # AGAIN-01
		&"open":
			got = b.open(meta)
			if not got.is_empty():
				why = ""
				_hand_out_brew(got)
	if why == "" and not save_meta():
		b.restore(meta, before)
		meta.same = kept
		why = BrewBarrel.WHY_SAVE
		got = {}
	if BrewBarrel.is_good(got):
		_credit_camp(&"brew_open", "brew:%d" % BrewBarrel.now(meta))     # NOTE-04
		save_meta()
	meta.changed.emit()
	return {"why": why, "got": got}


func _hand_out_brew(got: Dictionary) -> void:
	var def := items.get_def(got["id"])
	for k in int(got["count"]):
		var inst := ItemInstance.create(def, 0)
		inst.uid = meta.allocate_uid()
		if not meta.stash_item(inst):
			meta.reward_pending.append(inst)
	if got["id"] != BrewBarrel.EARLY:
		meta.light_codex(def)


## FACTION-04：锅里这一锅存进公灶。成了就存档
func shelf_put() -> bool:
	if not canteen_open() or not HearthShelf.put(meta):
		return false
	save_meta()
	return true


## 383（作者 2026-11-23）：出征第一屏食物横条进来时是哪一种（[method Canteen.plan]）
func canteen_plan() -> Dictionary:
	if not canteen_open():
		return {"state": Canteen.PLAN_EMPTY, "name": "", "cells": [], "meal": {}, "gaps": 0}
	return meta.canteen.plan()


## 383：出征第一屏里应用第 [param i] 份配方（不动锅，出发那一刻才摆、才吃）
func canteen_plan_menu(i: int) -> Dictionary:
	return meta.canteen.plan_menu(i) if canteen_open() else {}


## 383：这一局吃什么，由开局屏在 [method begin] 之前设，开完局回到 [constant MEAL_POT]：
## [constant MEAL_POT] = 锅里摆着的这一锅（老路、测试、开过饭、在横条里确认了）；[constant MEAL_NONE] = 不吃（锅原样留着）；
## [constant MEAL_CELLS] = 出发那一刻从食材仓库照 [member meal_cells] 摆一锅再吃（自动复用、在横条里应用了配方），缺的那几格跳过
const MEAL_POT := &"pot"
const MEAL_NONE := &"none"
const MEAL_CELLS := &"cells"
var meal_mode: StringName = MEAL_POT
var meal_cells: Array = []
## 照哪份配方摆的（配方名；空 = 自由组合），出发时记成「上一局」
var meal_menu := ""


#region 摆法册（BOOK-01）
func book_open() -> bool:
	return meta != null and MetaState.LayoutBook.unlocked(meta)


## 记下 [param board] 现在的摆法，返回第几页；满了、空的、存不上 = -1
func book_add(board: GridInventory, who: CharacterDef) -> int:
	var at := [-1]
	var ok := _book_step(func() -> bool:
		at[0] = meta.layout_book.add(board, Names.of(who) if who != null else "")
		return at[0] >= 0)
	return at[0] if ok else -1


func book_rename(i: int, text: String) -> bool:
	return _book_step(func() -> bool: return meta.layout_book.rename(i, text))


func book_remove(i: int) -> bool:
	return _book_step(func() -> bool: return meta.layout_book.remove(i))


## 做不成、存不上：册子照旧
func _book_step(step: Callable) -> bool:
	if not book_open():
		return false
	var keep: Dictionary = meta.layout_book.to_dict()
	if step.call() and save_meta():
		return true
	meta.layout_book = MetaState.LayoutBook.from_dict(keep)
	return false


## 打赢首领：开战那一刻的摆法记成「上次赢的」
func _book_won(state: RunState) -> void:
	if book_open() and not state.events.core_rows.is_empty():
		meta.layout_book.note_won(state.events.core_rows)
		save_meta()
#endregion


func canteen_rename_menu(i: int, p_name: String) -> bool:
	if not canteen_open() or not meta.canteen.rename_menu(i, p_name):
		return false
	save_meta()
	return true


func canteen_delete_menu(i: int) -> bool:
	if not canteen_open() or not meta.canteen.delete_menu(i):
		return false
	save_meta()
	return true


## 355：出征带进去的那一锅：食堂开着、不是教程章、锅里有东西。空 = 不吃
func meal_snapshot(chapter: ChapterDef) -> Dictionary:
	if not canteen_open() or tutorial_chapters().has(chapter) or not camp_on(Mod05CampKeys.CANTEEN_EAT):
		return {}
	var meal := {}
	match meal_mode:
		MEAL_NONE:
			return {}
		MEAL_CELLS:
			meal = Canteen.covered_meal(meta.canteen.coverage(meal_cells))
		_:
			meal = meta.canteen.current_meal()
	return plate_meal(meal) if int(meal.get("count", 0)) > 0 else {}


## RELIC-01【宴会上的大盘】：出发前吃的那顿多撑几步
func plate_meal(meal: Dictionary) -> Dictionary:
	if meta == null or not Relics.has(meta, Relics.PLATE) or int(meal.get("count", 0)) <= 0:
		return meal
	var out := meal.duplicate(true)
	out["satiety"] = int(meal.get("satiety", 0)) + Relics.MEAL_MORE
	return out


## RELIC-01：旧物桌上放一块、拿一块（[Relics]），成了就存档
func relic_put(relic: StringName, i: int, at: Vector2i, rot: int) -> bool:
	return Relics.put(meta, relic, i, at, rot) and save_meta()


## BOARD-SAME-01：旧物桌照 [param table]（[method Relics.on_table]）摆回去
func relic_lay(relic: StringName, table: Dictionary) -> bool:
	return Relics.lay(meta, relic, table) and save_meta()


func relic_lift(relic: StringName, i: int) -> bool:
	return Relics.lift(meta, relic, i) and save_meta()


## RELIC-01【画错的地图】：出发前看清一个点
func relic_peek(key: String, node: int) -> bool:
	return Relics.peek(meta, key, node) and save_meta()


## 342 B3：材料倾向开了没有（办成地图协会的《把路画回来》）。456：开了 = 资源点上自己选搜哪一种
func bias_open() -> bool:
	return facility_open(&"bias")


## 342 B2：够格的剧情自动接上（进基地时调）。接上了存档
func sync_commissions() -> Array[StringName]:
	if not commissions_visible():
		return [] as Array[StringName]
	Commissions.active = meta.commissions
	var got: Array[StringName] = []
	var posted := 0
	var late := Commissions.arrive_late(meta.commissions, meta.runs, meta.core_clears)     # GUILD-01：旧存档早就打赢过的，回营补来
	if camp_on(Mod05CampKeys.COMMISSIONS):     # MOD-07：委托关了不自动接、不补满告示栏；设施适配照做
		got = Commissions.auto_take(meta.commissions)
		posted = NoticeBoard.first_fill(meta, items)     # 342 B2：第一次有一方开放常规，告示栏贴第一批
	if not got.is_empty() or posted > 0 or not late.is_empty():
		save_meta()
	sync_canteen()     # 355：刚开的食堂（或灰灯升了档）调锅和仓库
	sync_nursery()     # 355：垦户社 50、100 声望各多一片
	return got


## GUILD-01：营地里挑一样（比对伤痕、选猎物）。返回 [method Commissions.choose] 的结果，挑成了存档
func choose_commission(id: StringName, pick: String) -> Dictionary:
	var d := Commissions.def(id)
	if not commissions_visible() or d == null:
		return {"ok": false, "step": false, "done": false, "wrong": false}
	var got := Commissions.choose(meta, d, pick, items)
	if bool(got["ok"]):
		sync_commissions()
		save_meta()
		meta.changed.emit()
	return got


## 342 B2：委托卡上的【办理】（营地当场的那一步）。返回 [method Commissions.credit] 的结果，办成了存档
func report_commission(id: StringName, uids: Array = []) -> Dictionary:     # 作者 2026-11-27：交货给了 uids 就只交挑的那几件
	var d := Commissions.def(id)
	if not commissions_visible() or d == null:
		return {"ok": false, "step": false, "done": false}
	var got := Commissions.report(meta, d, items, uids)
	if bool(got["ok"]):
		sync_commissions()
		save_meta()
		meta.changed.emit()
	return got


## 作者 2026-11-21：委托页的【完成】—— 办成了的这时才发酬金、开设施，后面的剧情接着出来。返回 [method Commissions.claim] 的结果
func claim_commission(id: StringName) -> Dictionary:
	var d := Commissions.def(id)
	if not commissions_visible() or d == null:
		return {"ok": false, "done": false}
	var got := Commissions.claim(meta, d, items)
	if bool(got["ok"]):
		sync_commissions()
		save_meta()
		meta.changed.emit()
	return got


## ENVOY-01：营地里核对两份材料，点第 [param line] 处（点错不记）
func compare_commission(id: StringName, line: int) -> Dictionary:
	var d := Commissions.def(id)
	var got := Commissions.compare(meta, d, line, items) if commissions_visible() and d != null else {"ok": false, "step": false, "done": false}
	if bool(got["ok"]):
		sync_commissions()
		save_meta()
		meta.changed.emit()
	return got


## ENVOY-01：在标出来的点取实物或拓印，存档
func testify_here(what: StringName) -> ItemInstance:
	var mod := CommissionModule.of(run) if run != null and not run.is_over() else null
	var got := mod.testify(run.current_node(), what) if mod != null else null
	if got != null:
		save()
	return got


## ENVOY-01：在标出来的点核对，存档。点错返回空
func compare_here(line: int) -> Dictionary:
	var mod := CommissionModule.of(run) if run != null and not run.is_over() else null
	var got := mod.compare(run.current_node(), line) if mod != null else {}
	if not got.is_empty():
		save()
	return got


#region CARGO-01 捎货
## 上一局的货怎么了（[method Cargo.settle]）
var last_cargo: Dictionary = {}


static func is_cargo_row(row: Variant) -> bool:
	return row is Dictionary and (row as Dictionary).get("state") is Dictionary \
		and String(((row as Dictionary)["state"] as Dictionary).get(ItemInstance.ISSUED_KEY, "")) == LoanCase.CARGO


## 送得到的图：现在开着的主图
func cargo_maps() -> Array[StringName]:
	var out: Array[StringName] = []
	for c in chapters:
		if c.main_role != &"" and c.allow_carry_in and unlocked(c.requires_unlock) and main_map_open(c):
			out.append(c.id)
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return out


func cargo_open() -> bool:
	return commissions_visible() and Pace.open(meta, "cargo")


## 委托板「捎货」一栏现在这件；还没开 = 空
func cargo_offer() -> Dictionary:
	return Cargo.offer(meta, cargo_maps()) if cargo_open() else {}


## 去 [param chapter] 要带的那件；没有 = 空
func cargo_for(chapter: ChapterDef) -> StringName:
	return Cargo.wanted(meta, chapter.id) if chapter != null and chapter.allow_carry_in and cargo_open() else &""


func take_cargo() -> bool:
	return cargo_open() and Cargo.take(meta, cargo_maps()) and save_meta()


func drop_cargo() -> bool:
	return Cargo.give_up(meta) and save_meta()
#endregion


func pause_commission(id: StringName) -> bool:
	var ok := Commissions.pause(meta.commissions, id)
	if ok:
		save_meta()
		meta.changed.emit()
	return ok


func abandon_commission(id: StringName) -> bool:
	var ok := Commissions.abandon(meta.commissions, id)
	if ok:
		save_meta()
		meta.changed.emit()
	return ok


## JOINT-01：手头的联合委托在这趟的图上办不成，免费换一张普通纸条
func swap_commission(id: StringName) -> bool:
	var ok := JointNotes.swap(meta, id) or SecondNotes.swap(meta, id, items)
	if ok:
		save_meta()
		meta.changed.emit()
	return ok


## NOTE-02：手头这张办不成了，能不能免费换
func can_swap_commission(id: StringName) -> bool:
	return JointNotes.can_swap(meta.commissions, id) or SecondNotes.can_swap(meta, id, items)


## NOTE-02「两种办法」：铁匠铺里看了 [param r] 的一种报价。真料、补料都看过就记（不扣东西）。返回记上没有
func note_quote(r: SmithRecipeDef, mode: String) -> bool:
	if meta == null or r == null or not commissions_visible() or not alchemy_open() or not camp_on(Mod05CampKeys.COMMISSIONS) \
			or SecondNotes.in_hand(meta.commissions, &"compare_quotes").is_empty():
		_quotes.clear()
		return false
	if not _quotes.has(r.id):
		_quotes[r.id] = {}
	_quotes[r.id]["real" if mode == StandardCraft.MODE_REAL else "dust"] = true
	if (_quotes[r.id] as Dictionary).size() < 2 or not SecondNotes.compared(meta, r, items):
		return false
	_quotes.clear()
	save_meta()
	meta.changed.emit()
	return true


## 这回接着「两种办法」时看过的报价：配方 → {"real", "dust"}
var _quotes: Dictionary = {}


## 铁匠铺打成了：正停在「打这张配方」那一步、接单时选的就是它的委托记一次（这一件的 uid 去重）
func _credit_forge(id: StringName, made: ItemInstance) -> void:
	if meta == null or made == null:
		return
	for cid in meta.commissions.taken():
		var d := Commissions.def(cid)
		var s := Commissions.current_stage(meta.commissions, cid)
		if d == null or s < 0 or s >= d.stages.size() or d.stages[s].goal != &"smith_forge":
			continue
		if String(meta.commissions.entry(cid).get("pick", "")) != String(id):
			continue
		Commissions.credit(meta, d, s, "forge:%d" % made.uid, items)


## 撤离确认框上的【查验】：记进这一局的委托进度、存档。返回记上的那几份（[method CommissionModule.inspect]）
func inspect_extract(node: MapNode) -> Array:
	var mod := CommissionModule.of(run) if run != null and not run.is_over() else null
	if mod == null or node == null or node != run.current_node():
		return []
	var got := mod.inspect(node)
	if not got.is_empty():
		save()
	return got


## 撤离确认框上的【交信】：信交给接应员、存档。返回交了的那几份
func deliver_letter(node: MapNode) -> Array:
	var mod := CommissionModule.of(run) if run != null and not run.is_over() else null
	if mod == null or node == null or node != run.current_node():
		return []
	var got := mod.deliver(node)
	if not got.is_empty():
		save()
	return got


## 一局结算：这一局记下的委托进度并进局外（现场的照记，带回的看撤离 / 托付）
func _merge_commissions() -> void:
	var mod := run.modules.get(CommissionModule.ID) as CommissionModule if run != null else null
	if mod == null or not mod.is_active():
		return
	var safe := run.modules.get(SafeModule.ID) as SafeModule
	var entrusted := safe != null and not safe.sealed.is_empty()
	if not mod.paused and run.selected_faith != &"" and formal_run():
		mod.on_faith_run()     # 396：万神院的引导委托「奉着神出征」（第九节：战败也算；一步没走的不算，和拜访一样）
	if not mod.paused and result.is_extracted():
		mod.on_extract(result.carried)     # NOTE-01：「带出几种」只看成功带出的
		if not last_trophy.is_empty():
			mod.on_trophy()     # NOTE-04
		mod.on_testimony()     # ENVOY-01：取到的实物或拓印还在背包里
	var lacking := mod.tracked.map(func(row: Dictionary) -> String: return String(row["id"])).filter(func(cid: String) -> bool: return mod.trip_lacking(StringName(cid)))
	if not mod.paused:
		mod.drop_short_runs()     # NOTE-01：「同一局」没凑够的不并
	if result.reason in [WagonModule.REASON, SignalSmoke.REASON]:     # EXTRACT-01：写明要从撤离点走的不算
		mod.rows = mod.rows.filter(func(row: Dictionary) -> bool: return not JointNotes.needs_exit(meta.commissions.notes.get(String(row["id"]), {})))
	last_commissions = Commissions.merge_run(meta, mod.rows, result.is_extracted(), entrusted, items)
	last_commissions["void"] = [] as Array[Dictionary]
	for cid in mod.spoiled(result.is_extracted()):     # NOTE-02：借的货捆没带回来，这张作废
		last_commissions["void"].append(SecondNotes.spoil(meta, cid))
	for cid: String in lacking:     # JOINT-01：图上没有要去的地方，回营能免费换
		JointNotes.mark_stuck(meta.commissions, StringName(cid))
	last_commissions["rows"] = mod.rows.duplicate(true)
	last_commissions["tracked"] = mod.tracked.duplicate(true)
#endregion


## 仓库面板的两个动作：改了就存
func store_all() -> Dictionary:
	var got := meta.store_all()
	if int(got.get("moved", 0)) > 0:
		note_action(ACTION_STORE)
	save_meta()
	return got


#region 统一教程 C：教学动作（方案 2026-11-18 §3.2）
## 真做成了一个教学动作（真实成功事件，不是点了「知道了」）：记进 [member MetaState.coach_done]，发 [signal tutorial_action]，
## 开着的教学卡等的就是这个（[method CoachOverlay.notify_action]）
signal tutorial_action(id: StringName)
## 合成成了一件
const ACTION_FUSE := &"fuse"
## 带回来的东西放进了仓库（一键、双击、拖都算）
const ACTION_STORE := &"store"


func note_action(id: StringName) -> void:
	if id == &"":
		return
	if meta != null and not meta.coach_done.has(String(id)):
		meta.coach_done.append(String(id))
	tutorial_action.emit(id)


func action_done(id: StringName) -> bool:
	return meta != null and meta.coach_done.has(String(id))


func _on_crafted(_detail: Dictionary) -> void:
	note_action(ACTION_FUSE)
#endregion


func discard_board() -> void:
	meta.discard_board()
	save_meta()


## 091（作者定）：基地商店。卖掉仓库里的一件 / 按稀有度一键卖；改了就存
func sell_ratio() -> float:
	return meta_rules.sell_ratio if meta_rules != null else 0.5


func sell_item(uid: int) -> int:
	if camp_why("market.sell") != "":
		return -1
	var got := meta.sell_item(uid, sell_ratio())
	if got >= 0:
		save_meta()
	return got


## 225：卖包架上的一只（出售页双击）
func sell_bag(uid: int) -> int:
	if camp_why("market.sell") != "":
		return -1
	var got := meta.sell_bag(uid, sell_ratio())
	if got >= 0:
		save_meta()
	return got


## 268：快速出售勾了的那几件
func sell_selected(uids: Array) -> Dictionary:
	if camp_why("market.sell") != "":
		return {"count": 0, "funds": 0, "locked": 0, "favorite": 0}
	var got := meta.sell_selected(uids, sell_ratio())
	if int(got["count"]) > 0:
		save_meta()
	return got


#region RETURN-01【收拾】（[HomeTidy]）
## 刚收拾完的那次（各几件、得了多少、怎么退回）；没收拾过、退回了、离开这一页 = 空
var home_done: Dictionary = {}


## 营地现在能不能卖、炼、送食堂
func home_open() -> Dictionary:
	return {"sell": camp_why("market.sell") == "", "dust": alchemy_open() and camp_why("alchemy.dissolve") == "", "canteen": canteen_open()}


## 照 [param ways]（类 → 做法）一次收拾好、存档。仓库放不下 = 什么也没动，返回里写着差几格
func tidy_home(ways: Dictionary) -> Dictionary:
	if not HomeTidy.ready(meta):
		return {"ok": false, "short": 0}
	var open := home_open()
	var sorted: Dictionary = HomeTidy.piles(meta, tech_defs)["piles"]
	var use := {}
	for kind: StringName in sorted:
		var way := StringName(ways.get(kind, HomeTidy.STORE))
		use[kind] = way if HomeTidy.ways_for(kind, sorted[kind], open).has(way) else HomeTidy.STORE
	var got := HomeTidy.run(meta, use, sell_ratio(), items, tech_defs)
	if bool(got["ok"]):
		home_done = got
		meta.changed.emit()     # 做完了才有得退：键跟着留下
		note_action(ACTION_STORE)
		save_meta()
	return got


func can_undo_home() -> bool:
	return not home_done.is_empty() and HomeTidy.can_undo(meta, home_done["undo"])


## 【全部退回】：东西回到带回来的棋盘，钱和尘退掉
func undo_home() -> bool:
	if not can_undo_home():
		return false
	HomeTidy.revert(meta, home_done["undo"], items)
	home_done = {}
	save_meta()
	return true
#endregion


## 局外 buff 的开关（占位：将来由任务系统、局外科技决定）。改了就存
func toggle_meta_buff(id: StringName) -> bool:
	var on := meta.toggle_buff(id)
	save_meta()
	return on


## 119 开发区：直接改进度表（存档的 `tech_levels`）里某个科技的级数，夹在 0 ～ 满级；上交记录清掉，
## 效果按新级数重算（走 [method TechService.derive] 同一条路；仓库缩行只删空行）。改了就存。返回实际的级数
func dev_set_tech_level(id: StringName, level: int) -> int:
	var def := TechService.find(tech_defs, id)
	if def == null:
		return 0
	var lv := clampi(level, 0, def.max_level())
	if lv == 0:
		meta.tech_levels.erase(String(id))
	else:
		meta.tech_levels[String(id)] = lv
	meta.tech_deposits.erase(String(id))
	TechService.derive(meta, tech_defs)
	_facility_changed(id)
	meta.changed.emit()
	save_meta()
	return lv


## PAGES-01：五页日志凑齐后第一次回营 —— 在营地上叠一则短事件，合上书页送出挎包（只一次）。返回弹了没有。
## PAGES-02：后两页凑齐同样弹一则，合上以后挎包变好
## PAGES-03：小型区域捡到的那页，走完时没来得及看的（中途退出）先补看
func _pages_home() -> bool:
	if (run == null or run.is_over()) and _read_page(Callable()):
		return true
	if LogPages.mend_due(meta) and (run == null or run.is_over()) and event_defs.has(LogPages.LATER_HOME_EVENT):
		show_briefing(event_defs[LogPages.LATER_HOME_EVENT], func():
			LogPages.mend(meta)
			save_meta())
		return true
	var def: EventDef = event_defs.get(LogPages.HOME_EVENT, null)
	if def == null or (run != null and not run.is_over()) or not LogPages.home_due(meta) or items == null or items.get_def(LogPages.SATCHEL) == null:
		return false
	show_briefing(def, func():
		camp_gift = LogPages.give(meta, items)
		save_meta())
	return true


## PAGES-03：小型区域里刚捡到的那页，收起来以后接着 [param then]。没有要看的返回 false
func _read_page(then: Callable) -> bool:
	var page := LogPages.unread(meta)
	if page == &"" or not event_defs.has(page):
		return false
	show_briefing(event_defs[page], func() -> void:
		meta.set_flag(page, LogPages.READ)
		save_meta()
		if then.is_valid():
			then.call())
	return true


## PAGES-01：弄丢的挎包花钱重做一只。返回做没做成
func remake_satchel() -> bool:
	var inst := LogPages.remake(meta, items) if run == null or run.is_over() else null
	if inst == null:
		return false
	camp_gift = inst
	save_meta()
	return true


## LETTER-01：回守夜人的信，东西当场入账并存盘。返回给了什么（见 [method WatchLetters.reply]），没有等着回的返回空
func reply_letter(pick: int) -> Dictionary:
	var got := WatchLetters.reply(meta, items, pick) if run == null or run.is_over() else {}
	if not got.is_empty():
		save_meta()
		check_achievements()     # ACH-02【看完了信】
	return got


## PAGES-01：刚在营地送出、还没弹「获得」的那件（[MetaScreen] 弹完清掉）
var camp_gift: ItemInstance = null


## 局外解锁的开关（占位：将来由成长系统决定）。改了就存
func toggle_unlock(id: StringName) -> bool:
	var on := meta.toggle_unlock(id)
	save_meta()
	return on


## [param tab]：直接翻到营地哪一页（空 = 照常）
func show_meta(tab: String = "") -> void:
	if meta != null and meta.store_pending() > 0:     # 统一教程 B：放不下的教程奖励，腾出地方了就放进去
		save_meta()
	if ExhibitHall.is_out(meta) and not has_save() and (run == null or run.is_over()):
		ExhibitHall.release(meta)     # ENVOY-02：带着展品的那一局没了，押的那件还回来
		save_meta()
	_go(Screen.META, {"tab": tab} if tab != "" else {})
	_pages_home()


func show_settings() -> void:
	_go(Screen.SETTINGS)


## 114：百科（主菜单进是独立一屏；地图的暂停菜单把它嵌进遮罩，不走这里）。[param page] 给了就直接翻到那页
func show_encyclopedia(page: String = "") -> void:
	_go(Screen.ENCYCLOPEDIA, {"page": page} if page != "" else {})


## 114：这本百科（第一次用时按手写页 + 当前内容造；「相关道具」按图鉴遮名字）
func encyclopedia() -> Encyclopedia:
	var faith := faith_open()
	var pages := visible_help_pages()     # CHAIN-02：故事走到了会多出一页
	if meta != null and not meta.twin_layout.is_empty():
		pages.append(TwinPage.page())     # FORD-BOSS-03：赢过冰下的人才有那一页
	if _encyclopedia == null or _encyclopedia_pages != pages.size() or _encyclopedia_lang != UiText.lang or _encyclopedia_faith != faith:     # 221 F4：标题、正文、链接都按语言，切了语言重造
		_encyclopedia = Encyclopedia.build(pages, items, recipes)
		_encyclopedia_pages = pages.size()
		_encyclopedia_lang = UiText.lang
		_encyclopedia_faith = faith
	_encyclopedia.lit = func(id: StringName) -> bool: return names_revealed() or meta == null or meta.codex_lit(id)
	_encyclopedia.learned = knows_recipe     # DISH-01
	_encyclopedia.reaction_lit = func(id: StringName) -> bool: return names_revealed() or meta == null or meta.reaction_seen(id)     # 175
	_encyclopedia.extra_lines = func(id: String) -> Array[String]: return Sides.lines(meta) if id == Encyclopedia.FACTION_PAGE else [] as Array[String]     # DISPUTE-01
	_encyclopedia.met = func(id: StringName) -> bool: return names_revealed() or CodexMet.has(id, meta, run, chapters)     # CODEX-01
	return _encyclopedia


## 377：百科里列的手写页 —— 万神院没来时讲神、信物、祭坛的页（[member HelpPageDef.needs_faith]）不列；故事没走到的那页（[member HelpPageDef.needs_flag]，CHAIN-02）也不列
func visible_help_pages() -> Array[HelpPageDef]:
	var out: Array[HelpPageDef] = []
	for h in help_pages:
		if h != null and not CodexMet.shut(h.met) and (faith_open() or not h.needs_faith) and (h.needs_flag == &"" or names_revealed() or (meta != null and meta.flag(h.needs_flag) > 0)) and (names_revealed() or not (CodexMet.paced_out(h.met, meta) or h.pace != &"" and not Pace.open(meta, String(h.pace)))):     # CODEX-03：还没露面的不列
			out.append(h)
	return out


## 377：手写的百科页（按 id；没有 null）
func help_page(id: StringName) -> HelpPageDef:
	for h in help_pages:
		if h != null and h.id == id:
			return h
	return null


## 2026-10-22（作者）：设置里「名字全显」开着吗 —— 开着时百科不再把没点亮的名字遮成「？」
## （配方行、相关道具、反应表三处遮名都走上面那两个回调，所以只认这一个开关）
func names_revealed() -> bool:
	return settings != null and settings.reveal_names


func save_settings() -> bool:
	_sync_numerals()
	return settings != null and settings.save_to(settings_path) == OK


## 从一章、一个种子开一局。两条路：
## - 老路（测试、没有角色）：[param loadout] 的清单 + [param from_warehouse]（仓库里的 uid）当 kit；
## - 角色路（开局屏，067）：[param character] 定棋盘、体力、基线、初始包，[param layout] 是开局屏摆好的棋盘
##   （仓库里的东西拖上去那一刻已经离开仓库）。
## 两条路都在开局那一刻存 meta：带进去的从仓库拿走（按 uid 带入时保留来源和实物状态），撤离了回来，死了就是真没了。
## 生成不出图返回 null，停在开局屏
## AREA-01：集市的对手从已经开放的主图里抽，稀罕货是那几张图的特产
func bee_input(who: CharacterDef) -> Dictionary:
	var later := characters.filter(func(c: CharacterDef) -> bool: return not _character_available(c))
	if later.is_empty() and who != null and not characters.is_empty():
		var at := characters.find(who)
		later = [characters[(at + 1) % characters.size()]]
	return {"thanked": meta != null and meta.flag(BeeModule.THANKED) > 0, "signed": Names.of(later[0]) if not later.is_empty() else ""}


func lantern_input() -> Dictionary:
	var pools: Array[String] = []
	var rare: Array[String] = []
	for c in available_chapters():
		if c.main_role != &"":
			pools.append(String(c.enemy_pool))
			for id in c.local_items:
				rare.append(String(id))
	return {"pools": pools, "rare": rare}


## 主图那样的一趟：不是教程，也不是小型区域。看路、标路的那些好处只在这时带上
func _long_trip(chapter: ChapterDef) -> bool:
	return not tutorial_chapters().has(chapter) and SideAreas.advances(chapter)


## FACTION-HIRE：出征页雇的几项阵营专精 [{"faction", "pick"}]，按选的先后，[method begin] 取走就清
var hires: Array[Dictionary] = []
## 专精做不成、这一局没出发的原因
var specialty_why := ""
## JOINT-02：这一趟选的联合服务（出征页写；开局那一刻读一次就清掉）
var joint: StringName = &""
## RULE-RUN-01：这一趟立的规矩（出征页写；开局那一刻读一次就清掉）
var vow: StringName = &""


## TRACE-01：这张图那处修好了没有（出征页的预览、倒计时和正式开局问同一句）
func mended_here(chapter: ChapterDef) -> bool:
	return chapter != null and not tutorial_chapters().has(chapter) and MendedPlaces.done(meta, chapter.id)


func begin(chapter: ChapterDef, loadout: LoadoutDef, p_seed: int, from_warehouse: Array[int] = [] as Array[int],
		character: CharacterDef = null, layout: Array = [], difficulty: DifficultyDef = null, scale: StringName = &"", carry_value: int = 0,
		spawn_id: int = -1, carry_funds: int = 0, preset_cost: int = 0, preset_ticket: StringName = &"", preset: LoadoutDef = null,
		faith: StringName = &"") -> RunState:
	if character != null and not _character_available(character) and not _playtest_roster(chapter):
		return null
	var refused := start_refusal(chapter, layout, preset)
	var gate := sluice if Sluice.has(meta) and Sluice.fits(chapter) and not second_map and not use_rubbing else {}
	sluice = {}
	var hired: Array[Dictionary] = hires if specialty_open(chapter) else ([] as Array[Dictionary])
	hires = []
	specialty_why = Specialties.refuse(meta.commissions, hired) if not hired.is_empty() else ""
	var hired_ids := Specialties.ids_of(hired)
	var joint_id := joint if joint_open(chapter) and JointServices.tier(meta.commissions, joint) > 0 else &""
	joint = &""
	if joint_open(chapter) and ImprintSample.used(meta) and joint_id != JointServices.IMPRINT:
		joint_id = &""     # JOINT-05：这一趟的已经用在试阵台上了
	var rule := vow if rule_open(chapter) and BoardVow.valid(vow) else &""
	vow = &""
	if BoardVow.holds(rule, BoardVow.NO_MONEY):
		carry_funds = 0     # RULE-RUN-01：钱留在家里
	if refused != "":
		push_warning("GameFlow.begin：%s" % refused)
		return null
	if specialty_why != "":
		return null     # 有一项雇不了就整趟不出发，不替玩家丢掉那一项
	if not SideAreas.advances(chapter):
		difficulty = null     # AREA-01：小型区域没有难度可选
	var kit: Array[StringName] = []
	if loadout != null:
		kit = loadout.items.duplicate()
	# 377：这一局的信仰 —— 万神院没来没有信仰（序章三删了以后教程章也一样）；来了按万神院里选的神（作者 2026-11-30 删了信物，不再发）
	var access := Pantheon.full_access()
	if not faith_open():
		access = {"enabled": false, "bless": false, "xp_bonus": 0.0}
		faith = &""
	elif not tutorial_chapters().has(chapter):
		if Pantheon.arrived(meta):
			if visit_blocked():
				push_warning("GameFlow.begin：拜访的狩猎现在奉不了（定义或牌表关了），拜访照留")
				return null
			access = Pantheon.access(meta, faith_ready())
			faith = Pantheon.choice(meta, faith_ready())
	var taken: Array[ItemInstance] = []
	for uid in from_warehouse:
		var inst := meta.warehouse.get_item(uid)
		if inst == null or inst.def == null or taken.has(inst):
			continue
		if AffixRefresh.held(inst):
			push_warning("GameFlow.begin：%d 是刷新待选的目标，不带出" % uid)     # P05-4
			return null
		taken.append(inst)
	if difficulty != null and not unlocked(difficulty.requires_unlock):
		return null     # 没解锁的难度开不了（界面本来就不列，这里是兜底）
	apply_item_locks()     # 091：成就还没开的道具这一局不出现
	# 094：从仓库带进来的总价值（按 uid 带的直接算；开局屏摆好的棋盘由它算好传进来）
	var value := maxi(0, carry_value)
	for inst in taken:
		value += ItemValue.of(inst.def)
	# 101：模块要的运行时输入（保险箱几格来自局外成长、带入价值来自这一次的选择）
	var inputs := {RunState.SWITCH_INPUT: module_switches, SafeModule.ID: {"size": safe_size()}, CountdownModule.ID: {"carry_value": value},
		BeltModule.ID: {"grants": meta.belt_grants.duplicate() if meta != null else {}},     # 160 补一：科技发的随身技能
		CommissionModule.ID: {"tracked": commission_snapshot(chapter)},     # 336：接着的委托带进局
		MealModule.ID: {"meal": meal_snapshot(chapter), "warn_at": Canteen.load_rules().warn_at},     # 355：这一局吃的那一锅
		RunState.FAITH_INPUT: access,     # 377：信仰开关
		RunState.GUEST_INPUT: Commissions.here(meta.commissions) if meta != null else [],     # EVENT-MORE-02：在营地的几方
		RunState.BOARD_INPUT: {"bonus": [board_bonus().x, board_bonus().y]}}     # 432：科技给角色背包加的行列
	if (not PuzzleSpot._fixed_map(chapter) or tutorial_chapters().has(chapter)) and not Pace.closed(meta).is_empty():
		inputs[Pace.INPUT] = Pace.closed(meta)     # PACE-01：固定地图照画的来（FIRST-HOUR-01：序章的商店也不摆押台）
	if meta != null and not meta.sides.is_empty():
		inputs[Sides.INPUT] = meta.sides.duplicate()     # DISPUTE-01：遇到过的、帮过谁
	if chapter.lantern_rule != null:
		inputs[LanternModule.ID] = lantern_input()     # AREA-01
	if chapter.bee_rule != null:
		inputs[BeeModule.ID] = bee_input(character)     # AREA-04
	if meta != null and meta.stack_level > 0:
		inputs[RunState.BOARD_INPUT]["stack"] = meta.stack_level     # STACK-01
	if second_map and AtlasPerks.can_choose(meta, chapter):
		inputs[AtlasPerks.MAP_SEED] = AtlasPerks.seed_of(p_seed, true)     # FACTION-04
	second_map = false
	var sky := next_weather if next_weather != &"" else Weather.of(meta, chapter)
	next_weather = &""
	if sky != &"":
		inputs[Weather.INPUT] = String(sky)     # WEATHER-01
	if mended_here(chapter):
		inputs[MendedPlaces.INPUT] = true     # TRACE-01
	if next_night or (night and Night.open(meta, chapter) and Night.fits(scale)):
		inputs[Night.INPUT] = true     # NIGHT-01
	night = false
	next_night = false
	var rub := MapRubbing.of(meta, chapter) if use_rubbing else {}
	use_rubbing = false
	if not rub.is_empty():
		if MapRubbing.why(rub, scale, difficulty, hired_ids) != "" or mod06_config() != null:
			return null     # 出征页本来就选不了，这里兜底
		inputs[MapRubbing.INPUT] = rub
		inputs.erase(AtlasPerks.MAP_SEED)
	if AtlasPerks.has(meta, AtlasPerks.SKETCH) and _long_trip(chapter):
		inputs[RoadSketchModule.ID] = {"on": true}
	if Commissions.has_effect(meta.commissions if meta != null else null, Commissions.faction(&"envoy"), &"route_quote") and _long_trip(chapter):
		inputs[RouteQuoteModule.ID] = {"on": true}     # ENVOY-01
	if TechService.level(meta, WaymarkModule.TECH) > 0 and _long_trip(chapter):
		inputs[WaymarkModule.ID] = {"level": TechService.level(meta, WaymarkModule.TECH)}     # TECH-LAB-01
	if Stagger.enabled and TechService.level(meta, Stagger.TECH) > 0 and not tutorial_chapters().has(chapter):
		inputs[StaggerModule.ID] = {"level": TechService.level(meta, Stagger.TECH)}     # STAGGER-01
	if not tutorial_chapters().has(chapter) and not KnackModule.input_of(meta).is_empty():
		inputs[KnackModule.ID] = KnackModule.input_of(meta)     # TECH-NEW-01
	var guild := GuildPerks.input_of(meta)
	if not guild.is_empty() and _long_trip(chapter):
		inputs[GuildModule.ID] = guild     # GUILD-02
	if layout.any(is_cargo_row):
		var from := Cargo.faction_of(StringName(String(meta.cargo["id"])))
		inputs[CargoModule.ID] = {"pool": Cargo.choices(meta, from, items, p_seed), "grade": Cargo.grade_of(meta, from)}     # CARGO-01
	if Commissions.has_effect(meta.commissions if meta != null else null, Commissions.faction(&"envoy"), &"advance_order") and _long_trip(chapter):
		inputs[AdvanceOrderModule.ID] = {"on": true}     # ENVOY-02
	if BellModule.has(meta) and _long_trip(chapter):
		inputs[BellModule.ID] = {"on": true}     # BELL-01
	if canteen_open() and not tutorial_chapters().has(chapter) and not HearthShelf.meals(meta).is_empty():
		inputs[ShelfModule.ID] = {"meals": HearthShelf.meals(meta).duplicate(true)}     # FACTION-04：公灶里留的饭
	if meta != null and not meta.tech_run_modes.is_empty():
		inputs[TechModeModule.ID] = meta.tech_run_modes.duplicate()     # TECH-TREE-02
	if joint_id == JointServices.IMPRINT:
		if ImprintSample.want(meta) != &"":     # 三档带了缺件清单才有局内那一半
			inputs[JointModule.ID] = {"service": String(joint_id), "tier": ImprintSample.tier(meta), "want": String(ImprintSample.want(meta))}
	elif joint_id != &"":
		inputs[JointModule.ID] = {"service": String(joint_id), "tier": JointServices.tier(meta.commissions, joint_id)}     # JOINT-02
	if rule != &"":
		inputs[RuleRunModule.ID] = {"rule": String(rule)}     # RULE-RUN-01
	if not hired.is_empty():
		var rows: Array[Dictionary] = []
		for h in hired:
			var by := Commissions.faction(StringName(String(h["faction"])))
			var row := {"faction": String(by.id), "pick": String(h.get("pick", ""))}
			if Commissions.has_effect(meta.commissions, by, &"trail_sense"):
				row["keen"] = true     # GUILD-01：辨迹
			if Commissions.has_effect(meta.commissions, by, &"tariff_pact"):
				row["pact"] = true     # ENVOY-02：关税协定
			rows.append(row)
		inputs[SpecialtyModule.ID] = {"hires": rows}
	# 2026-10-22（作者定）：这一局带多少现金进来 —— 由开局屏选，从仓库账上扣，死在局内就没了。
	# 夹在 0 和仓库余额之间：界面本来就按余额封顶，这里是兜底（存档改过、并发调用都不至于扣成负数）
	# 285：收费预设出发这一刻付钱（钱不够开不了，界面本来就灰着出发键，这里兜底）；带入现金在付完之后的余额里封顶
	var cost := maxi(0, preset_cost) + RackRental.fee_of(layout)     # RACK-01：租金也在这一刻付
	if not gate.is_empty():
		inputs[Sluice.INPUT] = gate
		cost += Sluice.PRICE     # SLUICE-01：和收费预设一样，真出发才扣
	var hire_fee := Specialties.quote(meta.commissions, hired_ids) if not hired.is_empty() else 0
	cost += hire_fee     # FACTION-HIRE：同样真出发才扣，战败不退
	if cost > 0 and (meta == null or meta.funds < cost):
		if hire_fee > 0:
			specialty_why = UiText.t("spec.poor")
		return null
	# 285 第二版：高级预设出发这一刻消耗一张券（没券开不了，界面本来就选不了，这里兜底）
	# 作者 11-28：券不占仓库格子，记在 [member MetaState.tickets] 的张数上
	var ticket_used := preset_ticket != &""
	if ticket_used and (meta == null or meta.ticket_count(preset_ticket) <= 0):
		return null
	var cash := clampi(carry_funds, 0, (meta.funds - cost) if meta != null else 0)
	var core_seen: Variant = null
	if chapter.id in [&"free_mode", &"clockwork_hourglass"] and spawn_id >= 0 and character != null and difficulty != null \
			and preset == null and loadout == null and meta != null and meta.core_clears.has(chapter.id):
		core_seen = CoreEncounter.journal(meta.core_journal).get(String(chapter.id), {})
	# MOD-07 接 06：写了 map.* 键才走地图开关；先查组合（所有出生点、必经点），拒绝时不扣钱不出发
	var m06 := mod06_config()
	var start_chapter := chapter
	mod06_refusal = []
	if m06 != null:
		start_chapter = Mod06Run.chapter_for(chapter, m06)
		mod06_refusal = Mod06Check.refuse(start_chapter, m06, p_seed, scale)
		if not mod06_refusal.is_empty():
			return null
		inputs[RunState.SWITCH_INPUT] = m06.legacy_switches(inputs.get(RunState.SWITCH_INPUT, {}) if inputs.get(RunState.SWITCH_INPUT) is Dictionary else {})
		if not m06.on(Mod06Keys.BUDGET):
			var cd: Dictionary = (inputs.get(CountdownModule.ID, {}) as Dictionary).duplicate() if inputs.get(CountdownModule.ID) is Dictionary else {}
			cd["carry_value"] = 0
			inputs[CountdownModule.ID] = cd
	var state := RunState.start(start_chapter, p_seed, items, enemies, sets, kit, buff_defs, meta_buffs(), character, layout, difficulty, hunter_defs, scale, inputs, cash, taken, core_seen)
	if state != null and not state.core_reward.is_empty():
		state.core_reward.known = meta.core_clues.has(CoreRewards.clue_key(state.core_reward))
	if state != null and m06 != null:
		Mod06Run.settle(state, m06)
		state.events.no_elite_chest = not m06.on(Mod06Keys.ELITE_CHEST)
	if state == null:
		return null
	# 182：开局第三页挑好了出生点 —— 直接站上去（和章节的 auto_spawn 同一条路），新的一局不再进挑出生点阶段
	if spawn_id >= 0 and state.phase == RunState.Phase.PICK_SPAWN:
		state.store_enabled = preset == null and loadout == null and character != null
		state.library_enabled = preset == null and loadout == null and character != null and meta != null
		state.library_learned = meta != null and meta.library_learned
		state.ways_out = state.library_enabled     # EXTRACT-01
		state.events.smoke_shop = state.ways_out and Pace.on(state, "ways_out")
		state.odd_shops = state.library_enabled     # SHOP-KIND-01
		state.starting_faith = faith     # SCENE-01
		state.loft_learned = meta != null and meta.loft_learned
		state.ice_road_learned = meta != null and meta.ice_road_learned
		state.bunkhouse_learned = meta != null and meta.bunkhouse_learned
		state.cloud_learned = meta != null and meta.cloud_learned
		state.pick_spawn(spawn_id)
	var spec_mod := SpecialtyModule.of(state)
	if spec_mod != null:
		state.faith_defs = faith_defs     # FACTION-02：巡礼要看这一局奉谁（正式接上在 [method _adopt] 之后）
		state.choose_starting_faith(faith)
		specialty_why = spec_mod.start()     # FACTION-01：站上出生点才知道最近的在哪边；做不成就不出发，试用不扣
		if specialty_why != "":
			return null
	var before := meta.to_dict()
	var note_count := _notes.size()
	for id in hired_ids:
		if Specialties.status(meta.commissions, Commissions.faction(id)) == Specialties.TRIAL:
			meta.commissions.trials[String(id)] = true
	if joint_open(chapter):
		meta.commissions.perks[JointServices.LAST] = String(joint_id)
		ImprintSample.release(meta)     # JOINT-05：下一趟重新算
	if not hired.is_empty():
		meta.commissions.last_hires.clear()
		for h in hired:
			meta.commissions.last_hires.append({"faction": String(h["faction"]), "pick": String(h.get("pick", ""))})
	if not rub.is_empty():
		MapRubbing.spend(meta, chapter)     # RUBBING-01
	meta.commissions.perks.erase(MapRubbing.OFFER)
	CampFair.close(meta)     # FAIR-01：出发就散
	if _long_trip(chapter):
		state.fair = CampFair.take_input(meta)     # 糖和铜钱记在这一趟上
	var warehouse := meta.warehouse
	var pages := {}
	for inst in taken:
		pages[inst.uid] = warehouse.page_of(inst.uid)
		meta.warehouse.remove(inst.uid)
	if cash > 0:
		meta.spend_funds(cash)     # 撤离时 absorb() 会把局内余额 1:1 加回来；战败不加 = 这笔钱就丢在局里了
	if cost > 0:
		meta.spend_funds(cost)     # 285：收费预设的钱付给军需官，不进这一局；开闸的钱也在里面
	if ticket_used:
		meta.spend_ticket(preset_ticket)     # 285：券交给军需官，不退
	if MealModule.of(state) == null:
		state.module_inputs.erase(MealModule.ID)
	var ate := MealModule.of(state) != null and MealModule.of(state).has_meal()
	if ate and meal_mode == MEAL_CELLS:
		meta.canteen.load_cells(meal_cells)     # 383：自动复用 / 应用配方 —— 这一刻才从食材仓库摆进锅
		meta.canteen.active = meta.canteen.menu_index(meal_menu) if meal_menu != "" else -1
	var fed := canteen_open() and not tutorial_chapters().has(chapter) and camp_on(Mod05CampKeys.CANTEEN_EAT)     # MOD-07：关吃饭不清锅、不抹上次
	if fed and ate:
		meta.canteen.record_eaten()     # 383：记下这一局吃的是哪种
		SameAgain.note_pot(meta.same, meta.canteen.last.get("cells", []))     # AGAIN-01
	elif fed:
		meta.canteen.last.clear()     # 383：这一局没吃，下次出征食物横条是空的
	if ate:
		meta.yard.note_pot(meta.canteen.pot.items().map(func(it: ItemInstance) -> ItemDef: return it.def))     # YARD-01
		meta.canteen.cook_off()     # 355：出发成功这一刻吃掉这一锅（取消准备不扣）；POT-01：锅具留着
		meta.canteen.eaten = false     # 383：开过饭的标记跟着这一锅清掉
	# 090：进了游戏，上一局带回来还没清的就没了（开局屏的地上规则；不经开局屏的路一样）
	if meta.board != null:
		meta.discard_board()     # 搬空了的空棋盘（一键置入后留着显示的）一并丢
	seen_loot.clear()     # 237：新的一局 uid 从 1 重排（RunState.start 清了计数器），上一局记的「亮过」不能算到这一局的东西头上
	if not tutorial_chapters().has(chapter):
		if Pace.on(state, "log_pages"):
			LogPages.place(state, meta)     # PAGES-01：这张图的那页日志，还没收过才有
		if Pace.on(state, "undelivered_letter"):
			UndeliveredLetter.place(state, meta)     # CHAIN-02：身上带着信的这一局，把后一段标出来
		if Pace.on(state, "relics"):
			Relics.place(state, meta)     # RELIC-01：这张图的一块碎块
		if SideAreas.advances(chapter):
			GateCallers.depart(state, meta)     # GATE-01：上一位来客写给这一趟的
		if Pace.on(state, "event_chains"):
			BorrowedUmbrella.place(state, meta)     # CHAIN-03
			EventChain.place(state)     # CHAIN-01
		if Pace.on(state, "mended_places"):
			MendedPlaces.place(state, meta)     # TRACE-01：还没修好的那一处。日志、连环事件先放，剩下的里再挑
		if Pace.on(state, "hands"):
			HandsTable.place(state)     # HANDS-01：前面占了的点不动
		OldMapEvents.place(state, meta)     # EVENT-MORE-03
		LaterEvents.place(state)     # LATER-01
		RoadSigns.place(state, meta)     # SIGN-01：立在旁边，不占这个点
		SkyEvents.place(state, meta)     # NIGHT-EVENT-01：排在别的事件后面，它们都不动
		if Pace.on(state, "fell_mark"):
			FellMark.place(state, meta)     # FELL-01：叠在一个普通点上，不占它；放在最后，避开上面几样
		if Pace.on(state, "belt_line"):
			LineTable.place(state)     # LINE-01：最后换，前面放好的都不动
	LooseEnds.depart(self, state.board.items().map(func(i: ItemInstance) -> StringName: return i.def.id) if state.board != null else [])     # ENDS-01
	_adopt(state)
	state.set_resource_pick(bias_open() and not tutorial_chapters().has(chapter) and rub.is_empty())     # 456：倾向开了，资源点上自己选
	state.choose_starting_faith(faith)     # 信仰重构 A：开局屏显式选的神（没选 = 不奉神；不按载入顺序猜）；377：万神院里选的
	P07FaithlessRun.start(state, P07FaithlessRun.declared(meta, state.selected_faith, faith_open(), tutorial_chapters().has(chapter)))     # P07-L1-04：出征身份
	P07MarcusGuardRun.start(state, tutorial_chapters().has(chapter))     # LIVE-MARCUS-01：马库斯协防默认生效（出发时定，教程章除外）
	if state.selected_faith != &"" and Pantheon.arrived(meta):
		Pantheon.note_worship(meta, state.selected_faith)
	Mod06Run.plant_trial(state, m06)     # 281：局外状态接上了才看得见仓库里有没有那颗元素之核（MOD-07：关特殊试炼不种、不掷）
	if settings != null and not tutorial_chapters().has(chapter):
		if settings.earth_share:
			P07EarthTrial.start(state, settings.save_slot, meta)     # P07-1E / 1F（带账号发现与偏好）：候选开关开着才有「分担防护」试用（出发时定，旧局没有）
		P07EarthTrial.set_tools(state, settings.earth_drag_preview, settings.earth_pack_layout)
	var l1_tutorial := tutorial_chapters().has(chapter)
	if settings != null and settings.p07_faith_runs and not l1_tutorial:
		P07EarthAvoid.start(state, meta)     # P07-L1-01：万神院「下次暂避」在这里复制进本趟，之后再改只管下一趟
		P07HuntRun.start(state, meta)     # P07-L1-03：狩猎「分标」线索与试用（同一开关，出发时定）
		P07SunRun.start(state, meta)     # P07-L1-05：日神「借明」线索与试用（同一开关，出发时定；账号偏好开局拍下）
		P07BruteDelayRun.start(state, meta)     # P07-L1-10：蛮神「压怒」线索与试用（同一开关，出发时定；账号偏好开局拍下）
		P07NatureGraftRun.start(state, meta)     # P07-L1-11：自然「接枝」线索与试用（同一开关，出发时定；账号偏好开局拍下）
		P07SkillYieldRun.start(state, meta)     # P07-L1-12：技巧「让手」线索与试用（同一开关，出发时定；账号偏好开局拍下）
	elif state.selected_faith == P07HuntRun.HUNT and meta.visiting == P07HuntRun.HUNT and not l1_tutorial:
		P07HuntRun.start(state, meta)     # P07-L1-06：确认拜访后关了开关，这一趟狩猎照原承诺带上分标（不开别的候选）
	if not l1_tutorial:
		P07BattleReceipt.start(state, settings.save_slot if settings != null else 0)     # P07-L1-15 / LIVE-SIGHT-01：战后金币实收与余额，所有角色默认（出发时定，旧局没有）
	if not l1_tutorial and (P07AndreusTen.live(state) or (settings != null and settings.p07_encounter)):     # LIVE-ANDREUS-01：明确无信的安德烈乌斯默认就有；别的情形看试摆开关
		P07EncounterActions.start(state, settings.save_slot if settings != null else 0)     # P07-L1-16：固定战点逃跑、留点再挑战、共享次数与「留一手」（同一开关，出发时定）
		P07TheftSettlement.start(state)     # P07-L1-17：偷取接真实掉落（同一开关）
		P07AndreusTen.start(state)     # P07-L1-18：安德烈乌斯十牌的侦察与趁乱脱身（同一开关）
	if settings != null and P07ExpeditionBags.on(settings.expedition_bags, character, l1_tutorial):
		P07ExpeditionBags.depart(meta, character, state.run_id, state.board)     # P07-L1-19：正式出发这一刻记一趟借包（写档失败随 before 整份退回）
	if state.board != null and state.board.items().any(LoanCase.is_exhibit):
		ExhibitHall.depart(meta, state.run_id)     # ENVOY-02：展品带出去了，这一局结束才收回
	_issue_commission_items(state)     # 336：任务信这类发进背包
	if settings != null and settings.p06_entrust and state.build_sample:
		state.p06_bags = P06BagAccess.search_tiers(items)     # P06-2A：开着候选来源的新局，魔法废墟普通搜索放行信使背囊与牺牲匣
	_grant_trial_bags(state)     # P06-1 / P06-2：试验开关开着 —— 还没有的试验包各发一只到地上（P06-2A：开了候选来源就不发）
	state.p06_parcel = settings != null and settings.p06_entrust     # P06-3 r2：按出发时的开关收尾
	state.parcel_trip = P06ParcelTrip.start(meta, P06MapParcels.map_of(chapter, tutorial_chapters()))     # P06-4 r2：这张图有包就记下（不看开关）
	if state.phase != RunState.Phase.PICK_SPAWN:
		P06ParcelTrip.place(state)     # 出生点已定：随机放一处
	_grant_keepsakes(chapter)
	if tutorial_chapters().has(chapter):
		TutorialRewards.mark(meta, chapter.id, TutorialRewards.STARTED)     # 统一教程 B：账本记「打到一半」（跳过时照样补这一段）
	GalleryLog.on_depart(state)     # GALLERY-01：出征墙挂的就是这一刻的背包
	if road != null:
		road.stamp(state)
	if not _checkpoint_departure(state):
		_reset_run()
		meta = MetaState.from_dict(before, items, meta_rules, tech_defs)
		# 出征页还绑定着原来的仓库和分页；重试前把同一件物品放回原格。
		for inst in taken:
			if warehouse.get_item(inst.uid) == null:
				warehouse.place(inst, inst.origin, inst.rotation, int(pages[inst.uid]))
		meta.warehouse = warehouse
		_notes.resize(note_count)
		run_changed.emit(null)
		return null
	meal_mode = MEAL_POT
	meal_cells = []
	meal_menu = ""
	var reveal := map_reveal
	map_reveal = {}
	var to_map := {"depart": true}     # 作者 12-09：开局进图 = 出征，地图屏放号角
	if not reveal.is_empty():
		to_map["reveal"] = reveal
	_go(Screen.MAP, to_map)
	return state


## FACTION-01：这一章能不能带阵营专精 —— 正式探索（教程、不许带入的切片都不行），营地里有哪一方到了试用的声望
func specialty_open(chapter: ChapterDef) -> bool:
	if meta == null or chapter == null or not chapter.allow_carry_in or not _long_trip(chapter) or not commissions_visible():
		return false
	return Specialties.factions().any(func(f: FactionDef) -> bool: return Specialties.status(meta.commissions, f) != Specialties.LOCKED)


## RACK-01：这张图出发前能不能租背架（教程章不行）
func rack_rental_open(chapter: ChapterDef) -> bool:
	return specialty_open(chapter) and RackRental.open(meta)


## JOINT-02：这一章能不能选联合服务
## RULE-RUN-01：这张图出发前能不能立规矩
func rule_open(chapter: ChapterDef) -> bool:
	return meta != null and (road != null or RuleRunModule.open_for(meta)) and RuleRunModule.applies(chapter) and not tutorial_chapters().has(chapter)


func joint_open(chapter: ChapterDef) -> bool:
	return specialty_open(chapter) and not JointServices.open(meta.commissions).is_empty()


## 测试报告 12-02 P1：出发成功这一刻就有可以接回的一局 —— 先写局内档，再写局外（扣款、拿走的道具、[member MetaState.departed_run]）。
## 两次写之间断掉：局内档的 run_id 对不上局外记的那一局，[method continue_run] 把它作废，局外还是出发前的样子（不会两边都有这笔钱）
func _checkpoint_departure(state: RunState) -> bool:
	state.departed = true
	if not save():
		return false
	meta.departed_run = state.run_id
	return save_meta()


## 切片 v6.14 B02：开局的后端门 —— 挑的预设得是这一章列得出的；不许带入的章，棋盘上除了包和章节补给（[method RunState.supply_left]），
## 只能是这套预设里的东西（件数也算）。空串 = 放行
func start_refusal(chapter: ChapterDef, layout: Array, preset: LoadoutDef) -> String:
	if chapter == null:
		return ""
	if not tutorial_allows(chapter):
		return "章节 %s 还没开：先完成或跳过教程（下一段 %s）" % [chapter.id, tutorial_gate().id]
	if not main_map_open(chapter):
		return "章节 %s 还没开：先击败前一张主图的核心" % chapter.id
	if preset != null and not presets(chapter).has(preset):
		return "预设 %s 不属于章节 %s" % [preset.id, chapter.id]
	for row in layout:     # P05-4：刷新待选的目标不能带出
		if row is Dictionary and (row.get("state", {}) is Dictionary) and ((row.get("state", {}) as Dictionary).has(AffixRefresh.HOLD_KEY) or (row.get("state", {}) as Dictionary).has(AffixRefresh.GUARD_KEY)):
			return "刷新待选的目标不能带出"
		if row is Dictionary and row.get("state", {}) is Dictionary:     # ENVOY-02：押着的不带；展品只能是借到的那件
			var st: Dictionary = row.get("state", {})
			if st.has(ItemInstance.PLEDGED_KEY) or (String(st.get(ItemInstance.ISSUED_KEY, "")) == LoanCase.EXHIBIT \
					and (ExhibitHall.is_out(meta) or StringName(String(row.get("id", ""))) != ExhibitHall.borrowed(meta))):
				return "借展厅：押着的不能带，展品和借的对不上"
	if items != null and Brews.count(layout.map(func(row: Variant) -> ItemDef: return items.get_def(StringName(String(row.get("id", "")))) if row is Dictionary else null)) > Brews.CARRY:
		return "酒水一趟最多带 %d 瓶" % Brews.CARRY     # BREW-01
	var goods := layout.filter(is_cargo_row)     # CARGO-01：只能是接了的那件、那张图
	if goods.size() > 1 or (goods.size() == 1 and StringName(String(goods[0].get("id", ""))) != cargo_for(chapter)):
		return "捎的货和接的对不上"
	var racks := RackRental.count_in(layout)     # RACK-01：一趟一只，声望到了才租得到
	if racks > 1 or (racks > 0 and not rack_rental_open(chapter)):
		return "租不了背架"
	if chapter.allow_carry_in or layout.is_empty() or items == null:
		return ""
	var left := {}
	for id in (preset.items if preset != null else [] as Array[StringName]):
		left[id] = int(left.get(id, 0)) + 1
	var supply := {}
	for id in chapter.starting_items:
		supply[id] = int(supply.get(id, 0)) + 1
	for row in layout:
		if not (row is Dictionary):
			continue
		var id := StringName(String(row.get("id", "")))
		var d := items.get_def(id)
		if d == null or d.is_bag:
			continue
		if bool(row.get(RunState.SUPPLY_KEY, false)) and int(supply.get(id, 0)) > 0:
			supply[id] = int(supply[id]) - 1
		elif int(left.get(id, 0)) > 0:
			left[id] = int(left[id]) - 1
		else:
			return "章节 %s 不许带入，开局棋盘上多了 %s" % [chapter.id, id]
	return ""


#region DAILY-01 今天的路、这周的路（规则 [SameRoad]，走着的那一趟 [RoadTrip]）
## 正走着的那一趟；null = 不在走
var road: RoadTrip = null
## 这周的路头一次撤离给的那件，还没弹「获得」（[MetaScreen] 弹完清掉）
var road_gift: ItemDef = null
var _road_plans: Dictionary = {}


## 木牌挂没挂出来：地图协会到了营地、教程走完了
func road_open() -> bool:
	return meta != null and tutorials_done() and commissions_visible() and Commissions.listed_factions().any(func(f: FactionDef) -> bool: return f.id == AtlasPerks.FACTION)


## 某一天、某一周那一趟带什么（[method SameRoad.plan]）。[param key] 没给 = 眼下的
func road_plan(kind: StringName, key: String = "") -> Dictionary:
	var at := key if key != "" else SameRoad.key_of(kind, SameRoad.today())
	var id := SameRoad.paid_key(kind, at)
	if not _road_plans.has(id):
		_road_plans[id] = SameRoad.plan(kind, at, chapters, characters, items)
	return _road_plans[id]


## 出发。返回开没开成
func start_road(kind: StringName) -> bool:
	if road != null or (run != null and not run.is_over()) or not writable() or has_save():
		return false
	var plan := road_plan(kind)
	var chapter := chapter_of(plan.get("chapter", &""))
	var who := character_of(plan.get("character", &""))
	if chapter == null or who == null or (plan["layout"] as Array).is_empty() or not save_meta():
		return false
	road = RoadTrip.enter(self, plan)
	hires = []
	sluice = {}
	joint = &""
	second_map = false
	use_rubbing = false
	night = false
	next_night = false
	next_weather = &""
	vow = BoardVow.join(plan["rules"])
	var graph := chapter.map_source.resolve(int(plan["seed"]), plan["scale"])
	var spawn := SameRoad.spawn(graph, int(plan["seed"]))
	var state := begin(chapter, null, int(plan["seed"]), [] as Array[int], who, (plan["layout"] as Array).duplicate(true), difficulty_of(SameRoad.DIFFICULTY), plan["scale"], 0, spawn)
	if state == null:
		RoadTrip.drop_files(save_path, meta_path)
		leave_road()
	return state != null


## 换回真的局外（没在走就什么也不做）。走到一半离开的，档留在盘上
func leave_road() -> void:
	if road == null:
		return
	if RunSave.exists(save_path):
		save_meta()
	road.leave(self)
	road = null
#endregion


func has_save() -> bool:
	return RunSave.exists(save_path) or RoadTrip.saved(self)


func save() -> bool:
	if run != null and run.events != null and run.events.current_shop != null:
		run.events.current_shop.cancel_table()     # 290：桌上没成交的东西各回各家再存（不然拿着没付钱的货就存进档了）
	return run != null and not run.is_over() and writable() and _write_run()


## MOD-502：这个路径上的一局是从 `.prev` 读进来的 —— 新的一份落盘并读回核对成功之前不轮换，同 [member prev_guard]
var _run_guard := ""


func _write_run() -> bool:
	var ok := RunSave.write(run, save_path, _run_guard == save_path) == OK
	if ok:
		_run_guard = ""
	return ok


## 存档回主菜单（随时可以离开：开着的店 / 搜索视为离开）。
## [param anyway] 假：存不上就不走，这一局留在手里（清单 172）
func save_and_quit(anyway: bool = true) -> bool:
	var ok := save()
	if not ok and not anyway and run != null and not run.is_over() and writable():
		return false
	to_main_menu()
	return ok


## 287：站在 [param node] 上能不能「托付」—— 人站在这儿、免费撤离点、出口没关、这一局装了托付（[SafeModule]）
func entrust_open(node: MapNode) -> bool:
	return run != null and not run.is_over() and node != null and node == run.current_node() and run.hooks.entrust_open(node)


## 287：在免费撤离点 [param node] 上开托付屏（就是 092 的保险箱屏）。开不了返回 false
func open_safe(node: MapNode) -> bool:
	if not entrust_open(node):
		return false
	_go(Screen.SAFE, {"node": node})
	return true


#region P06-1 信使远程托付
## 信使背囊的定义 id（试验开关开着时开局发一只，见 [method _grant_trial_bags]）
const MESSENGER_ID := &"messenger_pack"
## 整笔做完、存档没写进去（已经退回原样）
const WHY_SAVE_FAILED := "save_failed"
## 试验开关关着
const WHY_OFF := "off"

## 开局直接给的东西（弹窗写给了什么，东西在地上）—— 地图屏开的时候取走（[method take_gifts]）
var _gifts: Array[ItemInstance] = []


## P06 试验开关开着时开局发的包：信使背囊（P06-1）、牺牲匣与旅人的旧背包（P06-2）
const TRIAL_BAGS: Array[StringName] = [&"messenger_pack", &"sacrifice_box", &"travelers_old_pack"]


## P06-1 / P06-2：试验开关开着，[constant TRIAL_BAGS] 里仓库、包架、这次带进来的都还没有的，各发一只放到地上（存档里没有别的入口）。
## 旧背包带 `unique`：哪儿都没有（[UniqueItems]，另看包架）才发 —— 每档唯一
func _grant_trial_bags(state: RunState) -> void:
	if settings == null or not settings.p06_entrust or items == null or state == null or state.storage == null:
		return
	if P06BagAccess.source_on():
		return     # P06-2A：关试验配发、开候选来源（信使背囊、牺牲匣靠探索，旧背包到包架领）
	for id in TRIAL_BAGS:
		var def := items.get_def(id)
		if def == null or _owns_def(state, id) or not UniqueItems.can_give(def, meta, state, items):
			continue
		var inst := ItemInstance.create(def, 0)
		if id == MESSENGER_ID:
			inst.state[ItemInstance.ISSUED_KEY] = "trial"     # QA-Entrust-Gift：配发的信使背囊本体，结算回收、不能卖（牺牲匣、旧背包按 P06-2 照常结算）
		if state.storage.insert(inst):
			state.record_source(inst, "trial")
			_gifts.append(inst)


#region P06-2A 包架领旅人的旧背包
## 现在能不能领：空串 = 能；否则 [P06BagAccess] 的 WHY_*
func old_pack_why() -> String:
	return P06BagAccess.claim_why(meta, items, settings != null and settings.p06_entrust, run != null and not run.is_over())


## 领一只旅人的旧背包进包架，和领取记号一起存档；没写进去整笔退回。成了返回空串，否则原因
func claim_old_pack() -> String:
	var why := old_pack_why()
	if why != "":
		return why
	var got := P06BagAccess.claim(meta, items)
	if got.is_empty():
		return P06BagAccess.WHY_NO_ROOM
	if not save_meta():
		P06BagAccess.undo(meta, got)
		return P06BagAccess.WHY_SAVE_FAILED
	return ""
#endregion


## 仓库、包架、待置入的棋盘、这一局手上有没有这种东西
func _owns_def(state: RunState, id: StringName) -> bool:
	if meta != null:
		if meta.rack != null and meta.rack.count_of(id) > 0:
			return true
		if meta.warehouse.items().any(func(i): return (i as ItemInstance).def.id == id):
			return true
		if meta.board != null and meta.board.items().any(func(i): return (i as ItemInstance).def.id == id):
			return true
	return state._owned_now().any(func(i): return (i as ItemInstance).def.id == id)


## 地图屏开的时候取走开局给的东西（只给一次）
func take_gifts() -> Array[ItemInstance]:
	var out := _gifts.duplicate()
	_gifts.clear()
	return out


## 现在能不能打开信使托付（不看是哪一件）：能 = 空串，否则原因（[constant WHY_OFF] 或 [SafeModule] 的 WHY_*）
func remote_entrust_why() -> String:
	if settings == null or not settings.p06_entrust:
		return WHY_OFF
	var safe := SafeModule.of(run)
	if safe == null:
		return SafeModule.WHY_OVER
	return safe.remote_why()


## 打开信使托付屏（叠在地图上，和托付屏一样）。开不了返回 false
func open_remote_entrust() -> bool:
	if remote_entrust_why() != "":
		return false
	_go(Screen.MESSENGER, {})
	return true


## 只读预览 [param uid] 远程托付会落在哪（[method SafeModule.remote_plan]）；开关关着 why = off
func remote_entrust_plan(uid: int) -> Dictionary:
	var safe := SafeModule.of(run)
	if settings == null or not settings.p06_entrust or safe == null:
		return {"why": WHY_OFF if safe != null else SafeModule.WHY_OVER, "uid": uid, "key": ""}
	return safe.remote_plan(uid)


## 确认远程托付：模块里一起做完（拿出、清临时层、放进、封存、记次），再存档。存档写不进就整笔退回原样。
## 返回原因：空 = 送出并存好了
func remote_entrust(uid: int, key: String) -> String:
	if settings == null or not settings.p06_entrust:
		return WHY_OFF
	var safe := SafeModule.of(run)
	if safe == null:
		return SafeModule.WHY_OVER
	var done := safe.remote_entrust(uid, key)
	if String(done["why"]) != "":
		return String(done["why"])
	if writable() and not save():
		safe.undo_remote(done["undo"])
		return WHY_SAVE_FAILED
	return ""
#endregion


## 092（作者定）：关上保险箱 —— 287 起叫托付：新放的几件交出去（拿不回来），屏关掉；没有新放的只是收起。返回交没交
func close_safe() -> bool:
	if run == null:
		return false
	var safe := SafeModule.of(run)     # 101：保险箱的状态在模块里
	var locked := safe != null and safe.lock()
	if locked:
		_go(Screen.MAP, {})
	else:
		hide_overlay()
	return locked


## 154：宝箱的锁开了（开锁画面的进度走满、开箱动画播完）：开搜索会话、搜一次、给看搜索屏。返回开了没有
func open_chest(node: MapNode = null) -> bool:
	if run == null or run.is_over():
		return false
	var target := node if node != null else run.current_node()
	if not run.events.open_chest(target):
		return false
	SeenEvents.note_chest(meta)     # SEEN-01
	_flush()
	return true


## CHEST-01：用一件布缠住箱子上的铃
func muffle_chest(node: MapNode) -> bool:
	return run != null and ChestTemper.muffle(run, node)


## CHEST-01：花行动钟撬开夹层，接着给看里面两件
func pry_chest(node: MapNode) -> bool:
	if run == null or run.is_over() or not ChestTemper.pry(run, node):
		return false
	_flush()
	return true


## SEARCH-01：在架子、枯井、兽窝上动一次手（拿第 [param arg] 件 / 往下放一层），花一次搜索的时间。做完存档，读档不能反悔
func spot_act(act: StringName, arg := 0) -> bool:
	if run == null or screen != Screen.SPOT or run.is_over() or not run.events.spot_act(run.current_node(), act, arg):
		return false
	save()
	_flush()
	return true


## CHEST-01：把 [param uids] 放上秤盘；够重就开，放上去的留在里面
func pay_scale(node: MapNode, uids: Array[int]) -> bool:
	if run == null or run.is_over() or not ChestTemper.pay(run, node, uids):
		return false
	_flush()
	return true


## SEARCH-01：把枯井的桶提上来，桶里的落到脚下
func well_raise() -> bool:
	if run == null or screen != Screen.SPOT or run.is_over() or not run.events.well_raise(run.current_node()):
		return false
	save()
	_go(Screen.MAP)
	_flush()
	return true


## COLLECTOR-03 收藏家【私人商店】：地图上、战前准备屏上叫随行商人（战斗中没有入口）。空串 = 开了，否则是原因
func open_private_shop() -> String:
	if run == null or screen not in [Screen.MAP, Screen.PREBATTLE]:
		return "screen"
	if screen == Screen.MAP and run.phase != RunState.Phase.ON_MAP:
		return "screen"
	var why := PrivateShop.reason(run)
	if why != "":
		return why
	if PrivateShop.open(run) == null:
		return "none"
	_flush()
	return ""


## 154：没开锁就离开宝箱屏 —— 回地图，点不算用过（站着能再开，走开再回来也能开）
func leave_chest() -> bool:
	return hide_overlay()


## 175 补充二：在休息点 [param node] 上打开铸炉。194 起玩家走休息点事件的「铸炉」选项（[OpenForge]），这里留给测试 / 调试台。
## 铸炉屏（「铁炉」，改造 D 起只有铸炉）铸过了就不开。不是休息点返回 false
func open_forge(node: MapNode) -> bool:
	if run == null or run.is_over() or node == null or NodeEvents.effective_type(node) != &"rest" or not NodeEvents.hearth_open(node):
		return false
	_go(Screen.FORGE, {"node": node})
	return true


## 175：离开铸炉屏（接着看排着的，没有就回地图；没铸过的还能再开）
func leave_forge() -> bool:
	if run == null or screen != Screen.FORGE:
		return false
	var here := run.current_node()
	if _queue.is_empty() and here != null and not here.is_visited() and not run.is_over() and run.events.pending_event() == null \
			and NodeEvents.effective_type(here) == &"rest":
		run.events.handle(here)     # 196（待定 2 A）：休息点还有没用的 —— 回营地
	_flush()
	return true


## 175 / MOD-237：在铸炉 [param node] 上把三件（时机、效果、数值槽，各在 [param from] 里：这一局的棋盘或地上，原件不挪）熔铸成一枚铸牌。
## 走 [Mod208ForgeToken]：核当前局、脚下这座炉、原容器、三件互异、锁、开关；成品先试棋盘（按扣料后的空位）、放不下再地上；
## 扣料、成品落位、熄炉、写局档一次提交，写不成全部退回原样（三件回原位、牌拿走、炉不熄），可以再试。
## 返回落进棋盘 / 地上的那枚铸牌（没铸成 null，原因在 [member last_forge]）。[param req] 同一请求号成了只做一次
func forge_token(node: MapNode, timing: ItemInstance, effect: ItemInstance, value: ItemInstance, from: Array, req: String = "") -> ItemInstance:
	last_forge = {}
	if run == null:
		last_forge = {"ok": false, "why": Mod208ForgeToken.NO_RUN}
		return null
	var desk := forge_desk()
	var picks := [timing, effect, value]
	var to: ItemContainer = run.board
	var q := desk.quote(node, picks, from, to)
	if not bool(q["ok"]) and String(q["why"]) == Mod208ForgeToken.NO_ROOM:
		to = run.storage
		q = desk.quote(node, picks, from, to)
	if not bool(q["ok"]):
		last_forge = {"ok": false, "why": String(q["why"]), "slots": q["slots"]}
		return null
	var r := desk.confirm(node, q["ticket"], req)
	last_forge = r
	if not bool(r["ok"]):
		return null
	var holder := run.holder_of(int(r["token_uid"]))
	return holder.get_item(int(r["token_uid"])) if holder != null else null


## MOD-237：最近一次铸牌的回执（[method Mod208ForgeToken.confirm] 的字段；没铸成 ok = false、why = mod208:*）
var last_forge: Dictionary = {}
var _forge_desk: Mod208ForgeToken = null


## 这一局的铸牌台（同一 GameFlow 共用一份，请求号回执记在它上面）
func forge_desk() -> Mod208ForgeToken:
	if _forge_desk == null:
		_forge_desk = Mod208ForgeToken.new(self)
	return _forge_desk


## 305：玩家知道这张配方吗 —— 一局里看这一局 + 局外（[method RunState.knows_recipe]），局外只看局外
func knows_recipe(id: StringName) -> bool:
	return run.knows_recipe(id) if run != null else (meta != null and meta.lore.knows_recipe(id))


## 305：玩家认识这件道具吗（同上）
func has_met(id: StringName) -> bool:
	if run != null:
		return run.has_met(id)
	if meta == null:
		return false
	for f in FusionResolve.family(items, id, faith_defs.keys()):
		if meta.lore.has_met(f):
			return true
	return false


## 093：关掉神坛屏（回地图；站着还能再开，除非用过特殊操作）
func close_altar() -> void:
	if run == null:
		return
	_go(Screen.MAP, {})
	var here := run.current_node()
	if here != null and not here.is_visited() and not run.is_over() and run.events.pending_event() == null:
		run.events.handle(here)     # 093：神坛上把这个点改造成别的了：立刻发生；196：还是没用完的休息点就回营地
	_flush()


#region 求饶（256）
## 天平上成交：[param coins] 从钱包出，[param given] 是托盘上的道具（屏已经把它们从包里拿出来了，成交就丢掉）。
## 返回空串 = 成交；否则是原因（什么都不动）
## P07-L1-04：无信的安德烈乌斯持谈判 / 讨个价时，[param deal] 是天平屏确认的那一刻（[method P07FaithlessRun.stamp]，空 = 不讨价、谈判照样自动算）；
## 对不上就先拒绝（什么都不动），成交后讨个价真省了钱才扣一次偷袭
func pay_ransom(coins: int, given: Array = [], deal: Dictionary = {}) -> String:
	if run == null or run.is_over():
		return UiText.t("ransom.none")
	var plan := P07FaithlessRun.plan(run, given, deal)
	if String(plan["reason"]) != "":
		return P07FaithlessRun.tx("stale")
	var why := run.events.pay_ransom(coins, given, int(plan["credit"]))
	if why == "":
		P07FaithlessRun.after_pay(run, plan)
		save()
		_flush()
	return why


## 不求饶（关窗、按「不求饶」）：照原来扣体力，扣到底就战败
func refuse_ransom() -> bool:
	if run == null or not run.events.refuse_ransom():
		return false
	if not run.is_over():
		save()
	_flush()
	return true
#endregion


## 136：角色带的「脱身」技能（没有 = null）
func slip_skill() -> RunSkill:
	if run == null or run.skills == null:
		return null
	for d in run.skills.defs:
		if d is SlipSkill:
			return d
	return null


## 256：战前屏上有键的主动技能（安德烈乌斯的偷袭）；没有返回 null
func prebattle_skill() -> RunSkill:
	if run == null or run.skills == null:
		return null
	for d in run.skills.defs:
		if d != null and d.is_active() and d.show_prebattle:
			return d
	return null


## 256：战前屏上按「偷袭」：用掉一次（立旗：开打时敌人先失去几成生命），然后照「开战」那条路打。返回空串 = 打了
func ambush_battle() -> String:
	var d := prebattle_skill()
	if d == null:
		return UiText.t("log.no_skill")
	if run.events.pending_battle.is_empty():
		return UiText.t("pre.no_battle")
	var why := run.use_skill(d.id)
	if why != "":
		return why
	return "" if start_battle() else UiText.t("pre.no_battle")


## 136：战前准备屏上按「溜走」：这一场不打（点用过、没战利品、不扣体力），然后往下走（回地图或下一屏）。返回空串 = 溜了，否则是原因
func slip_battle() -> String:
	var d := slip_skill()
	if d == null:
		return UiText.t("log.no_slip_skill")
	var why := run.use_skill(d.id)
	if why != "":
		return why
	_flush()
	return ""


## 248：战前准备屏的「退回」能不能按：空串 = 能。序章（不走开局屏的章）的强制战斗不给，其余看 [method NodeEvents.retreat_reason]
func retreat_reason() -> String:
	if run == null:
		return UiText.t("log.no_run")
	if run.chapter != null and run.chapter.skip_setup:
		return UiText.t("pre.no_retreat")
	if P07EncounterActions.pending_fixed(run) != null:
		return UiText.t("pre.no_retreat")     # P07-L1-16：这一趟的固定战点改为「逃跑」（[method escape_battle]）
	return run.events.retreat_reason()


## P07-L1-16：战前屏「逃跑」那一键现在的样子（[method P07EncounterActions.escape_view]；不给 = shown 为 false，照旧「退回」）
func escape_view() -> Dictionary:
	if run == null:
		return {"shown": false}
	return P07EncounterActions.escape_view(run)


## P07-L1-16：按「逃跑」（[param view] = 这一页建起时的 [method escape_view]，空 = 现在的）。成功：等着的一场清掉、人留在点上、
## 存档、回地图；没逃掉：立刻开战。同一个确认再按一次只回第一次的结果。返回 [method P07EncounterActions.escape] 的结果
func escape_battle(view: Dictionary = {}) -> Dictionary:
	if run == null:
		return {"ok": false, "why": P07EncounterActions.X_OFF}
	var v := view if not view.is_empty() else escape_view()
	var snap := P07EncounterActions.snapshot(run)
	var node := P07EncounterActions.pending_fixed(run)
	var res := P07EncounterActions.escape(run, v)
	if not bool(res["ok"]) or bool(res["replay"]):
		return res
	P07AndreusTen.acted(run, node)     # P07-L1-18：对它出过手，之后不能再探
	if String(res["outcome"]) == P07ActionLedger.O_STAY:
		# QA-Action-Ledger（L1-16）：写成档才算逃掉 —— 没写成就把待战、停留点、次数和这次请求放回去，页面不动，原样可再按
		if not save():
			P07EncounterActions.restore(run, snap)
			return {"ok": false, "why": P07EncounterActions.X_SAVE, "act": res["act"], "outcome": "", "pct": res["pct"],
				"roll": res["roll"], "replay": false}
		if recorder != null:
			recorder.record(run)
		_flush()
	else:
		start_battle()     # 没逃掉：直接开战，不另罚、不再给第二个选择
	return res


## P07-L1-17：战前屏「偷取」那一键现在的样子（[method P07TheftSettlement.view]；不给 = shown 为 false）
func steal_view() -> Dictionary:
	if run == null:
		return {"shown": false}
	return P07TheftSettlement.view(run)


## ANDREUS-02 识货：战前屏上偷之前看见的下一手（[method P07AndreusTen.peek]）。第一次看会锁定这个敌人的原批次，锁了就存档
func steal_peek() -> Dictionary:
	if run == null:
		return {"shown": false}
	var before := (run.theft_settlement.get("foes", {}) as Dictionary).size()
	var out := P07AndreusTen.peek(run)
	if (run.theft_settlement.get("foes", {}) as Dictionary).size() != before:
		save()
	return out


## P07-L1-17：按下「偷取」（[param v] = 按下时那一页的样子）。偷中 = 给候选（选物由 [method steal_pick]）；失手 = 被抓，
## 只能迎战；查空 = 不扣不掷。写下后存档。同一确认再按只回第一次的结果
func steal(v: Dictionary) -> Dictionary:
	if run == null:
		return {"ok": false, "why": P07TheftSettlement.X_OFF}
	var node := P07EncounterActions.pending_fixed(run)
	var snap := _theft_snap()
	var res := P07TheftSettlement.steal(run, v)
	if bool(res.get("ok", false)) and not bool(res.get("empty", false)):
		P07AndreusTen.acted(run, node)     # P07-L1-18：偷过就不能再探
	if (bool(res.get("ok", false)) or bool(res.get("empty", false))) and not save() and not bool(res.get("replay", false)):
		_theft_restore(snap)     # QA-Action-Ledger：没写成档 = 这一手没发生（掷骰由这次接敌的种子定，再按结果不变）
		return {"ok": false, "why": P07TheftSettlement.X_SAVE, "hit": false, "empty": false, "replay": false}
	if not bool(res.get("replay", false)) and (bool(res.get("empty", false)) or (bool(res.get("ok", false)) and not bool(res.get("hit", false)))):
		_go(Screen.PREBATTLE, _prebattle_payload())     # 查空 / 失手被抓：这一页重排（偷取灰掉；被抓只剩开战）
	return res


## P07-L1-17：从这一手的候选里拿 [param key]：这件放进战利品让玩家收进背包（整理），收完回到战前屏（同一敌人）。
## 返回拿到的实例（没拿成 = null）
func steal_pick(key: String) -> ItemInstance:
	if run == null:
		return null
	var snap := _theft_snap()
	var inst := P07TheftSettlement.pick(run, key)
	if inst == null:
		return null
	var haul := run.node_rules.search.haul_board if run.node_rules != null and run.node_rules.search != null else Vector2i(6, 4)
	var box := GridInventory.new(haul, 0, false)
	var guard := 0
	while not box.try_add(inst) and guard < 16:
		guard += 1
		box = GridInventory.new(box.size + Vector2i(1, 1), 0, false)
	run._offer_loot(box, false)     # 锁定时已编号、上过词条：不再上一次
	if not save():
		_theft_restore(snap)     # QA-Action-Ledger：没写成档 = 没拿，候选还在，可以再选
		return null
	_flush()
	return inst


## QA-Action-Ledger：偷取和选物会改到的局内状态 —— [method _ten_snap] 那几样，加上偷取原池、技能次数、待取的战利品、
## 物品来源和排着的屏。写档没成功时按它放回
func _theft_snap() -> Dictionary:
	return _ten_snap().merged({"theft": run.theft_settlement.duplicate(true), "loot": run.pending_loot,
		"commits": run.loot_commits, "sources": run.item_sources.duplicate(true), "queue": _queue.duplicate(),
		"uses": run.skills.uses_left.duplicate(true) if run.skills != null else {},
		"spent": run.skills.spent.duplicate(true) if run.skills != null else {}})


func _theft_restore(snap: Dictionary) -> void:
	_ten_restore(snap)
	run.theft_settlement = (snap["theft"] as Dictionary).duplicate(true)
	run.pending_loot = snap["loot"]
	run.loot_commits = int(snap["commits"])
	run.item_sources = (snap["sources"] as Dictionary).duplicate(true)
	_queue.assign(snap["queue"])
	if run.skills != null:
		run.skills.uses_left = (snap["uses"] as Dictionary).duplicate(true)
		run.skills.spent = (snap["spent"] as Dictionary).duplicate(true)
		run.skills.changed.emit()


## P07-L1-18：战前屏「趁乱脱身」那一键的样子（[method P07AndreusTen.chaos_view]；不给 = shown 为 false）
func chaos_view() -> Dictionary:
	if run == null:
		return {"shown": false}
	return P07AndreusTen.chaos_view(run)


## P07-L1-18：按「趁乱脱身」（[param v] = 按下时那一页的样子）。成功：留在点上、所得照留、存档回地图；
## 失败：立刻开战（不再给溜走或假退）。同一确认再按只回第一次的结果。返回 [method P07AndreusTen.chaos] 的结果
func chaos_escape(v: Dictionary) -> Dictionary:
	if run == null:
		return {"ok": false, "why": P07AndreusTen.X_OFF}
	var snap := _ten_snap()
	var res := P07AndreusTen.chaos(run, v)
	if not bool(res["ok"]) or bool(res["replay"]):
		return res
	if not save():
		# QA-Action-Ledger ten-write：写成档才算数 —— 没写成就把次数账、十牌记录和待战放回，不回地图、不开战，这一页原样可再按
		# （掷骰由这次接敌的种子定，再按结果不变）
		_ten_restore(snap)
		return {"ok": false, "why": P07AndreusTen.X_SAVE, "go": "", "pct": int(res["pct"]), "roll": int(res["roll"]), "replay": false}
	if String(res["go"]) == P07EscapeOddsTry.GO_STAY:
		if recorder != null:
			recorder.record(run)
		_flush()
	else:
		start_battle()
	return res


## QA-Action-Ledger ten-write：趁乱脱身会改到的局内状态 —— 次数账与停留点、十牌记录（判定、出过手）、待战。写档没成功时按它放回
func _ten_snap() -> Dictionary:
	var out := {"actions": run.encounter_actions.duplicate(true), "ten": run.andreus_ten.duplicate(true)}
	if run.events != null:
		out["pending"] = run.events.pending_battle.duplicate(true)
	return out


func _ten_restore(snap: Dictionary) -> void:
	run.encounter_actions = (snap["actions"] as Dictionary).duplicate(true)
	run.andreus_ten = (snap["ten"] as Dictionary).duplicate(true)
	if run.events != null and snap.has("pending"):
		run.events.pending_battle = (snap["pending"] as Dictionary).duplicate(true)


## P07-L1-18 A2：按十牌「抢先一步」（和 L1-08 的 [method rush_battle] 不同）：照偷袭用掉一次，这一场偷袭基础削血改 20%、先出手的那件武器早 1.5 秒（[method P07AndreusTen.arm_rush]）
func ten_rush_battle() -> String:
	if run == null or not P07AndreusTen.arm_rush(run):
		return P07AndreusTen.tx(P07AndreusTen.X_NO_CARD)
	var why := ambush_battle()
	if why != "":
		run.andreus_ten.erase("rush")
	return why


## P07-L1-18 A2：按「假退迎战」：这一场带两次必闪（[method P07AndreusTen.arm_feint]；收掉已立旗的偷袭，不扣次），然后开战
func feint_fight() -> bool:
	if run == null or run.events.pending_battle.is_empty() or not P07AndreusTen.arm_feint(run):
		return false
	return start_battle()


## P07-L1-18：地图上站在目标旁边付 [param n] 点探头（[method P07AndreusTen.probe]）。付了：存档；猎手追上来先打猎手，
## 倒计时归零照原样判负。返回空串 = 付了；[constant P07AndreusTen.X_SAVE] = 写档没成功，整局已退回付之前（地图页重建）
func ten_probe(target_id: int, n: int) -> String:
	if run == null or run.map == null or not run.map.has_node(target_id):
		return P07AndreusTen.X_OFF
	var pre := P07AndreusTen.probe_why(run, run.map.get_node(target_id), n)
	if pre != "":
		return pre
	# QA-Action-Ledger ten-write：探头推动时间（倒计时、侵蚀、脚下结算、猎手、走到的记录都跟着走），逐项放回容易漏 ——
	# 付之前把整局按存档的内容记一份，写档没成功就整局退回这一份（和读档同一条路），地图页重建，探头框说没生效
	var before := RunSave.to_text(run)
	var why := P07AndreusTen.probe(run, run.map.get_node(target_id), n)
	if why != "":
		return why
	if not run.is_over() and not save():
		var back := RunSave.from_text(before, items, enemies, sets)
		if back != null:
			_adopt(back)
			_go(Screen.MAP, {"rebuild": true, "probe_failed": {"target": target_id, "n": n}})
			return P07AndreusTen.X_SAVE
		push_warning("GameFlow.ten_probe: 写档没成功，退回付之前也没成（照原样继续）")
	_flush()
	return ""


## P07-L1-16：脱身后还站在点上，按「再次挑战」：这一场重新等着开打（战前屏，新一次接敌）。返回空串 = 开了
func rechallenge() -> String:
	if run == null:
		return P07EncounterActions.X_OFF
	var why := P07EncounterActions.rechallenge(run)
	if why == "":
		_flush()
	return why


## 248：按「退回」：这一场先不打，人退回上一个点（照走一步），然后往下走（回地图，或退回去那一步引出的下一屏）。返回空串 = 退了
func retreat_battle() -> String:
	var why := retreat_reason()
	if why != "":
		return why
	if not run.events.retreat_pending_battle():
		return UiText.t("pre.no_retreat")
	if recorder != null:
		recorder.record(run)
	save()     # 和走一步一样：人挪到了点上就存
	_flush()
	return ""


## GUILD-02：战前屏的「放归」：这一场不打，然后往下走。返回放没放
func release_beast() -> bool:
	var guild := GuildModule.of(run)
	if guild == null or not guild.release():
		return false
	if recorder != null:
		recorder.record(run)
	save()
	_flush()
	return true


## GUILD-02：猎饵屋买一份猎饵。返回没买成的原因（空 = 买了，存盘）
func buy_bait() -> String:
	var why := camp_why("commission.take")
	if why == "":
		why = GuildPerks.buy(meta, items)
	if why == "":
		save_meta()
	return why


## ESCAPE-BAG-01：扔掉逃生袋（[method EscapeBag.throw]）：扔成了存一次，然后往下走。返回空串 = 扔成了，否则是玩家看的原因
func throw_bag(bag_uid: int, effect: String, target: int, key: String) -> String:
	if run == null:
		return UiText.t("log.no_run")
	var why := EscapeBag.throw(run, bag_uid, effect, target, key)
	if why != "":
		return EscapeBag.reason_text(run, why, bag_uid)
	if recorder != null:
		recorder.record(run)
	save()
	_flush()
	return ""


## SCAV-MAKE-01【临时拼装】：照蓝图 [param blue] 用三件原件 [param rows] 做一件，成品放在脚下。返回 {why, item}（why 空串 = 做成了）
func assemble(rows: Array, blue: String) -> Dictionary:
	var got: Dictionary = preload("res://core/run/scavenger_make.gd").make(run, rows, blue)
	if got["why"] == "":
		if recorder != null:
			recorder.record(run)
		save()     # 不换屏：台面留着，可以接着拼下一件
	return got


## COMM-02：在脚下留下委托要的那一件。返回留下的道具名，没留成 = 空串
func leave_commission_item() -> String:
	var mod := CommissionModule.of(run)
	var inst := mod.leave_ready() if mod != null else null
	if inst == null:
		return ""
	var said := Names.of(inst.def)
	mod.leave()
	if recorder != null:
		recorder.record(run)
	save()
	_flush()
	return said


#region SIGN-01 立一块牌子（[RoadSigns]）
func plant_sign(tiles: Array, swap: int = 0) -> bool:
	if screen != Screen.MAP or run == null or RoadSigns.put(run, tiles, Time.get_date_string_from_system(), swap) != "":
		return false
	_sign_saved()
	return true


## 返回搬到脚下几件
func gather_at_sign() -> int:
	var n := RoadSigns.gather(run) if screen == Screen.MAP and run != null else 0
	if n > 0:
		_sign_saved()
	return n


func _sign_saved() -> void:
	if recorder != null:
		recorder.record(run)
	save()
	_flush()


## 营地里那一对说完了，记住不再说
func hear_sign_talk() -> Array:
	var pair := RoadSigns.talk_waiting(meta) if meta != null else ""
	if pair == "":
		return []
	meta.sign_talks[pair] = true
	save_meta()
	return RoadSignText.talk(pair)
#endregion


## SCENE-01：救援短链这一步（接包裹 / 交包裹）。返回空串 = 做了，否则是玩家看的原因
func rescue_step() -> String:
	var act := RescueParcel.action(run) if run != null else ""
	return _scene_done(RescueParcel.tx(RescueParcel.take(run) if act == "take" else RescueParcel.give(run))) if run != null else UiText.t("log.no_run")


## SCENE-01：在失火的神坛提前改信（用掉这一趟唯一一次）
func shrine_convert(god: StringName) -> String:
	return _scene_done(ShrineFire.tx(ShrineFire.convert_to(run, god))) if run != null else UiText.t("log.no_run")


## SCENE-01：救下失火的神坛里那件材料，留着改信
func shrine_save() -> String:
	return _scene_done(ShrineFire.tx(ShrineFire.save_goods(run))) if run != null else UiText.t("log.no_run")


func _scene_done(why: String) -> String:
	if why != "":
		return why
	if recorder != null:
		recorder.record(run)
	save()
	_flush()
	return ""


## COLLECTOR-07：收藏家凭贵宾通行证花钱绕行（敌人留着）。返回空串 = 绕开了，否则是玩家看的原因
func collector_detour() -> String:
	if run == null:
		return UiText.t("log.no_run")
	var why := preload("res://core/run/roles/collector_curation.gd").detour(run)
	if why != "":
		return why
	if recorder != null:
		recorder.record(run)
	save()
	_flush()
	return ""


## ROLE-MERCHANT-01：行商在战前屏「绕行」（普通战斗多花 1 时间、精英 2；敌人留着）。返回空串 = 绕开了，否则是玩家看的原因
func merchant_detour() -> String:
	if run == null:
		return UiText.t("log.no_run")
	var why := MerchantRoute.detour(run)
	if why != "":
		return MerchantRoute.reason_text(why, run)
	if recorder != null:
		recorder.record(run)
	save()
	_flush()
	return ""


## GLOVE-01：穿着软底鞋，从普通战斗点旁边走过去。返回走没走成
func walk_past() -> bool:
	if not BootsRun.pass_by(run):
		return false
	if recorder != null:
		recorder.record(run)
	save()
	_flush()
	return true


## ROLE-MERCHANT-01：首领面前「谈判过关」：付钱、记首胜开下一张主图、直接撤离结算。返回空串 = 过了
func merchant_pass() -> String:
	if run == null:
		return UiText.t("log.no_run")
	var why := MerchantRoute.pass_core(run)
	if why != "":
		return MerchantRoute.reason_text(why, run)
	save()
	_flush()
	return ""


## ROLE-MERCHANT-01：放弃进行中的运输单（下一单在当前点开）。返回空串 = 放弃了
func merchant_abandon(n: int = -1) -> String:
	if run == null:
		return UiText.t("log.no_run")
	var why := MerchantRoute.abandon(run, n)
	if why != "":
		return MerchantRoute.reason_text(why, run)
	save()
	return ""


## MERCHANT-02【挑终点】：给第 [param n] 单定终点，[param far] = 远的那个。返回空串 = 定了
func merchant_pick(n: int, far: bool) -> String:
	if run == null:
		return UiText.t("log.no_run")
	var why := MerchantRoute.pick_dest(run, n, far)
	if why != "":
		return MerchantRoute.reason_text(why, run)
	save()
	return ""


## 147：用腰带里的一个（地图屏 / 战前准备屏；160 补一：按随身技能的 id）。用了、而且等着开打的那一场因此没了（烟雾弹）就往下走。
## 返回空串 = 用了，否则是原因
func use_belt(skill_id: StringName) -> String:
	if run == null:
		return UiText.t("log.no_run")
	var had_battle := not run.events.pending_battle.is_empty()
	var why := run.hooks.belt_use(skill_id)
	if why == "" and ((had_battle and run.events.pending_battle.is_empty()) or run.events.pending_event() != null):
		save()
		_flush()     # 大地之神【扎营】：脚下变成休息点、当场休息（休息点的事件屏）
	return why


## 大地之神【穿行】：攒着那一次时点 3 步之内的点 = 传过去（计一步、和走过去一样进点）。走不了返回 false
## P07-1E：现在这次普通选牌要不要附「分担防护」试用。返回窗口键（界面留着，跳过 / 接受时原样交回）；不附 = 空串
func earth_trial_offer() -> String:
	if run == null or run.is_over():
		return ""
	var w := P07EarthTrial.offer(run)
	if w != "":
		save()
	return w


## P07-1E：跳过 / 接受这一时机的试用（[param w] = 附试用那一刻的窗口键）。返回 1B 的原因
func earth_trial_answer(w: String, accept: bool) -> String:
	if run == null or run.is_over():
		return ""
	var why := P07EarthTrial.answer(run, w, accept)
	save()
	return why


## P07-L1-03：现在这次普通选牌要不要附狩猎「分标」试用。返回窗口键；不附 = 空串
func hunt_run_offer() -> String:
	if run == null or run.is_over():
		return ""
	var w := P07HuntRun.offer(run)
	if w != "":
		save()
	return w


## P07-L1-03：跳过 / 接受这一时机的「分标」试用
func hunt_run_answer(w: String, accept: bool) -> String:
	if run == null or run.is_over():
		return ""
	var why := P07HuntRun.answer(run, w, accept)
	save()
	return why


## P07-L1-03：战前确认分标（副目标 [param second]，主目标 [param main] 空 = 原推荐）。返回原因（[constant P07HuntRun.REASON_SET] = 定了）
func hunt_run_submit(second: String, main: String = "") -> String:
	if run == null or run.is_over():
		return ""
	var why := P07HuntRun.submit(run, second, main)
	if why == P07HuntRun.REASON_SET:
		save()
	return why


## P07-L1-03：取消战前定的分标（不消耗）
func hunt_run_cancel() -> void:
	if run != null:
		P07HuntRun.cancel(run)
		save()


## P07-L1-03：狩猎「已发现【分标】」能不能在万神院读写（候选开关开着、账号已发现）—— 给 L1-06 的入口用
func hunt_memory_open() -> bool:
	return settings != null and settings.p07_faith_runs and P07HuntRun.discovered(meta)


## P07-L1-03：开 / 关「下趟奉狩猎时可选用」。写不成就退回原值，返回成没成（不追改在途远征）
func hunt_memory_prefer(value: bool) -> bool:
	if not hunt_memory_open():
		return false
	var old := meta.hunt_share.duplicate()
	if not P07HuntRun.set_prefer(meta, value) or old == meta.hunt_share:
		return true
	if save_meta():
		return true
	meta.hunt_share = old
	return false


## P07-L1-05：现在这次普通选牌要不要附日神「借明」。返回窗口键；不附 = 空串
func sun_run_offer() -> String:
	if run == null or run.is_over():
		return ""
	var w := P07SunRun.offer(run)
	if w != "":
		save()
	return w


## P07-L1-10：现在这次普通选牌要不要附蛮神「压怒」。返回窗口键；不附 = 空串
func brute_delay_run_offer() -> String:
	if run == null or run.is_over():
		return ""
	var w := P07BruteDelayRun.offer(run)
	if w != "":
		save()
	return w


## P07-L1-10：跳过 / 接受这一时机的「压怒」
func brute_delay_run_answer(w: String, accept: bool) -> String:
	if run == null or run.is_over():
		return ""
	var why := P07BruteDelayRun.answer(run, w, accept)
	save()
	return why


## P07-L1-11：现在这次普通选牌要不要附自然「接枝」。返回窗口键；不附 = 空串
func nature_graft_run_offer() -> String:
	if run == null or run.is_over():
		return ""
	var w := P07NatureGraftRun.offer(run)
	if w != "":
		save()
	return w


## P07-L1-11：跳过 / 接受这一时机的「接枝」
func nature_graft_run_answer(w: String, accept: bool) -> String:
	if run == null or run.is_over():
		return ""
	var why := P07NatureGraftRun.answer(run, w, accept)
	save()
	return why


## P07-L1-12：现在这次普通选牌要不要附技巧「让手」。返回窗口键；不附 = 空串
func skill_yield_run_offer() -> String:
	if run == null or run.is_over():
		return ""
	var w := P07SkillYieldRun.offer(run)
	if w != "":
		save()
	return w


## P07-L1-12：跳过 / 接受这一时机的「让手」
func skill_yield_run_answer(w: String, accept: bool) -> String:
	if run == null or run.is_over():
		return ""
	var why := P07SkillYieldRun.answer(run, w, accept)
	save()
	return why


## P07-L1-12：战前屏定下「X 让给 Y」。返回空串 = 定下并存盘；否则是原因（R_* 的字符串），什么都不动
func skill_yield_set(yielder: int, receiver: int) -> String:
	if run == null or run.is_over():
		return P07SkillYieldRun.REASON_NOT_SKILL
	var why := P07SkillYieldRun.set_plan(run, yielder, receiver)
	if why == "":
		save()
	return why


## P07-L1-12：战前屏「取消让手」（存盘）
func skill_yield_clear() -> void:
	if run == null or run.is_over():
		return
	P07SkillYieldRun.clear_plan(run)
	save()


## P07-L1-05：跳过 / 接受这一时机的「借明」
func sun_run_answer(w: String, accept: bool) -> String:
	if run == null or run.is_over():
		return ""
	var why := P07SunRun.answer(run, w, accept)
	save()
	return why


## P07-L1-05：战前确认借明（接收的武器 [param uid]）。返回原因（[constant P07SunRun.REASON_SET] = 定了）
func sun_run_submit(uid: int) -> String:
	if run == null or run.is_over():
		return ""
	var why := P07SunRun.submit(run, uid)
	if why == P07SunRun.REASON_SET:
		save()
	return why


## P07-L1-05：取消战前定的借明（不消耗）
func sun_run_cancel() -> void:
	if run != null:
		P07SunRun.cancel(run)
		save()


## P07-L1-12：万神院给不给「已发现【让手】」那一行（候选开关开着、账号已发现）
func skill_memory_open() -> bool:
	return settings != null and settings.p07_faith_runs and P07SkillYieldRun.discovered(meta)


## P07-L1-12：开 / 关「下趟奉技巧时在选牌处给出」。写不成就退回原值，返回成没成（不追改在途远征）
func skill_memory_prefer(value: bool) -> bool:
	if not skill_memory_open():
		return false
	var old := meta.skill_share.duplicate()
	if not P07SkillYieldRun.set_prefer(meta, value) or old == meta.skill_share:
		return true
	if save_meta():
		return true
	meta.skill_share = old
	return false


## P07-L1-11：万神院给不给「已发现【接枝】」那一行（候选开关开着、账号已发现）
func nature_memory_open() -> bool:
	return settings != null and settings.p07_faith_runs and P07NatureGraftRun.discovered(meta)


## P07-L1-11：开 / 关「下趟奉自然时可选用」。写不成就退回原值，返回成没成（不追改在途远征）
func nature_memory_prefer(value: bool) -> bool:
	if not nature_memory_open():
		return false
	var old := meta.nature_share.duplicate()
	if not P07NatureGraftRun.set_prefer(meta, value) or old == meta.nature_share:
		return true
	if save_meta():
		return true
	meta.nature_share = old
	return false


## P07-L1-10：万神院给不给「已发现【压怒】」那一行（候选开关开着、账号已发现）
func brute_memory_open() -> bool:
	return settings != null and settings.p07_faith_runs and P07BruteDelayRun.discovered(meta)


## P07-L1-10：开 / 关「下趟奉蛮神时可选用」。写不成就退回原值，返回成没成（不追改在途远征）
func brute_memory_prefer(value: bool) -> bool:
	if not brute_memory_open():
		return false
	var old := meta.brute_share.duplicate()
	if not P07BruteDelayRun.set_prefer(meta, value) or old == meta.brute_share:
		return true
	if save_meta():
		return true
	meta.brute_share = old
	return false


## P07-L1-05：万神院给不给「已发现【借明】」那一行（候选开关开着、账号已发现）
func sun_memory_open() -> bool:
	return settings != null and settings.p07_faith_runs and P07SunRun.discovered(meta)


## P07-L1-05：开 / 关「下趟奉日神时可选用」。写不成就退回原值，返回成没成（不追改在途远征）
func sun_memory_prefer(value: bool) -> bool:
	if not sun_memory_open():
		return false
	var old := meta.sun_share.duplicate()
	if not P07SunRun.set_prefer(meta, value) or old == meta.sun_share:
		return true
	if save_meta():
		return true
	meta.sun_share = old
	return false


## P07-1F：这一次给的是「选用」（发现过、开了偏好），不是第一次的试用
func earth_trial_again() -> bool:
	return P07EarthMemory.preferred(run)


## P07-1F：万神院大地页给不给「分担防护」的加入开关（候选开关开着、账号已发现）
func earth_memory_open() -> bool:
	return settings != null and settings.earth_share and P07EarthMemory.discovered(meta)


## P07-1F：开 / 关「下趟奉大地时可选用」。写不成就退回原值，返回成没成（不追改在途远征）
func earth_memory_prefer(value: bool) -> bool:
	if not earth_memory_open():
		return false
	var old := meta.earth_share.duplicate()
	if P07EarthMemory.set_prefer(meta, settings.save_slot, value) != P07EarthDiscovery.REASON_PREFER_SET:
		return false
	if old == meta.earth_share:
		return true
	if save_meta():
		return true
	meta.earth_share = old
	return false


## P07-L1-01：万神院大地页给不给「下次暂避」（候选开关开着、大地神殿已开）
func earth_avoid_open() -> bool:
	return settings != null and settings.p07_faith_runs and meta != null and god_open(P07EarthAvoid.GOD)


## P07-L1-01：点一张（同一张再点取消、另一张替换、&"" 恢复默认）。写盘成了才算数，写不成退回原值。
## 返回原因："" = 改好了（或没变），"save_failed" = 没写成（账号不变，可重试），其余为 1Q 的不能暂避原因
func earth_avoid_choose(cid: StringName) -> String:
	if not earth_avoid_open():
		return "closed"
	var old := meta.earth_avoid.duplicate(true)
	var got := P07EarthAvoid.choose(meta, cid, LevelRules.load_rules())
	if String(got["reason"]) != "" or not bool(got["changed"]):
		return String(got["reason"])
	if save_meta():
		return ""
	meta.earth_avoid = old
	return "save_failed"


## P07-1E：当前摆法下试用会怎样（选牌框下那一块的内容）
func earth_trial_rows() -> Array:
	return P07EarthTrial.preview_rows(run)


func earth_walk(id: int) -> bool:
	if run == null or not EarthHeavenPerk.walk_to(run, id):
		return false
	if recorder != null:
		recorder.record(run)
	save()
	_flush()
	return true


## 093（蛮神 3 级）：战前准备屏上秒杀这一场（效果构件自己查条件、扣体力）
func smite(option: StringName = SmitePerk.VITALITY) -> bool:
	if run == null:
		return false
	var altar := AltarModule.of(run)     # 101：信仰级效果在神坛模块里取
	if altar == null:
		return false
	var type := StringName(String(run.events.pending_battle.get("type", "battle")))
	for p in altar.perks():     # 388：哪条效果给的这个按钮就交给它（神罚、自然的动物交谈）
		var perk := p as FaithPerk
		if not perk.prebattle_actions(run, type).any(func(a: Dictionary) -> bool: return a["option"] == option):
			continue
		if not perk.prebattle_apply(run, option):     # 188 补充一：耗体力还是耗信力
			return false
		_flush()
		return true
	return false


## 092（作者定）：保险箱几格（局外规则，初始 3×3）
func safe_size() -> Vector2i:
	var base := meta.rules.safe_size if meta != null and meta.rules != null else Vector2i(3, 3)
	return base + (meta.safe_bonus if meta != null else Vector2i.ZERO)     # 118：科技「保险箱扩格」


## 432：科技「加宽背架 / 加高背架」给局内角色棋盘加的列、行
func board_bonus() -> Vector2i:
	return meta.board_bonus if meta != null else Vector2i.ZERO


## 432：这个角色开局的棋盘多大 = 角色自己的尺寸 + 科技加的（开局屏摆盘、选角色屏预览与一局都按它）
func character_board_size(ch: CharacterDef) -> Vector2i:
	var base := ch.board_size if ch != null else RunState.BOARD_SIZE
	return base + board_bonus()


## 118：开局带的局外 buff = 开发开关的 + 科技给的（去重，开关在前）
func meta_buffs() -> Array[StringName]:
	var out: Array[StringName] = []
	if meta == null:
		return out
	for id in meta.active_buffs + meta.tech_buffs:
		if not out.has(id):
			out.append(id)
	return out


## 结算看完了：去局外（账在进结算屏之前就记了，见 _settle_run）。224：地上剩的撤离时就没了，不卖
func finish_result() -> void:
	if road != null:     # DAILY-01：什么也没带回来，直接回营地
		_reset_run()
		leave_road()
		_go(Screen.META)
		return
	if items != null:
		items.set_local([])     # HOUR-ITEM-01：回营地，章节特产退出随机来源
		items.set_favored({})     # SET-01
	meta.drop_empty_board()     # 作者 2026-10-13：结算屏里搬空的棋盘留着显示，离开时才丢
	save_meta()
	_go(Screen.META, {"result": result})
	_pages_home()


## 085：这一局之后的下一章（撤离成功、这一章配了 next_chapter、它开着）；没有 null。
## 统一教程（方案 §2）：只是教程的先后，结算后一律回基地，不再直接开它
func next_chapter() -> ChapterDef:
	if result == null or not result.is_extracted() or run == null or run.chapter == null or run.chapter.next_chapter == &"":
		return null
	for c in available_chapters():
		if c.id == run.chapter.next_chapter:
			return c
	return null


func chapter_of(id: StringName) -> ChapterDef:
	var c := _by_id(chapters, id)
	return (c if c != null else _by_id(chapters, IdAliases.chapter(id))) as ChapterDef     # 114：老存档里的 chapter_01 = free_mode


#region MOD-10 结算与进度写点（先问再交）
## 替身注入：Callable(key: String) -> bool。给了就只问它（测试用），不给按宿主现有配置读
var settle_switch: Callable = Callable()


## 结算侧某个开关键的有效值：营地键走 [method camp_on]（05 的同一判断），其他键读共享设置里同名布尔，没写 = 开
func settle_on(key: String) -> bool:
	if settle_switch.is_valid():
		var v: Variant = settle_switch.call(key)
		return not (v is bool) or v
	if key.begins_with("camp."):
		return camp_on(key)
	if run != null and (key.begins_with("progress.") or key.begins_with("assist.")):
		return run.progress_on(StringName(key))     # MOD-10：进度键按这一趟冻结的 09 配置
	var raw: Variant = module_switches.get(key, true) if module_switches is Dictionary else true
	return not (raw is bool) or raw


## 这一步跑不跑（[Mod10Settle]）：必需步骤永远跑
func settle_runs(id: String) -> bool:
	return Mod10Settle.runs(id, settle_on)
#endregion


## 一局结束了：算账、进 meta（只进一次）、存 meta、删掉这一局的存档。结算屏拿到的已经是记完账的局外
func _settle_run() -> void:
	if result != null:
		return
	result = RunResult.settle(run)
	if road != null:
		if not _settled:
			_settled = true
			road.settle(self)
		return
	P07EarthTrial.on_end(run, result.is_extracted())     # P07-1E：胜负都留发现，本趟试用清掉
	if not _settled:
		_settled = true
		CodexMet.keep(meta, run)     # CODEX-01
		last_tutorial_reward = {}
		last_commissions = {}
		last_earth_found = false
		last_hunt_found = false
		last_sun_found = false
		last_brute_found = false
		last_nature_found = false
		last_skill_found = false
		last_arrived = []
		last_visited = &""
		last_mark = &""
		last_trophy = {}
		last_feats = []
		# 2026-10-22（作者定）：行囊给的「战败保住几成钱」由 absorb 在战败分支里兑现
		# 319：见识按总分阶梯发（试玩切片不发）；这一局结算过（重复结算）absorb 什么也不动
		var codex_before: Dictionary = meta.codex.duplicate()
		var map_id := parcel_map()
		if not (run != null and run.tally.has(ErrandHunter.NO_PARCEL)) and P06MapParcels.active_for(map_id, run != null and run.p06_parcel, settings != null and settings.p06_entrust, meta):
			result.parcel_plan = P06MapParcels.plan(result, meta, items, map_id)     # P06-3 r2：只读，absorb 之前算（独有扫描看的是入账前的局外）
		statue_options = GalleryLog.candidates(run, result, items, enemies)     # GALLERY-01：入账会给道具换编号，先算
		meta.yard.backfill(meta, items, chapters)     # YARD-01：先补旧的，再记这一局
		_count_pace()     # PACE-01：先数上这一趟，入账和后面各样才知道它开没开
		last_absorbed = meta.absorb(result, run.buff_context().death_refund_percent if run != null else 0, true,
			run.buff_context().death_refund(result.balance) if run != null else 0)     # 统一教程 D2：切片也按阶梯发见识
		if bool(last_absorbed.get("duplicate", false)):
			if writable():
				RunSave.remove(save_path)
			return
		meta.yard.note_run(result.is_extracted(), SideAreas.is_side(run.chapter if run != null else null), result.carried)     # YARD-01
		GalleryLog.commit(meta, run, statue_options)     # GALLERY-01
		SideAreas.after_run(meta, run.chapter if run != null else null, result.steps)     # AREA-01
		LogPages.settle(meta, run.chapter if run != null else null, result.steps)     # PAGES-03
		if BeeModule.of(run) != null and result.steps > 0:
			meta.set_flag(BeeModule.THANKED, int(BeeModule.of(run).thanked))     # AREA-04
		if formal_run():
			Regulars.on_run(meta, run, result)     # NPC-01
		FellMark.after_run(meta, run, result)     # FELL-01：同一次落盘
		RoadSigns.after_run(meta, run)     # SIGN-01：同上
		Weather.after_run(meta, run, result.visited, available_chapters(), enemies)     # WEATHER-01：和结算同一次落盘
		if not Weather.enabled:
			RainSnow.after_run(meta, run, result.visited)     # RAIN-SNOW-01
		last_mark = RuleMarks.settle(meta, run, result)     # RULE-RUN-01
		last_trophy = Trophies.settle(meta, run, result)     # TROPHY-01
		if run != null:
			_learn_places(LinkedTrip.learned(run))
			_learn_core(run.core_encounter, LinkedTrip.clue_of(run))
			AffixClues.learn(meta, run.affix_clues)     # LINE-01：回炉看出来的
		if not settle_runs(Mod10Settle.CODEX):
			meta.codex = codex_before     # MOD-10：图鉴关 = 本局点亮 0、计数不涨，旧图鉴原样
			last_absorbed["lit"] = 0
		result.parcel_done = P06MapParcels.commit(meta, result.parcel_plan)     # P06-3 r2：旧包释放、新包入账和这次结算同一次写盘
		_record_core_clear()     # 无战利品或中途写盘失败时，与结算同一次提交
		last_earth_found = P07EarthMemory.commit(meta, run)     # P07-1F：本局确实发现了「分担防护」就记进账号（和结算同一次落盘，战败也留）
		last_sun_found = P07SunRun.commit(meta, run)     # P07-L1-05：「借明」同上
		last_skill_found = P07SkillYieldRun.commit(meta, run)     # P07-L1-12：「让手」同上
		last_nature_found = P07NatureGraftRun.commit(meta, run)     # P07-L1-11：「接枝」同上
		last_brute_found = P07BruteDelayRun.commit(meta, run)     # P07-L1-10：「压怒」同上
		last_hunt_found = P07HuntRun.commit(meta, run)     # P07-L1-03：「分标」同上
		if settle_runs(Mod10Settle.COMMISSION_MERGE):
			_merge_commissions()     # 336：委托进度和这一局同一次结算（MOD-10：委托关 = 不汇入，已接与旧计数不动）
		if ExhibitHall.is_out(meta):
			ExhibitHall.release(meta)     # ENVOY-02：展品收回，押的那件还回来（胜负都算）
		if Pace.on(run, "relics"):
			Relics.after_run(meta, run)     # RELIC-01
		last_cargo = Cargo.settle(meta, run, result.is_extracted(), items)     # CARGO-01
		if last_cargo.get("end", "") == "delivered":
			LooseEnds.won(meta, "cargo:%s" % last_cargo["id"])     # ENDS-01
		if ShelfModule.of(run) != null:
			HearthShelf.settle(meta, ShelfModule.of(run).eaten)     # FACTION-04：路上吃掉的那份划掉
		if formal_run():
			MapRubbing.settle(meta, run, result.is_extracted() and SideAreas.advances(run.chapter))     # RUBBING-01
			if result.is_extracted():
				meta.commissions.formal_extractions += 1     # 377：万神院按成功撤离的局数来
			if meta.visiting != &"" and run != null and run.faith_enabled and (meta.visiting != P07HuntRun.HUNT or run.selected_faith == P07HuntRun.HUNT):
				last_visited = Pantheon.finish_visit(meta)     # P07-L1-06：狩猎拜访只由奉狩猎出发的那一局结清     # 396 第十节：拜访的那一局打完（胜负都算），这位神永久解锁
			last_arrived = Commissions.arrive(meta.commissions, meta.runs, meta.core_clears)     # 342 B3：教程后第一次正式探索结算，后来的几方来营地
			LogisticsDeals.on_return(meta, result.run_id)     # FACTION-03：又有一次拼单
			if SideAreas.advances(run.chapter) and Pace.open(meta, "callers"):
				cat_left = GateCallers.after_run(meta, result.run_id, caller_maps(), items)     # GATE-01
				if stall_open():
					stall_sold = meta.stall.after_run(meta, result.run_id, sell_ratio())     # STALL-01
			if facility_open(&"nursery") and settle_runs(Mod10Settle.NURSERY_ADVANCE):
				Nursery.advance(meta, result.run_id)     # 342 B3：苗圃推进一格（同一局只推一次）
		if commissions_visible() and settle_runs(Mod10Settle.COMMISSION_BOARD):
			NoticeBoard.refresh(meta, items)     # 342 B2：告示栏扣时限、补位
		top_up_prep()     # TECH-LAB-01：带回来的料先给备料单留
		after_run_market()     # 251：一局一换货（撤离、战败都换）
		# 083：撤离成功给这一章许诺的局外解锁（序章通关开下一张 / 自由模式）
		if result.is_extracted() and run != null and run.chapter != null and run.chapter.grants_unlock != &"":
			meta.grant_unlock(run.chapter.grants_unlock)
		# 统一教程 B（方案 §9）：撤离成功的教程段发固定奖励（和跳过同一个账本；这一局带回来的信物抵名额），和局外一起存
		var tutorial_got := {}
		if result.is_extracted() and run != null and tutorial_chapters().has(run.chapter):
			var held := TutorialRewards.hold(meta)
			last_tutorial_reward = TutorialRewards.claim(meta, run.chapter, items, TutorialRewards.COMPLETED,
				meta.board.items() if meta.board != null else [])
			tutorial_got = TutorialRewards.since(meta, held)
		# 241 → 466：撤离记下最高契约点数（旧进阶局按对应选择折算），铜板不再逐档发解锁。ROLE-MERCHANT-01：谈判过关的不推进难度
		if result.is_extracted() and not result.core_negotiated and run != null and run.difficulty != null:
			_bank_pact(pact_points_of(String(run.difficulty.id), result.difficulty_points))
		last_feats = check_achievements()     # 091：这一局的账记完了，看成就（MOD-10：成就开关在里面问，补发难度解锁照常）
		if recorder != null and settle_runs(Mod10Settle.RUN_RECORD):
			recorder.record_run(result, run)     # 242：对局结果进 runs.jsonl（带版本号）
		if writable():
			if _write_meta():     # 319：局外存档写成了才删这一局的档（写不成下次还能重新结算这一局）
				RunSave.remove(save_path)
			else:
				push_warning("GameFlow: 局外存档写不了，这一局的档先留着")
				TutorialRewards.undo(meta, tutorial_got)     # qa-2050：教程奖励退回到磁盘那一版，重试（重新结算 / 读档补领）照账本再发
				last_tutorial_reward = {}
#endregion


#region 新东西分批露面（PACE-01）
## 【全部解锁】开没开告诉局外（它不认识设置）
func _sync_pace() -> void:
	if meta != null:
		meta.pace_off = settings != null and settings.unlock_all
		Pace.sync(meta)


## 设置「数字写法」告诉写数字的那一处（它不认识设置）
func _sync_numerals() -> void:
	TextTemplate.roman_on = settings == null or settings.roman_numerals


## 走完一趟主图记一次；结算过的不再记。小型区域这一趟才露面的，那几张补上「新图」的提示
func _count_pace() -> void:
	if not formal_run() or not SideAreas.advances(run.chapter) or meta.settled_runs.has(result.run_id):
		return
	if Pace.count_run(meta).has("side_areas"):
		for c in chapters:
			if SideAreas.is_side(c) and meta.core_clears.has(c.side_area.requires_core) and not meta.pending_maps.has(c.id):
				meta.pending_maps.append(c.id)


## 回到营地：这次亮哪几样（[method Pace.light]），记下存盘
func pace_news() -> Array[Dictionary]:
	var out := Pace.light(meta, _pace_ready) if run == null or run.is_over() else ([] as Array[Dictionary])
	if not out.is_empty():
		save_meta()
	return out


## 营地里现在真有这样东西可看
func _pace_ready(id: String) -> bool:
	match id:
		"weather":
			return available_chapters().any(func(c: ChapterDef) -> bool: return Weather.of(meta, c) != &"")
		"callers":
			return caller() != &""
		"brewing":
			return canteen_listed()
		"cargo":
			return cargo_open()
		"side_areas":
			return available_chapters().any(SideAreas.is_side)
		"puzzles":
			return puzzles_listed()
		"night":
			return available_chapters().any(func(c: ChapterDef) -> bool: return Night.open(meta, c))
		"rule_run":
			return available_chapters().any(rule_open)
		"repeat_trip":
			return not meta.last_trip.is_empty()
	return true
#endregion


## 进去过的几处隐藏地方，下一趟认得了（[method LinkedTrip.learned]）
func _learn_places(list: Array) -> void:
	for key: String in list:
		meta.set(key + "_learned", true)


## 见过的核心和它留下的线索
func _learn_core(seen: Dictionary, clue: String) -> void:
	if seen.is_empty():
		return
	meta.core_journal = CoreEncounter.merge(meta.core_journal, seen)
	if clue != "":
		meta.core_clues[clue] = true


#region 赌徒的赌桌（ROLE-GAMBLER-01）
## 上一手结了（搜索、回放都看完了才结）
signal bet_settled(row: Dictionary)


## 押下一手，当场存盘；存不上就退回没押的样子。返回空串 = 押上了
func place_bet(game: String, side: String, stake: int, kind: String = GamblerTable.COIN, uids: Array = []) -> String:
	if run == null:
		return "not_due"
	if not GamblerTable.active(run):
		return "not_due"
	var before := GamblerTable.state(run).duplicate(true)
	var balance := run.wallet.balance
	var why := GamblerTable.place(run, game, side, stake, kind, uids)
	if why != "":
		return why
	if writable() and not save():
		GamblerTable.Items.unlock(run, GamblerTable.hand(run))
		run.map.layout_meta[GamblerTable.KEY] = before
		if balance > run.wallet.balance:
			run.wallet.earn(balance - run.wallet.balance, &"bet")
		return "save_failed"
	return ""


## 用一次手法（[method GamblerTable.Cards.swap] / `step` / `flip`），当场存盘；存不上就退回没用的样子。返回空串 = 用上了。
## 输掉首领战时这一局已经结束，反押改不了什么，不报错
func use_trick(act: Callable) -> String:
	if run == null or not GamblerTable.active(run):
		return "stale"
	if run.is_over():
		return ""
	var before := GamblerTable.hand(run).duplicate(true)
	if not bool(act.call()):
		return "stale"
	if writable() and not save():
		GamblerTable.state(run)["hand"] = before
		return "save_failed"
	return ""


## 差一步时不用【袖里藏步】：这一手输掉，当场结
func give_up_step() -> void:
	if run == null or not GamblerTable.Cards.can_step(run):
		return
	GamblerTable.Cards.give_up_step(run)
	_settle_bet()
	save()


## 回放看过了一半：反押的机会没了，记进存档，退出重进也不再给
func shut_flip() -> void:
	if run == null or run.is_over() or not GamblerTable.Cards.can_use(run, GamblerTable.Cards.FLIP):
		return
	GamblerTable.Cards.shut_flip(run)
	if writable():
		save()


## 后面没有等着看的搜索、回放、天平了就兑付
func _settle_bet() -> void:
	if run == null or not GamblerTable.ready(run):
		return
	for entry in _queue:
		if int(entry["screen"]) in [Screen.BATTLE, Screen.SEARCH, Screen.RANSOM, Screen.PREBATTLE] and not _skippable(entry):
			return
	bet_settled.emit(GamblerTable.pay(run))
#endregion


#region 地图上的动作
func pick_spawn(id: int) -> bool:
	if run == null or not run.pick_spawn(id):
		return false
	if LinkedTrip.second(run):
		if Pace.on(run, "log_pages"):
			LogPages.place(run, meta)     # LINK-01：第二张图的那页日志，和出征时一样
		save()
	if not run.parcel_trip.is_empty() and P06ParcelTrip.place(run) == P06ParcelLocation.SELECTED:
		save()     # P06-4 r2：落点随局内档走，同一趟读档不换点
	return true


## 走一步。这一步引发的事件都排进了队，走完按顺序给玩家看
func step_to(id: int, passing := false) -> bool:
	if run == null or not run.step_to(id, passing):
		return false
	if recorder != null:
		recorder.record(run)
	save()     # 166（作者定）：进点自动存档 —— 人到了新点、这个点的事还没给玩家看（读档回来从这个点的事接着）
	_flush()
	return true


## 在撤离点上撤离。付不起、不在撤离点返回 false
func extract() -> bool:
	if run == null or not run.try_extract():
		if (MovingModule.of(run) != null and MovingModule.of(run).tally) or SidePick.pending(run):     # AREA-02：转去结账；AREA-EVEN-01：先挑一件
			_flush()
			return true
		return false
	_flush()
	return true


#region 帮人搬家（AREA-02，规则在 [MovingModule]）
## 收起搬家屏回地图；行动钟走完了就转去结账
func moving_close() -> bool:
	if run == null or screen != Screen.MOVING or MovingModule.of(run) == null or MovingModule.of(run).tally:
		return false
	MovingModule.of(run).close()
	_flush()
	return true


## 站在门口说走就走：先结账
func moving_depart() -> bool:
	var moving := MovingModule.of(run)
	if screen != Screen.MOVING or moving == null or not moving.at_door() or not moving.start_tally():
		return false
	_flush()
	return true


## 挑第 [param i] 件报酬。做完存档
func moving_pick(i: int) -> ItemInstance:
	var got := MovingModule.of(run).pick(i) if screen == Screen.MOVING and MovingModule.of(run) != null else null
	if got != null:
		save()
	return got


## 没上车的家当里挑 [param key] 换成材料；空 = 都不要
func moving_gift(key: String) -> Array[ItemInstance]:
	var got: Array[ItemInstance] = []
	if screen == Screen.MOVING and MovingModule.of(run) != null:
		got = MovingModule.of(run).take_gift(key)
		save()
	return got


## 账结完了，回营地
func moving_go() -> bool:
	if run == null or MovingModule.of(run) == null or not MovingModule.of(run).settled():
		return false
	run.leave_early(SideAreaDef.HOME)     # 还有一件没挑的先挑（[SidePick]），挑完再走
	_flush()
	return true
#endregion


#region 一口旧井（AREA-03，规则在 [WellModule]）
func _well() -> WellModule:
	return WellModule.of(run) if screen == Screen.WELL else null


## 收起井屏回地图
func well_close() -> bool:
	if _well() == null or _well().stage != WellModule.Stage.DOWN:
		return false
	_well().close()
	_flush()
	return true


## 再下一层
func well_down() -> bool:
	var to := _well().next_id() if _well() != null else -1
	return to >= 0 and well_close() and step_to(to)


func well_wait() -> bool:
	return _well_did(_well() != null and _well().wait())


func well_ring() -> bool:
	return _well_did(_well() != null and _well().ring())


## 上去。桶里没拉走的也一起带着
func well_up() -> bool:
	return _well_did(_well() != null and _well().go_up())


## 钟走完了，留下挑好的那几件
func well_confirm() -> bool:
	return _well_did(_well() != null and _well().confirm())


func _well_did(done: bool) -> bool:
	if done:
		_flush()
	return done


## 到了井口，回营地
func well_go() -> bool:
	if _well() == null or _well().stage != WellModule.Stage.DONE:
		return false
	run.leave_early(SideAreaDef.HOME)
	_flush()
	return true
#endregion


#region 蜂坡（AREA-04，规则在 [BeeModule]）
func _bees() -> BeeModule:
	return BeeModule.of(run) if screen == Screen.BEES else null


## 收起来看地图；没盖的箱还能再打开
func bee_close() -> bool:
	if _bees() == null or _bees().stage != BeeModule.Stage.SLOPE:
		return false
	_bees().close()
	_flush()
	return true


## 盖上这一箱
func bee_shut() -> bool:
	if _bees() == null or not _bees().shut():
		return false
	_flush()
	return true


## 下坡，回营地
func bee_go() -> bool:
	if _bees() == null or not _bees().go_home():
		return false
	_flush()
	return true
#endregion


#region 三选一（AREA-EVEN-01，规则在 [SidePick]）
func side_pick_take(i: int) -> ItemInstance:
	var got := SidePick.take(run, i) if screen == Screen.SIDE_PICK else null
	if got != null:
		save()
	return got


## 看过「获得」了：在小型区域就回营地，在主图上回地图
func side_pick_go() -> void:
	if run == null or screen != Screen.SIDE_PICK or SidePick.pending(run):
		return
	_flush()
#endregion


## 叠层看完了（战斗回放、事件、休息）：看下一个，没有就回地图
func resume() -> void:
	_flush()


## 大地之神【发掘】欠着的那次搜索：在地图上空下来时（地图屏选完牌）开搜索屏；开了返回 true
func start_due_dig() -> bool:
	if run == null or screen != Screen.MAP or run.is_over():
		return false
	var lv := LevelModule.of(run)
	if lv == null or not EarthHeavenPerk.start_dig(lv):
		return false
	_flush()
	return true


## 084：玩家关闭了搜索屏：回到事件屏（再搜 / 走）。没有开着的搜索返回 false
func close_search() -> bool:
	if run == null or run.events.current_search == null or not run.events.current_search.active:
		return false
	if not run.events.current_search.choices.is_empty():
		return false
	run.drop_seen_haul(run.events.current_search.haul_box)     # 作者 2026-10-16：左边亮过的直接掉到地上
	if not run.events.pause_search():
		return false
	if screen == Screen.CHEST:
		return true     # CHEST-01：会话一收就露出夹层了，别再往下翻
	_flush()
	return true


## 084：战前准备屏上按了「开战」：真打，然后接着看回放、战利品。没有等着的一场返回 false
func start_battle() -> bool:
	if run == null:
		return false
	P07HuntRun.arm(run)     # P07-L1-03：战前确认的分标在开战这一刻锁定（对手换了不算）
	P07SunRun.arm(run)     # P07-L1-05：战前确认的借明在开战这一刻锁定（对手换了、那件不在了不算）
	P07SkillYieldRun.arm(run)     # P07-L1-12：定下的让手在开战这一刻锁定（实物挪了、换了不算）
	if not run.events.start_pending_battle():
		P07HuntRun.disarm(run)
		P07SunRun.disarm(run)
		P07SkillYieldRun.disarm(run)
		return false
	_flush()
	return true


## 084：把这个点的叠层**最小化**回地图，**什么都不结束**：搜索 / 商店会话还开着、没拿的战利品还在这个点上、地上还在。
## 作者定：不是关掉再重开，而是那一屏留着（揭示进度、日志都在），只是藏起来；[method reopen_node] 把它原样放回来。
## 载荷里的 `minimized` 告诉导演「别销毁叠层」。等着选的事件与等着开打的一场不能收（那是必须先处理的）。返回收了没有
func hide_overlay() -> bool:
	if run == null or run.is_over() or not is_overlay(screen):
		return false
	if screen in [Screen.LINK, Screen.BOSS_LEAVE]:
		return false     # 回营还是接着走，选了才走
	if screen == Screen.TROPHY:
		if not TrophyModule.hauling(run):
			return false     # 搬还是不搬，选了才走
		_go(Screen.MAP)     # 走回来看一眼的可以收起
		return true
	if screen in [Screen.FIRE, Screen.CART, Screen.SPOT, Screen.HANDS, Screen.TENDER, Screen.LINE, Screen.BUCKETS]:
		_go(Screen.MAP)     # MAP05-B / HIDDEN-04：不留着藏起来的那一屏，没点着、没推走的已经退回背包
		return true
	if screen == Screen.LOOT and run.events.pending_event() != null and bool(run.events.pending.get("search_stage", false)):
		run.drop_encounter_loot()     # 作者 11-30：没拿的全落到地上（不再并进搜索的收获箱、下次搜又冒出来）
		_flush()     # 搜索遭遇打赢的战利品：没拿完也能关，往下走到「再搜 / 走」
		return true
	if run.events.pending_event() != null or not run.events.pending_battle.is_empty() or not run.events.pending_ransom.is_empty():
		return false     # 256：天平上收不起来（关窗 = 不求饶，[method refuse_ransom]）
	if screen == Screen.SEARCH and run.has_held_after_hunter() and close_search():
		return true     # 猎手背的那只箱子开了没拿完：这个点的事还挂着，留着不收会一步也走不了；收起就当拿完，接着进点
	if screen in [Screen.LOOT, Screen.CHEST] and run.has_held_after_hunter():
		# 134：猎手战的战利品收起来了（HUNTER-BAG-01：他背的那只箱子没开就收起也一样），这个点的事还挂着：接着进点（剩下的战利品留在这个点上），有事就看，没事回地图
		run.poke_hunters()
		if not _queue.is_empty() or run.events.pending_event() != null or not run.events.pending_battle.is_empty():
			_flush()
			return true
	if screen == Screen.LOOT and _queue.any(func(e: Dictionary) -> bool: return int(e["screen"]) in [Screen.CHEST, Screen.SPOT, Screen.LINE] and not _skippable(e)):
		# 404 补（作者 12-04）：精英战利品没拿完就收起，后面排着的精英宝箱照样接着弹（剩下的战利品留在这个点上，回来能再开）
		_flush()
		return true
	if screen == Screen.LOOT and _boss_extracts():
		# 087：BOSS 的战利品屏「收起」= 不要剩下的，直接撤离结算；BOSS-STAY-01：还能留下来的，剩下的放在地上
		if run.can_stay_after_boss():
			run.leave_loot()
		else:
			run.discard_loot()
		_flush()
		return true
	_settle_bet()
	_go(Screen.MAP, {"minimized": true})
	return true


## 084：还没走，这个点上有没有能重新打开的界面（等着选的事件 / 等着开打的一场 / 开着的搜索或商店 / 没拿完的战利品）
func can_reopen() -> bool:
	return run != null and not run.is_over() and not _reopen_entry().is_empty()


## 084：重新打开这个点的最后一个界面（最小化的那一屏原样恢复：载荷里的 `restore` 告诉导演先找藏着的那块）。没有可开的返回 false
func reopen_node() -> bool:
	var entry := _reopen_entry()
	if run == null or run.is_over() or entry.is_empty():
		return false
	if bool(entry.get("rest", false)):
		var here := run.current_node()
		here.content.erase("revisit_event")
		run.events.handle(here)     # 反馈：没用完的休息点 / 作者 10-22：选了「先回地图」的点（撤离点「再整理一下」），站着再把选项打开
		_flush()
		return true
	if int(entry["screen"]) == Screen.BOSS_LEAVE:
		run.boss_stay = RunState.BossStay.BACK
		_flush()
		return true
	if int(entry["screen"]) == Screen.TROPHY:
		run.cart = TrophyStand.open(run)
	entry["restore"] = true
	_go(int(entry["screen"]), entry)
	return true


func _reopen_entry() -> Dictionary:
	if run == null:
		return {}
	var ev := run.events
	if ev.pending_event() != null:
		return {"screen": Screen.EVENT, "node": ev.pending_node(), "def": ev.pending_event()}
	if not ev.pending_battle.is_empty():
		return _prebattle_payload()
	if ev.current_search != null:
		return {"screen": Screen.SEARCH, "node": ev.current_search.node, "session": ev.current_search}
	if ev.current_shop != null:
		return {"screen": Screen.SHOP, "node": ev.current_shop.node, "session": ev.current_shop}
	if run.pending_loot != null:
		return {"screen": Screen.LOOT, "container": run.pending_loot}
	if SignalSmoke.burning(run):
		return {}     # EXTRACT-01：等人来接的时候不能搜、不能做这个点上的事
	var here := run.current_node()
	if MovingModule.of(run) != null and (MovingModule.of(run).ground() != null or MovingModule.of(run).at_door()):
		return {"screen": Screen.MOVING, "node": here}     # AREA-02：脚下这间屋，或者门口的板车
	if WellModule.of(run) != null:
		return {"screen": Screen.WELL, "node": here}     # AREA-03
	if BeeModule.of(run) != null:
		return {"screen": Screen.BEES, "node": here} if BeeModule.of(run).can_show() else {}     # AREA-04
	var exit_here := here != null and NodeEvents.effective_type(here) == &"extract"
	var exit_closed := exit_here and run.hooks.extract_closed(here)     # 反馈 11-21：关了的撤离点不再弹（地图屏说已关闭）
	if here != null and bool(here.content.get("revisit_event", false)) and not exit_closed:
		return {"screen": Screen.EVENT, "node": here, "rest": true}     # 作者 10-22：「先回地图」的点，点节点 / 放大镜就再弹
	if exit_here and not exit_closed:
		return {"screen": Screen.EVENT, "node": here, "rest": true}     # 作者 11-21：没撤的撤离点，只要没关就能再打开
	if P06ParcelTrip.box_here(run) and run.events.current_search == null and _parcel_restore():
		return {"screen": Screen.LOOT, "container": run.parcel_box}     # P06-4 r2：开过的遗失包裹，回来接着拿（4B 判 RESTORE 才给）
	if TrophyModule.of(run) != null and TrophyModule.of(run).can_rethink():
		return {"screen": Screen.TROPHY}     # TROPHY-01：走回首领那儿，还能改主意
	if run.boss_stay != RunState.BossStay.ASK and run.at_beaten_boss():
		return {"screen": Screen.BOSS_LEAVE}     # BOSS-STAY-01
	if ChestPlacer.waiting(here):
		return {"screen": Screen.CHEST, "node": here}     # 154：没开锁的宝箱，站着随时能再开（404：精英留下的也算）
	if ErrandHunter.cart_here(run) != null:
		return {"screen": Screen.TENDER, "node": here}     # HUNTER-04：板车就在脚下
	if PuzzleSpot.waiting(here):
		return {"screen": spot_screen(here), "node": here}     # SEARCH-01：没拿完的架子、枯井、兽窝，站着随时能再开
	var altar := AltarModule.of(run)
	if here != null and altar != null and altar.is_open():
		return {"screen": Screen.ALTAR, "node": here}     # 093：神坛还开着（这一次没用过）
	if here != null and not here.is_visited() and NodeEvents.effective_type(here) == &"rest":
		return {"screen": Screen.EVENT, "node": here, "rest": true}     # 反馈：休息点还有没用的那一份
	if here != null and NodeEvents.effective_type(here) == &"rest" and NodeEvents.hearth_open(here):
		return {"screen": Screen.FORGE, "node": here}     # 175 补充二：休息点的铸炉没用过，站着随时能开
	return {}


func _prebattle_payload() -> Dictionary:
	var ev := run.events
	return {"screen": Screen.PREBATTLE, "node": ev.pending_battle_node(), "type": StringName(String(ev.pending_battle.get("type", "battle"))),
		"content": ev.pending_battle.get("content", {})}


## 地图上用一个局内技能（082）。返回空串 = 用了；否则是不能用的原因
func use_skill(id: StringName) -> String:
	if run == null:
		return UiText.t("log.no_run_in_progress")
	return run.use_skill(id)


## Q115 沙漏校时台：点一次生效并写档。不弹窗、不要求确认；同一局不能重访再翻。
func use_hourglass_station() -> bool:
	if screen != Screen.MAP or run == null or not HourglassStation.activate(run):
		return false
	save()
	return true


## HIDDEN-02 停摆夹层：进门、走一格、拨钟、挑零件、原路出去、从出口走。每一下当场存档，读档不能反悔
func loft_do(act: StringName, arg: int = 0) -> bool:
	if screen != Screen.MAP or run == null:
		return false
	var ok := false
	match act:
		&"enter":
			ok = StillLoft.enter(run)
		&"walk":
			ok = StillLoft.walk(run, arg)
		&"wind":
			ok = StillLoft.wind(run)
		&"take":
			ok = StillLoft.take(run, arg)
		&"leave":
			ok = StillLoft.leave(run)
		&"depart":
			ok = StillLoft.depart(run)
	if not ok:
		return false
	save()
	if act in [&"take", &"depart"]:
		_flush()
	return true


## GARDENER-02 园丁：移栽（[param args] = [uid]）、收获、野炊（几件食材的 uid）。每一下当场存档，读档不能反悔
func garden_do(act: StringName, args: Array[int] = []) -> bool:
	if screen != Screen.MAP or run == null:
		return false
	var ok := false
	match act:
		&"plant":
			ok = not args.is_empty() and GardenerField.plant(run, args[0])
		&"harvest":
			ok = GardenerField.harvest(run)
		&"cook":
			ok = GardenerCook.cook(run, args)
	if not ok:
		return false
	save()
	_flush()
	return true


## TRACE-01 山径：放下绳梯，当场存档
func drop_ladder() -> bool:
	if screen != Screen.MAP or not MendedPlaces.drop_ladder(run):
		return false
	save()
	return true


## HIDDEN-03 冰下的路：下去、往前走、烤箱子（[param arg] = 烧哪一件的 uid）、上岸。每一下当场存档，读档不能反悔
func ice_road_do(act: StringName, arg: int = 0) -> bool:
	if screen != Screen.MAP or run == null:
		return false
	var ok := false
	match act:
		&"enter":
			ok = IceRoad.enter(run)
		&"walk":
			ok = IceRoad.walk(run)
		&"melt":
			ok = IceRoad.melt(run, arg)
		&"depart":
			ok = IceRoad.depart(run)
	if not ok:
		return false
	save()
	if act != &"enter" and (act != &"walk" or run.is_over()):
		_flush()
	return true


## HIDDEN-04 老班房：进门、走一格、挑工具、原路出去、从出口走。每一下当场存档，读档不能反悔
func bunkhouse_do(act: StringName, arg: int = 0) -> bool:
	if screen != Screen.MAP or run == null:
		return false
	var ok := false
	match act:
		&"enter":
			ok = Bunkhouse.enter(run)
		&"walk":
			ok = Bunkhouse.walk(run, arg)
		&"take":
			ok = Bunkhouse.take(run, arg)
		&"leave":
			ok = Bunkhouse.leave(run)
		&"depart":
			ok = Bunkhouse.depart(run)
		&"load":
			return open_cart()
	if not ok:
		return false
	save()
	if act in [&"take", &"depart"] or run.is_over():
		_flush()
	return true


## HIDDEN-05 云上驿站：进门、走一格、原路出去、坐吊篮（[param arg] = 落点）、走栈道。每一下当场存档
func cloud_do(act: StringName, arg: int = 0) -> bool:
	if screen != Screen.MAP or run == null:
		return false
	var ok := false
	match act:
		&"enter":
			ok = CloudStation.enter(run)
		&"walk":
			ok = CloudStation.walk(run, arg)
		&"leave":
			ok = CloudStation.leave(run)
		&"ride":
			ok = CloudStation.ride(run, arg)
		&"climb":
			ok = CloudStation.climb(run)
	if not ok:
		return false
	if act in [&"ride", &"climb"] and recorder != null:
		recorder.record(run)
	save()
	if act in [&"ride", &"climb"]:
		_flush()
	return true


## HIDDEN-06 根下人家：进门、砍一刀（[param at] = 2×2 的左上角）、走。每一下当场存档
var last_house_got: Array[ItemInstance] = []


func root_house_do(act: StringName, at: Vector2i = Vector2i.ZERO) -> bool:
	last_house_got = []
	if screen != Screen.MAP or run == null:
		return false
	var ok := false
	match act:
		&"enter":
			ok = RootHouse.enter(run)
		&"cut":
			ok = RootHouse.can_cut(run, at)
			if ok:
				last_house_got = RootHouse.cut(run, at)
		&"leave":
			ok = RootHouse.leave(run)
	if not ok:
		return false
	save()
	if run.is_over():
		_flush()
	return true


## HIDDEN-07 晃货舱：进门、往一边压（[param dir] = [constant RollingHold.DIRS] 的下标）、走。每一下当场存档
var last_hold_got: Array[ItemInstance] = []


func rolling_hold_do(act: StringName, dir: int = 0) -> bool:
	last_hold_got = []
	if screen != Screen.MAP or run == null:
		return false
	var ok := false
	match act:
		&"enter":
			ok = RollingHold.enter(run)
		&"push":
			ok = RollingHold.can_push(run, dir)
			if ok:
				last_hold_got = RollingHold.push(run, dir)
		&"leave":
			ok = RollingHold.leave(run)
	if not ok:
		return false
	save()
	if run.is_over():
		_flush()
	return true


## 上次收起车斗时，背包放不下、落到地上的几件
var last_cart_dropped := 0


## 打开车斗装货（叠层）。推不了车的时候不开
func open_cart() -> bool:
	if run == null or screen != Screen.MAP or not _queue.is_empty() or not Bunkhouse.can_load(run):
		return false
	run.cart = MineCart.make(run)
	_go(Screen.CART)
	return true


## 收起车斗，回地图。没推走的退回背包，放不下落地
func close_cart() -> bool:
	return screen in [Screen.CART, Screen.HANDS, Screen.LINE] and hide_overlay()


## 推下去：成了立刻存档、回地图。存不进去整笔退回，东西还在手上。返回空串 = 成了，否则是原因
func push_cart() -> String:
	if run == null or screen != Screen.CART:
		return "busy"
	if not writable():
		return "readonly"
	var before := run.to_dict().duplicate(true)
	if not Bunkhouse.push(run):
		return "empty" if run.cart != null and run.cart.bed.item_count() == 0 else "busy"
	if not save():
		var restored := RunState.from_dict(before, run.chapter, run.items, run.enemies, run.sets, null, module_switches)
		if restored != null:
			_adopt(restored)
			_go(Screen.MAP)
		return "save_failed"
	_go(Screen.MAP)
	return ""


## HUNTER-04：和收拾的人换一件，或者从他留下的那一堆里买一件；成了就存
func tender_deal(his_uid: int, my_uid: int) -> bool:
	var h := ErrandHunter.cart_here(run) if screen == Screen.TENDER else null
	if h == null or not (ErrandHunter.swap(run, h, his_uid, my_uid) if h.alive else ErrandHunter.buy(run, h, his_uid)):
		return false
	save()
	return true


## HANDS-01：小板子摆成了，收工：立刻存档，给东西、回地图。存不进去整笔退回。返回空串 = 成了，否则是原因
func finish_hands(picks: Array = []) -> String:
	if run == null or screen != Screen.HANDS or not run.cart is HandsTable:
		return "busy"
	if not writable():
		return "readonly"
	var before := run.to_dict().duplicate(true)
	if not run.events.finish_hands(run.cart as HandsTable, picks):
		return "busy"
	_go(Screen.MAP)     # 剩下的先退回背包再存
	if not run.is_over() and not save():
		_queue.clear()
		var restored := RunState.from_dict(before, run.chapter, run.items, run.enemies, run.sets, null, module_switches)
		if restored != null:
			_adopt(restored)
			_go(Screen.MAP)
		return "save_failed"
	_flush()
	return ""


## 特殊搜索点开哪一屏：流水线要从背包里拿东西，自己一屏
static func spot_screen(node: MapNode) -> int:
	return Screen.LINE if PuzzleSpot.state(node).get("kind", "") == PuzzleSpot.LINE else Screen.SPOT


## LINE-01：上一次从流水线出来的是什么（写给玩家看）
var last_line_out := ""


## LINE-01：拉一次杆。路走得到头才算：东西换成出来的样子、退回背包，花时间，存档。存不进去整笔退回。返回空串 = 成了，否则是原因
func pull_line() -> String:
	if run == null or screen != Screen.LINE or not run.cart is LineTable:
		return "busy"
	if not writable():
		return "readonly"
	var table := run.cart as LineTable
	var why := table.judge()["why"] as String
	if why != "":
		return why
	var node := run.current_node()
	var before := run.to_dict().duplicate(true)
	table.pull()
	last_line_out = ("、" if UiText.lang == "zh" else ", ").join(table.bed.items().map(func(i: ItemInstance) -> String: return Names.of_item(i)))
	_go(Screen.MAP)     # 东西先退回背包：等的时候来了猎手，手上是齐的
	if not run.events.spot_act(node, PuzzleSpot.PULL) or not (run.is_over() or save()):
		_queue.clear()
		var restored := RunState.from_dict(before, run.chapter, run.items, run.enemies, run.sets, null, module_switches)
		if restored != null:
			_adopt(restored)
			_go(Screen.MAP)
		return "save_failed"
	_flush()
	return ""


## NIGHT-EVENT-01：桶摆好了，收工：给东西、存档、接着走。存不进去整笔退回。返回空串 = 成了，否则是原因
func finish_buckets(floor_board: GridInventory) -> String:
	if run == null or screen != Screen.BUCKETS:
		return "busy"
	if not writable():
		return "readonly"
	var before := run.to_dict().duplicate(true)
	if not run.events.finish_buckets(last_payload.get("node", null), floor_board):
		return "busy"
	if not save():
		_queue.clear()
		var restored := RunState.from_dict(before, run.chapter, run.items, run.enemies, run.sets, null, module_switches)
		if restored != null:
			_adopt(restored)
			_go(Screen.MAP)
		return "save_failed"
	_flush()
	return ""


#region EXTRACT-01 另外两种离开的办法
## WAGON-01：货车这一步能做的做掉（接活 / 装车轴 / 坐车离开）。返回做的是哪一样；没得做是空串
func wagon_act() -> String:
	var m := WagonModule.of(run)
	if m == null or screen != Screen.MAP or not _queue.is_empty() or not writable():
		return ""
	var did := "take" if m.take() else ("start" if m.start() else ("leave" if m.leave() else ""))
	if did == "":
		return ""
	if recorder != null:
		recorder.record(run)
	if not run.is_over():
		save()
	_flush()
	return did


## TROPHY-01：打赢首领、战利品收完了，地上还有一件大件：搬还是不搬。先存一次，退出再进还问。问了返回 true
func offer_trophy() -> bool:
	if run == null or not writable() or not _boss_extracts():
		return false
	var m := TrophyModule.offer(run)
	if m == null or m.stage != TrophyModule.OFFERED:
		return false
	run.cart = null
	save()
	run.cart = TrophyStand.open(run)
	_go(Screen.TROPHY)
	return true


## 搬着走：大件得在背包里。之后得自己走到撤离点
func haul_trophy() -> bool:
	if run == null or screen != Screen.TROPHY:
		return false
	var m := TrophyModule.of(run)
	if m.held() == null or (m.stage != TrophyModule.HAUL and not m.haul()):
		return false
	_go(Screen.MAP)
	save()
	return true


## 不搬：大件留下，照打赢首领离开（能接着走的照样问）
func leave_trophy() -> bool:
	if run == null or screen != Screen.TROPHY or TrophyModule.of(run).held() != null:
		return false
	run.cart.unload()
	TrophyModule.of(run).leave()
	run.cart = null
	screen = Screen.MAP
	_flush()
	return true


## LINK-01：打赢主图的核心、东西都收完了 —— 还有别的开着的主图就问一句回营还是接着走。先存一次：这时退出，回来还问。问了返回 true
func offer_link() -> bool:
	if link_targets().is_empty():
		return false
	run.cart = null
	save()
	run.cart = HomeBed.open(run)
	_go(Screen.LINK)
	return true


## BOSS-STAY-01：没有别的图可接着走的，也问一句撤离还是暂不撤离。先存一次，退出再进还问。问了返回 true
func offer_boss_leave() -> bool:
	if run == null or not writable() or not _boss_extracts() or not run.can_stay_after_boss():
		return false
	run.cart = null
	save()
	_go(Screen.BOSS_LEAVE)
	return true


## 撤离
func leave_after_boss() -> bool:
	if run == null or screen != Screen.BOSS_LEAVE or not run.extract_after_boss():
		return false
	_show_result()
	return true


## 暂不撤离：回地图接着走。没送出去的退回背包
func stay_after_boss() -> bool:
	if run == null or screen not in [Screen.BOSS_LEAVE, Screen.LINK] or not run.stay_after_boss():
		return false
	if run.cart != null:
		run.cart.unload()
		run.cart = null
	screen = Screen.MAP
	_flush()
	return true


## 能接着走去哪几张：开着的主图，刚走过的那张除外。不能接着走 = 空
func link_targets() -> Array[ChapterDef]:
	var out: Array[ChapterDef] = []
	if meta == null or road != null or not writable() or not _boss_extracts() or not LinkedTrip.allowed(run) or not Pace.on(run, "linked_trip"):
		return out
	for c in available_chapters():
		if c.main_role != &"" and c.profile == run.chapter.profile and c.id != run.chapter.id:
			out.append(c)
	return out


## 回营：没送出去的退回背包，照打赢首领结算
func link_home() -> bool:
	if run == null or screen != Screen.LINK:
		return false
	run.cart.unload()
	if not run.extract_after_boss():
		return false
	_show_result()
	return true


## 接着走去 [param chapter]：摆在上面的几件送回营，第一张图记账，新图等着挑出生点。
## 先写这一局、再写局外：中间断了，读档时补记（[method continue_run]）。写不进去整个退回，还停在选的那一屏。返回空串 = 走了，否则是原因
func take_link(chapter: ChapterDef) -> String:
	if run == null or screen != Screen.LINK or not link_targets().has(chapter):
		return "busy"
	var before := run.to_dict().duplicate(true)
	var bed := run.cart as HomeBed
	var mark := ItemInstance._next_uid
	run.reconcile_owned()
	var first := LinkedTrip.record(run, bed.picked())
	if bed.big != null:
		first["trophy"] = String(bed.big.def.id)     # TROPHY-01：先送回营的大件
	var notes := CommissionModule.of(run)
	var rows := notes.split_leg(LinkedTrip.sent_items(first, items), bed.big != null) if notes != null else {"credit": [], "hold": []}
	first["credit"] = rows["credit"]
	var next := LinkedTrip.carry(run, _next_map(chapter), first, rows["hold"])
	ItemInstance.reserve_uid_above(mark)     # 新图的道具别用上这一趟用过的编号
	CodexMet.keep(meta, run)     # CODEX-01：上一张图看见过的，换了图就看不到了
	if next != null:
		next.parcel_trip = P06ParcelTrip.start(meta, P06MapParcels.map_of(chapter, tutorial_chapters()))
		_adopt(next)
	if next == null or not save():
		var restored := RunState.from_dict(before, run.chapter if next == null else chapter_of(StringName(String(before["chapter"]))), items, enemies, sets, null, module_switches)
		_adopt(restored)
		offer_link()
		return "save_failed" if next != null else "busy"
	_commit_leg()
	_go(Screen.MAP, {"depart": true})
	return ""


## 第二张图：同一个人、同一份契约和难度，规模沿用（那张图没有这一档就用它自己的），别的都是新的
func _next_map(chapter: ChapterDef) -> RunState:
	var old := run.to_dict()
	var inputs := {LinkedTrip.INPUT: {"leg": 2}, RunState.SWITCH_INPUT: old["module_switches"], RunState.FAITH_INPUT: old["faith_access"],
		RunState.GUEST_INPUT: run.guests, CommissionModule.ID: {"tracked": commission_snapshot(chapter)}}
	if not run.unopened.is_empty():     # 下面三样和单独出征一样（[method begin]），铺图时就要
		inputs[Pace.INPUT] = run.unopened.duplicate()
	if not meta.sides.is_empty():
		inputs[Sides.INPUT] = meta.sides.duplicate()     # DISPUTE-01：遇到过的不再遇到，帮过谁那张图就带着那处变化
	if mended_here(chapter):
		inputs[MendedPlaces.INPUT] = true     # TRACE-01
	var sky := Weather.of(meta, chapter)
	if sky != &"":
		inputs[Weather.INPUT] = String(sky)
	var sizes := chapter.map_source.scale_options()
	var size := run.scale_id() if sizes.any(func(o: Dictionary) -> bool: return o["id"] == run.scale_id()) else &""
	var seen: Variant = CoreEncounter.journal(meta.core_journal).get(String(chapter.id), {}) if chapter.id in [&"free_mode", &"clockwork_hourglass"] and meta.core_clears.has(chapter.id) else null
	return RunState.start(chapter, hash("%d:link" % run.run_seed), items, enemies, sets, [] as Array[StringName], buff_defs, meta_buffs(), run.character, [], run.difficulty,
		hunter_defs, size, inputs, 0, [] as Array[ItemInstance], seen)


## 第一张图的账并进局外：核心、下一张图、难度、委托、成就、送回营的东西。一局只记一次（[member MetaState.linked_run]），市场、苗圃、来信这些等最后回营
func _commit_leg() -> void:
	if not LinkedTrip.second(run) or meta == null or meta.linked_run == run.run_id:
		return
	meta.linked_run = run.run_id
	var first: Dictionary = run.link["first"]
	var chapter := chapter_of(StringName(String(first["chapter"])))
	meta.boss_kills += 1
	meta.chapter_extractions[String(first["chapter"])] = meta.chapter_extractions_of(StringName(String(first["chapter"]))) + 1
	Feats.absorb_leg(meta, String(first["chapter"]), first["cores"])
	if formal_run():
		Regulars.on_leg(meta, run, first)     # NPC-01
	_learn_places(first["learned"])
	_learn_core(first["core_encounter"], String(first["clue"]))
	if chapter != null:
		if not meta.core_clears.has(chapter.id):
			_clear_core(chapter)
		if chapter.grants_unlock != &"":
			meta.grant_unlock(chapter.grants_unlock)
	if run.difficulty != null:     # 466：第一张图走通了就记最高点数，第二张输了不收回
		_bank_pact(pact_points_of(String(run.difficulty.id), run.difficulty.points if run.difficulty.id == Pact.ID else -1))
	RoadSigns.commit(meta, StringName(String(first["chapter"])), first.get("signs", {}), String(run.character_id))     # SIGN-01
	first["lit"] = meta.receive_home(LinkedTrip.sent_items(first, items))
	if first.has("trophy"):
		first["trophy_gold"] = Trophies.bring(meta, StringName(String(first["trophy"])), run, items).get("gold", 0)
	for id: String in first["certified"]:
		meta.extracted_defs[id] = true
	if settle_runs(Mod10Settle.COMMISSION_MERGE):
		Commissions.merge_run(meta, first["credit"], true, false, items)
	check_achievements()
	var mod := CommissionModule.of(run)
	if mod != null:
		mod.track(commission_snapshot(run.chapter))
	save_meta()
	save()


## 点着信号烟，接着就开始等。返回点没点着
func light_smoke() -> bool:
	if run == null or screen != Screen.MAP or not _queue.is_empty() or not writable() or not SignalSmoke.light(run):
		return false
	wait_smoke()
	return true


## 接着等，直到等满或有事找上门。返回等了几点
func wait_smoke() -> int:
	if run == null or screen != Screen.MAP or not _queue.is_empty() or not writable():
		return 0
	var n := SignalSmoke.wait(run)
	if recorder != null:
		recorder.record(run)
	if not run.is_over():
		save()
	_flush()
	return n
#endregion


## Q115：地图上卸扣一次。只在正式入口的同一次显式调用中生效并立刻存档。
func use_guardian_rack() -> bool:
	if screen != Screen.MAP or run == null or not GuardianRack.activate(run):
		return false
	save()
	return true


## Q115：地图上排汽一次。只在正式入口的同一次显式调用中生效并立刻存档。
func use_clock_vent_station() -> bool:
	if screen != Screen.MAP or run == null or not ClockVentStation.activate(run):
		return false
	save()
	return true


func use_magus_lamp() -> bool:
	if screen != Screen.MAP or run == null or not MagusLamp.activate(run):
		return false
	save()
	return true


#region MAP06-B 根须
## 上一次拔根的结果（[method RootModule.pull] 那份账；没拔成 reason 非空）
var last_roots: Dictionary = {}


## 在地图上拔掉 [param at] 所在的那一片；(−1, −1) = 不花行动钟时一次拔光。成了立刻存档，再走猎手 / 超时那套流程。存不进去整笔退回
func pull_roots(at: Vector2i = Vector2i(-1, -1)) -> bool:
	last_roots = {"ok": false, "reason": "busy"}
	var m := RootModule.of(run)
	if m == null or screen != Screen.MAP or not _queue.is_empty():
		return false
	if not writable():
		last_roots["reason"] = "readonly"
		return false
	var before := run.to_dict().duplicate(true)
	last_roots = m.pull(at) if at.x >= 0 else m.pull_all()
	if not bool(last_roots["ok"]):
		return false
	if not run.is_over() and not save():
		last_roots = {"ok": false, "reason": "save_failed"}
		var restored := RunState.from_dict(before, run.chapter, run.items, run.enemies, run.sets, null, module_switches)
		if restored != null:
			_adopt(restored)
			_go(Screen.MAP)
		return false
	_flush()
	return true
#endregion


#region MAP05-B 火堆
## 上一次点火的结果（[method ChillModule.ignite] 那份账；没点成 reason 非空）
var last_fire: Dictionary = {}
## 上一次离开火堆屏时，背包放不下、落到地上的几件
var last_fire_dropped: int = 0


## 在地图上打开火堆。这一章没有寒意、有事等着时返回 false
func open_fire() -> bool:
	if run == null or screen != Screen.MAP or not _queue.is_empty() or not ChillModule.can_open(run):
		return false
	ChillModule.of(run).remember_homes()
	_go(Screen.FIRE)
	return true


## 收起火堆，回地图。没点着的退回背包，放不下落地
func close_fire() -> bool:
	return screen == Screen.FIRE and hide_overlay()


## 点火：烧掉、降级、花行动钟，成了立刻存档，再走猎手 / 超时那套流程。存不进去整笔退回，烧掉的东西也回来
func ignite_fire() -> bool:
	last_fire = {}
	if run == null or screen != Screen.FIRE:
		last_fire = {"ok": false, "reason": "busy"}
		return false
	if not writable():
		last_fire = {"ok": false, "reason": "readonly"}
		return false
	var before := run.to_dict().duplicate(true)
	last_fire = ChillModule.of(run).ignite()
	if not bool(last_fire["ok"]):
		return false
	var cm := CommissionModule.of(run)
	if cm != null:
		cm.on_fire(run.current_node())     # COMM-01
	if run.is_over():
		_flush()     # 终局由既有结算消费，save() 对终局必定返回 false
		return true
	if not save():
		last_fire = {"ok": false, "reason": "save_failed"}
		var restored := RunState.from_dict(before, run.chapter, run.items, run.enemies, run.sets, null, module_switches)
		if restored != null:
			_adopt(restored)
			_go(Screen.MAP)
		return false
	_flush()
	return true
#endregion


## SEEN-01：刚选的那一项的结果
var _choice_detail: Dictionary = {}


## 事件屏上选了第 i 项（063）。选不了返回 false 留在原地；选了按后果往下走
func choose_event(i: int, owe: bool = false) -> bool:
	if run != null and bool(run.events.pending.get("search_stage", false)):
		run.drop_encounter_loot()     # 战利品屏没关就到了「再搜 / 走」（读档回来等）：同上
	if run == null:
		return false
	var def := run.events.pending_event()
	var node := run.events.pending_node()
	var ask := def != null and run.chapter != null and def.id == run.chapter.intro_event and _wants_tutorial_ask(run.chapter)     # 240
	_camp_choice = def != null and def.scene == EventDef.SCENE_REST_CAMP
	_camp_extra = 0
	camp_rest = {}
	_choice_detail = {}
	var ok := run.events.choose(i, owe)
	_camp_choice = false
	if not ok:
		return false
	if def != null:
		SeenEvents.note(meta, def.id, i, _choice_detail)     # SEEN-01：下面 save_meta 一起存
	if not camp_rest.is_empty() and node != null and not run.is_over():
		_back_to_camp(node, def)     # 196：营地里歇完不跳屏 —— 营地重开，篝火熄、冒一行体力
	MendedPlaces.settle(run)     # TRACE-01：刚修好的桥、路牌当场就有
	var umbrella := def != null and BorrowedUmbrella.note(run, meta, def.id)     # CHAIN-03
	save_meta()     # 091：选项可能立了局外旗标（set_flag）
	if umbrella:
		save()     # CHAIN-03：选完就存，读档不能重来
	if _chosen_option != null and _chosen_option.outcomes.any(func(o: EventOutcome) -> bool: return o is LookTwoStep and (o as LookTwoStep).pick < 0):
		save()     # TECH-TREE-02：看过两份就存，读档不退次数
	if def != null and (Sides.ABOUT.has(def.id) or OldMapEvents.BY_MAP.values().has(def.id) or def.id == OldMapEvents.PICK or SkyEvents.ALL.has(def.id)):
		save()     # DISPUTE-01、EVENT-MORE-03：选完就存，读档不能重来
	_flush()
	if ask and run != null and screen == Screen.MAP:
		tutorial_ask.emit()     # 240：书页合上回到地图，紧接着问要不要教程
	return true


## 196：回到营地 —— 休息点还有没用的就重新挂起它的事件（营地重画成剩下的样子）；两份都用完了也留在营地，只剩路标能点
func _back_to_camp(node: MapNode, def: EventDef) -> void:
	if not node.is_visited():
		if run.events.pending_event() == null:
			run.events.handle(node)
		return
	_push({"screen": Screen.EVENT, "node": node, "camp": def, "done": true})


func take_loot(uid: int) -> bool:
	if run == null:
		return false
	var held := _loot_uids()
	var stolen := P07TheftSettlement.tidying(run) != ""
	var ok := run.take_loot(uid)
	seen_loot.erase(uid)
	if run.pending_loot == null:
		_after_loot(held, stolen)
	return ok


func take_all_loot() -> int:
	if run == null:
		return 0
	var held := _loot_uids()
	var stolen := P07TheftSettlement.tidying(run) != ""
	var n := run.take_all_loot()
	_after_loot(held, stolen)
	return n


func discard_loot() -> void:
	if run == null:
		return
	var stolen := P07TheftSettlement.tidying(run) != ""
	P07TheftSettlement.dropped(run)     # P07-L1-17：偷到的那件正在整理：不要了（不回池、不退次数）
	var held := _loot_uids()
	run.discard_loot()
	_after_loot(held, stolen)


## 这一份待拾取处理完了（拿完 / 全拿 / 不要了）：忘掉它里面「亮过」的，往下走
## [param stolen] = 这一份是偷来、正在整理的那件
func _after_loot(held: Array[int], stolen: bool) -> void:
	_forget_seen(held)
	if run.pending_loot == null:
		P07TheftSettlement.after_loot(run)     # P07-L1-17：偷到的那件收完了：回到战前屏（同一敌人）
		if stolen:
			save()     # QA-Action-Ledger：收完就落盘，不然读最近的档又回到没收
	_flush()


## 待拾取里现在有哪些 uid
func _loot_uids() -> Array[int]:
	var out: Array[int] = []
	if run != null and run.pending_loot != null:
		for inst in run.pending_loot.items():
			out.append((inst as ItemInstance).uid)
	return out


## 战利品收完：只忘掉这一份里的「亮过」—— 反馈：以前整张表清空，搜索收获箱里亮过的也跟着忘了，回到搜索屏得重新搜
func _forget_seen(uids: Array[int]) -> void:
	for uid in uids:
		seen_loot.erase(uid)
#endregion


#region 接线
## 236：换掉的那一局下一帧放掉（[method RunState.dispose] 解环）—— 换屏的这一帧结算屏、`result`、`last_battle` 还可能在读它。
## lambda 抓着旧局，等到下一帧它还在
func _drop_run(next: RunState) -> void:
	var old := run
	if old != null and old != next:
		(func() -> void: old.dispose()).call_deferred()


## 435（作者 12-05）：这一场我方的伤害统计追加进存档位目录下这一局的文件（[DamageStatsLog]）。没有存档位（测试、沙盒）不写
const STATS_TAG := ":stats"     # MOD-186：场次收据后缀（统计、回放分开去重，开关互不牵连）
const REPLAY_TAG := ":replay"


## MOD-186：返回写成没有（写成才记收据）
func _record_damage(state: RunState, node: MapNode, r: BattleResult, won: bool) -> bool:
	if slots == null or state == null or r == null:
		return false
	var ev := state.events
	var info := {"when": Time.get_datetime_string_from_system(false, true), "node": str(node.id) if node != null else "",
		"type": String(ev.last_battle.get("type", "")), "enemy": String((ev.last_battle.get("content", {}) as Dictionary).get("enemy", "")),
		"won": won, "chapter": String(state.chapter.id) if state.chapter != null else ""}
	var path := DamageStatsLog.path_of("%s/%d" % [slots.root, slot], state.run_id)
	return DamageStatsLog.append_battle(path, state.run_id, r, info, CombatantSpec.item_names(ev.last_battle.get("player", null), items))


## LOSS-01：刚输的那一场 [回放文件, 哪一局, 第几步]；打赢了是空的
var _lost_fight: Array = []


## 这一局就是倒在哪一场上的（回放文件）；不是打输的（走不动了、时间到了）给空
func lost_fight() -> String:
	return String(_lost_fight[0]) if run != null and _lost_fight.size() == 3 and _lost_fight[1] == run.run_id and int(_lost_fight[2]) == _step_of(run) else ""


static func _step_of(state: RunState) -> int:
	return state.travel.history.size() if state.travel != null else 0


## 472（作者 12-12）：这一场的回放存进这一局的回放簿（[RunReplays]；跳过回放也写）。这一局的头一场顺手清掉这个存档位上别的局
func _record_replay(state: RunState, node: MapNode, r: BattleResult, won: bool) -> String:
	if slots == null or state == null or r == null:
		return ""
	var slot_dir := "%s/%d" % [slots.root, slot]
	var dir := RunReplays.dir_of(slot_dir, state.run_id)
	if RunReplays.count(dir) == 0:
		RunReplays.keep_only(slot_dir, dir.get_file())
	var ev := state.events
	var info := {"step": _step_of(state), "node": node.id if node != null else -1,
		"type": String(ev.last_battle.get("type", "")), "won": won, "character": String(state.character_id),
		"enemy_content": (ev.last_battle.get("content", {}) as Dictionary).duplicate(true)}
	return RunReplays.append(dir, r, info, ev.last_battle.get("player", null), ev.last_battle.get("enemy", null), items)


## 472：这一局的回放簿目录（没有存档位时空）
func replays_dir() -> String:
	if slots == null or run == null:
		return ""
	return RunReplays.dir_of("%s/%d" % [slots.root, slot], run.run_id)


## 117：按设置给这一局开 / 关战斗的内部日志与回放存档（设置屏切换时也调，当场生效）
func apply_battle_trace() -> void:
	if run == null or run.events == null:
		return
	var on := settings != null and settings.trace_on()
	# 245：装了校准记录器（真实对局，[GameDirector]）才量系数假设 —— 测试里的对局不往玩家的校准目录里写
	run.events.trace_info = {"dir": BattleArchive.DIR, "run_seed": run.run_seed, "run_id": run.run_id,
		"chapter": String(run.chapter.id) if run.chapter != null else "",
		"character": String(run.character_id), "difficulty": String(run.difficulty_id),
		"assumptions": recorder.assumptions_path if recorder != null else ""} if on else {}


## 游戏测试 v4.31：结果页标题 = 选项文字，占位符照选项按钮那样填（[method TextTemplate.option_context]）。
## 选项文字没有占位符时原样返回
func outcome_title(state: RunState, node: MapNode, outcome: StringName) -> String:
	var text := String(outcome)
	if not text.contains("{"):
		return text
	var ctx := TextTemplate.context_for(state, node)
	if _chosen_option != null:
		ctx = TextTemplate.option_context(ctx, _chosen_option, node)
	ctx["mend_deal"] = UiText.t("mend.title")     # TRACE-01：交过了，结果页标题不再写「交出……」
	return TextTemplate.plain(text, ctx)


#region MOD-199 续玩恢复敌人难度倍率
const SCALING_KEY := "mod171_scaling"     # 本局快照（开关 + 本层写过的值）存在模块存档里，随局档走

## 四项开关的临时入口（测试与开发注入；返回 bool 或坏值）。没接 = 读共享设置里同名键
var scaling_switch: Callable


## 开局时取的四项开关（没写的键不放 = 开）
func scaling_raw() -> Dictionary:
	var out := {}
	for k in Mod171Config.KEYS:
		if scaling_switch.is_valid():
			var v: Variant = scaling_switch.call(k)
			if v != null:
				out[k] = v
		elif module_switches is Dictionary and module_switches.has(k):
			out[k] = module_switches[k]
	return out


## 找回难度后、首次预览或开战前调用：沿用本局快照（新局 = 此刻的设置冻进本局），把图上敌人与开战输入四项一起写回。
## 重复调用不叠乘；只改归本项的倍率键，内容原值和别处写的照旧
func scaling_restore(state: RunState) -> Dictionary:
	if state == null or state.events == null:
		return {"ok": false, "why": "bad_request"}
	var saved: Variant = state.modules_saved.get(SCALING_KEY, null)
	var m := Mod171Run.from_dict(state, saved) if saved is Dictionary else Mod171Run.attach(state, scaling_raw())
	var r := m.apply() if state.map != null else _scaling_inputs(state, m.cfg)
	state.modules_saved[SCALING_KEY] = m.to_dict()
	return r


func _scaling_inputs(state: RunState, cfg: Mod171Config) -> Dictionary:
	var eff := Mod171Scaling.effective(state, cfg)
	state.events.enemy_hp_mult = float(eff[Mod171Config.HP]["value"])
	state.events.enemy_stamina_mult = float(eff[Mod171Config.STAMINA]["value"])
	state.events.boss_hp_mult = float(eff[Mod171Config.BOSS_HP]["value"])
	state.events.boss_speed_mult = float(eff[Mod171Config.BOSS_SPEED]["value"])
	return {"ok": true, "effective": eff, "rows": []}
#endregion


func _adopt(state: RunState) -> void:
	_drop_run(state)
	run = state
	result = null
	_settled = false
	_queue.clear()
	state.buff_defs = buff_defs      # 读档回来的只有 id，定义表在这里
	if not buff_defs.is_empty():
		# 作者 11-30：定义已经删了的局外 buff（如 413 删掉的 elite_bounty 科技）读档时丢掉，不留裸 id
		state.meta_buffs.assign(state.meta_buffs.filter(func(id_: StringName) -> bool: return buff_defs.has(id_)))
	apply_battle_trace()     # 117：战斗日志按设置开关
	state.event_defs = event_defs
	state.loot_seen = func(uid: int) -> bool: return seen_loot.has(uid)     # 159：走开时开着的搜索只落搜索屏里亮过的
	state.meta = meta     # 091：事件的条件 / 后果看、立局外旗标
	if LinkedTrip.second(state) and meta != null:     # LINK-01：站上出生点才挑特殊的点，认得哪几处照局外的
		for key in ["library", "loft", "ice_road", "bunkhouse", "cloud"]:
			state.set(key + "_learned", bool(meta.get(key + "_learned")))
	# 基线：按角色（读档回来只有 id，在这里找回）；没角色用持有方给的
	state.hunter_defs = hunter_defs
	state.faith_defs = faith_defs
	state.module_inputs[CraftingModule.ID] = {"recipes": recipes}
	var crafting := state.modules.get(CraftingModule.ID) as CraftingModule     # 101：合成是一局的模块（配方表是内容，持有方给）
	if crafting != null:
		crafting.recipes = recipes
		if not crafting.done.is_connected(_on_crafted):
			crafting.done.connect(_on_crafted)     # 统一教程 C：合成成了 = 教学动作「合成」做过了
	# 难度：读档回来只有 id，在这里找回定义并把机制重新接上（本体模块在 from_dict 里已经装过，再装一次是幂等的）
	if state.difficulty == null and state.difficulty_id != &"":
		state.difficulty = state.resolve_difficulty(difficulty_of(state.difficulty_id))     # 320：进行中的这一局按开局时的规则走到底
		state.install_modules()
	if state.events != null:
		state.events.difficulty_def = state.difficulty     # 127：搜索保底按难度等级
		scaling_restore(state)     # MOD-199：普通生命、耐力与首领生命、速度四项一起找回（原先只回前两项）
	if state.difficulty != null:
		state.faith_defs = faith_defs     # 320 A6：这一局的信仰表（门槛按档改过），界面和结算读同一份
	var ch := character_of(state.character_id)
	if ch != null:
		state.set_character(ch)     # 基线、技能的账（读档回来的状态在这里接上定义）
	elif player_baseline != null:
		state.player_baseline = player_baseline
	var ev := state.events
	ev.pause_before_battle = true     # 084：正式游戏开打前先过战前准备屏
	ev.offer_ransom = true     # 256：输了能求饶的，回放之后出天平
	ev.ransom_offered.connect(func(node: MapNode, price: int):
		_push({"screen": Screen.RANSOM, "node": node, "price": price}))     # 256：排在回放屏后面（battle_finished 先发）
	ev.battle_pending.connect(func(node: MapNode, type: StringName, content: Dictionary):
		_push({"screen": Screen.PREBATTLE, "node": node, "type": type, "content": content}))
	ev.battle_finished.connect(func(node: MapNode, r: BattleResult, won: bool):
		var fresh: Array[StringName] = []     # 220：这一场头一回打出的反应 —— 回放到那一刻停下来解释（记是现在就记了，跳过也算见过）
		if meta != null and r != null:
			if meta.reactions_seen.is_empty():     # 作者 10-24：讲的是「有反应这回事」—— 整个存档只讲一次（菌血讲过，激荡不再停）
				for id in ReactionResolver.reactions_in(r.log):
					fresh.append(StringName(String(id)))
			meta.note_reactions(ReactionResolver.reactions_in(r.log))     # 175：百科的反应页点亮
		# 423: who talks in this replay and what it remembered going in; the memory is rewritten right here, so skipping the replay still counts
		var b_type := StringName(String(ev.last_battle.get("type", "")))
		var b_content: Dictionary = ev.last_battle.get("content", {})
		var speaker := BarkDef.speaker_of(b_type, state.hunters.last_fought if state.hunters != null else &"", StringName(String(b_content.get("enemy", ""))))
		if BarkDef.get_def(speaker) == null:
			speaker = &""
		var bark_before: Dictionary = (meta.bark_memory.get(String(speaker), {}) as Dictionary).duplicate() if meta != null and speaker != &"" and BarkDef.remembers(b_type) else {}
		if won and meta != null:
			TwinPage.record(meta, StringName(String(b_content.get("enemy", ""))), ev.last_battle.get("player") as CombatantSpec)     # FORD-BOSS-03
			TamerTame.note_win(meta, state.enemies, StringName(String(b_content.get("enemy", ""))))     # ROLE-TAMER-01：解锁按打赢过几种野兽
		if won and b_type == &"core":
			_book_won(state)     # BOOK-01
		if meta != null and r != null and speaker != &"" and BarkDef.remembers(b_type):
			meta.note_bark(speaker, BarkScript.remember(r.log, won, r.buffs))
		# MOD-10 / MOD-186：同一场（持久场次序号，不按步数）回放与统计各自只写一次；关着的那项不写；
		# 写成才记收据，写失败的那项同一结果重报时补写，写过的不再写
		var replay_path := ""
		var b_key := String(state.battle_seq(node, r, won)["key"])
		if settle_runs(Mod10Settle.DAMAGE_STATS) and not state.mod09_ledger.has(b_key + STATS_TAG):
			if _record_damage(state, node, r, won):     # 435：伤害统计写进这一局的文件（跳过回放也写）
				state.mod09_ledger.claim(b_key + STATS_TAG)
		if settle_runs(Mod10Settle.REPLAY) and not state.mod09_ledger.has(b_key + REPLAY_TAG):
			replay_path = _record_replay(state, node, r, won)     # 472：本局回放簿
			if replay_path != "":
				state.mod09_ledger.claim(b_key + REPLAY_TAG)
				_lost_fight = [] if won else [replay_path, state.run_id, _step_of(state)]
		var earth := P07EarthEvents.receive(state, settings.save_slot, ev.last_battle, won) if settings != null and (settings.earth_battle_facts or not state.earth_trial.is_empty()) else []     # P07-1D：分担防护靠这份记录认出首次发现，战后不写也要记
		var earth_found := P07EarthTrial.on_battle(state, earth)     # P07-1E：普通 / 试用后传递交 1B；首次因试用多得防护 = 新发现
		if settings == null or not settings.earth_battle_facts:
			earth = []     # 战后不写给了谁；首次发现那一行跟着分担防护走，照写
		P07HuntRun.receive(state, r, P07EarthEvents.battle_of(state, ev.last_battle))     # P07-L1-03：狩猎第一档的线索、分标的发现（只认真实战斗交来的结果）
		P07HuntRun.disarm(state)     # 这一场打完，锁定作废
		P07SunRun.receive(state, r, P07EarthEvents.battle_of(state, ev.last_battle))     # P07-L1-05：昼夜线索、借明的账与发现（只认真实战斗交来的结果）
		P07SunRun.disarm(state)     # 这一场打完，锁定作废
		P07BruteDelayRun.receive(state, r, P07EarthEvents.battle_of(state, ev.last_battle))     # P07-L1-10：压怒线索（只认真实战斗交来的结果）
		P07NatureGraftRun.receive(state, r, P07EarthEvents.battle_of(state, ev.last_battle))     # P07-L1-11：接枝线索（只认真实战斗交来的结果）
		P07SkillYieldRun.receive(state, r, P07EarthEvents.battle_of(state, ev.last_battle))     # P07-L1-12：让手线索、让手的账与发现（只认真实战斗交来的结果）
		P07SkillYieldRun.disarm(state)     # 这一场打完，锁定作废
		_push({"screen": Screen.BATTLE, "node": node, "result": r, "won": won, "new_reactions": fresh,
			"speaker": speaker, "bark_memory": bark_before, "bark_mid": BarkDef.mid_lines(b_type),
			"player": ev.last_battle.get("player", null), "enemy": ev.last_battle.get("enemy", null),
			"enemy_content": ev.last_battle.get("content", {}), "battle_id": ev.last_battle.get("battle_id", ""),
			"bet": GamblerTable.Cards.flip_offer(state), "before": ev.last_battle.get("before", {}), "replay_path": replay_path, "earth": earth, "earth_found": earth_found}))
	# 合成在整理面板里拖放后确认（314），提示就在面板上，不再排结果屏
	state.loot_pending.connect(func(container: GridInventory):
		# 一步之内可能来两份（打赢的尸体 + 搜索收获），RunState 已经并成一份，队里留一个就够
		if _queue.is_empty() or int(_queue[-1]["screen"]) != Screen.LOOT:
			_push({"screen": Screen.LOOT, "container": container, "receipt": P07BattleReceipt.page_id(state)}))     # P07-L1-15：这一页认哪一笔
	ev.search_opened.connect(func(_node: MapNode, session: SearchSession):
		# 会话结束（遭遇、离开）由这里接着往下走，屏不必管
		session.ended.connect(func(_why: StringName): _flush()))
	ev.search_shown.connect(func(node: MapNode, session: SearchSession):
		# 084：每搜一次给看一回搜索屏
		_push({"screen": Screen.SEARCH, "node": node, "session": session}))
	ev.search_closed.connect(func(_n: MapNode, haul: GridInventory, _why: StringName):
		# 搜索屏里亮过的，到了战利品屏不再重新揭示
		for inst in haul.items():
			seen_loot[(inst as ItemInstance).uid] = true)
	ev.shop_opened.connect(func(node: MapNode, session: ShopSession):
		if session == null:
			return
		session.closed.connect(_flush)
		_push({"screen": Screen.SHOP, "node": node, "session": session}))
	ev.safe_opened.connect(func(node: MapNode):
		_push({"screen": Screen.SAFE, "node": node}))     # 092：踩上保险箱就开
	ev.altar_opened.connect(func(node: MapNode):
		_push({"screen": Screen.ALTAR, "node": node}))     # 093：休息处的神坛
	ev.forge_opened.connect(func(node: MapNode):
		_push({"screen": Screen.FORGE, "node": node}))     # 194：休息点的「铸炉」选项
	ev.chest_shown.connect(func(node: MapNode):
		_push({"screen": Screen.CHEST, "node": node}))     # 154：踩上没开锁的宝箱
	ev.spot_shown.connect(func(node: MapNode, what: StringName):
		_push({"screen": spot_screen(node), "node": node, "what": what}))     # SEARCH-01
	if state.retained_hunters != null:     # HUNTER-04：和收拾的人说「看看」；走到他留下的那一堆
		state.retained_hunters.cart_opened.connect(func(): _push({"screen": Screen.TENDER, "node": state.current_node()}))
		state.arrived.connect(func(_id: int, _first: bool):
			var cart := ErrandHunter.cart_here(state)
			if cart != null and not cart.alive:
				_push({"screen": Screen.TENDER, "node": state.current_node()}))
	ev.hands_opened.connect(func(node: MapNode):
		_push({"screen": Screen.HANDS, "node": node}))     # HANDS-01
	ev.buckets_opened.connect(func(node: MapNode):
		_push({"screen": Screen.BUCKETS, "node": node}))     # NIGHT-EVENT-01
	ev.event_pending.connect(func(node: MapNode, def: EventDef):
		if Sides.meet(ev.meta, def.id):
			save_meta()     # DISPUTE-01：一摆到面前就算遇到过
		var entry := {"screen": Screen.EVENT, "node": node, "def": def}
		# 084：战利品已经排在队尾时来的事件（「搜索点被余波摧毁」）说的是刚发生的事：先说，再看战利品（东西还在）。
		# 096（作者反馈）：搜索遭遇**打赢**之后接着搜的那一屏（「再搜 / 走」，pending 带 search_stage）是下一步的选择，
		# 得排在尸体的战利品**后面** —— 否则回放一完就回到事件，玩家以为战利品被跳过了
		var stage := bool(ev.pending.get("search_stage", false))
		if not stage and not _queue.is_empty() and int(_queue[-1]["screen"]) == Screen.LOOT:
			_queue.insert(_queue.size() - 1, entry)
		else:
			_push(entry))
	ev.option_chosen.connect(func(_n: MapNode, option: EventOption): _chosen_option = option)
	ev.event_resolved.connect(func(node: MapNode, outcome: StringName, detail: Dictionary):
		_choice_detail = detail     # SEEN-01
		# 196：营地里只回了体力、扣了倒计时（扎营）不弹结果页 —— 营地里冒一行字说回了几点
		if _camp_choice and detail.keys().all(func(k): return k in ["restored", "waited", "xp"]):
			_camp_extra += int(detail.get("restored", 0))
			if int(detail.get("xp", 0)) > 0:     # 372：神坛祷告 —— 营地重开、冒一行经验值，不弹结果页
				camp_rest = {"node": node.id, "restored": int(camp_rest.get("restored", 0)), "xp": int(camp_rest.get("xp", 0)) + int(detail["xp"])}
			return
		# 作者 10-27「每次搜索也会增加倒计时」：搜一次只扣了倒计时，直接进容器屏，不先弹结果页
		if detail.keys() == ["waited"] and _chosen_option != null and _chosen_option.outcomes.any(func(o): return o is OpenSearch):
			return
		# 结果页排在这一步别的事（回放、战利品）前面：先看「你翻出了什么」，再看接下来打的那一场。什么都没发生就不打扰
		if not detail.is_empty():
			_queue.push_front({"screen": Screen.EVENT, "node": node, "outcome": outcome_title(state, node, outcome), "detail": detail}))
	ev.rested.connect(func(node: MapNode, restored: int):
		# 196：不再跳「休息区」那一屏（rest_screen 删了）。营地里歇的由营地屏冒字；别处歇的（没配事件的休息点）只看顶上的体力
		if _camp_choice:
			camp_rest = {"node": node.id, "restored": restored + _camp_extra})
	run_changed.emit(state)     # 101 第 5 刀：UI 把只属于一局的东西挂上（信仰探针）


## 096：现在的信仰状态 —— 激活的 id、阶、信力。不在局里是空字典。
##
## 101 第 5 刀：这是给 UI（[ItemTooltip] 的探针）问的那一份数据。core 不认识 ui：
## 接线由 [GameDirector] 在 [signal run_changed] 上做
func faith_status() -> Dictionary:
	if run == null or run.faith_power == null:
		return {}
	var id := run.active_faith_id()
	return {"active": id}


## P01 每次出征只有一张图、一次核心。局内档先冻结胜利、掉落和券，读档仍走 _flush。
## 分章首胜防止重开提示，原有 run_id 结算防重单独负责累计击杀与券。
func _needs_core_clear() -> bool:
	return run != null and (run.boss_cleared or run.core_negotiated) and run.chapter != null and run.chapter.main_role != &"" \
			and meta != null and not meta.core_clears.has(run.chapter.id)


func _record_core_clear() -> void:
	if _needs_core_clear():
		_clear_core(run.chapter)


func _clear_core(chapter: ChapterDef) -> void:
	meta.core_clears.append(chapter.id)
	var next := chapter.main_successor
	if next != &"" and meta.grant_unlock(StringName("main:" + String(next))):
		meta.pending_maps.append(next)
	for c in chapters:     # AREA-01：旁边的小型区域跟着开
		if SideAreas.is_side(c) and c.side_area.requires_core == chapter.id and Pace.open(meta, "side_areas") and not meta.pending_maps.has(c.id):
			meta.pending_maps.append(c.id)


func _checkpoint_core_clear() -> void:
	if not _needs_core_clear() or run.is_over() or meta.settled_runs.has(run.run_id) or not save():
		return
	var before := meta.unlocks.size()
	var pending := meta.pending_maps.size()
	_record_core_clear()
	if not save_meta():
		meta.core_clears.pop_back()
		meta.unlocks.resize(before)
		meta.pending_maps.resize(pending)
		push_warning("首胜局外写入失败，保留局内胜利档等待重试")


func pending_map() -> ChapterDef:
	if meta != null:
		for id in meta.pending_maps:
			var ch := chapter_of(id)
			if ch != null:
				return ch
	return null


func acknowledge_map(id: StringName) -> bool:
	var index := meta.pending_maps.find(id)
	if index < 0:
		return false
	meta.pending_maps.remove_at(index)
	if save_meta():
		return true
	meta.pending_maps.insert(index, id)
	return false


func _push(entry: Dictionary) -> void:
	_queue.append(entry)


## 队里下一个该看的；队空了回地图；一局结束了进结算（结束之后只有那一场的回放还值得看）
func _flush() -> void:
	_settle_bet()
	_checkpoint_core_clear()
	while not _queue.is_empty():
		var next: Dictionary = _queue.pop_front()
		if _skippable(next):
			continue
		_go(int(next["screen"]), next)
		return
	if run != null and run.is_over():
		_show_result()
		return
	if run != null and not run.events.pending_ransom.is_empty():
		# 256：天平上还没答复（读档回来的）：先答复，猎手和别的事都等着
		_go(Screen.RANSOM, {"node": run.events.ransom_node(), "price": int(run.events.pending_ransom.get("price", 0))})
		return
	# 玩家空下来了：猎手够得着就排上开打前的事件屏（071）；134：猎手那一场了结了就接着进挂起的那个点 ——
	# 那个点的事发生时排进队里的（休息结果、回放……）接着看
	if run != null and run.poke_hunters() and not _queue.is_empty():
		_flush()
		return
	if run != null and run.events.pending_event() != null:
		# 队列空了还有一个等着选的事件（接着放的、或读档回来的）
		_go(Screen.EVENT, {"node": run.events.pending_node(), "def": run.events.pending_event()})
		return
	if run != null and run.pending_loot != null and P07TheftSettlement.tidying(run) != "":
		# QA-Action-Ledger：偷到的那件还没收（读档回来的）：先收，收完才回战前屏
		_go(Screen.LOOT, {"container": run.pending_loot})
		return
	if run != null and not run.events.pending_battle.is_empty():
		# 084：等着开打的一场（读档回来的）：停在战前准备屏
		_go(Screen.PREBATTLE, _prebattle_payload())
		return
	if run != null and run.pending_loot != null:
		# 084：没拿完的战利品还在这个点上就接着给看（只有「收起」走 hide_overlay 才回地图不看它）
		_go(Screen.LOOT, {"container": run.pending_loot})
		return
	if run != null and SignalSmoke.finish(run):
		_show_result()     # EXTRACT-01：等满了，猎手也打完了
		return
	if run != null and LockedStore.settle(run,run.locked_store):
		save()
		_flush()
		return
	if run != null and run.finish_library_visit():
		save()
		_flush()
		return
	if SidePick.pending(run):
		save()
		_go(Screen.SIDE_PICK)     # AREA-EVEN-01
		return
	if run != null and not run.side_pick.is_empty() and SideAreas.is_side(run.chapter) and run.leave_early(SideAreaDef.HOME):
		_show_result()     # 小型区域挑完就回营地（读档回来也一样）
		return
	if offer_trophy() or offer_link() or offer_boss_leave():
		return
	if run != null and _boss_extracts() and run.extract_after_boss():
		# 087（作者定）：BOSS 倒下、战利品收完 → 直接撤离结算
		_show_result()
		return
	if MovingModule.of(run) != null and MovingModule.of(run).open():
		save()
		_go(Screen.MOVING, {"node": run.current_node()})     # AREA-02
		return
	if WellModule.of(run) != null and WellModule.of(run).open():
		save()
		_go(Screen.WELL, {"node": run.current_node()})     # AREA-03
		return
	if BeeModule.of(run) != null and BeeModule.of(run).open():
		save()
		_go(Screen.BEES, {"node": run.current_node()})     # AREA-04
		return
	StillLoft.notice(run)     # HIDDEN-02：搜完那个点，认出夹层的入口
	IceRoad.notice(run)     # HIDDEN-03
	Bunkhouse.notice(run)     # HIDDEN-04
	CloudStation.notice(run)     # HIDDEN-05
	save()     # 166：这个点的事看完回到地图再存一次（不然在点上拿的东西，退出再进会回到进点之前）；传送落地的那个点也在这里存上
	_go(Screen.MAP)


## 一局结束了：记账（只一次）然后进结算屏
func _show_result() -> void:
	_settle_run()
	if not _read_page(func() -> void: _go(Screen.RESULT, {"result": result})):
		_go(Screen.RESULT, {"result": result})


## 087：这一局现在是不是「BOSS 已倒下、收完就撤」的状态
func _boss_extracts() -> bool:
	return run != null and run.boss_way_out() and (run.node_rules == null or run.node_rules.boss_extracts)


func _skippable(entry: Dictionary) -> bool:
	var s := int(entry["screen"])
	if run.is_over():
		return s != Screen.BATTLE
	match s:
		Screen.EVENT:
			# 等着选的事件：只有它还是当前待选的才显示（选过了、换了都跳过）；结果页总显示
			if entry.has("def"):
				return run.events.pending_event() != entry.get("def", null)
			return false
		Screen.LOOT:
			return run.pending_loot == null
		Screen.RANSOM:
			return run.events.pending_ransom.is_empty()
		Screen.SEARCH:
			var session: SearchSession = entry.get("session", null)
			return run.events.current_search != session or session == null or not session.active
		Screen.SHOP:
			return run.events.current_shop != entry.get("session", null)
		Screen.CHEST:
			var chest_node: MapNode = entry.get("node", null)
			# 404：精英宝箱排在战利品后面 —— 回放收起来就走开了的，到了别的点不再弹那个点的宝箱（回去还能开）
			return not ChestPlacer.waiting(chest_node) or run.travel == null or run.travel.current_id != chest_node.id
		Screen.SPOT, Screen.LINE:
			var spot_node: MapNode = entry.get("node", null)
			return run.travel == null or spot_node == null or run.travel.current_id != spot_node.id or not run.events.pending_battle.is_empty()
		Screen.TENDER:
			return ErrandHunter.cart_here(run) == null
		Screen.HANDS:
			var hands_node: MapNode = entry.get("node", null)
			return run.travel == null or hands_node == null or run.travel.current_id != hands_node.id or HandsTable.kind_at(hands_node) == &""
		Screen.BUCKETS:
			var wet_node: MapNode = entry.get("node", null)
			return run.travel == null or wet_node == null or run.travel.current_id != wet_node.id
		Screen.FORGE:
			var forge_node: MapNode = entry.get("node", null)
			return forge_node == null or not NodeEvents.hearth_open(forge_node)
		Screen.PREBATTLE:
			var node: MapNode = entry.get("node", null)
			return run.events.pending_battle.is_empty() or node == null or int(run.events.pending_battle["node"]) != node.id
	return false


## 队里还排着 [param s] 这一屏没开（P07-L1-15：战果页看后面有没有战利品）
func queued(s: int) -> bool:
	return _queue.any(func(e: Dictionary) -> bool: return int(e["screen"]) == s)


func _go(s: int, payload: Dictionary = {}) -> void:
	if screen == Screen.FIRE and s != Screen.FIRE and run != null:
		var chill := run.module(ChillModule.ID) as ChillModule     # MAP05-B：不管从哪条路离开火堆屏，没点着的都退回去
		last_fire_dropped = chill.unload() if chill != null else 0
	if run != null and s != Screen.LOOT and (screen == Screen.LOOT or screen == Screen.BATTLE):
		P07BattleReceipt.leave(run, String(last_payload.get("receipt", P07BattleReceipt.page_id(run))))     # P07-L1-15：离开战利品 / 战果页 = 这一笔展示结束（存退不经过这里）
	if screen in [Screen.CART, Screen.LINK, Screen.HANDS, Screen.TROPHY, Screen.LINE] and s != screen and run != null and run.cart != null:
		last_cart_dropped = run.cart.unload()     # HIDDEN-04：同火堆，没推走的退回去
		run.cart = null
	home_done = {}     # RETURN-01：离开这一页就退不回了
	if s == Screen.HANDS and run != null and run.cart == null:
		run.cart = HandsTable.open(run)     # HANDS-01
	if s == Screen.LINE and run != null and run.cart == null:
		run.cart = LineTable.open(run)     # LINE-01
	screen = s
	last_payload = payload
	screen_changed.emit(s, payload)
#endregion


#region 内容
## 资产目录里的全部章节 / 开局装备 / 角色 / 难度 / 成就 / 科技 / 百科页，按文件名（或 order）排序。
## 猎手、信仰、配方、局外 buff、事件各自有 `load_all`（HunterSystem / FaithDef / RecipeDef / RunBuffs / EventPlacer），持有方直接调
## 313（试玩切片）：只要这一档的章节（[member ChapterDef.profile]）—— 正式版看不到切片章节，切片里只有切片章节
## 统一教程（方案 2026-11-18 §2）：`shared` 的章（三段教程）两档都列
static func load_chapters(p_profile: StringName = &"") -> Array[ChapterDef]:
	var out: Array[ChapterDef] = []
	for c in ContentPaths.load_typed(ContentPaths.CHAPTERS, ChapterDef):
		if (c as ChapterDef).profile == p_profile or (c as ChapterDef).profile == ChapterDef.SHARED:
			out.append(c)
	return out


## 096：开局屏可选的预设套（`LoadoutDef.preset`），按装回的顺序。
## 285：给了章节且这一章不许从仓库带（序章）就只列免费的 —— 序章没有钱、也没有仓库可拉。
## 排法：免费 → 收费 → 高级，同档按装回的顺序
## 切片 v6.14 B02：章节点了名（[member ChapterDef.presets]）就只列那几套、按它写的顺序；点名专用的（[member LoadoutDef.chapter_only]）别处不列
func presets(chapter: ChapterDef = null) -> Array[LoadoutDef]:
	return presets_of(chapter, loadouts)


## 同 [method presets]，给不开 [GameFlow] 的工具用（切片审计按它枚举开局入口，和开局屏同一份）
static func presets_of(chapter: ChapterDef, all: Array[LoadoutDef]) -> Array[LoadoutDef]:
	var out: Array[LoadoutDef] = []
	if chapter != null and not chapter.presets.is_empty():
		for id in chapter.presets:
			for l in all:
				if l != null and l.preset and l.id == id:
					out.append(l)
		return out
	for tier in LoadoutDef.TIERS:
		for l in all:
			if l != null and l.preset and not l.chapter_only and l.tier == tier and (chapter == null or chapter.allow_carry_in or tier == LoadoutDef.TIER_FREE):
				out.append(l)
	return out


## 285：收费预设的价钱 = 清单每件集市价之和（[method Market.price_of]：定价 × 集市倍数，和散货摊一个算法）；免费 / 高级 0
func preset_price(def: LoadoutDef) -> int:
	if def == null or not def.is_paid():
		return 0
	var sum := 0
	for id in def.items:
		var d := items.get_def(id) if items != null else null
		if d != null:
			sum += Market.price_of(market(), d)
	return sum


## 285：收费预设算进带入预算的那部分 = 清单定价之和（[method ItemValue.of]，同从仓库带的东西）；免费 / 高级 0（券换的和免费一样当底子）
func preset_value(def: LoadoutDef) -> int:
	if def == null or not def.is_paid():
		return 0
	var sum := 0
	for id in def.items:
		var d := items.get_def(id) if items != null else null
		if d != null:
			sum += ItemValue.of(d)
	return sum


## 285 第二版：高级预设要的那种券手上有几张（作者 11-28：券记张数，不占仓库格子）；不是高级 0
func preset_ticket_count(def: LoadoutDef) -> int:
	if def == null or not def.is_advanced() or def.ticket == &"" or meta == null:
		return 0
	return meta.ticket_count(def.ticket)


## 285：这一套能不能选 —— 免费 / 收费都能（钱不够出发时再拦）；高级的得有券
func preset_ticket_ok(def: LoadoutDef) -> bool:
	return def == null or not def.is_advanced() or preset_ticket_count(def) > 0


## 老路（没有角色定义）与仓库空的第一套用的整套装备：第一套**非预设**的
func default_loadout() -> LoadoutDef:
	for l in loadouts:
		if l != null and not l.preset:
			return l
	return null


static func load_loadouts() -> Array[LoadoutDef]:
	var out: Array[LoadoutDef] = []
	out.assign(ContentPaths.load_typed(ContentPaths.LOADOUTS, LoadoutDef))
	return out


static func load_characters() -> Array[CharacterDef]:
	var out: Array[CharacterDef] = []
	out.assign(ContentPaths.load_typed(ContentPaths.CHARACTERS, CharacterDef))
	out.sort_custom(func(a: CharacterDef, b: CharacterDef) -> bool:
		return a.order < b.order if a.order != b.order else String(a.id) < String(b.id))
	return out


## 按档位排：普通在前
static func load_difficulties() -> Array[DifficultyDef]:
	var out: Array[DifficultyDef] = []
	out.assign(ContentPaths.load_typed(ContentPaths.DIFFICULTIES, DifficultyDef))
	out.sort_custom(func(a: DifficultyDef, b: DifficultyDef) -> bool:
		return a.level < b.level if a.level != b.level else String(a.id) < String(b.id))
	return out


## 114：百科的机制页
static func load_help_pages() -> Array[HelpPageDef]:
	var out: Array[HelpPageDef] = []
	out.assign(ContentPaths.load_typed(ContentPaths.HELP_PAGES, HelpPageDef))
	return out


## 110：局外科技，按 order 再按 id 排
static func load_techs() -> Array[TechDef]:
	var out: Array[TechDef] = []
	out.assign(ContentPaths.load_typed(ContentPaths.TECHS, TechDef))
	if not Stagger.enabled:
		out = out.filter(func(d: TechDef) -> bool: return d.id != Stagger.TECH)     # 错峰装填先关着
	out.sort_custom(_by_order)
	return out


## 091：成就，按 order 再按 id 排
static func load_achievements() -> Array[AchievementDef]:
	var out: Array[AchievementDef] = []
	out.assign(ContentPaths.load_typed(ContentPaths.ACHIEVEMENTS, AchievementDef))
	if not Weather.enabled:
		out = out.filter(func(d: AchievementDef) -> bool: return d.target != Feats.WEATHERS)     # 天候先关着，拿不到的不列
	out.sort_custom(_by_order)
	return out


## 局外规则（仓库多大）。没导入资产时 null，MetaState 用默认大小
static func load_meta_rules(id: StringName = &"standard") -> MetaRules:
	return ContentPaths.load_asset("meta_rules", String(id)) as MetaRules
#endregion
