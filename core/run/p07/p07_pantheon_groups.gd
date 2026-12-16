class_name P07PantheonGroups
extends RefCounted
## P07-L1-13 万神院「免费演练」分组（docs/collaboration/推进/发布/P07-L1-13.md）。
##
## 在 L1-06 五项目录（[P07PantheonPlay]）之上只做分组与导航：神明一组（大地、狩猎、日神）、无信角色一组（安德烈乌斯的两种演练）。
## 每一行仍是原来那一项（同一 ID、同一演练窗、同一状态标签），多写一句「要做的选择」。
## 目录只读：不写账号、出征配置、物品、奖励、发现或偏好；偏好仍在万神院原来那一行。资格每次打开都重新读。

const GODS := &"gods"
const ROLES := &"roles"
## 组的顺序
const GROUPS: Array[StringName] = [GODS, ROLES]
## 每一组里的项（按 [constant P07PantheonPlay.IDS] 的顺序）
const MEMBERS := {
	GODS: [P07PantheonPlay.EARTH, P07PantheonPlay.HUNT, P07PantheonPlay.SUN],
	ROLES: [P07PantheonPlay.FAITHLESS, P07PantheonPlay.OPENER],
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
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


## [param id] 属于哪一组（不认识 = 空）
static func group_of(id: StringName) -> StringName:
	for g in GROUPS:
		if (MEMBERS[g] as Array).has(id):
			return g
	return &""


## 一组此刻能演练的行（[method P07PantheonPlay.rows] 那一行再加 `group` 与 `choice`）。资格现读
static func rows(flow: GameFlow, group: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in P07PantheonPlay.rows(flow):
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
