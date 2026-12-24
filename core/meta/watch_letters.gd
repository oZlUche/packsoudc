## LETTER-01 守夜人的六封信（docs/plans/2026-12-24-letters-and-donkey.md 第一节）。
##
## 从第 [constant FROM] 次成功撤离起，每次出征结束按 [constant CHANCE] 掷一次，掷中来下一封；没回的那封还在就不掷。
## 每封两种回法，回了给一点小东西，回法只改下一封的头一句。进度记在 [member MetaState.letters]：
## {"came": 来过几封, "said": [每封选了哪种回法]}，没来过信是空的，存档里不写键
class_name WatchLetters
extends RefCounted

const FROM := 3
const CHANCE := 0.3

## 每封：正文；两种回法的字；各给什么（金币 / 道具 id 与件数 / 窗台上的花）；"after" = 上一封两种回法对应的头一句
const LETTERS: Array[Dictionary] = [
	{
		"text": {"zh": "你那边的灯，昨晚十一点还亮着。我这边规定要记：营地方向，有灯，正常。写完发现很久没写过『有灯』了。不用回。——三号岗",
			"en": "Your light was still on at eleven last night. Regulations say I log it: camp side, light on, all normal. Then I noticed I hadn't written \"light on\" in a long while. No need to reply. — Post Three"},
		"replies": [{"zh": "灯油不够，借我点。", "en": "Short on lamp oil. Lend me some."}, {"zh": "那是我。", "en": "That was me."}],
		"gifts": [{"item": &"ale", "n": 1}, {"funds": 10}],
	},
	{
		"after": [{"zh": "灯油我没有，酒倒是照登记寄了。", "en": "I have no lamp oil. The ale I sent as registered."},
			{"zh": "原来是你。那我以后写『有灯，是他』。", "en": "So it's you. From now on I'll write \"light on, it's them\"."}],
		"text": {"zh": "回信收到了，按规定登记为『敌情不明』。我们岗亭两个人，另一个叫老乔，只上白班，我只上夜班，四年没见过面。他给我留的字条都很客气。",
			"en": "Your reply arrived. By regulation it is filed under \"enemy activity, unclear\". There are two of us at this post. The other one is Old Joe. He only works days, I only work nights, and in four years we have never met. The notes he leaves me are very polite."},
		"replies": [{"zh": "老乔写了什么？", "en": "What does Old Joe write?"}, {"zh": "你没想过早起一回？", "en": "Ever thought of getting up early?"}],
		"gifts": [{"item": &"rope_coil", "n": 1}, {"funds": 15}],
	},
	{
		"after": [{"zh": "你问老乔写了什么，我抄一张给你。", "en": "You asked what Old Joe writes. I copied one out for you."},
			{"zh": "早起了一回。椅子是热的，人不在。", "en": "I got up early once. The chair was warm. Nobody in it."}],
		"text": {"zh": "老乔的字条说：『窗台上的花浇过了。』我们没有花。我去看了，窗台上有个空罐子，土是湿的。我也浇了一点。寄一把种子给你，不知道是什么。",
			"en": "Old Joe's note says: \"Watered the flowers on the windowsill.\" We have no flowers. I went to look. There is an empty jar on the sill, and the soil is wet. I watered it a little too. Here is a handful of seeds. I don't know what they are."},
		"replies": [{"zh": "种下了。", "en": "Planted them."}, {"zh": "先收着。", "en": "I'll keep them for now."}],
		"gifts": [{"item": &"wild_berry", "n": 2}, {"item": &"wild_berry", "n": 2}],
	},
	{
		"after": [{"zh": "种下就好。老乔留话说，别浇太勤。", "en": "Good that they're planted. Old Joe left word: don't overwater."},
			{"zh": "收着也行。老乔留话说，放干一点的地方。", "en": "Keeping them is fine. Old Joe left word: somewhere dry."}],
		"text": {"zh": "你那边昨晚没灯。我照规定写了『无灯』，写完坐了一会儿，又添了『可能睡了』。上面要是查，我就说墨水洒了。",
			"en": "No light on your side last night. I wrote \"no light\", as regulations require. Then I sat for a while and added \"probably asleep\". If they ever check, I'll say I spilled the ink."},
		"replies": [{"zh": "出门了，刚回来。", "en": "I was out. Just got back."}, {"zh": "睡了。", "en": "I was asleep."}],
		"gifts": [{"funds": 20}, {"item": &"ration", "n": 1}],
	},
	{
		"after": [{"zh": "回来就好。那天的『无灯』我划掉了。", "en": "Good that you're back. I crossed out that \"no light\"."},
			{"zh": "睡了就好。『可能』两个字我划掉了。", "en": "Good that you slept. I crossed out the \"probably\"."}],
		"text": {"zh": "上面来信，说三号岗四年前就撤了，问是谁一直在报平安。信上抄着编制：一人。我把它放在窗台上了。早上起来，底下添了一行老乔的字：『别理他们。』",
			"en": "A letter came from above. It says Post Three was withdrawn four years ago, and asks who has been reporting all normal. It copies out the roster: one person. I left it on the windowsill. In the morning there was a line under it in Old Joe's hand: \"Ignore them.\""},
		"replies": [{"zh": "老乔说得对。", "en": "Old Joe is right."}, {"zh": "你还好吗？", "en": "Are you all right?"}],
		"gifts": [{"funds": 25}, {"item": &"bandage", "n": 2}],
	},
	{
		"after": [{"zh": "话带到了。老乔没留字条，把地扫了。", "en": "I passed it on. Old Joe left no note, but he swept the floor."},
			{"zh": "我还好。纱布是多领的，登记过了。", "en": "I'm all right. The gauze was spare, and it's registered."}],
		"text": {"zh": "花开了，小的，白的。我今天没睡，坐到天亮等老乔来。门响了，我没回头，说了声早。随信寄去一盆。营地方向，有灯，正常。",
			"en": "The flowers opened. Small ones, white. I didn't sleep today. I sat until dawn, waiting for Old Joe. The door sounded. I didn't turn around. I said good morning. A pot of them comes with this letter. Camp side, light on, all normal."},
		"replies": [{"zh": "早。", "en": "Good morning."}, {"zh": "正常。", "en": "All normal."}],
		"gifts": [{"flower": true}, {"flower": true}],
	},
]


static func came(meta: MetaState) -> int:
	return clampi(int(meta.letters.get("came", 0)), 0, LETTERS.size()) if meta != null else 0


## 每封选了哪种回法（0 / 1），没回的不在里面
static func said(meta: MetaState) -> Array:
	return meta.letters.get("said", []) if meta != null else []


## 等着回的那封（0 起）；没有 -1
static func waiting(meta: MetaState) -> int:
	return came(meta) - 1 if came(meta) > said(meta).size() else -1


## 窗台上的花摆出来了没有
static func bloomed(meta: MetaState) -> bool:
	return said(meta).size() >= LETTERS.size()


## 一次出征结束（[method MetaState.absorb] 里调，一局只结算一次）。返回来没来信
static func after_run(meta: MetaState, run_id: String) -> bool:
	if meta == null or run_id == "" or not Pace.open(meta, "letters") or meta.extractions < FROM or waiting(meta) >= 0 or came(meta) >= LETTERS.size():
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("watch_letter:%s:%d" % [run_id, came(meta)])
	if rng.randf() >= CHANCE:
		return false
	meta.letters = {"came": came(meta) + 1, "said": said(meta).duplicate()}
	return true


## 回信：记下选了哪种、给东西。返回 {"funds", "def": 给的道具（没有 null）, "n": 件数, "flower"}；没有等着回的返回空
static func reply(meta: MetaState, items: ItemDatabase, pick: int) -> Dictionary:
	var at := waiting(meta)
	if at < 0 or pick < 0 or pick > 1 or items == null:
		return {}
	var gift: Dictionary = LETTERS[at]["gifts"][pick]
	var def := items.get_def(gift["item"]) if gift.has("item") else null
	if gift.has("item") and def == null:
		return {}
	meta.letters = {"came": came(meta), "said": said(meta) + [pick]}
	var out := {"funds": int(gift.get("funds", 0)), "def": def, "n": int(gift.get("n", 0)), "flower": gift.has("flower")}
	meta.funds += int(out["funds"])
	if def != null:
		var defs := []
		for i in int(out["n"]):
			defs.append(def)
		meta.grant_lossless(defs)
	else:
		meta.changed.emit()
	return out


## 第 [param at] 封写的字；第二封起头一句看上一封怎么回的，单独一段
static func text_of(meta: MetaState, at: int) -> String:
	var letter := LETTERS[at]
	var body := UiText.pick(letter["text"])
	if not letter.has("after") or said(meta).size() < at:
		return body
	return UiText.pick(letter["after"][int(said(meta)[at - 1])]) + "\n\n" + body


static func replies_of(at: int) -> PackedStringArray:
	return PackedStringArray([UiText.pick(LETTERS[at]["replies"][0]), UiText.pick(LETTERS[at]["replies"][1])])


## 读档：来过几封夹在范围里，回过的不会多过来过的
static func from_save(raw: Variant) -> Dictionary:
	if not raw is Dictionary or int((raw as Dictionary).get("came", 0)) <= 0:
		return {}
	var n := clampi(int(raw["came"]), 0, LETTERS.size())
	var picks := []
	for v in raw.get("said", []):
		if picks.size() < n:
			picks.append(clampi(int(v), 0, 1))
	return {"came": n, "said": picks}
