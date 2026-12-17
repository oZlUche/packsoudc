class_name P07PantheonTrials
extends RefCounted
## P07-T07 万神院分组目录里的「想试什么？」（docs/collaboration/推进/发布/P07-T07.md）：
## 按问题找演练，同一张选单里连续试大地（双盾试摆）与狩猎（一战里让护甲和恢复都下降），离开后回到目录原处。
## 这里只管两项的固定 ID、能不能开（每次现读）与双语；开窗在 ui/game/p07_pantheon_trials_entries.gd。
## 只读：不改信仰、出征偏好、奖励、发现与正式资格；每次「去试试」都开一份免费副本。

## 两项的固定 ID（大地沿用 T06 的 ID）
const EARTH := "earth.share_guard"
const HUNT := "hunt.split_marks"
const IDS: Array[String] = [EARTH, HUNT]
## 目录里「想试什么？」那一格的名字
const KEY_NAME := "Trials"

const TEXT := {
	"key": {"zh": "想试什么？", "en": "What to try?"},
	"hunt_title": {"zh": "一战里让护甲和恢复都下降", "en": "Bring down both armor and recovery in one fight"},
	"hunt_t1": {"zh": "对手带着护甲，每秒还会恢复", "en": "The foe wears armor and recovers every second"},
	"hunt_t2": {"zh": "拆解分两档：第一档拆你选的那一项", "en": "Dismantle comes in two stages: stage one takes apart what you choose"},
	"hunt_t3": {"zh": "可以试用规则「分标」：第二档改拆另一项", "en": "You may try the rule \"Split the Mark\": stage two takes apart another one"},
	"hunt_about": {"zh": "打开免费狩猎试题：先选两个目标，点「打一场对照」看原样和你的选择并排。返回或退出键回到这里；标题栏的关闭键结束整次试摆。",
		"en": "Opens the free hunt trial: choose two targets and press \"Fight\" to see the original and your choice side by side. Back or Esc comes back here; the title-bar close ends the whole trial."},
	"earth_tag": {"zh": "大地 · 双盾试摆", "en": "Earth · two-shield trial"},
	"back_picker": {"zh": "返回目标选单", "en": "Back to the goals"},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


## 这一项此刻能不能开（选单列出时、按「去试试」时各问一次）
static func ready(flow: GameFlow, id: String) -> bool:
	if flow == null:
		return false
	match id:
		EARTH:
			return flow.items != null and P07EarthDemo.available(flow.items)
		HUNT:
			return P07PantheonPlay.ready(flow, P07PantheonPlay.HUNT)     # 同目录里狩猎那一行：狩猎神的定义在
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
	return flow != null and flow.settings != null and flow.settings.earth_trial and not ready_ids(flow).is_empty()
