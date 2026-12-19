## MOD-386：按键配置读写与重复键归一 —— 沿 [method GameSettings.read_bindings]、[method GameSettings.keycode_of]、
## [method GameSettings.from_dict]、[method GameSettings.save_to] 逐项还原：每个动作留没留、每个键的原值 → 键码 → 去向（留下 / 重复 / 0 / 非正数 / 认不出的名字 / 类型不收），
## 再写进**调用方给的临时路径**读回两轮对照。只读引擎的键名表（[method OS.get_keycode_string]），不碰默认设置路径，也不碰 InputMap。
## 「解析成功」= 读进了键表；「引擎认得」= 不带修饰位、没有越界位、键名能来回换回同一个码（不等于这台机器的键盘上真有这个键）。
class_name Mod386BindingCheck
extends RefCounted

## 一个键的去向
const KEPT := "kept"
const DUP := "dup"                  # 同一动作里前面已有同一个码（首项保留）
const ZERO := "zero"                # 数字 0 / 小于 1 的小数截成 0
const NONPOSITIVE := "nonpositive"  # 负数
const UNKNOWN_NAME := "unknown_name"  # 字符串认不出（含纯数字字符串）
const BAD_TYPE := "bad_type"        # 布尔、空、数组、字典……
## 一个动作的去向
const ACTION_KEPT := "kept"
const EMPTY_NAME := "empty_name"
const NOT_ARRAY := "not_array"
const NO_KEYS := "no_keys"          # 数组空，或一个都没留下

## 键码可用的位：键本身 + 修饰键（[enum Key] 的 KEY_CODE_MASK、[enum KeyModifierMask] 的 KEY_MODIFIER_MASK）
const CODE_MASK := 0x7FFFFF
const MOD_MASK := 0x7E000000


## 一个原值的来龙去脉：{raw, type, code, fate, cast（数字被截断了）, engine: ok|modifier|out_of_range|nameless}
static func key_of(v: Variant) -> Dictionary:
	var code := GameSettings.keycode_of(v)
	var fate := KEPT
	if not (v is int or v is float or v is String):
		fate = BAD_TYPE
	elif v is String and code == 0:
		fate = UNKNOWN_NAME
	elif code < 0:
		fate = NONPOSITIVE
	elif code == 0:
		fate = ZERO
	return {"raw": v, "type": type_string(typeof(v)), "code": code, "fate": fate, "cast": v is float and float(v) != float(code),
		"engine": engine_of(code) if code > 0 else ""}


## 引擎认不认这个码：越界位 / 带修饰位（能存，但盖到 InputEventKey.keycode 上不会按一个键触发）/ 没名字 / ok
static func engine_of(code: int) -> String:
	if code & ~(CODE_MASK | MOD_MASK) != 0:
		return "out_of_range"
	if code & MOD_MASK != 0:
		return "modifier"
	var name := OS.get_keycode_string(code as Key)
	if name == "" or int(OS.find_keycode_from_string(name)) != code:
		return "nameless"
	return "ok"


## 照 read_bindings 的规则重走一遍：{actions: [{action, fate, keys: [key_of + first（首次出现的下标）]}], out: 重建的键表, reuse: {码: [动作…]}}
static func trace(raw: Variant) -> Dictionary:
	var rows: Array = []
	var out := {}
	if not (raw is Dictionary):
		return {"actions": rows, "out": out, "reuse": {}, "not_dict": true}
	for action in raw:
		var keys: Variant = (raw as Dictionary)[action]
		var row := {"action": String(action), "raw_type": type_string(typeof(keys)), "fate": ACTION_KEPT, "keys": []}
		rows.append(row)
		if String(action) == "":
			row["fate"] = EMPTY_NAME
			continue
		if not (keys is Array):
			row["fate"] = NOT_ARRAY
			continue
		var codes: Array[int] = []
		for k in keys:
			var e := key_of(k)
			if e["fate"] == KEPT:
				if codes.has(int(e["code"])):
					e["fate"] = DUP
					e["first"] = codes.find(int(e["code"]))
				else:
					e["first"] = codes.size()
					codes.append(int(e["code"]))
			(row["keys"] as Array).append(e)
		if codes.is_empty():
			row["fate"] = NO_KEYS
		else:
			out[String(action)] = codes
	var reuse := {}
	for a in out:
		for c in out[a]:
			if not reuse.has(c):
				reuse[c] = []
			(reuse[c] as Array).append(a)
	for c in reuse.keys():
		if (reuse[c] as Array).size() < 2:
			reuse.erase(c)
	return {"actions": rows, "out": out, "reuse": reuse, "not_dict": false}


## 键表比较（键码按 int 比，不管 JSON 读回来是不是 float）
static func same(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for k in a:
		if not b.has(k) or (a[k] as Array).size() != (b[k] as Array).size():
			return false
		for i in (a[k] as Array).size():
			if int(a[k][i]) != int(b[k][i]):
				return false
	return true


## 读写两轮：文件里的原样 → from_dict（第 0 轮，内存）→ save_to(path) → load_from（第 1 轮）→ 再存再读（第 2 轮）。
## [param path] 必须是调用方给的临时路径（拒绝默认路径）。返回 {r0, r1, r2, text1, text2, stable, file_same, matches_trace}
static func roundtrip(raw: Variant, path: String) -> Dictionary:
	if path == GameSettings.DEFAULT_PATH or path == "":
		return {"error": "不写默认路径"}
	var file_text := JSON.stringify({"version": GameSettings.SAVE_VERSION, "key_bindings": raw})
	var parsed: Variant = JSON.parse_string(file_text)
	var s0 := GameSettings.from_dict(parsed if parsed is Dictionary else {})
	var r0 := s0.key_bindings.duplicate(true)
	if s0.save_to(path) != OK:
		return {"error": "写不进 " + path}
	var text1 := FileAccess.get_file_as_string(path)
	var s1 := GameSettings.load_from(path)
	if s1.save_to(path) != OK:
		return {"error": "写不进 " + path}
	var text2 := FileAccess.get_file_as_string(path)
	var s2 := GameSettings.load_from(path)
	var t := trace(parsed.get("key_bindings") if parsed is Dictionary else null)
	return {"r0": r0, "r1": s1.key_bindings, "r2": s2.key_bindings, "text1": text1, "text2": text2,
		"stable": same(r0, s1.key_bindings) and same(s1.key_bindings, s2.key_bindings), "file_same": text1 == text2,
		"matches_trace": same(t["out"], r0), "direct": GameSettings.read_bindings(raw), "trace": t}
