## MOD-400：物品实例名称和耐久、附魔前缀。沿定义（Names.of）、实例（Names.of_item）、铸牌三种入口，
## 独立拼出每一段：生长前缀、耐久阶段前缀（按剩余次数与分档独立算）、附魔前缀（实例自己的盖过定义预置的）、底名（语言回落）。
## 只读：状态只在实例副本上改；核读回后 UID 与名字、同定义另一实例不串、定义不被写回。
class_name Mod400Names
extends RefCounted

const K := preload("res://core/run/mod_400/mod400_keys.gd")


## 耐久阶段前缀（独立算）：没耐久空；剩 0 写碎；否则 (剩 − 1) ÷ 分档，超出取最后一档；指定语言有专表用专表
static func wear_part(inst: ItemInstance, lang: String) -> Dictionary:
	var w: WearProfile = inst.def.wear
	if w == null:
		return {"stage": -1, "text": "", "charges": -1}
	var left := int(inst.state.get(WearProfile.CHARGES_KEY, w.max_charges))
	var l := lang if lang != "" else UiText.lang
	if left <= 0:
		var b := String(w.broken_prefixes.get(l, ""))
		return {"stage": 0, "text": b if b != "" else w.broken_prefix, "charges": left}
	var table: Array = w.prefixes
	var other: Variant = w.prefixes_by_lang.get(l, null)
	if other is Array and not (other as Array).is_empty():
		table = other
	if table.is_empty():
		return {"stage": -1, "text": "", "charges": left}
	var idx := mini(int(floor(float(left - 1) / float(maxi(1, w.charge_band)))), table.size() - 1)
	return {"stage": idx + 1, "text": String(table[idx]), "charges": left}


## 附魔来源：实例自己的（own）盖过定义预置的（preset）；都没有 none
static func enchant_source(inst: ItemInstance) -> Dictionary:
	var own: Variant = inst.state.get(Forge.KEY, null)
	if own is Dictionary and not (own as Dictionary).is_empty():
		return {"from": "own", "ench": own}
	if inst.def.enchant != null:
		return {"from": "preset", "ench": inst.def.enchant.to_dict()}
	return {"from": "none", "ench": {}}


## 底名（独立的语言回落）：指定语言有非空译名用译名，否则原文
static func base_part(def: ItemDef, lang: String) -> String:
	var l := lang if lang != "" else UiText.lang
	var v := String(def.display_names.get(l, ""))
	return v if v != "" else def.display_name


## 一件的各段与拼好的名字，对照宿主 Names.of_item
static func row_for(inst: ItemInstance, lang: String = "") -> Dictionary:
	if inst == null or inst.def == null:
		return {"uid": inst.uid if inst != null else -1, "def": "", "name": Names.of_item(inst, lang), "want": "", "same": Names.of_item(inst, lang) == ""}
	var base := base_part(inst.def, lang)
	var src := enchant_source(inst)
	var ench := Forge.prefix(src["ench"], lang) if src["from"] != "none" else ""
	var token := inst.def.is_token()
	var wear := wear_part(inst, lang) if not token else {"stage": -1, "text": "", "charges": -1}
	var growth := GrowthProfile.prefix_of(inst, lang) if inst.def.growth != null and not token else ""
	var want := (base + (" · " + ench if ench != "" else "")) if token else growth + String(wear["text"]) + ench + base
	var name := Names.of_item(inst, lang)
	return {"uid": inst.uid, "def": String(inst.def.id), "token": token, "base": base, "growth": growth, "wear": wear["text"], "stage": wear["stage"],
		"charges": wear["charges"], "enchant_from": src["from"], "enchant": ench, "want": want, "name": name, "same": name == want,
		"def_name": Names.of(inst.def, lang)}


## 读回：to_dict → JSON → from_dict，核 UID 与名字
static func roundtrip(inst: ItemInstance, db: ItemDatabase, lang: String = "") -> Dictionary:
	var before := row_for(inst, lang)
	var parsed: Variant = JSON.parse_string(JSON.stringify(inst.to_dict()))
	var back := ItemInstance.from_dict(parsed as Dictionary, db) if parsed is Dictionary else null
	var after := row_for(back, lang) if back != null else {}
	return {"before": before, "after": after, "uid_same": back != null and back.uid == inst.uid, "name_same": back != null and after["name"] == before["name"],
		"state_shared": back != null and is_same(back.state, inst.state)}


## 定义的指纹：名字、预置附魔、耐久前缀（核没有被写回）
static func def_print(def: ItemDef) -> String:
	if def == null:
		return ""
	return str([def.display_name, def.display_names, def.enchant.to_dict() if def.enchant != null else {},
		[def.wear.prefixes, def.wear.prefixes_by_lang, def.wear.broken_prefix, def.wear.max_charges] if def.wear != null else []])


## 同定义两件：改 [param a]（副本）的状态，核 [param b] 的名字和定义都不变
static func isolation(a: ItemInstance, b: ItemInstance, change: Dictionary, lang: String = "") -> Dictionary:
	var b_before: String = row_for(b, lang)["name"]
	var d_before := def_print(a.def)
	var keep := a.state.duplicate(true)
	for k in change:
		a.state[k] = change[k]
	var a_name := row_for(a, lang)
	var out := {"a": a_name, "b_same": row_for(b, lang)["name"] == b_before, "def_same": def_print(a.def) == d_before}
	a.state = keep     # 恢复
	return out


static func detail(inst: ItemInstance, lang: String = "", cfg: Variant = {}) -> Dictionary:
	var sw := K.resolve(cfg)
	if not sw["on"]:
		return sw
	var r := row_for(inst, lang)
	r["on"] = true
	r["why"] = sw["why"]
	return r
