class_name P07PantheonTrials
extends RefCounted
## P07-T07 万神院分组目录里的「想试什么？」（docs/collaboration/推进/发布/P07-T07.md）：
## 按问题找演练，同一张选单里连续试大地（双盾试摆）与狩猎（一战里让护甲和恢复都下降），离开后回到目录原处。
## 这里只管各项的固定 ID、能不能开（每次现读）与双语；开窗在 ui/game/p07_pantheon_trials_entries.gd。
## 只读：不改信仰、出征偏好、奖励、发现与正式资格；每次「去试试」都开一份免费副本。

## 两项的固定 ID（大地沿用 T06 的 ID）
const EARTH := "earth.share_guard"
const HUNT := "hunt.split_marks"
## P07-T17：再加四项（日神、蛮神、自然、技巧），各用原题的窗与判定
const SUN := "sun.carry"
const BRUTE := "brute.delay"
const NATURE := "nature.graft"
const SKILL := "skill.yield"
const IDS: Array[String] = [EARTH, HUNT, SUN, BRUTE, NATURE, SKILL]
## 新四项：宿主里要有的神（[member GameFlow.faith_defs]）与模块（原题窗口脚本）；缺哪样只藏那一项
const NEEDS := {
	SUN: [&"sun", "res://ui/game/p07_trial_sun_window.gd"],
	BRUTE: [&"brute", "res://ui/game/p07_trial_brute_window.gd"],
	NATURE: [&"nature", "res://ui/game/p07_trial_nature_window.gd"],
	SKILL: [&"skill", "res://ui/game/p07_trial_skill_window.gd"],
}
## 目录里「想试什么？」那一格的名字
const KEY_NAME := "Trials"

const TEXT := {
	"key": {"zh": "想试什么？", "en": "What to try?"},
	"hunt_title": {"zh": "一战里让护甲和恢复都下降", "en": "Bring down both armor and recovery in one fight"},
	"hunt_t1": {"zh": "对手带着护甲，每秒还会恢复", "en": "The foe wears armor and recovers every second"},
	"hunt_t2": {"zh": "拆解分两档：第一档拆你选的那一项", "en": "Dismantle comes in two stages: stage one takes apart what you choose"},
	"hunt_t3": {"zh": "可以试用规则「分标」：第二档改拆另一项", "en": "You may try the rule \"Split the Mark\": stage two takes apart another one"},
	"hunt_about": {"zh": "选好两个目标打一场，原样和你的选择并排看。", "en": "Pick two targets and fight: the original and your choice side by side."},
	"sun_title": {"zh": "让指定件的夜击伤害提高", "en": "Make the chosen weapon's night hit stronger"},
	"sun_t1": {"zh": "白昼的增量可以留到夜里", "en": "The day's gain can be carried into the night"},
	"sun_t2": {"zh": "入夜前结束就没有夜击", "en": "A fight that ends before nightfall has no night hit"},
	"sun_about": {"zh": "选一件武器和战斗时长，原样和你的选择并排看。", "en": "Pick a weapon and how long the fight goes: the original and your choice side by side."},
	"brute_title": {"zh": "让晚一击吃到压怒", "en": "Let a later hit catch the pent-up rage"},
	"brute_t1": {"zh": "压怒的层数会随时间消退", "en": "The rage stacks fade over time"},
	"brute_t2": {"zh": "战斗太早结束就没有晚的那一击", "en": "End the fight too early and there is no later hit"},
	"brute_about": {"zh": "调出手先后和战斗时长，看晚一击吃到几层。", "en": "Change the order of strikes and how long the fight goes, and see how many stacks the later hit gets."},
	"nature_title": {"zh": "留下新生，并让对手收到枯萎", "en": "Keep some Growth and give the foe Wither"},
	"nature_t1": {"zh": "新生可以留一部分、转一部分", "en": "Part of the Growth can stay, part can be passed on"},
	"nature_t2": {"zh": "对手免疫时，看实际收到多少", "en": "When the foe is immune, check what it really gets"},
	"nature_about": {"zh": "定好留几层、转几层，原样和你的选择并排看。", "en": "Decide how many stacks stay and how many pass: the original and your choice side by side."},
	"skill_title": {"zh": "让缺耐的一件接上连击", "en": "Let the item short of stamina join the combo"},
	"skill_t1": {"zh": "先手可以让出耐力", "en": "The first strike can give way its stamina"},
	"skill_t2": {"zh": "后手要实付够耐力才接得上", "en": "The second strike must really pay enough stamina to follow"},
	"skill_about": {"zh": "调先后与让出，看后手能不能接上。", "en": "Change the order and what gives way, and see whether the second strike follows."},
	"earth_tag": {"zh": "大地 · 双盾试摆", "en": "Earth · two-shield trial"},
	"back_picker": {"zh": "返回目标选单", "en": "Back to the goals"},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


## 这一项此刻能不能开（选单列出时、按「去试试」时、试摆回来时各问一次）；候选开关关了 = 两项都不能开
static func ready(flow: GameFlow, id: String) -> bool:
	if flow == null or flow.settings == null or not flow.settings.earth_trial:
		return false
	match id:
		EARTH:
			return flow.items != null and P07EarthDemo.available(flow.items)
		HUNT:
			return P07PantheonPlay.ready(flow, P07PantheonPlay.HUNT)     # 同目录里狩猎那一行：狩猎神的定义在
	if NEEDS.has(id):
		var need: Array = NEEDS[id]
		return flow.faith_defs.has(need[0]) and ResourceLoader.exists(String(need[1]))
	return false


## 此刻能开的项（按 [constant IDS]）
static func ready_ids(flow: GameFlow) -> Array[String]:
	var out: Array[String] = []
	for id in IDS:
		if ready(flow, id):
			out.append(id)
	return out


## 目录给不给「想试什么？」：候选开关开着、至少一项能开（初次全空就不给）
static func open(flow: GameFlow) -> bool:
	return not ready_ids(flow).is_empty()
