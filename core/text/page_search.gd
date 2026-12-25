## 百科的搜索：先找原样写着的，一页都没有时才放宽 —— 去掉「怎么」「在哪」这类问话、同音字、拼音、错一两个字。
##
## 放宽时只比标题和别名，不比正文：正文里有没解锁的内容，也容易碰巧像。
class_name PageSearch
extends RefCounted

## 读音 → 字（[code]tools/pinyin_table.py[/code] 生成；放在 core 下，字集检查不扫它）
const PINYIN := "res://core/text/pinyin.json"
## 放宽以后最多列几页
const LOOSE_MOST := 12
## 问话里去掉的字，长的在前
const ASKING := ["有什么用", "是什么意思", "在什么地方", "是干什么的", "什么时候", "为什么", "是什么", "在哪里", "怎么样", "怎么办", "怎么用", "什么是",
	"怎么", "怎样", "如何", "哪里", "在哪", "干嘛", "能不能", "可不可以", "可以", "为何", "请问", "吗", "呢", "了", "？", "?", "！", "，", "。"]
const ASKING_EN := ["what is", "what are", "what does", "how to", "how do i", "how does", "how do", "where is", "where are", "where do i", "why does", "why is", "can i", "the", "a", "an"]
## 分不清的声母、韵母当一样的
const BLUR := [["zh", "z"], ["ch", "c"], ["sh", "s"], ["ng", "n"]]

## 字 → 读音（已经过 [constant BLUR]）
static var _sounds: Dictionary = {}


## [param pages]：`[{id, names: [标题们], aliases: [别名们], text: func() -> String}]`，按目录顺序。返回页 id，最像的在前
static func find(query: String, pages: Array) -> Array[String]:
	var q := _clean(query)
	if q == "":
		return [] as Array[String]
	var hits := _exact(q, pages)
	if not hits.is_empty():
		return hits
	var asked := _unask(q)
	if asked != q and asked != "":
		hits = _exact(asked, pages)
	return hits if not hits.is_empty() else _loose(asked if asked != "" else q, pages)


static func _clean(s: String) -> String:
	return s.to_lower().replace("　", " ").strip_edges()


#region 原样
## 标题里有 → 别名里有 → 正文里有；空格隔开的几个词要都有
static func _exact(q: String, pages: Array) -> Array[String]:
	var words := q.split(" ", false)
	var tiers := [[], [], [], []]
	for p: Dictionary in pages:
		var text := String((p["text"] as Callable).call()).to_lower()
		if _any_has(p["names"], q):
			tiers[0].append(p["id"])
		elif _any_has(p["aliases"], q):
			tiers[1].append(p["id"])
		elif text.contains(q):
			tiers[2].append(p["id"])
		elif words.size() > 1:
			var named := false
			var all := true
			for w in words:
				var in_name := _any_has(p["names"], w) or _any_has(p["aliases"], w)
				named = named or in_name
				all = all and (in_name or text.contains(w))
			if all:
				tiers[2 if named else 3].append(p["id"])
	var out: Array[String] = []
	for tier: Array in tiers:
		out.append_array(tier)
	return out


static func _any_has(names: Array, q: String) -> bool:
	return names.any(func(n: String) -> bool: return n.to_lower().contains(q))
#endregion


#region 放宽
static func _unask(q: String) -> String:
	var out := q
	for w: String in ASKING:
		out = out.replace(w, " ")
	var kept: Array[String] = []
	out = " %s " % " ".join(out.split(" ", false))
	for w: String in ASKING_EN:
		out = out.replace(" %s " % w, " ")
	for w in out.split(" ", false):
		kept.append(w)
	return " ".join(kept)


static func _loose(query: String, pages: Array) -> Array[String]:
	var q := query.replace(" ", "")
	var latin := not _has_hanzi(q)
	var scored: Array = []
	for i in pages.size():
		var best := 0.0
		for n: String in (pages[i]["names"] as Array) + (pages[i]["aliases"] as Array):
			best = maxf(best, _latin_like(query, n.to_lower()) if latin else _like(q, n.to_lower().replace(" ", "")))
		if best > 0.0:
			scored.append([best, i])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	var out: Array[String] = []
	for row: Array in scored.slice(0, LOOSE_MOST):
		out.append(pages[row[1]]["id"])
	return out


## 有多像，0 = 不像。两个字的词只认同音，不认错字：错一个就剩一半了
static func _like(q: String, n: String) -> float:
	if n.length() >= 2 and _has_hanzi(n) and q.contains(n):
		return 1.0 + n.length() * 0.01     # 一句话里提到了它；名字越长越准
	if q.length() >= 2 and _sounds_in(q, n):
		return 0.9
	if q.length() >= 3 and _near(q, n):
		return 0.8
	if n.length() >= 4 and q.length() >= 4:
		var same := 0
		for i in n.length() - 1:
			same += int(q.contains(n.substr(i, 2)))
		if float(same) / float(n.length() - 1) >= 0.6:
			return 0.7
	return 0.0


## 字母：拼音全拼、首字母，或者英文词拼错一两个字母
static func _latin_like(q: String, n: String) -> float:
	var joined := q.replace(" ", "")
	if joined.length() < 2:
		return 0.0
	if _has_hanzi(n):
		if joined.length() >= 4 and _spelled(blur(joined), n, false):
			return 0.9
		return 0.8 if _spelled(joined, n, true) else 0.0
	var words := n.split(" ", false)
	for w in q.split(" ", false):
		var slack := 0 if w.length() < 4 else (1 if w.length() < 7 else 2)
		var ok := false
		for m in words:
			ok = ok or absi(m.length() - w.length()) <= slack and distance(w, m) <= slack
		if not ok:
			return 0.0
	return 0.85


## 拼音拼得出 [param n] 里连着的一段
static func _spelled(q: String, n: String, initials: bool) -> bool:
	for from in n.length():
		if _spell(q, n, from, initials):
			return true
	return false


static func _spell(q: String, n: String, at: int, initials: bool) -> bool:
	if q == "":
		return true
	if at >= n.length():
		return false
	for s: String in _sound(n[at]):
		var bit := s.left(1) if initials else s
		if q.begins_with(bit) and _spell(q.substr(bit.length()), n, at + 1, initials):
			return true
		if not initials and s.begins_with(q):     # 最后一个字只打了一半
			return true
	return false


## [param n] 里有没有一段和 [param q] 逐字同音
static func _sounds_in(q: String, n: String) -> bool:
	for from in n.length() - q.length() + 1:
		var ok := true
		for i in q.length():
			if not _same_sound(q[i], n[from + i]):
				ok = false
				break
		if ok:
			return true
	return false


static func _same_sound(a: String, b: String) -> bool:
	return a == b or _sound(a).any(func(s: String) -> bool: return _sound(b).has(s))


## 错、漏、多一个字
static func _near(q: String, n: String) -> bool:
	for size in [q.length(), q.length() - 1, q.length() + 1]:
		if size < 2:
			continue
		for from in maxi(n.length() - size + 1, 0):
			if distance(q, n.substr(from, size)) <= 1:
				return true
	return false


## 编辑距离
static func distance(a: String, b: String) -> int:
	var row: Array[int] = []
	for j in b.length() + 1:
		row.append(j)
	for i in a.length():
		var corner := row[0]
		row[0] = i + 1
		for j in b.length():
			var up := row[j + 1]
			row[j + 1] = mini(mini(up, row[j]) + 1, corner + int(a[i] != b[j]))
			corner = up
	return row[-1]


static func _has_hanzi(s: String) -> bool:
	for i in s.length():
		if s.unicode_at(i) >= 0x4E00 and s.unicode_at(i) <= 0x9FFF:
			return true
	return false


static func _sound(ch: String) -> Array:
	if _sounds.is_empty():
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(PINYIN))
		for s: String in (raw as Dictionary if raw is Dictionary else {}):
			var spelled := blur(s)
			for c: String in String(raw[s]):
				if not _sounds.has(c):
					_sounds[c] = []
				if not _sounds[c].has(spelled):
					_sounds[c].append(spelled)
	return _sounds.get(ch, [])


static func blur(s: String) -> String:
	var out := s
	for pair: Array in BLUR:
		out = out.replace(pair[0], pair[1])
	return out
#endregion
