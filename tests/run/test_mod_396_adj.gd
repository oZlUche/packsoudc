extends RefCounted
## MOD-396：物品邻接说明的受益者和生效条件。合成定义（空条件、多标签命中其一 / 全部带上、单格与多格受益、增益受益同在、
## 无宿主、多条供给、负数与小数）+ 全部真实道具，中英两种文字；核主语、数量措辞、数值与符号、行序；实际份数另算，不混进说明。

const K := preload("res://core/run/mod_396/mod396_keys.gd")
const A := preload("res://core/run/mod_396/mod396_adj.gd")


static func _mod(stat: StringName, amount: float, mult: bool = false) -> StatModifier:
	var m := StatModifier.new()
	m.stat = stat
	m.amount = amount
	m.mode = StatModifier.Mode.MULT if mult else StatModifier.Mode.ADD
	return m


static func _part(adj: AdjacencyProfile, part: String, lang: String) -> Dictionary:
	return A.check_part(adj, part, lang)


static func _clean(t: TestCase, adj: AdjacencyProfile, tag: String) -> void:
	for r in A.check(adj):
		t.check((r["issues"] as Array).is_empty(), "%s %s/%s：无问题（%s）" % [tag, r["part"], r["lang"], str(r["text"]).c_escape()])


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-396 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	var adj := AdjacencyProfile.new()
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: [true]}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(A.detail(adj, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.check(A.detail(adj)["on"], "缺键：照常出表")


static func run_grant(t: TestCase) -> void:
	t.begin("MOD-396 · 增益：空条件写邻居；命中其一与全部带上；多格增益每个点亮的邻居各一份")
	var adj := AdjacencyProfile.new()
	adj.grant_cells = [Vector2i(1, 0)]
	adj.grant_mods = [_mod(BattleStats.DAMAGE, 15.0, true)]
	var zh := _part(adj, "grant", "zh")
	t.eq([zh["condition"], zh["issues"]], ["邻居", []], "空条件：受益者写「邻居」（%s）" % zh["text"])
	t.eq(_part(adj, "grant", "en")["condition"], "neighbours", "英文：neighbours")
	adj.grant_filter = [&"bow", &"dagger"]
	adj.grant_filter_all = [&"weapon"]
	adj.grant_cells = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1)]
	_clean(t, adj, "命中其一 + 全部带上")
	var c: String = _part(adj, "grant", "zh")["condition"]
	t.check(c.begins_with(Glossary.tag_name(&"weapon")) and c.contains("、"), "全部带上的在前、命中其一用「、」（%s）" % c)
	var en: String = _part(adj, "grant", "en")["condition"]
	t.check(en.contains(" or "), "英文命中其一用 or（%s）" % en)
	t.eq(A.actual(adj, "grant", 2), {"mod_copies": 2, "rule_copies": 0, "holders": 2}, "实际：点亮 2 个邻居 = 两件各一份")
	t.eq(A.facts(adj)["grant"]["cells"], 3, "定义：3 个增益格")


static func run_receive(t: TestCase) -> void:
	t.begin("MOD-396 · 受益：主语是自己；单格写「挨着」、多格写「每挨着一件」；只有格子没有效果不出字")
	var adj := AdjacencyProfile.new()
	adj.receive_cells = [Vector2i(1, 0)]
	adj.receive_filter = [&"shield"]
	adj.receive_mods = [_mod(BattleStats.MAX_ARMOR, 5.0)]
	var one := _part(adj, "receive", "zh")
	t.eq([one["per_word"], one["issues"]], [false, []], "单格：「挨着」（%s）" % one["text"])
	adj.receive_cells = [Vector2i(1, 0), Vector2i(-1, 0)]
	var two := _part(adj, "receive", "zh")
	t.eq([two["per_word"], two["issues"]], [true, []], "多格：「每挨着一件」（%s）" % two["text"])
	t.eq(_part(adj, "receive", "en")["per_word"], true, "英文多格：Per adjacent")
	t.eq(A.actual(adj, "receive", 2), {"mod_copies": 2, "rule_copies": 0, "holders": 1}, "实际：点亮 2 格 = 自己得两份")
	var bare := AdjacencyProfile.new()
	bare.receive_cells = [Vector2i(0, 1)]
	t.eq([A.facts(bare)["receive"]["cells_without_effect"], _part(bare, "receive", "zh")["text"], _part(bare, "receive", "zh")["issues"]], [true, "", []], "只有格子没有效果：不出字、定义单列")
	var empty := AdjacencyProfile.new()
	empty.receive_cells = [Vector2i(0, 1)]
	empty.receive_mods = [_mod(BattleStats.DAMAGE, 2.0)]
	t.eq(_part(empty, "receive", "zh")["condition"], "邻居", "受益空条件：写「挨着邻居时」")


static func run_both_feed(t: TestCase) -> void:
	t.begin("MOD-396 · 增益受益同在各一句；供给无宿主写「宿主」、多条供给一条一行")
	var adj := AdjacencyProfile.new()
	adj.grant_cells = [Vector2i(1, 0)]
	adj.grant_mods = [_mod(BattleStats.DAMAGE, 10.0, true)]
	adj.receive_cells = [Vector2i(-1, 0)]
	adj.receive_mods = [_mod(BattleStats.MAX_ARMOR, 3.0)]
	_clean(t, adj, "增益 + 受益")
	t.check(AdjacencyText.grant(adj) != AdjacencyText.receive(adj), "两句分开")
	var feed := AdjacencyProfile.new()
	feed.feed_mods = [_mod(BattleStats.DAMAGE, 4.0), _mod(BattleStats.MAX_ARMOR, -2.0)]
	var f := _part(feed, "feed", "zh")
	t.eq([f["condition"], f["lines"], f["issues"]], ["宿主", 3, []], "无宿主条件：「装进宿主：」一行 + 两条各一行（%s）" % f["text"].c_escape())
	t.eq(A.actual(feed, "feed", 5), {"mod_copies": 2, "rule_copies": 0, "holders": 1}, "实际：一颗晶石只给一把")
	_clean(t, feed, "多条供给")


static func run_numbers(t: TestCase) -> void:
	t.begin("MOD-396 · 数值与符号：负数、小数、百分比属性的取整")
	var adj := AdjacencyProfile.new()
	adj.grant_cells = [Vector2i(1, 0)]
	adj.grant_mods = [_mod(BattleStats.MAX_ARMOR, -5.0), _mod(BattleStats.MAX_ARMOR, 2.5), _mod(BattleStats.DAMAGE, 12.5, true), _mod(BattleStats.CRIT_CHANCE, 0.025)]
	var r := _part(adj, "grant", "zh")
	t.eq(r["issues"], [], "四条都在、顺序对、符号对（%s）" % r["text"])
	var exact: Array = (r["numbers"] as Array).map(func(n: Dictionary) -> bool: return n["exact"])
	t.eq(exact, [true, true, false, false], "乘算 12.5 写成 13（12 或 13 取整）、暴击 2.5% 写成整数：只记不算错")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-396 · 全部真实道具中英：主语、条件、数量措辞、符号、供给行数")
	var db := ItemDatabase.new()
	db.load_dir()
	var n := 0
	var parts := {"grant": 0, "receive": 0, "feed": 0}
	var issues := {}
	var inexact: Array[String] = []
	var no_effect: Array[String] = []
	for id in db.ids():
		var def := db.get_def(id)
		if def == null or def.adjacency == null:
			continue
		n += 1
		if A.facts(def.adjacency)["receive"]["cells_without_effect"]:
			no_effect.append(String(id))
		for r in A.check(def.adjacency):
			if r["present"] and r["lang"] == "zh":
				parts[r["part"]] += 1
			for i in r["issues"]:
				issues["%s %s/%s %s" % [id, r["part"], r["lang"], i]] = true
			for num in r.get("numbers", []):
				if not num["exact"] and r["lang"] == "zh":
					inexact.append("%s:%s" % [id, num["frag"]])
	t.check(n > 0 and parts["grant"] + parts["receive"] + parts["feed"] > 0, "有邻接的道具 %d 件；增益 %d、受益 %d、供给 %d" % [n, parts["grant"], parts["receive"], parts["feed"]])
	t.eq(issues.keys(), [], "中英都无主语 / 条件 / 数量 / 符号 / 行数问题")
	print("  · " + "取整显示（只记）%d 条：%s；只有受益格没有效果：%s" % [inexact.size(), str(inexact.slice(0, 6)), str(no_effect)])
