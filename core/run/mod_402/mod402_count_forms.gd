## MOD-402：通用提示的单复数选键与语言回退。对照 [method UiText.count] / [method UiText.key_for] / [method UiText.tn] / [method UiText.pick]：
## 从既有带计数的提示抽样，独立按「n == 1 且有 `<键>_one`」选键、按「当前语言 → 中文 → 原键」取值，数格式占位；
## 只有一个整数占位的模板实填，其余只核参数个数。切语言只在子进程里做（[code]tools/mod_402_probe.gd[/code]），本进程不改 [member UiText.lang]、
## 不改共享表、不碰用户设置。
class_name Mod402CountForms
extends RefCounted

const PROBE := "res://tools/mod_402_probe.gd"
const MARK := "MOD402:"
const NS := [0, 1, 2, -1]
## 代码里按数取键的基键（tn / key_for / count 的调用处）
const BASES := ["ledger.items", "ledger.items_safe", "records.ledger", "altar.offer_line", "altar.preview", "enemy.summary", "log.offered", "map.row_items",
	"meta.sell_skip_fav", "node.stash", "repair.dropped", "repair.refunded", "repair.rehomed", "repair.replaced", "safe.title_count", "setup.ground_count",
	"tip.battle_data", "tip.cycle_slots", "tip.cycle_slots_ammo", "unit.item", "unit.page", "records.col_steps"]
## 自造小表（只给 pick，不进共享表）：齐全 / 缺英文 / 缺中文 / 英文空串 / 中文空串 / 两种都缺 / 不是表 / null
const SYNTH := [["齐全", {"zh": "中", "en": "E"}], ["缺英文", {"zh": "中"}], ["缺中文", {"en": "E"}], ["英文空串", {"zh": "中", "en": ""}],
	["中文空串", {"zh": "", "en": "E"}], ["两种都缺", {}], ["不是表", "plain"], ["空", null]]


## 格式占位：按出现顺序的类型字母（%% 不算；% 后面跟的不是 s c d o x X f v 的当字面百分号，那类模板走 {名字} 填值）
static func specs(tpl: String) -> Array:
	var out: Array = []
	var i := 0
	while i < tpl.length():
		if tpl[i] != "%":
			i += 1
			continue
		if i + 1 < tpl.length() and tpl[i + 1] == "%":
			i += 2
			continue
		var j := i + 1
		while j < tpl.length() and "+-0123456789.*".contains(tpl[j]):
			j += 1
		if j < tpl.length() and "scdoxXfv".contains(tpl[j]):
			out.append(tpl[j])
			i = j + 1
		else:
			i += 1
	return out


## 具名占位 {名字}（按出现顺序，去重）
static func named(tpl: String) -> Array:
	var out: Array = []
	var i := tpl.find("{")
	while i >= 0:
		var j := tpl.find("}", i)
		if j < 0:
			break
		var name := tpl.substr(i + 1, j - i - 1)
		if name != "" and not name.contains(" ") and not out.has(name):
			out.append(name)
		i = tpl.find("{", j)
	return out


## 只有一个整数占位：能用 `% n` 实填
static func numeric_one(tpl: String) -> bool:
	return specs(tpl) == ["d"]


## 独立选键（读给定的表）
static func own_key_for(table: Dictionary, key: String, n: int) -> String:
	return key + "_one" if n == 1 and table.has(key + "_one") else key


## 独立回退：当前语言 → 中文 → fallback；不是表的原样，null 给 fallback
static func own_pick(entry: Variant, lang: String, fallback: String = "") -> String:
	if entry is Dictionary:
		var d: Dictionary = entry
		if d.has(lang):
			return String(d[lang])
		return String(d.get("zh", fallback))
	return String(entry) if entry != null else fallback


## 本进程里的期望值（只读 UiText.TEXT）：{key, n, lang, picked, template, specs, numeric, filled}
static func expect(key: String, n: int, lang: String) -> Dictionary:
	var picked := own_key_for(UiText.TEXT, key, n)
	var tpl := own_pick(UiText.TEXT.get(picked, null), lang, picked)
	var sp := specs(tpl)
	return {"key": key, "n": n, "lang": lang, "picked": picked, "template": tpl, "specs": sp, "numeric": sp == ["d"],
		"filled": (tpl % n) if sp == ["d"] else ""}


## 子进程里跑（tools/mod_402_probe.gd 调）：按顺序切语言，每轮取全部样本与自造表；返回 {start, rounds: [{lang, rows, synth}], end}
static func probe(langs: Array) -> Dictionary:
	var out := {"start": UiText.lang, "rounds": []}
	for lang in langs:
		UiText.lang = lang
		var rows: Array = []
		for key in BASES:
			for n in NS:
				var tpl := UiText.tn(key, n)
				var row := {"key": key, "n": n, "picked": UiText.key_for(key, n), "template": tpl, "count": ""}
				if numeric_one(tpl):
					row.count = UiText.count(n, key)
				rows.append(row)
		var synth: Array = []
		for s in SYNTH:
			synth.append(UiText.pick(s[1], "<缺>"))
		(out.rounds as Array).append({"lang": lang, "rows": rows, "synth": synth})
	out["end"] = UiText.lang
	return out


## 起一个子进程跑 [method probe]，取回结果（十六进制包着 UTF-8，不受管道编码影响）。本进程语言不动
static func run_isolated(langs: Array) -> Dictionary:
	var out: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", PROBE, "--", ",".join(langs)], out, true)
	for chunk in out:
		for line in String(chunk).split("\n"):
			if line.begins_with(MARK):
				var data: Variant = JSON.parse_string(line.substr(MARK.length()).hex_decode().get_string_from_utf8())
				if data is Dictionary:
					(data as Dictionary)["code"] = code
					return data
	return {"code": code, "rounds": [], "error": "no output"}


## 一轮的结果与本进程期望逐行比：返回不一致的行
static func diff_round(round_: Dictionary) -> Array:
	var bad: Array = []
	var lang := String(round_.lang)
	for row in round_.rows:
		var want := expect(String(row.key), int(row.n), lang)
		if row.picked != want.picked or row.template != want.template or String(row.count) != String(want.filled):
			bad.append([row, want])
	for i in SYNTH.size():
		var w := own_pick(SYNTH[i][1], lang, "<缺>")
		if String(round_.synth[i]) != w:
			bad.append([SYNTH[i][0], round_.synth[i], w])
	return bad


## 共享表体检（只读）：没有基键的 _one、缺英文 / 缺中文、空串、不是表、单复数或中英占位不一致
static func audit(table: Dictionary) -> Dictionary:
	var out := {"orphan_one": [], "missing_en": [], "missing_zh": [], "empty": [], "not_dict": [], "spec_lang": [], "spec_one": []}
	for k in table:
		var key := String(k)
		var e: Variant = table[k]
		if not (e is Dictionary):
			(out.not_dict as Array).append(key)
			continue
		var d: Dictionary = e
		if not d.has("en"):
			(out.missing_en as Array).append(key)
		if not d.has("zh"):
			(out.missing_zh as Array).append(key)
		for l in d:
			if String(d[l]) == "":
				(out.empty as Array).append("%s.%s" % [key, l])
		if d.has("zh") and d.has("en"):
			var nz := named(String(d.zh))
			var ne := named(String(d.en))
			nz.sort()
			ne.sort()
			if specs(String(d.zh)) != specs(String(d.en)) or nz != ne:
				(out.spec_lang as Array).append(key)
		if key.ends_with("_one"):
			var base := key.substr(0, key.length() - 4)
			if not table.has(base):
				(out.orphan_one as Array).append(key)
			else:
				for l in ["zh", "en"]:
					var a := own_pick(table[base], l)
					var b := own_pick(d, l)
					if specs(a) != specs(b):
						(out.spec_one as Array).append("%s.%s" % [key, l])
	for k in out:
		(out[k] as Array).sort()
	return out
