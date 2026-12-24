## 作者 12-23：道具效果两列排版 —— 名称左、数值右，每项一行；带条件的长规则仍是正文
extends RefCounted


static func run(t) -> void:
	_test_mark(t)
	_test_says(t)
	_test_fight(t)
	_test_prose(t)
	_test_layout(t)
	_test_items(t)


static func _rows(text: String) -> Array:
	return Array(EffectRows.mark(text).replace(EffectRows.SEP, "|").split("\n"))


static func _test_mark(t) -> void:
	t.eq(_rows("武器伤害 +3"), ["武器伤害|+3"], "一句一个数")
	t.eq(_rows("[每 2.0 秒] 移除你 2 层中毒，恢复 5 点生命"), ["[每 2.0 秒] 移除你|2 层中毒", "　恢复|5 点生命"], "时机里的数不算；后一项缩进")
	t.eq(_rows("　包里的防具和盾：护甲 +25%，格挡 +2"), ["　包里的防具和盾：护甲|+25%", "　　格挡|+2"], "包：「、」「和」不断开名称")
	t.eq(_rows("耐久 5 / 5\n用完就碎"), ["耐久|5 / 5", "用完就碎"], "剩余 / 上限是一个数；没有数的行照旧")
	t.eq(_rows("[格挡挡下攻击时] 每 3.0 秒最多一次，【强攻】×2"), ["[格挡挡下攻击时] 每 3.0 秒最多一次，【强攻】|×2"], "冷却的数不拆开")
	t.eq(_rows("[color=@grant]护甲 +8、生命 +20[/color]"), ["[color=@grant]护甲[/color]|[color=@grant]+8[/color]", "[color=@grant]　生命[/color]|[color=@grant]+20[/color]"], "跨段的颜色补齐")


## 作者 12-24：效果写明对象和动作，加和去同一种写法；条件带数的，条件一行、效果另起一行
static func _test_says(t) -> void:
	var opp := CombatEffect.Target.OPPONENT
	t.eq(EffectSays.gain(CombatEffect.Target.SELF, EffectSays.axis(StatAxes.REGEN_HP, 1)), "使自身获得【回春】×1", "给自己")
	t.eq(EffectSays.gain(opp, EffectSays.stacks("流血", 2, true)), "使对手获得流血×2", "给对手；元素状态不加书名号")
	t.eq(EffectSays.lose(opp, EffectSays.stacks("加速", 2)), "使对手失去【加速】×2", "去掉")
	t.eq(_rows("[出手时] 使自身获得【回春】×1"), ["[出手时] 使自身获得【回春】|×1"], "层数在右列")
	t.eq(Array(EffectRows.mark_tail("[出手时] 若对手流血至少 3 层，使自身获得【血怒】×1，使对手失去【加速】×2").replace(EffectRows.SEP, "|").split("\n")),
		["[出手时] 若对手流血至少 3 层", "　使自身获得【血怒】|×1", "　使对手失去【加速】|×2"], "条件自己一行，效果一项一行")


## 作者 12-24：武器出手给的状态进「战斗」，给自己给对手一样写，不写 [出手时]；获得、失去图标不同
static func _test_fight(t) -> void:
	for row in [[&"bloodsipper_scimitar", "使自身获得【回春】"], [&"scimitar", "使对手获得流血"], [&"bengshan", "使对手获得【减速】"]]:
		var tip := _tip(row[0])
		var fight := String(tip["fight"])
		t.check(TextTemplate.strip_bbcode(fight).contains(row[1]) and fight.contains("says_gain.png"), "%s：「%s」在战斗栏，带获得图标" % row)
		t.check(not TextTemplate.strip_bbcode(String(tip["body"])).contains("[出手时]"), "%s：不写 [出手时]" % row[0])
	t.check(EffectRows.with_icons("[每 2 秒] 使自身失去流血").contains("says_lose.png"), "失去用另一个图标")


static func _test_prose(t) -> void:
	for text in ["扎根", "里面的魔晶石有 50% 几率不耗耐久"]:
		t.eq(EffectRows.mark(text), text, "拆不了的原样：%s" % text)
	for id in [&"execution_blade", &"battle_axe"]:     # 「若对手的生命不高于 N%」：条件带数，留作正文
		var body := String(_tip(id)["body"])
		t.check(TextTemplate.strip_bbcode(body).contains("若对手"), "%s 有带条件的长规则" % id)
		t.check(not body.contains("[table"), "%s 的带条件规则不拆" % id)


static func _test_layout(t) -> void:
	var out := EffectRows.layout([EffectRows.pair("护甲", "20"), "说明", EffectRows.pair("格挡", "5"), EffectRows.pair("生命", "9")] as Array[String])
	t.eq(out.count("[table=2]"), 2, "被正文隔开的各成一张表，连着的在一张")
	t.check(not out.contains(EffectRows.SEP), "分隔符不进成品")


static func _tip(id: StringName) -> Dictionary:
	return ItemTooltip.describe_full(ItemInstance.create(load("res://data/items/%s.tres" % id)))


static func _test_items(t) -> void:
	for id in [&"knight_plate", &"studded_satchel", &"fire_arrows", &"antidote_satchel", &"ironwood_sapling", &"meat_stew"]:
		var tip := _tip(id)
		t.check(String(tip["body"]).contains("[table=2]"), "%s：效果排成两列" % id)
		t.check(not String(tip["text"]).contains(EffectRows.SEP), "%s：没有漏出分隔符" % id)
