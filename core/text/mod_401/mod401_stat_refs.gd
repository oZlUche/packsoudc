## MOD-401：属性表状态引用与可见行 —— 沿 [method StatTable.row_name]、[method StatTable.ref_name]、[method StatTable.refs_text]、
## [method StatTable.page_text] 逐项还原：每个引用是哪一类（正轴 / 负轴 / 术语 / 状态 / 认不出）、源头叫什么、表里最后显示成什么、落在页面哪一格。
## 「省略」= 源头查不到，表里扔掉（不上页）；「错误替换」= 表里给的名字和从源头独立查到的不一样。只读：不改状态表、术语表或翻译。
class_name Mod401StatRefs
extends RefCounted

## 引用的类
const AXIS_POS := "axis_pos"
const AXIS_NEG := "axis_neg"
const TERM := "term"
const BUFF := "buff"
const UNKNOWN := "unknown"
## 行名从哪来
const NAME_STAT := "stat"
const NAME_DTYPE := "dtype"
const NAME_OWN := "name"
## 页面的四列
const COLS := ["name", "desc", "good", "bad"]


## 一个引用：{ref, kind, key, found（源头有没有）, source（源头独立查到的名字，查不到 ""）, shown（StatTable.ref_name 给的）, omitted, wrong}
static func parse_ref(ref: String) -> Dictionary:
	var kind := UNKNOWN
	var key := ""
	var found := false
	var source := ""
	if ref.begins_with("+") or ref.begins_with("-"):
		kind = AXIS_POS if ref.begins_with("+") else AXIS_NEG
		key = ref.substr(1)
		found = StatAxes.has(StringName(key))
		if found:
			var info := StatAxes.info(StringName(key))
			var k := "pos" if kind == AXIS_POS else "neg"
			source = String(info.get(k + "_" + UiText.lang, info.get(k, ""))) if UiText.lang != "zh" else String(info.get(k, ""))
	elif ref.begins_with("term:"):
		kind = TERM
		key = ref.trim_prefix("term:")
		found = Glossary.TERMS.has(key)
		if found:
			var entry: Dictionary = Glossary.TERMS[key]
			source = String((entry[UiText.lang] as Dictionary).get("name", key)) if entry.get(UiText.lang) is Dictionary else key
	elif ref.begins_with("buff:"):
		kind = BUFF
		key = ref.trim_prefix("buff:")
		var path := ContentPaths.asset_file("buffs", key)
		var d: BuffDef = load(path) as BuffDef if key != "" and path != "" and ResourceLoader.exists(path) else null
		found = d != null
		source = Names.of(d) if found else ""
	var shown := StatTable.ref_name(ref)
	return {"ref": ref, "kind": kind, "key": key, "found": found, "source": source, "shown": shown,
		"omitted": shown == "", "wrong": shown != "" and shown != source}


## 一行：{index, name_from, name, refs: {good: [parse_ref…], bad: […]}, kept: {good: [名…], bad: […]}, omitted: [ref…], wrong: [ref…]}
static func row_view(row: Dictionary, index: int = -1) -> Dictionary:
	var from := NAME_STAT if row.has("stat") else (NAME_DTYPE if row.has("dtype") else NAME_OWN)
	var v := {"index": index, "name_from": from, "name": StatTable.row_name(row), "refs": {}, "kept": {}, "omitted": [], "wrong": []}
	for side in ["good", "bad"]:
		var parsed: Array = []
		var kept: Array = []
		for r in row.get(side, []):
			var p := parse_ref(String(r))
			parsed.append(p)
			if bool(p["omitted"]):
				(v["omitted"] as Array).append(String(r))
			else:
				kept.append(p["shown"])
			if bool(p["wrong"]):
				(v["wrong"] as Array).append(String(r))
		v["refs"][side] = parsed
		v["kept"][side] = kept
	return v


## 当前语言的分隔符
static func sep() -> String:
	return "、" if UiText.lang == "zh" else ", "


## 页面里的每一格（按出现次序，表头 4 格在前）
static func cells_of(page: String) -> Array[String]:
	var out: Array[String] = []
	var re := RegEx.new()
	re.compile("\\[cell[^\\]]*\\](.*?)\\[/cell\\]")
	for m in re.search_all(page):
		out.append(m.get_string(1))
	return out


## 整页走一遍：传带计数的回调，记录每次调用的参数与次序，和独立重建的期望次序对比；每行每列在页面里第几格、内容是什么。
## [param whole_fmt] / [param body_fmt]：回调怎么包一个名字（不传就用不带回调的页面）。返回
## {rows: [row_view + cells {name, desc, good, bad} + at {列: 格下标}], whole_calls, body_calls, want_whole, want_body, order_ok, cells_ok, sep_ok, cell_count}
static func walk(whole_fmt: Callable = Callable(), body_fmt: Callable = Callable()) -> Dictionary:
	var whole_calls: Array[String] = []
	var body_calls: Array[String] = []
	var whole := Callable()
	var body := Callable()
	if whole_fmt.is_valid():
		whole = func(n: String) -> String:
			whole_calls.append(n)
			return String(whole_fmt.call(n))
	if body_fmt.is_valid():
		body = func(n: String) -> String:
			body_calls.append(n)
			return String(body_fmt.call(n))
	var page := StatTable.page_text(whole, body)
	var cells := cells_of(page)
	var rows: Array = []
	var want_whole: Array[String] = []
	var want_body: Array[String] = []
	var cells_ok := cells.size() == 4 * (StatTable.ROWS.size() + 1)
	var sep_ok := true
	for i in StatTable.ROWS.size():
		var row: Dictionary = StatTable.ROWS[i]
		var v := row_view(row, i)
		var desc := UiText.pick(row["text"], "")
		want_whole.append(v["name"])
		want_whole.append_array(v["kept"]["good"])
		want_whole.append_array(v["kept"]["bad"])
		want_body.append(desc)
		var wrap_name := func(n: String) -> String: return String(whole_fmt.call(n)) if whole_fmt.is_valid() else n
		var expect := {"name": wrap_name.call(v["name"]), "desc": String(body_fmt.call(desc)) if body_fmt.is_valid() else desc,
			"good": sep().join((v["kept"]["good"] as Array).map(wrap_name)), "bad": sep().join((v["kept"]["bad"] as Array).map(wrap_name))}
		var at := {}
		var got := {}
		for c in 4:
			var idx := 4 * (i + 1) + c
			at[COLS[c]] = idx
			got[COLS[c]] = cells[idx] if idx < cells.size() else ""
			var e := String(expect[COLS[c]])
			if (e if e != "" else "—") != got[COLS[c]]:
				cells_ok = false
		for side in ["good", "bad"]:
			if (v["kept"][side] as Array).size() > 1 and not String(got[side]).contains(sep()):
				sep_ok = false
		v["cells"] = got
		v["at"] = at
		rows.append(v)
	if not whole_fmt.is_valid():
		want_whole = []
	if not body_fmt.is_valid():
		want_body = []
	return {"rows": rows, "whole_calls": whole_calls, "body_calls": body_calls, "want_whole": want_whole, "want_body": want_body,
		"order_ok": whole_calls == want_whole and body_calls == want_body, "cells_ok": cells_ok, "sep_ok": sep_ok, "cell_count": cells.size(), "page": page}


## 全表里「同名不同引用」：显示名 → [ref…]（只列两个以上的）
static func same_name(rows: Array) -> Dictionary:
	var by := {}
	for v in rows:
		for side in ["good", "bad"]:
			for p in v["refs"][side]:
				if bool(p["omitted"]):
					continue
				var n := String(p["shown"])
				if not by.has(n):
					by[n] = []
				if not (by[n] as Array).has(p["ref"]):
					(by[n] as Array).append(p["ref"])
	for n in by.keys():
		if (by[n] as Array).size() < 2:
			by.erase(n)
	return by


## 用指定语言走一遍（走完把语言换回来）
static func walk_in(lang: String, whole_fmt: Callable = Callable(), body_fmt: Callable = Callable()) -> Dictionary:
	var keep := UiText.lang
	UiText.lang = lang
	var r := walk(whole_fmt, body_fmt)
	UiText.lang = keep
	return r
