## MOD-396：物品邻接说明的受益者和生效条件。只读 [AdjacencyText] 与 [AdjacencyProfile]：
## 定义这一侧独立列出受益者、条件（命中其一 / 全部带上）、受益格数、每条效果的数值与符号；说明那一侧取中英两种文字，
## 逐条核主语、数量措辞、数值与符号、行序。点亮几格得几份（实际次数）单独按 [Compiler] 的规则算，不混进说明。
class_name Mod396Adj
extends RefCounted

const K := preload("res://core/run/mod_396/mod396_keys.gd")
const LANGS := ["zh", "en"]


## 一条修饰该显示的数（独立于说明算）：乘算写原值，百分比属性 ×100，其余原值
static func expected_number(m: StatModifier) -> float:
	if m.is_mult():
		return m.amount
	if BattleStats.PERCENT_DISPLAY.has(m.stat):
		return m.amount * 100.0
	return m.amount


## 一段文字里最后一个数（带符号）
static func last_number(text: String) -> Variant:
	var found := TextTemplate.cached_regex("[+\\-]?\\d+(?:\\.\\d+)?").search_all(text)
	if found.is_empty():
		return null
	return float(found[found.size() - 1].get_string(0))


## 定义这一侧：三段各自的受益者、条件、格数与效果
static func facts(adj: AdjacencyProfile) -> Dictionary:
	if adj == null:
		return {}
	return {
		"grant": {"present": adj.has_grant(), "who": "neighbour", "cells": adj.grant_cells.size(), "any": Array(adj.grant_filter), "all": Array(adj.grant_filter_all),
			"mods": adj.grant_mods.size(), "rules": adj.grant_rules.size(), "copies": "one_per_lit_neighbour"},
		"receive": {"present": adj.has_receive(), "who": "self", "cells": adj.receive_cells.size(), "any": Array(adj.receive_filter), "all": [],
			"mods": adj.receive_mods.size(), "rules": adj.receive_rules.size(), "copies": "one_per_lit_cell",
			"cells_without_effect": not adj.receive_cells.is_empty() and not adj.has_receive()},
		"feed": {"present": adj.has_feed(), "who": "host", "any": Array(adj.feed_filter), "all": [], "mods": adj.feed_mods.size(), "rules": adj.feed_rules.size(),
			"copies": "one_per_host"},
	}


## 实际份数（不看说明）：点亮 [param lit] 个格时本段给出几份修饰、挂几条规则
static func actual(adj: AdjacencyProfile, part: String, lit: int) -> Dictionary:
	var f: Dictionary = facts(adj).get(part, {})
	if f.is_empty() or not f["present"] or lit <= 0:
		return {"mod_copies": 0, "rule_copies": 0, "holders": 0}
	match part:
		"grant":     # 每个点亮的邻居各得一份
			return {"mod_copies": f["mods"] * lit, "rule_copies": f["rules"] * lit, "holders": lit}
		"receive":     # 自己得 lit 份
			return {"mod_copies": f["mods"] * lit, "rule_copies": f["rules"] * lit, "holders": 1}
		_:     # 供给：一颗晶石只给一把
			return {"mod_copies": f["mods"], "rule_copies": f["rules"], "holders": 1}


static func _with_lang(lang: String, fn: Callable) -> Variant:
	var keep := UiText.lang
	UiText.lang = lang
	var out: Variant = fn.call()
	UiText.lang = keep
	return out


static func _mods_of(adj: AdjacencyProfile, part: String) -> Array:
	match part:
		"grant":
			return adj.grant_mods
		"receive":
			return adj.receive_mods
	return adj.feed_mods


## 一段的说明（某种语言）与逐项核对
static func check_part(adj: AdjacencyProfile, part: String, lang: String) -> Dictionary:
	var f: Dictionary = facts(adj).get(part, {})
	var text: String = _with_lang(lang, func() -> String:
		return AdjacencyText.grant(adj) if part == "grant" else (AdjacencyText.receive(adj) if part == "receive" else AdjacencyText.feed(adj)))
	var out := {"part": part, "lang": lang, "text": text, "present": f.get("present", false), "issues": []}
	var issues: Array = out["issues"]
	if not f.get("present", false):
		if text != "":
			issues.append("text_without_effect")
		return out
	if text == "":
		issues.append("effect_without_text")
		return out
	# 主语：受益写「挨着 / 每挨着」，供给写「装进」，增益以条件开头
	var head := text.split("\n")[0]
	var cond: String = _with_lang(lang, func() -> String: return AdjacencyText.condition(f["any"], f["all"]) if not (part == "feed" and (f["any"] as Array).is_empty()) else UiText.t("tip.adj_host"))
	out["condition"] = cond
	if not head.contains(cond):
		issues.append("condition_missing")
	var per_word: bool = _with_lang(lang, func() -> bool: return head.begins_with(UiText.t("tip.adj_per_next").split("%s")[0]))
	out["per_word"] = per_word
	if part == "receive" and per_word != (int(f["cells"]) > 1):
		issues.append("quantity_word")
	# 每条修饰：文字在、行序按定义、数与符号
	var at := -1
	var nums: Array = []
	for m in _mods_of(adj, part):
		var frag: String = _with_lang(lang, func() -> String: return Glossary.mod_text(m as StatModifier, true))
		var pos := text.find(frag, at + 1)
		if pos < 0:
			issues.append("mod_missing:" + frag)
			continue
		if pos <= at:
			issues.append("mod_order:" + frag)
		at = pos
		var shown: Variant = last_number(frag)
		var want := expected_number(m as StatModifier)
		var row := {"frag": frag, "want": want, "shown": shown, "sign_ok": shown != null and signf(float(shown)) == signf(want),
			"exact": shown != null and is_equal_approx(float(shown), want)}
		nums.append(row)
		if not row["sign_ok"]:
			issues.append("sign:" + frag)
	out["numbers"] = nums
	if part == "feed":     # 供给：一行抬头，下面每条效果一行
		var lines := text.split("\n")
		out["lines"] = lines.size()
		if lines.size() != 1 + int(f["mods"]) + int(f["rules"]):
			issues.append("feed_lines")
	return out


static func check(adj: AdjacencyProfile) -> Array:
	var out: Array = []
	for lang in LANGS:
		for part in ["grant", "receive", "feed"]:
			out.append(check_part(adj, part, lang))
	return out


static func detail(adj: AdjacencyProfile, cfg: Variant = {}) -> Dictionary:
	var sw := K.resolve(cfg)
	if not sw["on"]:
		return sw
	return {"on": true, "why": sw["why"], "facts": facts(adj), "parts": check(adj),
		"actual": {"grant_2": actual(adj, "grant", 2), "receive_2": actual(adj, "receive", 2), "feed_1": actual(adj, "feed", 1)}}
