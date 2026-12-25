extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Roles := preload("res://tests/ui/test_three_roles.gd")


static func frame_cards(t: TestCase, root: Window) -> void:
	for id in [&"astrologer"]:
		t.begin("地图换命 %s" % id)
		var prefix := "roles74_%s" % id
		S.cleanup(prefix)
		var game: Variant = Setup._game(root, prefix, false)
		_play(t, game, id)
		game.free()
		S.cleanup(prefix)


static func _play(t: TestCase, game: Variant, id: StringName) -> void:
	var f: GameFlow = game.flow
	S.pass_tutorials(f)
	f.meta.funds = 300
	f.meta.grant_unlock(&"ascension_3")
	f.show_meta()
	f.new_run()
	var s: Variant = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s.choose_chapter(i)
	var ch := f.character_of(id)
	t.check(ch != null and ch in s._characters, "可选 %s" % id)
	if ch == null or ch not in s._characters:
		return
	var index: int = s._characters.find(ch)
	s.choose_character(index)
	s.choose_preset(-1)
	s.show_page(1)
	s.set_carry_funds(100)
	s.show_page(2)
	s.choose_scale(&"small")
	s.choose_difficulty(3)
	s.set_run_seed(2)
	s._sync_preview()
	if not s.pick_spawn(5) or not S.depart(s):
		t.check(false, "无法正式出征 %s" % id)
		return
	var r := f.run
	t.eq(r.character_id, id, "出征角色")
	var lv := LevelModule.of(r)

	t.check(AstrologerChart.swap_pairs(r).is_empty(), "无牌不开放")
	preload("res://tests/ui/test_roles_63.gd")._take(t, game, lv, &"card_astrologer_swap")
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "正式存退续玩")
		return
	r = f.run
	var screen: Variant = game.base()
	var pairs := AstrologerChart.swap_pairs(r)
	t.check(not pairs.is_empty(), "自由地图存在配对")
	if pairs.is_empty():
		for n: MapNode in r.map.nodes.values():
			print(n.id, " ", n.type, " ", n.tier, " ", n.danger, " ", n.content.keys())
		return
	var first: int = pairs.keys()[0]
	var second: int = pairs[first][0]
	var a := r.map.get_node(first)
	var b := r.map.get_node(second)
	var before := [a.type, b.type, a.content_seed, b.content_seed, a.danger, b.danger, r.travel.current_id]
	var charges := AstrologerChart.stars(r)
	var contents := [a.content.duplicate(true), b.content.duplicate(true)]
	var storage := NodeStorageModule.of(r)
	if storage != null:
		storage.nodes[second] = [123]
		t.check(second not in AstrologerChart.swap_pairs(r).get(first, []), "托管点不能交换")
		storage.nodes.erase(second)
	b.content["task"] = true
	t.check(second not in AstrologerChart.swap_pairs(r).get(first, []), "任务点不能交换")
	b.content.erase("task")
	t.check(not AstrologerChart.swap_sites(r, first, second, func(): return false), "模拟保存失败")
	t.eq([a.type, b.type, a.content_seed, b.content_seed, a.danger, b.danger, r.travel.current_id], before, "内容和位置回滚")
	t.eq(AstrologerChart.stars(r), charges, "退回次数")
	t.eq([a.content, b.content], contents, "失败后恢复双方完整内容")
	screen.refresh()
	if not _click(t, screen._role_box, "换命"):
		return
	var pick: MapPick = screen._confirm
	t.check(first in pick.lit, "近处能换的点亮着")
	pick.press(first)
	t.check(second in pick.lit and not first in pick.lit, "选了第一个，能和它换的接着亮")
	pick.press(second)
	t.eq(screen._view.star_forecast, {first: [b.type], second: [a.type]}, "两点旁边画着换过来的样子")
	screen.escape()
	t.eq(pick.chosen, [first] as Array[int], "退一步只松开第二个")
	pick.press(second)
	t.eq(AstrologerChart.stars(r), charges, "预览未扣")
	if not _click(t, screen._confirm, "换命"):
		return
	t.eq([a.type, b.type, a.content_seed, b.content_seed, a.danger, b.danger, r.travel.current_id], [before[1], before[0], before[3], before[2], before[4], before[5], before[6]], "交换身份不移动")
	t.eq(AstrologerChart.stars(r), charges - 1, "共享扣一次")
	var swapped := [b.content.duplicate(true), a.content.duplicate(true)]
	for content: Dictionary in swapped:
		content.erase("recharted")
	t.eq(swapped, contents, "双方既有内容保持原样")
	t.check(a.content.get("recharted", false) and not b.content.get("recharted", true), "赴约只认首点")
	t.check(first not in AstrologerChart.targets(r) and second not in AstrologerChart.targets(r), "两端禁改星")
	t.check(not AstrologerChart.swap_sites(r, first, second, f.save), "不能重放")
	if not f.save_and_quit() or not f.continue_run():
		t.check(false, "换后续玩")
		return
	r = f.run
	t.eq(r.map.get_node(first).content_seed, before[3], "重载首点种子")
	t.eq(r.map.get_node(second).type, before[0], "重载次点类型")
	t.eq(AstrologerChart.stars(r), charges - 1, "读档不补领")
	Roles._extract(t, game, f)


static func _click(t: TestCase, parent: Node, prefix: String) -> bool:
	if parent != null:
		for btn in parent.find_children("*", "Button", true, false):
			if btn.text.begins_with(prefix) and not btn.disabled:
				btn.pressed.emit()
				return true
	t.check(false, "缺少按钮 " + prefix)
	return false


static func run_bounds(t: TestCase) -> void:
	t.begin("换命邻接、单向分支和免费标志")
	var graph := MapGraph.new()
	for i in range(1, 5):
		var node := MapNode.new()
		node.id = i
		node.type = &"search" if i == 2 else &"event"
		graph.add_node(node)
	graph.connect_nodes(1, 2).directed = true
	graph.connect_nodes(1, 3).directed = true
	graph.connect_nodes(3, 4).directed = true
	var pairs := preload("res://core/run/star_pair_graph.gd").pairs(graph, 1, 2, {})
	t.check(3 in pairs.get(2, []), "一边内且同起点可达")
	t.check(2 in pairs.get(4, []), "两边内可与另一分支交换")
	var a := graph.get_node(2)
	var b := graph.get_node(3)
	t.check(preload("res://core/run/star_swap.gd").exchange(a, b, {"star_credit": true}, false, 1), "使用赠次")
	t.check(bool(a.content.get("route_free", false)), "赠次不计守成")
