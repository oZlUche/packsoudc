## P05-3 白绿返修（Codex 74fd078e8）：局内整摞出售的逐笔成交表 —— 三套局内规则 × 大地结晶（单枚、真压缩一摞、真提炼一摞、11 枚），
## 每笔：手算、报价、玩家与商人的实际账差、原单回购后双方是否复原、离店再来的要价。真成交走 ShopSession.deal，不调估价函数代替。
## 用法：godot --headless --path . -s res://tools/p05/shop_stack_trades.gd -- <输出目录（绝对路径）>；有一笔对不上退出 1
extends SceneTree

const T := preload("res://tests/run/test_p05_shop_stack.gd")
const G := preload("res://tests/run/test_god_cards_388.gd")


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if not args.is_empty() else ""
	var run: RunState = G._start(71, &"earth")
	var lv := LevelModule.of(run)
	lv.taken["god_earth_compress"] = 1
	var src: ItemInstance = NatureGifts.give(run, run.items.get_def(&"dense_basalt"))
	if run.board.has_item(src.uid):
		run.board.remove(src.uid)
	else:
		run.storage.remove(src.uid)
	var plain := EarthHeavenPerk.compress(run, [src])
	var refined := EarthHeavenPerk.compress(run, [ItemInstance.create(src.def)])
	var plain_copy := ItemInstance.from_dict(plain.to_dict(), run.items)     # 提炼前的那一摞（restamp 会把两摞都记上）
	lv.taken["god_earth_refine"] = 1
	EarthHeavenPerk.on_pick(lv, &"god_earth_refine")
	var samples := [["单枚", T._crystal(run.items, 1)], ["压缩 %d 枚" % plain_copy.stack_count(), plain_copy], ["压缩后提炼 %d 枚" % refined.stack_count(), refined], ["11 枚", T._crystal(run.items, 11)]]
	var lines: Array[String] = ["局内规则\t样本\t件数\t一件价值\t一件定价\t出售比例\t手算到手\t报价\t玩家账差\t商人账差\t原单回购后复原\t离店再来要价\t对不上"]
	var bad := 0
	for rid in T.RULES:
		var r: EconomyRules = T._rules(rid)
		for sm in samples:
			var inst := ItemInstance.from_dict((sm[1] as ItemInstance).to_dict(), run.items)
			var want: int = T._want_sell(inst, r)
			var node := MapNode.new()
			node.id = 5
			node.type = &"shop"
			node.content_seed = 11
			var s: ShopSession = T._shop(run.items, r, inst, 1000, null)
			s.node = node
			s.home_board.try_add(inst, true)
			var me := s.wallet.balance
			var him := s.purse
			T._offer(s, inst)
			var quote := s.goods_right()
			var ok_deal := s.deal()
			var d_me := s.wallet.balance - me
			var d_him := him - s.purse
			var held := s.board.get_item(inst.uid)
			T._take(s, held)
			var ok_back := s.deal() and s.wallet.balance == me and s.purse == him
			# 再卖一次，离店，同节点重开看要价
			T._offer(s, inst)
			s.deal()
			s.leave()
			var again := ShopSession.new(node, r, run.items, Wallet.new(500), 0.3, 1.0)
			var back := again.board.get_item(inst.uid)
			var ask := again.tag_price(back) if back != null else -1
			var unit_v: int = T._unit_v(inst)
			var unit_p: int = T._unit_price(inst.def, unit_v, r)
			var wrong := not ok_deal or quote != want or d_me != want or d_him != want or not ok_back or ask != unit_p * inst.stack_count()
			if wrong:
				bad += 1
			lines.append("%s\t%s\t%d\t%d\t%d\t%.2f\t%d\t%d\t%+d\t%+d\t%s\t%d\t%s" % [rid, sm[0], inst.stack_count(), unit_v, unit_p, r.shop_sell_ratio, want, quote, d_me, -d_him,
				"是" if ok_back else "否", ask, "是" if wrong else ""])
			print("TRADE %s %s n=%d want=%d quote=%d me=%+d him=%+d back=%s ask=%d%s" % [rid, sm[0], inst.stack_count(), want, quote, d_me, -d_him, str(ok_back), ask, " ✗" if wrong else ""])
	run.dispose()
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
		var f := FileAccess.open(dir.path_join("shop_stack_trades.tsv"), FileAccess.WRITE)
		for l in lines:
			f.store_line(l)
		print("TRADE wrote ", dir)
	quit(0 if bad == 0 else 1)
