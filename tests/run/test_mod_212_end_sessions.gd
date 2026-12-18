extends RefCounted
## MOD-212：终局关闭搜索与交易会话的顺序。同种子两局，一局直接调原版、一局走候选，比地面、钱包、阶段；
## 无会话、半揭示搜索、双向摆货、待战与未决选项、战败、首领胜利直撤；重复结束、读回已结束的局不补发不二次退货。

const K := preload("res://core/run/mod_212/mod212_keys.gd")
const M := preload("res://core/run/mod_212/mod212_end.gd")


static func _run(p_seed: int = 7) -> RunState:
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var s := RunState.start(c.chapter, p_seed, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs)
	s.meta = MetaState.new()
	return s


static func _node(s: RunState, type: StringName) -> MapNode:
	for id in s.map.node_ids():
		if s.map.get_node(id).type == type:
			return s.map.get_node(id)
	return null


static func _defs(c: Object) -> Array:
	var out: Array = c.items().map(func(i: ItemInstance) -> String: return String(i.def.id))
	out.sort()
	return out


## 开一个半揭示的搜索：搜三下，前一半收获算亮过
static func _half_search(s: RunState) -> Dictionary:
	var seen := {}
	s.loot_seen = func(uid: int) -> bool: return seen.has(uid)
	s.events._open_search(_node(s, &"search"), false)
	var cur := s.events.current_search
	if cur != null:
		cur.rules = cur.rules.duplicate()
		cur.rules.encounter_curve = [0.0] as Array[float]     # 这里只看收获，不遇敌
	for i in 3:
		if cur != null and cur.active and cur.can_search():
			cur.search()
	var haul: Array = cur.haul_box.items() if cur != null else []
	for i in int(haul.size() * 0.5):
		seen[(haul[i] as ItemInstance).uid] = true
	return seen


static func run_half_search(t: TestCase) -> void:
	t.begin("MOD-212 · 半揭示搜索后战败：先记未见再关；亮过的落地、没亮过的算没搜到；与原版地面、阶段一致；只提交一次")
	var a := _run()
	var b := _run()
	_half_search(a)
	var seen := _half_search(b)
	var lk := M.look(b)
	t.check(seen.size() > 0 and (lk["search"]["unseen"] as Array).size() > 0, "确实半揭示")
	t.check(not (lk["search"] as Dictionary).is_empty() and (lk["search"]["seen"] as Array).size() == seen.size(), "look：亮过 %d 件、没亮过 %d 件" % [seen.size(), (lk["search"]["unseen"] as Array).size()])
	t.check(a.fail(&"test"), "（对照）原版 fail")
	var r := M.finish(b, "fail", &"test")
	t.check(bool(r["ok"]), "候选：结束了")
	t.eq(r["order"][0], "unseen_recorded", "先记未见")
	t.check((r["order"][1] as String).begins_with("search_closed"), "再关搜索")
	t.eq(r["order"][r["order"].size() - 1], "phase:%d:test" % RunState.Phase.DEFEATED, "最后记阶段（一次）")
	t.eq(r["order"].filter(func(x: String) -> bool: return x.begins_with("phase")).size(), 1, "阶段只记一次")
	t.eq(_defs(b.storage), _defs(a.storage), "地面与原版一致")
	t.eq((r["ground_added"] as Array).size(), seen.size(), "落地的就是亮过的那几件")
	t.eq([b.phase, b.end_reason], [a.phase, a.end_reason], "阶段与原因同原版")
	var ground := _defs(b.storage)
	t.eq(String(M.finish(b, "fail", &"again")["why"]), "already_over", "重复结束：already_over")
	t.eq([_defs(b.storage), b.end_reason], [ground, &"test"], "地面与原因不变")


static func run_shop_both_ways(t: TestCase) -> void:
	t.begin("MOD-212 · 双向摆货后撤离：我的货回棋盘、商人的货回店，钱包不动；与原版一致")
	var out: Array = []
	for use_mod in [false, true]:
		var s := _run()
		var node := _node(s, &"shop")
		if node == null:
			node = _node(s, &"search")
		s.events._open_shop(node)
		var shop := s.events.current_shop
		t.not_null(shop, "店开了")
		var mine: ItemInstance = null
		for it in s.board.items():
			if not (it as ItemInstance).def.is_bag:
				mine = it
				break
		var theirs := shop.board.items()[0] as ItemInstance
		if mine != null:
			s.board.remove(mine.uid)
			shop.board.try_add(mine, true)
		shop.board.remove(theirs.uid)
		if not s.board.try_add(theirs, true):
			s.storage.admit(theirs)     # 棋盘满了先放地上（原版 _home_of 也认地上）
		if use_mod:
			var lk := M.look(s)
			t.eq((lk["shop"]["my_on_table"] as Array).size(), 1 if mine != null else 0, "look：我放上桌的")
			t.eq((lk["shop"]["theirs_taken"] as Array).size(), 1, "look：拿过来的商人货")
			var r := M.finish(s, "extract")
			t.check(bool(r["ok"]) and (r["order"] as Array).has("shop_closed"), "候选：店关了")
		else:
			s.force_extract()
		t.check(not s.board.has_item(theirs.uid) and s.storage.get_item(theirs.uid) == null and shop.board.has_item(theirs.uid), "商人的货回店")
		t.check(mine == null or s.board.has_item(mine.uid) or s.storage.get_item(mine.uid) != null, "我的货回来了")
		out.append([_defs(s.board), _defs(s.storage), s.wallet.balance, s.phase])
	t.eq(out[1], out[0], "棋盘、地面、钱包、阶段同原版")


static func run_pending_and_boss(t: TestCase) -> void:
	t.begin("MOD-212 · 无会话战败清掉待战与未决选项；首领没倒不直撤；首领倒了直撤（不付费）；读回已结束的局不补发")
	var s := _run()
	s.events.pending_battle = {"type": "battle"}
	s.events.held_option = {"x": 1}
	var lk := M.look(s)
	t.eq([lk["search"], lk["shop"], lk["pending"]["battle"], lk["pending"]["held"]], [{}, {}, true, true], "look：无会话，有待战与未决选项")
	var r := M.finish(s, "fail", &"vitality_depleted")
	t.check(bool(r["ok"]) and s.events.pending_battle.is_empty() and s.events.held_option.is_empty(), "战败：清掉待战与未决选项")
	t.eq(r["order"], ["phase:%d:vitality_depleted" % RunState.Phase.DEFEATED], "无会话：只记阶段")
	var b := _run()
	t.eq(String(M.finish(b, "boss")["why"]), "boss_not_cleared", "首领没倒：不直撤")
	b.boss_cleared = true
	var money := b.wallet.balance
	var rb := M.finish(b, "boss")
	t.check(bool(rb["ok"]) and b.end_reason == &"boss", "首领倒了：直撤")
	t.eq(b.wallet.balance, money, "不付费")
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())), c.chapter, c.items, c.enemies, c.sets)
	var ground := _defs(back.storage)
	t.check(back.is_over() and String(M.finish(back, "fail", &"x")["why"]) == "already_over", "读回已结束的局：already_over")
	t.eq(_defs(back.storage), ground, "不补发收获")


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-212 · 报告开关：关 / 坏值只去报告，清理结果一样")
	var res: Array = []
	for cfg in [{}, {K.KEY: false}, {K.KEY: "x"}]:
		var s := _run()
		_half_search(s)
		var r := M.finish(s, "fail", &"test", cfg)
		res.append([(r["before"] as Dictionary).is_empty(), r["order"], _defs(s.storage), r["assist_why"]])
	t.eq(res[0][0], false, "开：有报告")
	t.eq([res[1][0], res[2][0], res[2][3]], [true, true, "bad_value"], "关 / 坏值：没报告")
	t.eq([res[1][1], res[1][2], res[2][2]], [res[0][1], res[0][2], res[0][2]], "清理顺序与地面一样")
