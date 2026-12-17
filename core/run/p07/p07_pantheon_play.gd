class_name P07PantheonPlay
extends RefCounted
## P07-L1-06 万神院「免费演练」目录（docs/collaboration/推进/发布/P07-L1-06.md）。
##
## 只排目录，不带规则：每个身份一行，打开的都是该身份已交的演练窗（各自的样本、提示、重放都在窗里）——
## - 大地：P07-0 / 1C 的双盾免费试摆 [EarthTrialWindow]（万神院双盾可自选挑战，按 1S 入口裁定）
## - 狩猎：L2-01 分标演练 [P07HuntSplitWindow]（狩猎没有专属牌、神殿不能拜访：只标「仅演练」）
## - 日神：L2-02 借明演练 [P07SunCarryWindow]
## - 无信者：1T 安德烈乌斯的专属门道演练 [P07FaithlessChoiceWindow]（角色演练，不是神；样本见 [method faithless_sample]）
## - 无信者第二行：L2-03 安德烈乌斯先手与假退演练 [P07AndreusOpenerWindow]（自带样本，从第一组场景开）
## 目录只读：不写账号、出征配置、物品、奖励、发现或偏好；偏好仍在万神院原来那一行，另一次明确操作才存。
## 候选开关（[member GameSettings.earth_trial]）关着不给目录；某个身份的演练缺件就不列这一行（不放点不了的按钮）。

const EARTH := &"earth"
const HUNT := &"hunt"
const SUN := &"sun"
const FAITHLESS := &"faithless"
const OPENER := &"opener"
## 目录顺序
const IDS: Array[StringName] = [EARTH, HUNT, SUN, FAITHLESS, OPENER]
## 先手演练从这一组场景开（同 L2-03 窗口的默认）
const OPENER_AT := "a1_side"
## 无信者样本：免费模式章节、真实安德烈乌斯、固定种子、带这些金币（同 1T 演练工具的样本，构造）
const SAMPLE_CHAPTER := "free_mode"
const SAMPLE_SEED := 7
const SAMPLE_FUNDS := 300
## 带进样本背包的三件 [id, 碎损]（同 1T 工具）
const SAMPLE_GOODS := [[&"fire_crystal_low", true], [&"clay_figure", false], [&"fine_fur", false]]

## 一行的状态标签
const TAG_PRACTICE := "practice_only"
const TAG_LIVE := "live"
const TAG_ROLE := "role"
const TAG_FOUND := "found"
const TAG_USED := "prefer"

const TEXT := {
	"open": {"zh": "免费演练", "en": "Free practice"},
	"title": {"zh": "万神院 · 免费演练", "en": "Pantheon · Free practice"},
	"note": {"zh": "演练随时重来，不影响存档、发现与出征。", "en": "Practice as often as you like. It doesn't change your save, discoveries or expeditions."},
	"try": {"zh": "演练", "en": "Practice"},
	"back": {"zh": "返回", "en": "Back"},
	"m_earth": {"zh": "【分担防护】：大盾与背包摆法", "en": "[Share the Guard]: shields and bag layout"},
	"m_hunt": {"zh": "【分标】：拆解的第二档改拆另一样本领", "en": "[Split the Mark]: stage two takes apart another ability"},
	"m_sun": {"zh": "【借明】：白昼让出，黑夜取回", "en": "[Borrowed Light]: give it up by day, take it back at night"},
	"m_faithless": {"zh": "安德烈乌斯的门道：专属牌与求饶天平", "en": "Andreus's ways: own cards and the ransom scale"},
	"m_opener": {"zh": "安德烈乌斯的先手与假退：绕路还是抢攻、真打还是假退", "en": "Andreus's opener and feint: detour, rush, fake retreat"},
	"t_practice_only": {"zh": "仅演练", "en": "Practice only"},
	"t_live": {"zh": "可出征", "en": "In expeditions"},
	"t_role": {"zh": "角色演练", "en": "Character practice"},
	"t_found": {"zh": "已发现", "en": "Discovered"},
	"t_prefer": {"zh": "偏好已开", "en": "Preference on"},
	"hunt_known": {"zh": "已发现【分标】", "en": "Discovered [Split the Mark]"},
	"hunt_join": {"zh": "奉狩猎时在选牌处给出", "en": "Offer it at level picks with the Hunt"},
	"hunt_visit": {"zh": "狩猎使用通用选牌，拆解后可试用分标", "en": "The Hunt uses the general level cards. After a Dismantle you can try Split the Mark."},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


## 万神院给不给目录：营地那一页、候选开关开着、至少一个身份能演练
static func open(flow: GameFlow) -> bool:
	return flow != null and not rows(flow).is_empty()     # MOD-03：每行按自己的开关（三神各一项，其余角色行归目录一项）


## 目录里的行（只列演练接好了的身份）：`{id, name, line, tags: Array[String]}`，按 [constant IDS]
static func rows(flow: GameFlow) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if flow == null:
		return out
	for id in IDS:
		if not switched(flow, id) or not ready(flow, id):
			continue
		out.append({"id": id, "name": name_of(flow, id), "line": tx("m_" + String(id)), "tags": tags(flow, id)})
	return out


## MOD-03：这一行的开关开着没有（大地、狩猎、日神各自的演练项；无信者与先手归目录项）
static func switched(flow: GameFlow, id: StringName) -> bool:
	match id:
		EARTH:
			return flow.faith_switch(P07FaithSwitches.EARTH_PRACTICE)
		HUNT:
			return flow.faith_switch(P07FaithSwitches.HUNT_PRACTICE)
		SUN:
			return flow.faith_switch(P07FaithSwitches.SUN_PRACTICE)
	return flow.faith_switch(P07FaithSwitches.CATALOG)


## 这个身份的演练能不能开（缺件不列）
static func ready(flow: GameFlow, id: StringName) -> bool:
	match id:
		EARTH:
			return flow.items != null and EarthTrial.available(flow.items)
		HUNT, SUN:
			return flow.faith_defs.has(id)
		FAITHLESS:
			return _character(flow) != null and flow.items != null and SAMPLE_GOODS.all(func(g: Array) -> bool: return flow.items.get_def(g[0]) != null)     # 样本的货缺了就不列（求饶天平没东西可放）
		OPENER:
			return _character(flow) != null     # 演练自带对手与地图，只要安德烈乌斯在
	return false


## 一行的名字：神的名字 / 无信者
static func name_of(flow: GameFlow, id: StringName) -> String:
	if id == FAITHLESS or id == OPENER:
		return UiText.t("pantheon.humanist")
	var def := flow.faith_defs.get(id, null) as FaithDef
	return Names.of(def) if def != null else String(id)


## 一行的标签（只读账号，不写）：实战有没有接上、发现、偏好
static func tags(flow: GameFlow, id: StringName) -> Array[String]:
	var out: Array[String] = []
	match id:
		EARTH:
			out.append(TAG_LIVE)
			if P07EarthMemory.discovered(flow.meta):
				out.append(TAG_FOUND)
			if P07EarthMemory.prefer(flow.meta):
				out.append(TAG_USED)
		HUNT:
			out.append(TAG_LIVE if flow.temple_ready(HUNT) else TAG_PRACTICE)     # 本档资格（裁定 B）：开关开着、定义在、没显式关
			if P07HuntRun.discovered(flow.meta):
				out.append(TAG_FOUND)
			if P07HuntRun.prefer(flow.meta):
				out.append(TAG_USED)
		SUN:
			out.append(TAG_LIVE if flow.temple_ready(SUN) else TAG_PRACTICE)
			if P07SunRun.discovered(flow.meta):
				out.append(TAG_FOUND)
			if P07SunRun.prefer(flow.meta):
				out.append(TAG_USED)
		FAITHLESS, OPENER:
			out.append(TAG_ROLE)
	return out


static func _character(flow: GameFlow) -> CharacterDef:
	for c in flow.characters:
		if c.id == P07FaithlessChoice.CHAR:
			return c
	return null


## 无信者演练的样本：新开一局（免费模式章节、真实安德烈乌斯、固定种子），站上第一个出生点、不奉神，
## 带 [constant SAMPLE_FUNDS] 金和 [constant SAMPLE_GOODS]。不碰账号；物品编号计数器原样还回。拿不到 = null
static func faithless_sample(flow: GameFlow) -> RunState:
	var ch := _character(flow) if flow != null else null
	var path := ContentPaths.asset_file("chapters", SAMPLE_CHAPTER)
	if ch == null or flow.items == null or not ResourceLoader.exists(path):
		return null
	var chapter := load(path) as ChapterDef
	if chapter == null:
		return null
	var saved := ItemInstance._next_uid
	var made := RunState.start(chapter, SAMPLE_SEED, flow.items, flow.enemies, flow.sets, [] as Array[StringName], RunBuffs.load_all(),
		[] as Array[StringName], ch, [], null, {}, &"", {}, SAMPLE_FUNDS)
	if made != null:
		for g in SAMPLE_GOODS:
			var def := flow.items.get_def(g[0])
			if def == null:
				continue
			var inst := ItemInstance.create(def)
			if bool(g[1]):
				inst.state[WearProfile.CHARGES_KEY] = 0
			made.board.try_add(inst)
	ItemInstance._next_uid = saved
	if made == null:
		return null
	made.faith_defs = flow.faith_defs if not flow.faith_defs.is_empty() else FaithDef.load_all()
	if made.phase == RunState.Phase.PICK_SPAWN and not made.map.entry_ids.is_empty():
		made.pick_spawn(made.map.entry_ids[0])
	made.choose_starting_faith(&"")
	return made
