class_name P07PantheonGroups
extends RefCounted
## P07-L1-13 万神院「免费演练」分组（docs/collaboration/推进/发布/P07-L1-13.md）。
##
## 在 L1-06 五项目录（[P07PantheonPlay]）之上只做分组与导航：神明一组（大地、狩猎、日神）、无信角色一组（安德烈乌斯的两种演练）。
## 每一行仍是原来那一项（同一 ID、同一演练窗、同一状态标签），多写一句「要做的选择」。
## 目录只读：不写账号、出征配置、物品、奖励、发现或偏好；偏好仍在万神院原来那一行。资格每次打开都重新读。
##
## A2 再加五项（[constant EXTRA]，各自的演练窗按代码 SHA 引入，由分组目录窗原样打开、关掉回到目录）：
## 压怒 L2-04、接枝 L2-05、让手 L2-06（神明组），占星师改星 L2-07、拾荒者回头捡 L2-08（无信角色组）。
## 旧版马库斯（L2-09）不列（按马库斯复审）。这五项只有演练：本档出征不接，标「仅演练」。
## P07-L1-23：角色组再并列马库斯两项（[P07PantheonMarcus]，协防与军功牌），只接上的才列。

const GODS := &"gods"
const ROLES := &"roles"
const BRUTE := &"brute"
const NATURE := &"nature"
const SKILL := &"skill"
const STAR := &"star"
const SCAVENGER := &"scavenger"
## A2 加的项（在 L1-06 五项之后）
const EXTRA: Array[StringName] = [BRUTE, NATURE, SKILL, STAR, SCAVENGER]
## 神的那几项要这位神的定义在（同狩猎、日神）；角色那几项的演练自带样本
const EXTRA_GODS: Array[StringName] = [BRUTE, NATURE, SKILL]
## 各演练窗从哪一组场景开（同各窗的默认；让手按卡面 a1_five）
const AT := {BRUTE: "a1_fast", NATURE: "a1_ten", SKILL: "a1_five"}
## 组的顺序
const GROUPS: Array[StringName] = [GODS, ROLES]
## 每一组里的项（按 [constant P07PantheonPlay.IDS] 的顺序）
const MEMBERS := {
	GODS: [P07PantheonPlay.EARTH, P07PantheonPlay.HUNT, P07PantheonPlay.SUN, BRUTE, NATURE, SKILL],
	ROLES: [P07PantheonPlay.FAITHLESS, P07PantheonPlay.OPENER, STAR, SCAVENGER, P07PantheonMarcus.GUARD, P07PantheonMarcus.HONOR],
}

const TEXT := {
	"g_gods": {"zh": "神明", "en": "Gods"},
	"g_roles": {"zh": "无信角色", "en": "Faithless characters"},
	"choice": {"zh": "要选：%s", "en": "You choose: %s"},
	"c_earth": {"zh": "哪面盾站在支柱上、背包怎么摆", "en": "which shield stands on the pillar and how to pack the bag"},
	"c_hunt": {"zh": "第一档拆完以后，第二档去拆对手的哪一样", "en": "after stage one, which of the foe's abilities stage two goes for"},
	"c_sun": {"zh": "白昼让出的那份留给哪把武器在夜里取回", "en": "which weapon takes back the day's share at night"},
	"c_faithless": {"zh": "拿哪张专属牌、在求饶天平上放什么", "en": "which own card to take and what to put on the ransom scale"},
	"c_opener": {"zh": "绕路还是抢攻、真打还是假退", "en": "detour or rush, a real strike or a fake retreat"},
	"c_brute": {"zh": "怒气保持原样，还是压一半留到后面", "en": "keep the rage as it is or hold half of it for later"},
	"c_nature": {"zh": "治疗得来的新生留着，还是转一半给对手", "en": "keep the renewal from a heal or give half of it to the foe"},
	"c_skill": {"zh": "两件武器同时就绪时，哪件先放、谁让给谁", "en": "when two weapons are due at once, which goes first and who gives way"},
	"c_star": {"zh": "改哪一个点，揭晓以后采用哪一项", "en": "which node to change and which result to take once it is revealed"},
	"c_scavenger": {"zh": "往回走哪条路，找到的整批留下、换一包还是拆件", "en": "which way to walk back, and whether to keep, swap or split a find"},
	"m_brute": {"zh": "【压怒】：怒气先压住一半，留到后面再放", "en": "[Hold the Rage]: hold half the rage back for later"},
	"m_nature": {"zh": "【接枝】：治疗的新生转一半给对手", "en": "[Graft]: give half the renewal from a heal to the foe"},
	"m_skill": {"zh": "【让手】：同时就绪的两件武器谁让谁", "en": "[Give Way]: two weapons due at once, one waits"},
	"m_star": {"zh": "占星师的改星：把地图上的一个点改成别的", "en": "The astrologer's star change: turn a map node into another"},
	"m_scavenger": {"zh": "拾荒者的回头捡：走回旧地再翻一遍", "en": "The scavenger's way back: look over old ground again"},
	"n_star": {"zh": "占星师", "en": "Astrologer"},
	"n_scavenger": {"zh": "拾荒者", "en": "Scavenger"},
}


static func tx(key: String) -> String:
	if not TEXT.has(key) and P07PantheonMarcus.has_text(key):
		return P07PantheonMarcus.tx(key)
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


## 万神院给不给目录：同 [method P07PantheonPlay.open]，算上 A2 加的项
static func open(flow: GameFlow) -> bool:
	return flow != null and not all_rows(flow).is_empty()     # MOD-03：每行按自己的开关


## 目录里所有能演练的行：L1-06 五项（[method P07PantheonPlay.rows]，原样）+ A2 加的项。资格现读
static func all_rows(flow: GameFlow) -> Array[Dictionary]:
	var out := P07PantheonPlay.rows(flow)
	if flow == null or not flow.faith_switch(P07FaithSwitches.CATALOG):
		return out     # MOD-03：其余角色行归目录一项
	for id in EXTRA:
		if extra_ready(flow, id):
			out.append({"id": id, "name": extra_name(flow, id), "line": tx("m_" + String(id)), "tags": extra_tags(id)})
	out.append_array(P07PantheonMarcus.rows(flow))     # L1-23 马库斯两项（接上的才有）
	return out


## A2 加的这一项能不能开（缺件不列）
static func extra_ready(flow: GameFlow, id: StringName) -> bool:
	if flow == null or not EXTRA.has(id):
		return false
	if EXTRA_GODS.has(id):
		return flow.faith_defs.has(id)
	return true     # 占星师、拾荒者：演练自带样图与牌，不读账号


static func extra_name(flow: GameFlow, id: StringName) -> String:
	if EXTRA_GODS.has(id):
		var def := flow.faith_defs.get(id, null) as FaithDef
		return Names.of(def) if def != null else String(id)
	return tx("n_" + String(id))


## A2 加的项只有演练（本档出征没接）；角色那两项再标角色演练
static func extra_tags(id: StringName) -> Array[String]:
	var out: Array[String] = []
	if not EXTRA_GODS.has(id):
		out.append(P07PantheonPlay.TAG_ROLE)
	out.append(P07PantheonPlay.TAG_PRACTICE)
	return out


## [param id] 属于哪一组（不认识 = 空）
static func group_of(id: StringName) -> StringName:
	for g in GROUPS:
		if (MEMBERS[g] as Array).has(id):
			return g
	return &""


## 一组此刻能演练的行（[method P07PantheonPlay.rows] 那一行再加 `group` 与 `choice`）。资格现读
static func rows(flow: GameFlow, group: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in all_rows(flow):
		var id := StringName(String(r["id"]))
		if group_of(id) != group:
			continue
		var row := r.duplicate()
		row["group"] = group
		row["choice"] = tx("choice") % tx("c_" + String(id))
		out.append(row)
	return out


## 有行的组（空组不给）
static func groups(flow: GameFlow) -> Array[StringName]:
	var out: Array[StringName] = []
	for g in GROUPS:
		if not rows(flow, g).is_empty():
			out.append(g)
	return out


## [param id] 失效后同组里最近的可用项：先往后找，再往前找；整组都没了 = 空。[param alive] = 此刻还在的项
static func nearest(id: StringName, alive: Array) -> StringName:
	var g := group_of(id)
	if g == &"":
		return &""
	var members: Array = MEMBERS[g]
	var at := members.find(id)
	if alive.has(id):
		return id
	for i in range(at + 1, members.size()):
		if alive.has(members[i]):
			return members[i]
	for i in range(at - 1, -1, -1):
		if alive.has(members[i]):
			return members[i]
	return &""
