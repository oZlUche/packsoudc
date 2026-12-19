## MOD-405：赐福模板择取与派生物品字段。独立列出一件物品命中这位神的哪几条模板（指定物品 / 兜底、同级几条），
## 再逐字段独立算赐福版该有的值（id、中英名、标签、稀有度、价格、食材特性、本体引用、赐福效果），与 Blessings.rule_for / derive 对照。
## 反复派生两份，在副本上分开「共享引用」（改一份另一份也变，但原件和模板不变）与「真正改到原件」（原件或模板被改）。
## 只读：不掉落、不合成、不写正式库；副本上改过的都恢复。
class_name Mod405Derive
extends RefCounted

const K := preload("res://core/run/mod_405/mod405_keys.gd")


## 择取：命中的模板逐条列出（下标、指定物品还是兜底），独立算该选哪条
static func pick(faith: FaithDef, def: ItemDef) -> Dictionary:
	var hits: Array = []
	if faith != null and def != null:
		for i in faith.blessings.size():
			var b := faith.blessings[i] as Blessing
			if b != null and b.matches(def):
				hits.append({"at": i, "kind": "items" if not b.items.is_empty() else "fallback"})
	var eligible := Blessings.eligible(def)
	var want := -1
	if eligible and faith != null:
		for h in hits:
			if h["kind"] == "items":
				want = h["at"]
				break
		if want < 0 and not hits.is_empty():
			want = hits[0]["at"]
	var got := Blessings.rule_for(faith, def)
	var got_at := faith.blessings.find(got) if got != null else -1
	var items_n := hits.filter(func(h: Dictionary) -> bool: return h["kind"] == "items").size()
	return {"eligible": eligible, "hits": hits, "want": want, "got": got_at, "same": want == got_at,
		"both": items_n > 0 and items_n < hits.size(), "tie_items": items_n > 1, "tie_fallback": hits.size() - items_n > 1}


## 字段：独立算该有的值，与 derive 的结果逐项对照（来源写明）
static func fields(faith: FaithDef, def: ItemDef, rule: Blessing) -> Dictionary:
	var out := Blessings.derive(faith, def, rule)
	var ingredient := def.tags.has(Canteen.TAG)
	var want_tags: Array = Array(def.tags)
	for tag in [faith.tag()] + Array(rule.add_tags):
		if not want_tags.has(tag):
			want_tags.append(tag)
	var en_base := String(def.display_names.get("en", ""))
	var has_en := def.display_names.has("en")
	var en_want: Variant = null
	if has_en:
		en_want = rule.name_prefix_en + en_base
	var value_want := def.value
	var value_src := "base_zero_kept"
	if def.value > 0:
		value_want = roundi(float(def.value) * rule.value_mult)
		value_src = "value_x_mult"
	if ingredient:
		value_want = maxi(1, roundi(float(ItemValue.of(def)) * rule.value_mult))
		value_src = "ingredient_default_x_mult" if def.value <= 0 else "ingredient_value_x_mult"
	var trait_want := {}
	if ingredient:
		for k in def.eat_trait:
			trait_want[k] = float(def.eat_trait[k]) * Canteen.BLESSED_MULT
	else:
		trait_want = def.eat_trait
	var rows := {
		"id": [StringName("%s_%s" % [def.id, faith.id]), out.id, "base_id + faith_id"],
		"name": [rule.name_prefix + def.display_name, out.display_name, "prefix + base"],
		"name_en": [en_want, out.display_names.get("en", null), "prefix_en + base_en" if has_en else "missing_en"],
		"tags": [want_tags, Array(out.tags), "base + faith + add_tags, no dup"],
		"rarity": [clampi(def.rarity + rule.rarity_up, 0, 5), out.rarity, "capped" if def.rarity + rule.rarity_up > 5 else "base + up"],
		"value": [value_want, out.value, value_src],
		"eat_trait": [trait_want, out.eat_trait, "x BLESSED_MULT" if ingredient else "copied"],
		"blessed_of": [def.id, out.blessed_of, "base id"],
		"bonuses": [rule.faith_bonuses.size(), out.faith_bonuses.size(), "rule.faith_bonuses"],
	}
	var bad: Array = []
	for k in rows:
		if str(rows[k][0]) != str(rows[k][1]):
			bad.append(k)
	return {"rows": rows, "bad": bad, "ingredient": ingredient, "out": out, "price_after": ItemValue.of(out), "price_before": ItemValue.of(def)}


static func _print(r: Resource) -> String:
	if r is ItemDef:
		var d := r as ItemDef
		return str([d.id, d.display_name, d.display_names, d.tags, d.rarity, d.value, d.eat_trait, d.faith_bonuses.size()])
	if r is Blessing:
		var b := r as Blessing
		return str([b.name_prefix, b.name_prefix_en, b.add_tags, b.rarity_up, b.value_mult, b.faith_bonuses.map(func(x: FaithBonus) -> String: return x.note if x != null else "")])
	return ""


## 反复派生两份：哪些是共享引用；在副本上改，原件与模板有没有被改
static func sharing(faith: FaithDef, def: ItemDef, rule: Blessing) -> Dictionary:
	var before_def := _print(def)
	var before_rule := _print(rule)
	var a := Blessings.derive(faith, def, rule)
	var b := Blessings.derive(faith, def, rule)
	var shared := {
		"tags": is_same(a.tags, b.tags) or is_same(a.tags, def.tags),
		"names": is_same(a.display_names, def.display_names),
		"eat_trait": is_same(a.eat_trait, def.eat_trait) or is_same(a.eat_trait, b.eat_trait),
		"bonus_array": is_same(a.faith_bonuses, rule.faith_bonuses),
		"bonus_items": not a.faith_bonuses.is_empty() and is_same(a.faith_bonuses[0], b.faith_bonuses[0]) and is_same(a.faith_bonuses[0], rule.faith_bonuses[0]),
		"shape": a.shape != null and is_same(a.shape, def.shape),
		"combat": a.combat != null and is_same(a.combat, def.combat),
	}
	# 在副本 a 上改数组：b 与原件不该变
	a.tags.append(&"q_probe")
	a.display_names["en"] = "q_probe"
	var arrays_leak := _print(b) != _print(Blessings.derive(faith, def, rule)) or _print(def) != before_def
	a.tags.erase(&"q_probe")
	# 通过副本 a 改共享的赐福效果：原件与模板是否跟着变（改完恢复）
	var bonus_leak := false
	if not a.faith_bonuses.is_empty() and a.faith_bonuses[0] != null:
		var keep := a.faith_bonuses[0].note
		a.faith_bonuses[0].note = keep + "q_probe"
		bonus_leak = _print(rule) != before_rule
		a.faith_bonuses[0].note = keep
	return {"shared": shared, "arrays_leak": arrays_leak, "bonus_leak_via_shared": bonus_leak,
		"def_same": _print(def) == before_def, "rule_same": _print(rule) == before_rule}


static func detail(faith: FaithDef, def: ItemDef, cfg: Variant = {}) -> Dictionary:
	var sw := K.resolve(cfg)
	if not sw["on"]:
		return sw
	var p := pick(faith, def)
	var out := {"on": true, "why": sw["why"], "pick": p}
	if p["got"] >= 0:
		var rule := faith.blessings[p["got"]] as Blessing
		var f := fields(faith, def, rule)
		f.erase("out")
		out["fields"] = f
		out["sharing"] = sharing(faith, def, rule)
	return out
