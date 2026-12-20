## MOD-632 副本：营地里休息 / 祷告的结果不存成品文字，存「消息键 + 当次参数」，显示时按当前语言重绘。
## 数值一律是使用那一刻记下的（回了几点、当时 x / y、得了几点经验），重绘不重新结算、不读现在的体力。
## 宿主（营地屏 _show_rest_note）的取舍照抄：回了体力或没得经验 = 体力那一行，否则 = 经验那一行。
## 纯数据：不碰宿主状态、不碰全局语言（按语言直接查 UiText.TEXT）。
class_name Mod632Result
extends RefCounted

const REST_KEY := "camp.rest_note"
const PRAY_KEY := "camp.pray_note"

## 结果 id → 记录（同一 id 只收一次）
var book: Dictionary = {}
## 收的顺序
var order: Array[String] = []
## 重复交来的 id（只记，不收）
var dup: Array[String] = []


## 一次使用的记录。[param got] = {"restored": 回了几点（实回，含扎营另回）, "xp": 经验}；
## [param cur] / [param mx] = 结算后那一刻的体力；[param asked] = 选项上写的回多少（-1 = 不知道 / 没写）
static func capture(id: String, node: int, got: Dictionary, cur: int, mx: int, asked: int = -1) -> Dictionary:
	var n := int(got.get("restored", 0))
	var xp := int(got.get("xp", 0))
	var rest := n > 0 or xp <= 0
	return {"id": id, "node": node, "kind": "rest" if rest else "pray", "key": REST_KEY if rest else PRAY_KEY,
		"args": [n, cur, mx] if rest else [xp], "restored": n, "xp": xp, "cur": cur, "max": mx, "asked": asked,
		"case": case_of(n, xp, cur, mx, asked)}


## 体力未满 / 截断 / 满值 / 祷告经验
static func case_of(n: int, xp: int, cur: int, mx: int, asked: int) -> String:
	if n <= 0 and xp > 0:
		return "pray"
	if n <= 0:
		return "full"
	if asked > n or (cur >= mx and asked < 0):
		return "clip"
	return "partial"


## 按语言查一句（不改 UiText.lang）；没有这种语言给中文，再没有给键
static func text_in(key: String, lang: String) -> String:
	var e: Variant = UiText.TEXT.get(key, null)
	if e is Dictionary:
		return String((e as Dictionary).get(lang, (e as Dictionary).get("zh", key)))
	return key


static func render(rec: Dictionary, lang: String) -> String:
	if rec.is_empty():
		return ""
	var a: Array = rec.get("args", [])
	return text_in(String(rec["key"]), lang) % a


## 收一条；同一 id 再交来只记重复、返回 false
func add(rec: Dictionary) -> bool:
	var id := String(rec.get("id", ""))
	if id == "" or book.has(id):
		dup.append(id)
		return false
	book[id] = rec.duplicate(true)
	order.append(id)
	return true


## 这个点最近一次的结果（没有空）
func last_at(node: int) -> Dictionary:
	for i in range(order.size() - 1, -1, -1):
		var r: Dictionary = book[order[i]]
		if int(r["node"]) == node:
			return r
	return {}


## 宿主那一行是哪种语言写的（"zh" / "en" / "" = 都对不上）
static func lang_of(host: String, rec: Dictionary) -> String:
	if host == "" or rec.is_empty():
		return ""
	for l in UiText.LANGS:
		if render(rec, l) == host:
			return l
	return ""


## 对照：宿主这一刻屏上那一行 vs 副本按当前语言重绘
static func compare(host: String, rec: Dictionary, lang: String) -> Dictionary:
	var mine := render(rec, lang)
	var hl := lang_of(host, rec)
	var verdict := "same"
	if rec.is_empty():
		verdict = "no_record" if host == "" else "host_only"
	elif host == "":
		verdict = "host_lost"
	elif hl != "" and hl != lang:
		verdict = "old_lang"
	elif host != mine:
		verdict = "drift"
	return {"host": host, "mine": mine, "host_lang": hl, "verdict": verdict}


## 一行说明
static func line(rec: Dictionary, lang: String) -> String:
	if rec.is_empty():
		return "—"
	if lang == "en":
		return "%s %s · %s → %s" % [String(rec["case"]), String(rec["id"]), String(rec["key"]), render(rec, "en")]
	return "%s %s · %s → %s" % [String(rec["case"]), String(rec["id"]), String(rec["key"]), render(rec, "zh")]
