## KIT-01（docs/plans/2026-12-15-faction-kits.md）：隔热餐套与封蜡秤。
## 餐套：紧挨着吃下的正向食物多 +1 / +2 / +2 步，额度按档，金档两份不同食物，负向不加，读档不重复加。
## 封蜡秤：本局拾取的货在一家店封价，到另一家卖出按封价加 10 / 15 / 20%（每件最多 20），同一家不加，卖出销记，
## 开局带入不能封，买回再卖与存读都只加一次；本图只有一家店时不进随机池、悬停写「本图只有一家店」。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "kit_01"


static func _start(t: TestCase, prefix: String) -> Array:
	var c = NodeScreens._content()
	var f := Support.flow(c, prefix)
	var run := f.begin(c.chapter, NodeScreens._kit(c), 4)
	if run == null:
		t.check(false, "开局")
		return []
	f.pick_spawn(run.map.entry_ids[0])
	for raw in run.board.items():     # 只留背包，空出格子
		var inst := raw as ItemInstance
		if not run.board.acts_as_bag(inst.def):
			run.board.remove(inst.uid)
	return [f, run]


## 放一件：[param near] 给了就要挨着它，[param away] 给了就要不挨着它；[param at] 没用（留着读起来顺）
static func _put(run: RunState, id: StringName, _at: Vector2i = Vector2i.ZERO, source: String = "found", near: ItemInstance = null, away: ItemInstance = null) -> ItemInstance:
	var inst := ItemInstance.create(run.items.get_def(id))
	for y in run.board.size.y:
		for x in run.board.size.x:
			if not run.board.place(inst, Vector2i(x, y)):
				continue
			var ns := KitModule.neighbors_of(run.board, inst)
			if (near == null or ns.has(near.uid)) and (away == null or not ns.has(away.uid)):
				run.record_source(inst, source)
				return inst
			run.board.remove(inst.uid)
	return null


static func _eat_steps(run: RunState, food: StringName, near: ItemInstance, away: ItemInstance = null) -> Dictionary:
	var inst := _put(run, food, Vector2i.ZERO, "found", near, away)
	if inst == null:
		return {}
	var fm := FoodModule.of(run)
	var before := fm.entries.size()
	fm.eat(inst)
	return fm.entries[before] if fm.entries.size() > before else {}


static func run_sleeve(t: TestCase) -> void:
	t.begin("KIT-01 隔热餐套：+1 / +2 / +2 步、额度、金档不同食物、负向不加、读档不重复")
	for tier in [2, 3, 4]:
		var got := _start(t, PREFIX + "_s%d" % tier)
		if got.is_empty():
			return
		var run: RunState = got[1]
		var kits := KitModule.of(run)
		t.not_null(kits, "默认清单装了器具模块")
		var sleeve := _put(run, StringName("insulated_sleeve_%d" % tier), Vector2i(0, 0))
		t.not_null(sleeve, "餐套放上棋盘")
		var plain := _eat_steps(run, &"ration", null, sleeve)
		t.eq(int(plain.get("sleeve", 0)), 0, "不挨着餐套不加")
		var e1 := _eat_steps(run, &"ration", sleeve)
		var want: int = 1 if tier == 2 else 2
		t.eq(int(e1.get("sleeve", 0)), want, "档 %d 挨着吃口粮：多 %d 步" % [tier, want])
		t.eq(int(e1.get("left", -1)), int(e1.get("steps", -2)), "剩余步数同时延长")
		var e2 := _eat_steps(run, &"ration", sleeve)
		t.eq(int(e2.get("sleeve", 0)), 0, "同一种食物第二次不加（蓝紫用完 / 金档要不同食物）")
		var e3 := _eat_steps(run, &"wild_berry", sleeve)
		t.eq(int(e3.get("sleeve", 0)), 2 if tier == 4 else 0, "另一种食物：只有金档再加 2")
		# 读档：额度跟着存档走，不会重新发
		var saved := kits.to_dict()
		var again := KitModule.new()
		again.restore(saved)
		t.eq(again.sleeve_used.size(), kits.sleeve_used.size(), "读档后用过的次数还在")
		var d := run.to_dict()
		var back := RunState.from_dict(d, run.chapter, run.items, run.enemies, run.sets)
		t.not_null(back, "整局存读")
		if back != null:
			var kb := KitModule.of(back)
			t.not_null(kb, "读档后器具模块还在")
			if kb != null:
				t.eq(kb.sleeve_used.size(), kits.sleeve_used.size(), "整局存读：用过的额度不清零")
				var fb := FoodModule.of(back)
				t.eq(fb.entries.size(), FoodModule.of(run).entries.size(), "读档不重复加饱食")
		Support.cleanup(PREFIX + "_s%d" % tier)
	# 负向食物不加
	var got2 := _start(t, PREFIX + "_neg")
	if got2.is_empty():
		return
	var run2: RunState = got2[1]
	var kits2 := KitModule.of(run2)
	var fm2 := FoodModule.of(run2)
	t.check(not kits2.positive(fm2, {"id": "ration", "left": 1, "steps": 1, "mult": -1.0, "fruit": false}), "带负数的饱食不算正向")
	t.check(kits2.positive(fm2, {"id": "ration", "left": 1, "steps": 1, "mult": 1.0, "fruit": false}), "口粮是正向")
	Support.cleanup(PREFIX + "_neg")


static func _shops(run: RunState) -> Array:
	var out := []
	for n in run.map.nodes.values():
		if (n as MapNode).type == &"shop":
			out.append(n)
	return out


static func _open(run: RunState, kits: KitModule, node: MapNode) -> ShopSession:
	var s := ShopSession.new(node, run.economy, run.items, run.wallet)
	run.events.current_shop = s
	kits._on_shop_opened(node, s)
	return s


static func run_seal(t: TestCase) -> void:
	t.begin("KIT-01 封蜡秤：一店封价、另一店卖出加 10/15/20%（最多 20）、同店不加、卖出销记、不能刷")
	for tier in [2, 3, 4]:
		var got := _start(t, PREFIX + "_w%d" % tier)
		if got.is_empty():
			return
		var run: RunState = got[1]
		var kits := KitModule.of(run)
		var shops := _shops(run)
		while shops.size() < 2:     # 本图店不够两家：补一家（只为测加价，不改地图生成）
			var extra := MapNode.new()
			extra.id = 90000 + shops.size()
			extra.type = &"shop"
			run.map.nodes[extra.id] = extra
			shops.append(extra)
		var a: MapNode = shops[0]
		var b: MapNode = shops[1]
		var goods := _put(run, &"raw_amber", Vector2i(3, 0))
		var carried := _put(run, &"ration", Vector2i(3, 2), "departure")
		var s1 := _open(run, kits, a)
		t.eq(kits.seal_why(goods), "kit.seal_no_scale", "没带封蜡秤不能封")
		_put(run, StringName("seal_scale_%d" % tier), Vector2i(0, 0))
		t.check(kits.seal_offered(goods), "店里有封蜡秤：给货列「封蜡记价」")
		t.eq(kits.seal_why(carried), "kit.seal_not_found", "开局带入的不能封")
		t.check(kits.seal(goods), "本局拾取的货能封")
		var price := s1.sell_price_of(goods.def, goods)
		t.check(price >= 10, "样本货有价（%d）" % price)
		t.eq(int(kits.seal_of(goods)["price"]), price, "记下这家的普通卖价")
		t.check(kits.tip_line(goods) != "", "悬停写封了多少")
		var other := _put(run, &"ration", Vector2i(3, 4))
		var limit: int = 2 if tier == 4 else 1
		t.eq(kits.seal_why(other), "" if limit == 2 else "kit.seal_used_up", "档 %d 一局封 %d 件" % [tier, limit])
		# 同一家卖掉：不加价，但销记
		var w0 := run.wallet.balance
		var dummy := _put(run, &"wild_berry", Vector2i(5, 0))
		if tier == 4:
			t.check(kits.seal(dummy), "金档第二件")
			s1.dealt.emit([], [dummy], 0, 0)
			t.eq(run.wallet.balance, w0, "同一家店卖出不加")
			t.check(kits.seal_of(dummy).is_empty(), "卖出就销记")
		# 另一家卖出
		var s2 := _open(run, kits, b)
		var w1 := run.wallet.balance
		s2.dealt.emit([], [goods], 0, 0)
		var pct: int = {2: 10, 3: 15, 4: 20}[tier]
		var want: int = mini(20, floori(price * pct / 100.0))
		t.eq(run.wallet.balance - w1, want, "档 %d 另一家卖出加 %d%%（%d 的 → +%d）" % [tier, pct, price, want])
		t.check(kits.seal_of(goods).is_empty(), "卖出就销记")
		# 买回再卖：不再加
		var w2 := run.wallet.balance
		s2.dealt.emit([], [goods], 0, 0)
		_open(run, kits, a).dealt.emit([], [goods], 0, 0)
		t.eq(run.wallet.balance, w2, "买回再卖、换店再卖都不再加")
		t.eq(kits.seal_why(goods), "kit.seal_already", "加过价的那件不能再封")
		# 存读：状态跟着走
		var again := KitModule.new()
		again.restore(kits.to_dict())
		t.eq(again.seal_done, kits.seal_done, "读档后加过价的记录还在")
		t.eq(again.seals_made, kits.seals_made, "读档后封过几件还在")
		# 加价封顶 20：贵货按 1000 记
		var dear := _put(run, &"ration", Vector2i(5, 2))
		kits.seals[str(dear.uid)] = {"node": a.id, "price": 1000, "def": "ration", "pct": pct}
		t.eq(kits.seal_bonus(dear, b.id), 20, "每件最多多 20 金")
		t.eq(kits.seal_bonus(dear, a.id), 0, "同一家店不加")
		Support.cleanup(PREFIX + "_w%d" % tier)


static func run_one_shop(t: TestCase) -> void:
	t.begin("KIT-01 封蜡秤：本图只有一家店 → 不进随机池、悬停写「本图只有一家店」；两家以上照常")
	var got := _start(t, PREFIX + "_one")
	if got.is_empty():
		return
	var run: RunState = got[1]
	var kits := KitModule.of(run)
	var shops := _shops(run)
	for n in shops.slice(1):
		run.map.nodes.erase((n as MapNode).id)
	if shops.is_empty():
		var only := MapNode.new()
		only.id = 90100
		only.type = &"shop"
		run.map.nodes[only.id] = only
	kits.install(run)
	t.eq(KitModule.shop_count(run.map), 1, "这张图只剩一家店")
	t.check(not run.items.ids().has(&"seal_scale_2"), "封蜡秤不进随机池（掉落、上架都从这里拿）")
	t.check(run.items.ids().has(&"insulated_sleeve_2"), "餐套照常进池")
	var scale := _put(run, &"seal_scale_3", Vector2i(0, 0))
	t.eq(kits.tip_line(scale), UiText.t("kit.seal_one_shop"), "已带着的悬停写「本图只有一家店」")
	var two := MapNode.new()
	two.id = 90101
	two.type = &"shop"
	run.map.nodes[two.id] = two
	kits.install(run)
	t.check(run.items.ids().has(&"seal_scale_2"), "两家店：封蜡秤回到池里")
	t.eq(kits.tip_line(scale), "", "两家店：悬停不写")
	kits.dispose()
	t.check(run.items.ids().has(&"seal_scale_2"), "局终清掉，不影响下一局")
	Support.cleanup(PREFIX + "_one")
