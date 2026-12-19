## MOD-413：通用效果牌悬浮说明的词源与缓存。独立按五处来源（机制、固定术语、状态、标签、别的牌面）归集候选，
## 每个名字记下全部来源、按先到先得该归谁、被挡下的原因（名字太短、说明为空、撞固定术语——其中提示关着的单列、已被前面的来源占了），
## 再与 CardTerms.known / found_in / dict 对照目标 id。缓存只在副本上查：同帧重查是否同一份、改返回值会不会残留、换语言 / 换模块是否重算。
## 与 MOD-407 的链接包裹分开，不看 mark。
class_name Mod413Terms
extends RefCounted

const K := preload("res://core/run/mod_413/mod413_keys.gd")


static func _fixed(name: String) -> Dictionary:
	var key := Glossary.term_key(name)
	return {"hit": key != "", "tip": Glossary.term_tip(key) if key != "" else false}


## 候选全表：[{source, name, id, empty, short}]，按来源先后
static func candidates(level: LevelModule = null) -> Array:
	var out: Array = []
	for id in CardTerms.MECHANICS:
		out.append({"source": "mechanic", "name": CardTerms.mechanic_name(String(id)), "id": CardTerms.MECH_PREFIX + String(id),
			"empty": CardTerms.mechanic_text(String(id)) == "", "short": false})
	var buffs := ContentLibrary.buffs()
	var bids: Array = buffs.keys()
	bids.sort()
	for bid in bids:
		var b: BuffDef = buffs[bid]
		var n := Names.of(b)
		out.append({"source": "buff", "name": n, "id": "buff:" + String(bid), "empty": Glossary.buff_body(b).strip_edges() == "", "short": n.length() < 2})
	var tags := Glossary.tag_terms(TagRegistry.ids())
	for tname in tags:
		out.append({"source": "tag", "name": String(tname), "id": String(tags[tname]["id"]), "empty": false, "short": false})
	if level != null:
		for cid in level.rules().card_ids():
			if level.rules().god_of(cid) == &"" or String(level.rules().card(cid).get("upgrade_of", "")) != "":
				continue
			var cdef := level.card_def(cid)
			var n := Names.of(cdef) if cdef != null else ""
			out.append({"source": "card", "name": n, "id": CardTerms.CARD_PREFIX + String(cid), "empty": level.card_text(cid) == "", "short": n.length() < 2})
	return out


## 归集：名字 → {winner id, sources, blocked: [{id, why}]}
static func resolve(level: LevelModule = null) -> Dictionary:
	var table := {}
	for c in candidates(level):
		var n: String = c["name"]
		var row: Dictionary = table.get(n, {"winner": "", "sources": [], "blocked": []})
		(row["sources"] as Array).append(c["source"])
		var why := ""
		if c["empty"]:
			why = "empty_text"
		elif c["short"]:
			why = "short_name"
		elif row["winner"] != "":
			why = "taken"
		elif c["source"] != "mechanic" and _fixed(n)["hit"]:
			why = "fixed_term" if _fixed(n)["tip"] else "fixed_term_tip_off"
		if why == "":
			row["winner"] = c["id"]
		else:
			(row["blocked"] as Array).append({"id": c["id"], "why": why})
		table[n] = row
	return table


## 对照 known：期望（有 winner 的名字 → id）与实际
static func compare(level: LevelModule = null) -> Dictionary:
	var want := {}
	var table := resolve(level)
	for n in table:
		if table[n]["winner"] != "":
			want[n] = table[n]["winner"]
	var got := {}
	var known := CardTerms.known(level)
	for n in known:
		got[n] = String(known[n]["id"])
	var conflicts: Array = []
	var tip_off: Array = []
	var mech_over_fixed: Array = []
	for n in table:
		if (table[n]["sources"] as Array).size() > 1:
			conflicts.append([n, table[n]["winner"], table[n]["blocked"]])
		for bl in table[n]["blocked"]:
			if bl["why"] == "fixed_term_tip_off":
				tip_off.append([n, bl["id"]])
		if String(table[n]["winner"]).begins_with(CardTerms.MECH_PREFIX) and _fixed(n)["hit"]:
			mech_over_fixed.append(n)
	return {"same": want == got, "missing": want.keys().filter(func(k: String) -> bool: return not got.has(k)),
		"extra": got.keys().filter(func(k: String) -> bool: return not want.has(k)), "count": got.size(),
		"conflicts": conflicts, "tip_off": tip_off, "mech_over_fixed": mech_over_fixed}


## 缓存：同帧重查是否同一份；在返回值上改一个键，下一次同帧查到没有（查完删掉恢复）
static func cache_probe(level: LevelModule = null) -> Dictionary:
	var a := CardTerms.known(level)
	var b := CardTerms.known(level)
	var probe := "q_probe_word"
	a[probe] = {"id": "q_probe", "text": "x"}
	var leaked := CardTerms.known(level).has(probe)
	a.erase(probe)
	var after := CardTerms.known(level).has(probe)
	return {"same_object": is_same(a, b), "leaked": leaked, "restored": not after}


static func detail(level: LevelModule = null, cfg: Variant = {}) -> Dictionary:
	var sw := K.resolve(cfg)
	if not sw["on"]:
		return sw
	var out := compare(level)
	out["on"] = true
	out["why"] = sw["why"]
	return out
