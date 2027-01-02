## SPOT-EVEN-01：三种搜索小板、三种箱子、三种怪店，和同一深度的普通搜索、普通箱子、普通商店比。
##   godot --headless --path . --script res://tools/sim/spots.gd -- [每个深度几次，默认 100] [只量哪一样：搜索 / 箱子 / 店]
##
## 每种两种走法：随便弄的、弄得好的。一次的得数 = 东西的价值 × 0.75 − 行动钟 × 15 − 付出去的东西，和 EVENT-EVEN-01 同一套折算；
## 怪店按「一枚钱买到多少价值」算，普通商店随手买 = 1。浅、中、深三处各跑一样多次再平均。
extends SceneTree

const DEPTHS: Array[float] = [0.1, 0.5, 0.9]
const ITEM := 0.75
const ACTION := 15.0
const VITALITY := 30.0
const LOSE := 0.15     # 路上的一场打输的机会
## 单件最多按这么多算，免得几件红的盖过全部
const CAP := 3000
## 走到这里时大约搜过这么多次
const SEARCHED := 8

var f: GameFlow
var e: NodeEvents
var sr: SearchRules
var eco: EconomyRules
var fight := 0.0
var sums := {}
var firsts := {}


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if not args.is_empty() else 100
	var only := String(args[1]) if args.size() > 1 else ""
	f = NodeTrial.new_flow("user://sim_spots")
	NodeTrial.enter(f, {"kind": "search"})
	e = f.run.events
	sr = e.rules.search
	eco = e.economy
	fight = _fight()
	print("一场顺手打的值 %.0f" % fight)
	for d in DEPTHS.size():
		for i in n:
			if only != "店":
				_one(DEPTHS[d], d, hash([d, i]), only)
	if only in ["", "搜索"]:
		_table("搜索", ["搜索", "架子·随便", "架子·认形状", "枯井·放两层", "枯井·看着放", "兽窝·见好就收", "兽窝·拿到底"], n)
	if only in ["", "箱子"]:
		_table("箱子", ["箱子", "拴铃·直接开", "拴铃·先缠住", "夹层·只拿上层", "夹层·撬开", "秤盘·随手放", "秤盘·挑不值钱的"], n)
	if only in ["", "店"]:
		_shops(n)
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)
	quit()


#region 一次
func _one(depth: float, tier: int, seed_: int, only: String) -> void:
	var node := MapNode.new()
	node.id = 2
	node.type = &"search"
	node.tier = tier
	node.danger = tier
	node.content_seed = seed_
	if only != "搜索":
		_chests(depth, node, tier, seed_)
	if only == "箱子":
		return
	var floors := SearchSession.floor_for(node, sr, null)
	_note("搜索", _plain(depth, node, floors, _rng(seed_, "plain")))
	_shelf(depth, node, floors, seed_)
	_well(depth, node, floors, seed_)
	_den(depth, node, floors, seed_)


func _plain(depth: float, node: MapNode, floors: Array[int], rng: RandomNumberGenerator) -> float:
	var out := 0.0
	for k in sr.max_searches:
		out += _sum(SearchSession.draw_items(sr, f.items, depth, node.danger, rng, -1, floors)) - ACTION
		if rng.randf() < sr.encounter_chance(k):
			out += fight
	return out


func _shelf(depth: float, node: MapNode, floors: Array[int], seed_: int) -> void:
	var ids := PuzzleSpot.items_of(PuzzleSpot.SHELF, sr, f.items, depth, node, floors, _rng(seed_, "shelf"))
	var some := ids.slice(0, PuzzleSpot.SHELF_TAKES)
	_note("架子·随便", _sum(some) - ACTION * some.size())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return _worth(a) > _worth(b))
	some = ids.slice(0, PuzzleSpot.SHELF_TAKES)
	_note("架子·认形状", _sum(some) - ACTION * some.size())


func _well(depth: float, node: MapNode, floors: Array[int], seed_: int) -> void:
	for smart: bool in [false, true]:
		var rng := _rng(seed_, "well")
		var luck := _rng(seed_, "rope")
		var bucket := GridInventory.new(PuzzleSpot.BUCKET, 0, false)
		var out := 0.0
		for k in PuzzleSpot.LAYERS:
			var held := _board(bucket)
			if k > 0 and (k >= 2 if not smart else PuzzleSpot.ROPE[k] * held >= (1.0 - PuzzleSpot.ROPE[k]) * _layer_gain(k, bucket) - ACTION):
				break
			out -= ACTION
			if luck.randf() < PuzzleSpot.ROPE[k]:
				bucket = GridInventory.new(PuzzleSpot.BUCKET, 0, false)
				break
			var got := SearchSession.draw_items(PuzzleSpot.layer_rules(sr, k + 1), f.items, depth, node.danger, rng, -1, PuzzleSpot.layer_floors(floors, k + 1))
			_fill(bucket, got, smart)
		_note("枯井·看着放" if smart else "枯井·放两层", out + _board(bucket))


var _gain := {}


## 再放到第 [param k]+1 层，大约能多得多少：这一层一件的平均价；桶快满了要换掉手里的
func _layer_gain(k: int, bucket: GridInventory) -> float:
	if not _gain.has(k):
		var rng := _rng(7, "gain")
		var sum := 0.0
		for i in 200:
			sum += _sum(SearchSession.draw_items(PuzzleSpot.layer_rules(sr, k + 1), f.items, 0.5, 1, rng))
		_gain[k] = sum / 200.0
	var free := bucket.size.x * bucket.size.y
	for inst: ItemInstance in bucket.items():
		free -= inst.def.cell_count()
	return _gain[k] * (1.0 if free >= 3 else 0.5)


## 弄得好的：按值钱的先放，重新摆过；随便的：来一件放一件
func _fill(bucket: GridInventory, got: Array[StringName], smart: bool) -> void:
	var ids := got.duplicate()
	if smart:
		for inst: ItemInstance in bucket.items().duplicate():
			ids.append(inst.def.id)
			bucket.remove(inst.uid)
		ids.sort_custom(func(a: StringName, b: StringName) -> bool: return _worth(a) > _worth(b))
	for id: StringName in ids:
		bucket.try_add(ItemInstance.create(f.items.get_def(id), 0), true)


## 东西都看得见，谁都先拿好的。见好就收的：醒来的机会过了三成就走；算过账的：打得过就拿到底
func _den(depth: float, node: MapNode, floors: Array[int], seed_: int) -> void:
	var ids := PuzzleSpot.items_of(PuzzleSpot.DEN, sr, f.items, depth, node, floors, _rng(seed_, "den"))
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return _worth(a) > _worth(b))
	for smart: bool in [false, true]:
		var luck := _rng(seed_, "wake")
		var out := 0.0
		for k in ids.size():
			if not smart and PuzzleSpot.WAKE[k] > 0.3:
				break
			out += _worth(ids[k]) - ACTION
			if luck.randf() < PuzzleSpot.WAKE[k]:
				out += fight + _sum(ids.slice(k + 1)) * (1.0 - LOSE)
				break
		_note("兽窝·拿到底" if smart else "兽窝·见好就收", out)


func _chests(depth: float, node: MapNode, tier: int, seed_: int) -> void:
	var cr := e.chest_rules()
	var rarity := mini(cr.roll_rarity(tier, 0, _rng(seed_, "rarity")), cr.scale_weights.size() - 1)
	var low := cr.floor_of(rarity)
	var span := cr.item_range(rarity)
	var rng := _rng(seed_, "chest")
	var n := rng.randi_range(span.x, span.y)
	var base := _sum(_chest(depth, node, n, low, rng))
	_note("箱子", base)
	var more := base + _sum(_chest(depth, node, cr.bell_extra, low, rng))
	# 响了：一半的点上有猎手，它追过来，按一点体力算；没有的一半打一场
	_note("拴铃·直接开", more + 0.5 * -VITALITY + 0.5 * cr.bell_fight * fight)
	var bag := _bag(seed_)
	var cloth := bag.filter(func(d: ItemDef) -> bool: return d.material == "cloth" and d.has_tag(&"material"))
	cloth.sort_custom(func(a: ItemDef, b: ItemDef) -> bool: return ItemValue.of(a) < ItemValue.of(b))
	_note("拴铃·先缠住", more - (_worth(cloth[0].id) if not cloth.is_empty() else ITEM * 20.0))
	_note("夹层·只拿上层", base)
	_note("夹层·撬开", base + _sum(_chest(depth, node, cr.lower_items, low, rng)) - ACTION * cr.pry_cost)
	span = cr.scale_items[rarity]
	rng = _rng(seed_, "scale")
	var got := _sum(_chest(depth, node, rng.randi_range(span.x, span.y), mini(5, low + cr.scale_floor), rng))
	bag = bag.filter(func(d: ItemDef) -> bool: return ItemWeight.of(d) > 0)
	for smart: bool in [false, true]:
		if smart:
			bag.sort_custom(func(a: ItemDef, b: ItemDef) -> bool: return float(ItemValue.of(a)) / ItemWeight.of(a) < float(ItemValue.of(b)) / ItemWeight.of(b))
		var on := 0
		var paid := 0.0
		var count := 0
		for d: ItemDef in bag:
			if on >= cr.scale_weights[rarity]:
				break
			on += ItemWeight.of(d)
			paid += _worth(d.id)
			count += 1
		var ok := on >= cr.scale_weights[rarity]
		_note("秤盘·挑不值钱的" if smart else "秤盘·随手放", got - paid if ok else NAN)     # 不够重的那几趟不算
		_note("放几件·" + ("挑" if smart else "随手"), count)
		_note("放够了·" + ("挑" if smart else "随手"), float(ok))


func _chest(depth: float, node: MapNode, n: int, low: int, rng: RandomNumberGenerator) -> Array[StringName]:
	var row: Array[int] = []
	row.resize(n if low > 0 else 0)
	row.fill(low)
	return SearchSession.draw_items(e._chest_search_rules(n, true), f.items, depth, node.danger, rng, -1, row)


## 身上的东西：八次搜索搜来的
func _bag(seed_: int) -> Array[ItemDef]:
	var rng := _rng(seed_, "bag")
	var out: Array[ItemDef] = []
	for i in SEARCHED:
		for id in SearchSession.draw_items(sr, f.items, 0.4, 1, rng):
			out.append(f.items.get_def(id))
	return out
#endregion


#region 店
func _shops(n: int) -> void:
	var got := {}     # 走法 → [买到的价值, 花的钱]
	var tried := 0
	var won := 0
	for d in DEPTHS:
		for i in ceili(n / 4.0):
			for kind: StringName in OddShop.ALL:
				var node := MapNode.new()
				node.id = 2
				node.type = &"shop"
				node.content_seed = hash([d, i])
				node.content[OddShop.KEY] = String(kind)
				var s := ShopSession.new(node, eco, f.items, Wallet.new(9999), d)
				var rng := _rng(node.content_seed, "hand")
				if kind == OddShop.WEIGH:
					var goods := s.board.items().map(func(x: ItemInstance) -> ItemDef: return x.def)
					_buy(got, "论斤·随手买三件", goods.slice(0, 3).map(func(x: ItemDef) -> Array: return [ItemValue.of(x), s.price_of(x)]))
					goods.sort_custom(func(a: ItemDef, b: ItemDef) -> bool: return float(ItemValue.of(a)) / s.price_of(a) > float(ItemValue.of(b)) / s.price_of(b))
					_buy(got, "论斤·挑又轻又贵的三件", goods.slice(0, 3).map(func(x: ItemDef) -> Array: return [ItemValue.of(x), s.price_of(x)]))
				elif kind == OddShop.SLAB:
					var rows := s.offers.map(func(o: Dictionary) -> Array:
						var v := 0.0
						for x: ItemInstance in (o["board"] as GridInventory).items():
							v += ItemValue.of(x.def) * (eco.shop_sell_ratio if OddShop.unwanted(x.def) else 1.0)
						return [v, o["price"]])
					_buy(got, "一板·随手一板", [rows[0]])
					rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] / a[1] > b[0] / b[1])
					_buy(got, "一板·挑最合算的", [rows[0]])
				else:
					for o in s.offers:
						var x := (o["board"] as GridInventory).items()[0] as ItemInstance
						var v := float(ItemValue.of(x.def))
						tried += 1
						var blind := roundi(v * rng.randf_range(0.7, 1.3))     # 心里有个大概，不看脸
						if blind >= int(o["floor"]):
							won += 1
							_buy(got, "猜价·凭感觉", [[v, blind]])
						var top := OddShop.FLOOR_LOW + (int(o["face"]) + 1) * (OddShop.FLOOR_HIGH - OddShop.FLOOR_LOW) / OddShop.FACES
						_buy(got, "猜价·看脸出价", [[v, maxi(int(o["floor"]), ceili(v * top))]])
	print("\n| 店 | 一枚钱买到的价值 |\n|---|---|")
	for k: String in got:
		print("| %s | %.2f |" % [k, got[k][0] / got[k][1]])
	print("凭感觉报的成了 %d%%" % roundi(100.0 * won / tried))


func _buy(got: Dictionary, key: String, rows: Array) -> void:
	var at: Array = got.get_or_add(key, [0.0, 0.0])
	for r: Array in rows:
		at[0] += float(r[0])
		at[1] += float(r[1])
#endregion


#region 算
func _rng(seed_: int, what: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d:%s" % [seed_, what])
	return r


func _worth(id: StringName) -> float:
	return minf(ItemValue.of(f.items.get_def(id)), CAP) * ITEM


func _sum(ids: Array) -> float:
	return ids.reduce(func(a: float, id: StringName) -> float: return a + _worth(id), 0.0)


func _board(b: GridInventory) -> float:
	return b.items().reduce(func(a: float, x: ItemInstance) -> float: return a + _worth(x.def.id), 0.0)


func _fight() -> float:
	var coins := 0.0
	var one := 0.0
	var rng := _rng(3, "fight")
	for d in DEPTHS:
		coins += eco.battle_reward(1, d, 0) / 3.0
		for i in 300:
			one += _sum(SearchSession.draw_items(sr, f.items, d, 1, rng)) / 900.0
	return (coins + one / 1.5) * (1.0 - LOSE) - VITALITY * LOSE


func _note(key: String, v: float) -> void:
	(sums.get_or_add(key, []) as Array).append(v)     # NAN = 这趟不算，普通的那一行也跳过它再比


func _table(title: String, keys: Array, n: int) -> void:
	print("\n| %s | 一次值多少 | 是普通的几倍 | 浅 / 中 / 深 | 最差一成 |\n|---|---|---|---|---|" % title)
	for k: String in keys:
		var all: Array = sums[k]
		var by := []
		for d in DEPTHS.size():
			by.append("%.2f" % _times(all.slice(d * n, (d + 1) * n), sums[keys[0]].slice(d * n, (d + 1) * n)))
		var sorted := all.filter(func(v: float) -> bool: return not is_nan(v))
		sorted.sort()
		@warning_ignore("integer_division")
		print("| %s | %.0f | %.2f | %s | %.0f |" % [k, _mean(sorted), _times(all, sums[keys[0]]), " / ".join(by), sorted[sorted.size() / 10]])
	if title == "箱子":
		for k in ["挑", "随手"]:
			print("秤盘 %s：放 %.1f 件，放得够 %.0f%%" % [k, _mean(sums["放几件·" + k]), 100.0 * _mean(sums["放够了·" + k])])


## 一样是另一样的几倍，只比两边都算数的那几趟
func _times(a: Array, b: Array) -> float:
	var both := [0.0, 0.0]
	for i in a.size():
		if not is_nan(a[i]):
			both = [both[0] + a[i], both[1] + b[i]]
	return both[0] / both[1]


func _mean(a: Array) -> float:
	return a.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / a.size()
#endregion
