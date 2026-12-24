## SIGN-01 牌子上和牌子旁边的字：木片、旁边写的几行、地图上的记号（角色说的话在 [SignLines]）
class_name RoadSignText
extends RefCounted

const TILES := {
	RoadSigns.CARE: {"zh": "小心", "en": "Careful"},
	RoadSigns.ONWARD: {"zh": "往前走", "en": "Keep going"},
	RoadSigns.FOOD: {"zh": "有吃的", "en": "Food here"},
	RoadSigns.DOUBT: {"zh": "别信他", "en": "Don't trust him"},
	RoadSigns.REST: {"zh": "歇一会儿", "en": "Rest a while"},
	RoadSigns.ME: {"zh": "我来过", "en": "I was here"},
	RoadSigns.THANKS: {"zh": "谢谢", "en": "Thanks"},
}
## 立着的时候有什么用（立牌子的窗里写）
const USES := {
	RoadSigns.CARE: {"zh": "看得见牌子周围 1 步的点是什么", "en": "Shows what is within 1 step of the sign"},
	RoadSigns.ONWARD: {"zh": "从这里出发的头一步不花行动钟", "en": "The first step from here costs no time"},
	RoadSigns.FOOD: {"zh": "走到这里回 %d 点体力", "en": "Restores %d Vitality on arrival"},
	RoadSigns.DOUBT: {"zh": "这一局头一家店，每样东西旁边写着收购价", "en": "The first shop this run shows its buying price on every item"},
	RoadSigns.REST: {"zh": "能把这一局留在别处地上的东西都搬到脚下，一次", "en": "Once, brings everything you left on the ground this run to your feet"},
	RoadSigns.ME: {"zh": "写着是谁，哪一天", "en": "Says who, and on what day"},
	RoadSigns.THANKS: {"zh": "下次有人在旁边回一句", "en": "Next time, someone writes back"},
}


static func tile(id: String) -> String:
	return UiText.pick(TILES[id])


static func use(id: String) -> String:
	var text := UiText.pick(USES[id])
	return text % RoadSigns.FOOD_VITALITY if id == RoadSigns.FOOD else text


## 从左到右念一遍
static func sentence(row: Dictionary) -> String:
	return " · ".join((row["tiles"] as Array).map(func(t: Array) -> String: return tile(String(t[0]))))


## 地图上那几个点的记号：{点号: 牌子上的话}
static func tags(run: RunState) -> Dictionary:
	var out := {}
	for u: Dictionary in RoadSigns.standing(run):
		out[int(u["node"])] = UiText.t("sign.tag") % sentence(u)
	return out


## 站到牌子跟前时，板下面写的几行
static func notes(row: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var used: Array = row["used"]
	for t: Array in row["tiles"]:
		match String(t[0]):
			RoadSigns.ME:
				out.append(UiText.t("sign.by") % [who(String(row["char"])), row["day"]])
			RoadSigns.THANKS:
				if SignLines.REPLIES.has(row["reply"]):
					out.append(UiText.t("sign.reply") % [who(String(row["reply"])), UiText.pick(SignLines.REPLIES[row["reply"]])])
	for id: String in row.get("now", []):
		match id:
			RoadSigns.FOOD:
				out.append(UiText.t("sign.ate") % RoadSigns.FOOD_VITALITY)
			RoadSigns.CARE:
				out.append(UiText.t("sign.shown"))
	if not used.has(RoadSigns.ONWARD) and has(row, RoadSigns.ONWARD):
		out.append(use(RoadSigns.ONWARD))
	if not used.has(RoadSigns.DOUBT) and has(row, RoadSigns.DOUBT):
		out.append(use(RoadSigns.DOUBT))
	return out


static func has(row: Dictionary, id: String) -> bool:
	return (row["tiles"] as Array).any(func(t: Array) -> bool: return t[0] == id)


static func who(id: String) -> String:
	var path := "res://data/characters/%s.tres" % id
	var c := load(path) as CharacterDef if id != "" and ResourceLoader.exists(path) else null
	return Names.of(c) if c != null else UiText.t("sign.someone")


## 营地里那两句：[[谁, 说什么], [谁, 说什么]]；没写过的一对 = 空
static func talk(pair: String) -> Array:
	var out: Array = []
	if SignLines.TALKS.has(pair):
		var two := pair.split("+")
		for i in 2:
			out.append([who(two[i]), UiText.pick(SignLines.TALKS[pair][i])])
	return out
