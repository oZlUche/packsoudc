## CAMP-TIDY-01：营地「后勤」的各页分在三处；每处上回看的是哪一页、哪些页的红点看过了（[member MetaState.camp_pages]）。
## 新加的营地页写进 [constant PLACES] 的三处之一，左列不再加键
class_name CampPages
extends RefCounted

const TRADE := "trade"
const CRAFT := "craft"
const HALL := "hall"
const PLACES := {
	TRADE: ["market", "vault", "gallery", "stall", "fair"],
	CRAFT: ["smithy", "alchemy", "nursery", "canteen"],
	HALL: ["bench", "puzzles", "pantheon"],
}
const FIRST := "market"


static func place_of(page: String) -> String:
	for place: String in PLACES:
		if page in PLACES[place]:
			return place
	return ""


static func pages() -> Array[String]:
	var out: Array[String] = []
	for place: String in PLACES:
		out.append_array(PLACES[place])
	return out


## 上回停在哪一页
static func last(meta: MetaState) -> String:
	return String(meta.camp_pages.get("at", FIRST))


## 这一处上回看的那页；没看过、现在不列了 = 列着的头一页。一页都没列 = 空串
static func last_in(meta: MetaState, place: String, listed: Array) -> String:
	var was := String((meta.camp_pages.get("last", {}) as Dictionary).get(place, ""))
	if was in listed:
		return was
	return String(listed[0]) if not listed.is_empty() else ""


## 翻到了 [param page]：记下来，红点看过了（[param due] = 现在有几样等着；[param open] = 开放了没有）
static func look(meta: MetaState, page: String, due: int, open: bool) -> void:
	meta.camp_pages["at"] = page
	_part(meta, "last")[place_of(page)] = page
	if open:
		_part(meta, "seen")[page] = due


## 头一回记红点：这时已经开着的页都算看过，老存档不会一下全红
static func begin(meta: MetaState, open_pages: Array) -> void:
	if meta.camp_pages.has("seen"):
		return
	for page: String in open_pages:
		_part(meta, "seen")[page] = 0
	_part(meta, "seen")


## 这一页的红点写几：看过以后又多出来的；头一次开放、还没看过 = 至少 1
static func dot(meta: MetaState, page: String, due: int, open: bool) -> int:
	if not open:
		return 0
	var seen := _part(meta, "seen")
	if not seen.has(page):
		return maxi(1, due)
	seen[page] = mini(int(seen[page]), due)     # 领走了几样，下回再多出来照样提醒
	return due - int(seen[page])


static func _part(meta: MetaState, key: String) -> Dictionary:
	if not meta.camp_pages.has(key):
		meta.camp_pages[key] = {}
	return meta.camp_pages[key]


static func from_save(d: Variant) -> Dictionary:
	var out := {}
	if not d is Dictionary:
		return out
	var known := pages()
	for key: String in d:
		if key == "at" and String(d[key]) in known:
			out[key] = String(d[key])
		elif key == "last" and d[key] is Dictionary:
			out[key] = {}
			for place: String in d[key]:
				if place_of(String(d[key][place])) == place:
					out[key][place] = String(d[key][place])
		elif key == "seen" and d[key] is Dictionary:
			out[key] = {}
			for page: String in d[key]:
				if page in known:
					out[key][page] = maxi(0, int(d[key][page]))
	return out
