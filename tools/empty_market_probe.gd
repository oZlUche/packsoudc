extends SceneTree
## AREA-01 的三个数：带六件旧装备走一圈能换到几件更好的、空手呢；老实换的一趟总价值变多少；直接拿三件的人打不打一场。
## 用法：godot --headless --path . -s res://tools/empty_market_probe.gd

const ROUTE := [8, 7, 4, 1, 2, 3, 6, 5]
const TRIPS := 300


func _init() -> void:
	var items := ItemDatabase.new()
	items.load_dir("res://data/items")
	var eco := load("res://data/economy_rules/standard.tres") as EconomyRules
	var ch := load("res://data/chapters/empty_market.tres") as ChapterDef
	var old: Array[ItemDef] = []
	for id in items.ids():
		var d := items.get_def(id)
		if d.rarity in [1, 2] and not d.is_bag and GridTidy.kind_of(d) <= 1 and not d.tags.has(&"no_random_source"):
			old.append(d)
	var hits := {}
	var got_total := 0
	var worst := 0.0
	var ratio := 0.0
	var some := 0
	for s in TRIPS:
		var g := ch.map_source.resolve(s)
		LanternRow.lay(g, ch.lantern_rule, items, eco.shop_exclude_tags, s, [] as Array[StringName])
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var kit: Array[ItemInstance] = []
		for i in 6:
			kit.append(ItemInstance.create(old[rng.randi_range(0, old.size() - 1)]))
		var before := 0
		var after := 0
		var got := 0
		for id in ROUTE:
			var st := LanternStall.new(g.get_node(id), eco, items, Wallet.new(0), ch.lantern_rule.table)
			if id == ROUTE[0]:
				for k in kit:
					before += st.goods_price(k)
			var want: Array = st.board.items().filter(func(i: ItemInstance) -> bool: return i.def.rarity >= 2)
			want.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return st.goods_price(a) > st.goods_price(b))
			for w: ItemInstance in want:
				var pay := _pay(st, w, kit)
				if pay.is_empty():
					continue
				for p in pay:
					kit.erase(p)
				got += 1
				after += st.goods_price(w)     # 换来的留着，不再拿去换
				break
		var last := LanternStall.new(g.get_node(9), eco, items, Wallet.new(0), ch.lantern_rule.table)
		for k in kit:
			after += last.goods_price(k)
		got_total += got
		some += 1 if got > 0 else 0
		hits[got] = int(hits.get(got, 0)) + 1
		worst = maxf(worst, float(after) / float(before))
		ratio += float(after) / float(before)
	print("旧装备 6 件：平均换到 %.2f 件，%.0f%% 的趟至少一件，分布 %s" % [float(got_total) / TRIPS, 100.0 * some / TRIPS, hits])
	print("换完总价值 / 进来时：平均 %.2f，最高 %.2f" % [ratio / TRIPS, worst])
	var fought := 0
	for s in 2000:
		# 最省的走法：8、7、8、9 三摊各拿一件，再从 8 出去
		for step: Array in [[2, 30], [3, 60], [4, 60], [5, 90], [6, 90]]:
			if LanternModule.hit(LanternModule.step_rng(s, step[0]), step[1]):
				fought += 1
				break
	print("直接拿三件、最短路离开：%.1f%% 要打" % (fought / 20.0))
	quit()


## 凑得够 [param w] 又摆得下的几件：先放便宜的；凑不出来是空
static func _pay(st: LanternStall, w: ItemInstance, kit: Array[ItemInstance]) -> Array[ItemInstance]:
	var need := st.goods_price(w)
	var table := GridInventory.from_dict(st.board.to_dict(), st.items)
	table.remove(w.uid)
	var pool: Array = kit.duplicate()
	pool.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return st.sell_price_of(a.def, a) < st.sell_price_of(b.def, b))
	var out: Array[ItemInstance] = []
	var sum := 0
	for k: ItemInstance in pool:
		if sum >= need:
			break
		if table.try_add(ItemInstance.create(k.def), true):
			out.append(k)
			sum += st.sell_price_of(k.def, k)
	if sum < need:
		out.clear()
	return out
