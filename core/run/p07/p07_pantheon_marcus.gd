class_name P07PantheonMarcus
extends RefCounted
## P07-L1-23 万神院分组目录里的马库斯两项（docs/collaboration/推进/发布/P07-L1-23.md）。
##
## 角色组（[constant P07PantheonGroups.ROLES]）在原四项后面并列两项，各有固定 ID，都标「仅演练」：
## - [constant GUARD]「马库斯 · 多一面盾能多挡多少」：开 L2-19 的协防演练窗，从「一面一面加圆盾」那条路线开始；
## - [constant HONOR]「马库斯 · 军功牌放哪一格」：开 L2-20 的换位演练窗，从「空包：挪进皮革包中心」开始（A2 接上）。
## 讲的是马库斯自带的规则：放在无信角色组只为好找，改信以后照样有。
## 只读：两项的演练各自用自己的装备副本 / 样例棋盘，互不相通（先试军功牌再开协防，协防仍从第一面盾开始），不读写账号、出征配置、物品、军功、偏好或任何存档。
## 能不能列每次打开目录都现读（马库斯在不在），不看信仰、不看文件在不在。

const GUARD := &"marcus_guard"
const HONOR := &"marcus_honor"
## 目录里的顺序（接在角色组原四项后面）
const IDS: Array[StringName] = [GUARD, HONOR]
## 已经接上演练窗的项；没接上的不列（不留点不了的按钮）
const WIRED: Array[StringName] = [GUARD, HONOR]
## 马库斯的角色 ID
const CHAR := &"marcus"
## 各演练窗从哪条路线 / 哪个样本开（卡面指定）
const AT := {GUARD: "add_up", HONOR: "into_bag"}

const TEXT := {
	"n_marcus_guard": {"zh": "马库斯 · 多一面盾能多挡多少", "en": "Marcus · how much more one more shield blocks"},
	"n_marcus_honor": {"zh": "马库斯 · 军功牌放哪一格", "en": "Marcus · which cell the phalera goes in"},
	"m_marcus_guard": {"zh": "【协防】马库斯自带，改信后也在：同一背包里的盾合起来格挡", "en": "[Guard] is Marcus's own and stays after a change of faith: the shields in one bag block together"},
	"m_marcus_honor": {"zh": "军功牌换个位置，背包能放的格子跟着变", "en": "Move the phalera and the cells the bag can hold change with it"},
	"c_marcus_guard": {"zh": "再放一面盾，还是把格子留给别的", "en": "one more shield, or keep the cells for something else"},
	"c_marcus_honor": {"zh": "军功牌放在哪一格", "en": "which cell the phalera goes in"},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func has_text(key: String) -> bool:
	return TEXT.has(key)


## 这一项此刻能不能列：已接上、马库斯在
static func ready(flow: GameFlow, id: StringName) -> bool:
	return flow != null and WIRED.has(id) and character(flow) != null


## 目录行（同 [method P07PantheonPlay.rows] 的格式）：`{id, name, line, tags}`，按 [constant IDS]；不能列的不给
static func rows(flow: GameFlow) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in IDS:
		if ready(flow, id):
			out.append({"id": id, "name": tx("n_" + String(id)), "line": tx("m_" + String(id)),
				"tags": [P07PantheonPlay.TAG_ROLE, P07PantheonPlay.TAG_PRACTICE] as Array[String]})
	return out


static func character(flow: GameFlow) -> CharacterDef:
	if flow == null:
		return null
	for c in flow.characters:
		if c != null and c.id == CHAR:
			return c
	return null
