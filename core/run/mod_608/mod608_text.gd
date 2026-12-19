## MOD-608 中英分段预览（独立副本里生成，不写正式译表）：宿主 ActionPreview.lines 按这一段（起点到首个停点）渲染，
## 后面接「停在第几步、为什么」「之后几步不计」「同一步也到线的」「可能」几行。语言临时切 UiText.lang，生成完还原。
## 原浮窗（整条路）同样在指定语言下渲染一份，作截断前的对照。
class_name Mod608Text
extends RefCounted

const S := {
	"stop": {"zh": "停在第 %d 步：%s", "en": "Stops at move %d: %s"},
	"end": {"zh": "走得到终点（%d 步）", "en": "Reaches the end (%d moves)"},
	"dropped": {"zh": "之后 %d 步不计入这一段", "en": "The %d moves after it are not counted"},
	"also": {"zh": "同一步也到线、不再生效：%s", "en": "Also reached on that move, no effect: %s"},
	"maybe": {"zh": "可能：%s", "en": "Maybe: %s"},
	"sep": {"zh": "，", "en": ", "},
	"vitality": {"zh": "体力耗尽", "en": "vitality runs out"},
	"countdown": {"zh": "倒计时归零", "en": "countdown hits zero"},
	"revisit_event": {"zh": "回到先回地图的点，事件再弹", "en": "the event you left reopens"},
	"shop": {"zh": "回到商店，店再开", "en": "the shop reopens"},
	"elite_chest": {"zh": "精英宝箱还没开", "en": "the elite chest is still closed"},
	"vitality_maybe": {"zh": "第 %d 步体力耗尽", "en": "vitality runs out at move %d"},
	"item_maybe": {"zh": "侵蚀随身道具", "en": "erodes a carried item"},
	"loss_maybe": {"zh": "毁掉一件道具", "en": "destroys an item"},
	"hunter": {"zh": "第 %d 步遇上猎手", "en": "a hunter at move %d"},
	"unseen": {"zh": "第 %d 步的点没去过，里面的事未知", "en": "move %d is a new site; what is there is unknown"},
}


static func s(key: String, lang: String) -> String:
	var row: Dictionary = S.get(key, {})
	return String(row.get(lang, row.get("zh", key)))


static func why_text(kind: String, lang: String) -> String:
	return s(kind, lang)


## 宿主文字（ActionPreview.lines）在 [param lang] 下渲染
static func host_lines(pre: Dictionary, lang: String) -> String:
	var keep := UiText.lang
	UiText.lang = lang
	var out := ActionPreview.lines(pre)
	UiText.lang = keep
	return out


## 截断后这一段的文字（[param q] = Mod608Stops.plan）
static func segment(q: Dictionary, lang: String) -> String:
	var path: Array = q["path"]
	if path.is_empty() or (q["seg_pre"] as Dictionary).is_empty():
		return ""
	var out: Array[String] = []
	var stop := int(q["stop"])
	var first := String(q["first"])
	if first == Mod608Stops.END:
		out.append(s("end", lang) % path.size())
	else:
		out.append(s("stop", lang) % [stop, why_text(first, lang)])
	var head := host_lines(q["seg_pre"], lang)
	if head != "":
		out.append(head)
	var also: Array = q["also"]
	if not also.is_empty():
		var names: Array[String] = []
		for a in also:
			names.append(why_text(String(a), lang))
		out.append(s("also", lang) % s("sep", lang).join(names))
	var dropped: Dictionary = q["dropped"]
	if int(dropped.get("steps", 0)) > 0:
		out.append(s("dropped", lang) % int(dropped["steps"]))
	var ms: Array[String] = []
	for m: Dictionary in Mod608Stops.maybes(q):
		var w := String(m["why"])
		if w == Mod608Stops.MAYBE_ITEM or w == Mod608Stops.MAYBE_LOSS:
			ms.append(s(w, lang))
		else:
			ms.append(s(w, lang) % int(m["k"]))
	if not ms.is_empty():
		out.append(s("maybe", lang) % s("sep", lang).join(ms))
	return "\n".join(out)
