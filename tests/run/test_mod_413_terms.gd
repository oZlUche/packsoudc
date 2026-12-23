extends RefCounted
## MOD-413：通用效果牌悬浮说明的词源与缓存。五处来源独立归集；同名跨来源、禁用提示、空说明、排除自身、无等级模块；
## 同帧换语言、换模块重查；返回值改动会不会残留。与 MOD-407 的链接包裹分开。

const K := preload("res://core/run/mod_413/mod413_keys.gd")
const T := preload("res://core/run/mod_413/mod413_terms.gd")


static func _ids(found: Array) -> Array:
	return found.map(func(f: Dictionary) -> String: return String(f["id"]))


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-413 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "yes"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(T.detail(null, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.check(T.detail()["same"], "缺键：照常出表")


static func run_sources(t: TestCase) -> void:
	t.begin("MOD-413 · 归集：无等级模块与有等级模块，名字 → 目标 id 与独立归集一致")
	var none := T.compare(null)
	t.eq([none["same"], none["missing"], none["extra"]], [true, [], []], "无等级模块：%d 个词一致" % none["count"])
	t.check(not CardTerms.known(null).values().any(func(v: Dictionary) -> bool: return String(v["id"]).begins_with(CardTerms.CARD_PREFIX)), "无等级模块：不认牌名")
	var lv := LevelModule.new()
	var with := T.compare(lv)
	t.eq([with["same"], with["missing"], with["extra"]], [true, [], []], "有等级模块：%d 个词一致" % with["count"])
	t.check(with["count"] > none["count"], "有模块多出牌名（%d → %d）" % [none["count"], with["count"]])
	print("  · " + "同名跨来源 %d 处：%s" % [with["conflicts"].size(), str(with["conflicts"].slice(0, 4))])
	print("  · " + "被提示关着的固定术语挡下：%s；机制词与固定术语同名：%s" % [str(with["tip_off"]), str(with["mech_over_fixed"])])


static func run_rules(t: TestCase) -> void:
	t.begin("MOD-413 · 挡下的原因：空说明、名字太短、撞固定术语、已被前面来源占了")
	var table := T.resolve(LevelModule.new())
	var why := {}
	for n in table:
		for b in table[n]["blocked"]:
			why[b["why"]] = int(why.get(b["why"], 0)) + 1
	t.check(why.size() > 0, "挡下原因分布：%s" % str(why))
	for n in table:
		if (table[n]["blocked"] as Array).any(func(b: Dictionary) -> bool: return b["why"] == "empty_text"):
			t.check(not CardTerms.known(null).has(n) or String(CardTerms.known(null)[n]["id"]) == table[n]["winner"], "空说明的「%s」：不进词表（或由别的来源占）" % n)
			break


static func run_self(t: TestCase) -> void:
	t.begin("MOD-413 · 排除自身：牌面写到自己的名字不标，写到别的牌照标")
	var lv := LevelModule.new()
	var cards: Array = []
	for n in CardTerms.known(lv):
		var id := String(CardTerms.known(lv)[n]["id"])
		if id.begins_with(CardTerms.CARD_PREFIX):
			cards.append([n, StringName(id.trim_prefix(CardTerms.CARD_PREFIX))])
		if cards.size() == 2:
			break
	t.eq(cards.size(), 2, "找到两张有名字的牌（%s）" % str(cards))
	var text := "%s与%s" % [cards[0][0], cards[1][0]]
	var all := _ids(CardTerms.found_in(text, lv))
	var own := _ids(CardTerms.found_in(text, lv, cards[0][1]))
	t.check(all.has(CardTerms.CARD_PREFIX + String(cards[0][1])) and all.has(CardTerms.CARD_PREFIX + String(cards[1][1])), "不排除：两张都认")
	t.check(not own.has(CardTerms.CARD_PREFIX + String(cards[0][1])) and own.has(CardTerms.CARD_PREFIX + String(cards[1][1])), "排除第一张：只认第二张")
	t.eq(CardTerms.known(lv).has(cards[0][0]), true, "排除只在副本上做，缓存里还在")


static func run_cache(t: TestCase) -> void:
	t.begin("MOD-413 · 缓存：同帧同一份；改返回值会残留到同帧下一次（已恢复）；换语言、换模块重算")
	var p := T.cache_probe(null)
	t.eq([p["same_object"], p["leaked"], p["restored"]], [true, true, true], "同帧返回同一份字典；在返回值上加的键下一次查到（只记），删掉后恢复")
	var zh := CardTerms.known(null).keys()
	var keep := UiText.lang
	UiText.lang = "en"
	var en := CardTerms.known(null).keys()
	UiText.lang = keep
	var zh2 := CardTerms.known(null).keys()
	t.check(zh != en and zh == zh2, "同帧换语言：英文重算、换回中文也重算，没有残留（%d / %d）" % [zh.size(), en.size()])
	t.check(en.has(CardTerms.mechanic_name("rage")) == false and en.any(func(k: String) -> bool: return k == "Rage"), "英文词表用英文机制名")
	var a := LevelModule.new()
	var b := LevelModule.new()
	var ka := CardTerms.known(a)
	var kb := CardTerms.known(b)
	t.check(not is_same(ka, kb) and ka == kb, "同帧换等级模块：重算出新的一份，内容相同")
	t.check(not CardTerms.known(null).values().any(func(v: Dictionary) -> bool: return String(v["id"]).begins_with(CardTerms.CARD_PREFIX)), "换回无模块：牌名不残留")
	var d := CardTerms.dict(CardTerms.found_in("每层怒气", null))
	d["mech:rage"]["text"] = "改过"
	t.check(String(CardTerms.known(null)[CardTerms.mechanic_name("rage")]["text"]) != "改过", "dict 的返回值是新的条目：改了不进缓存")
