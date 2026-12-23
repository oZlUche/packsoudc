extends SceneTree
## KIT-02：各档在搜索和商店里能不能出（只抽，不改局面）。复制到 tools/ 下，godot --headless -s 运行
const K1 := preload("res://tests/run/test_kit_01.gd")
const TestCaseScript := preload("res://tests/test_case.gd")


func _initialize() -> void:
	var c = load("res://tests/support.gd").load_content("free_mode")
	var run := RunState.start(c.chapter, 5, c.items, c.enemies, c.sets)
	run.faith_rerolls = 1
	# 商店和搜索各抽一轮，数哪些能出
	var seen := {}
	run.star_core.borrowed_uid = 1
	KitModule.of(run).install(run)
	var rule := run.node_rules.search
	for i in 4000:
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		for id in SearchSession.draw_items(rule, run.items, 0.8, 1, rng):
			if KitTools.kind_of(run.items.get_def(id)) != "":
				seen["搜索 " + id] = int(seen.get("搜索 " + id, 0)) + 1
	for i in 1500:
		var node := MapNode.new()
		node.content_seed = i
		var shop := ShopSession.new(node, run.economy, run.items, run.wallet, 0.8)
		for it in shop.board.items():
			if KitTools.kind_of(it.def) != "":
				seen["商店 " + it.def.id] = int(seen.get("商店 " + it.def.id, 0)) + 1
	var keys := seen.keys()
	keys.sort()
	for k in keys:
		print(k, " × ", seen[k])
	quit()
