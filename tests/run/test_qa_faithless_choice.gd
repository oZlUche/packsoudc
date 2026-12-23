## QA-Faithless-Choice（P07-1T 演练）：讨个价只在真能少付金币时能开、成交才扣 1 次偷袭。
## 对照同一托盘、同一谈判状态下开与不开的应付：省 5 金能开、只扣一次；托盘（加谈判）足额、刚好足额、40% 取整为零都开不了、
## 不扣；先开再加件到足额自动关，再拿回一件不自动开；读档带旧开关、换物、撤回、不求饶、旧回调、次数变化、先后与重放（现在的价没有同价的两件，同价先后不在这里核）；
## 每一步前后对照钱包、物品、余次和这一场的身份。
extends RefCounted

const F := preload("res://core/run/faith/p07_faithless_choice.gd")
const TOOL := preload("res://tools/p07/p07_faithless_choice.gd")


## 一个演练：[param cards] 里的牌在 6、12 级质变位依次拿到，然后开一场求饶
static func _ready(src: RunState, cards: Array) -> P07FaithlessChoice:
	var s := F.new(src, true)
	s.start()
	for cid in cards:
		s.advance()
		s.take_card(cid)
	s.open_event()
	return s


static func _uid(s: P07FaithlessChoice, i: int) -> int:
	return TOOL.good_uid(s.run, TOOL.GOODS[i][0])


## 这一刻的账：钱包、偷袭余次、背包里的货、这一场的身份、讨过价的场次
static func _books(s: P07FaithlessChoice) -> Dictionary:
	var goods: Array = []
	for i in TOOL.GOODS.size():
		goods.append(s.run.board.get_item(_uid(s, i)) != null)
	return {"coins": s.run.wallet.balance, "ambush": s.ambush_left(), "goods": goods, "event": String(s.event.get("id", "")),
		"haggled": s.record.haggled.keys(), "paid": s.record.paid.duplicate()}


## 构造这一场的原总报价（真实天平上的价跟着改）
static func _price(s: P07FaithlessChoice, p: int) -> void:
	s.event["base"] = p
	s.run.events.pending_ransom["price"] = p


static func run_saving(t: TestCase) -> void:
	t.begin("QA-Faithless-Choice · 讨个价按实际少付：应付 3 → 0 能开、只扣一次；足额、刚好足额、取整为零开不了、成交不扣")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	# 1. 原价 30，陶俑 20 + 谈判多抵 7 = 27，应付 3；讨个价后 0，只省 3（贵重品按面值加 12% 手续费后的价）
	var s := _ready(src, [F.NEG, F.HAGGLE])
	var figure := _uid(s, 1)
	var fur := _uid(s, 2)
	t.eq([int(s.event["base"]), s.run.events.ransom_value_of(s.run.board.get_item(figure)), s.run.events.ransom_value_of(s.run.board.get_item(fur))], [30, 20, 18], "样例：原价 30，陶俑 20、毛皮 18")
	s.put(figure)
	t.eq([s.haggle_why(), s.haggle_saving(), int(s.current_quote()["due"])], ["", 3, 3], "陶俑上托盘：应付 3，讨个价能开，省 3")
	t.eq(s.set_haggle(true), "", "开讨个价")
	t.eq([int(s.current_quote()["due"]), int(s.current_quote()["over"])], [0, 9], "开了：应付 0，多出 9 不找零")
	var b := _books(s)
	var got := s.pay()
	var a := _books(s)
	t.eq([got["reason"], got["saved"], a["coins"], a["ambush"], a["goods"]], ["", 3, b["coins"], int(b["ambush"]) - 1, [true, false, true]], "成交：不补金，只扣 1 次偷袭，陶俑交出，只省 3")
	t.check((a["haggled"] as Array).has(b["event"]) and (a["paid"] as Array).has(b["event"]), "记在这一场（%s）" % b["event"])
	# 2. 两件 20、18 已足额：开不了、成交不扣
	s = _ready(src, [F.NEG, F.HAGGLE])
	s.put(_uid(s, 1))
	s.put(_uid(s, 2))
	t.eq([s.haggle_why(), s.haggle_saving(), s.set_haggle(true), s.haggle_on], [F.H_COVERED, 0, F.H_COVERED, false], "两件足额：已抵足，开不了")
	b = _books(s)
	got = s.pay()
	a = _books(s)
	t.eq([got["reason"], got["saved"], a["coins"], a["ambush"], (a["haggled"] as Array).has(b["event"])], ["", 0, b["coins"], b["ambush"], false], "足额成交：不补金、偷袭不扣、不记讨价")
	# 3. 没有谈判、托盘足额
	s = _ready(src, [F.HAGGLE])
	s.put(_uid(s, 1))
	s.put(_uid(s, 2))
	t.eq([int(s.current_quote()["neg_extra"]), s.haggle_why()], [0, F.H_COVERED], "没有谈判，两件 38 ≥ 30：已抵足")
	b = _books(s)
	s.pay()
	t.eq(_books(s)["ambush"], b["ambush"], "没有谈判、足额成交：偷袭不扣")
	# 4. 谈判后刚好足额（构造原价 26：陶俑 20 + 谈判 6 = 26）
	s = _ready(src, [F.NEG, F.HAGGLE])
	_price(s, 26)
	s.put(_uid(s, 1))
	t.eq([int(s.current_quote()["neg_extra"]), int(s.current_quote()["due"]), int(s.current_quote()["over"]), s.haggle_why()], [6, 0, 0, F.H_COVERED], "原价 26：谈判后刚好足额，开不了")
	b = _books(s)
	s.pay()
	t.eq([_books(s)["coins"], _books(s)["ambush"]], [b["coins"], b["ambush"]], "刚好足额成交：不补金、不扣")
	# 5. 40% 取整为零（构造原价 2、托盘空）：还欠 2 金，但讨价抵不了
	s = _ready(src, [F.HAGGLE])
	_price(s, 2)
	t.eq([s.haggle_why(), s.haggle_saving(), s.set_haggle(true)], [F.H_NO_SAVING, 0, F.H_NO_SAVING], "原价 2：40% 取整为零，开不了")
	b = _books(s)
	got = s.pay()
	t.eq([got["reason"], _books(s)["coins"], _books(s)["ambush"]], ["", int(b["coins"]) - 2, b["ambush"]], "照付 2 金，偷袭不扣")
	# 6. 成交兜底：开关被直接写成开（绕过判定），足额时成交也不扣
	s = _ready(src, [F.NEG, F.HAGGLE])
	s.put(_uid(s, 1))
	s.put(_uid(s, 2))
	s.haggle_on = true
	b = _books(s)
	got = s.pay()
	t.eq([got["reason"], got["saved"], _books(s)["coins"], _books(s)["ambush"], (_books(s)["haggled"] as Array).has(b["event"])], ["", 0, b["coins"], b["ambush"], false],
		"开关被直接写成开、托盘足额：成交不补金、不扣偷袭、不记讨价")
	# 理论比较值照旧（四种付法）
	s = _ready(src, [F.NEG, F.HAGGLE])
	s.put(_uid(s, 1))
	s.put(_uid(s, 2))
	t.eq(s.compare().map(func(q: Dictionary) -> int: return int(q["haggle_off"])), [0, 0, 12, 12], "四种付法的比较值照旧算讨个价 12")
	s.close()
	src.dispose()


static func run_switch(t: TestCase) -> void:
	t.begin("QA-Faithless-Choice · 开关：先开再加到足额自动关，再拿回一件不自动开；撤回、不求饶、读档旧开关、旧回调、次数变化都不扣")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	var s := _ready(src, [F.NEG, F.HAGGLE])
	var figure := _uid(s, 1)
	var fur := _uid(s, 2)
	s.put(figure)
	t.eq(s.set_haggle(true), "", "陶俑上托盘，开讨个价")
	s.put(fur)
	t.eq([s.haggle_on, s.haggle_why()], [false, F.H_COVERED], "再放毛皮：足额，讨个价自己关了")
	s.take_back(fur)
	t.eq([s.haggle_on, s.haggle_why(), s.haggle_saving()], [false, "", 3], "拿回毛皮：又欠 3，讨个价能开但不自己开")
	t.eq([s.set_haggle(true), s.haggle_on], ["", true], "手动再开")
	# 撤回
	s.set_haggle(false)
	var b := _books(s)
	t.eq([s.haggle_on, _books(s)], [false, b], "撤回：什么都不动")
	# 读档带旧开关：存的时候开着、读回来已足额 → 关；还省钱 → 照旧开着
	s.set_haggle(true)
	var d := s.save()
	t.eq(String(s.load_save(d)["reason"]), "", "存了再读")
	t.eq([s.haggle_on, s.tray], [true, [figure]], "开着且还省钱：读回来还开着")
	s.put(fur)
	d = s.save()
	d["haggle"] = true     # 旧档：足额时开关还开着
	s.load_save(d)
	t.eq([s.haggle_on, s.haggle_why()], [false, F.H_COVERED], "旧档足额还开着：读回来关掉")
	b = _books(s)
	s.pay()
	t.eq([_books(s)["ambush"], _books(s)["coins"]], [b["ambush"], b["coins"]], "读回来再成交：不扣")
	# 不求饶
	s.open_event()
	s.set_haggle(true)
	b = _books(s)
	s.refuse()
	t.eq([_books(s)["ambush"], _books(s)["coins"], (_books(s)["haggled"] as Array).has(b["event"])], [b["ambush"], b["coins"], false], "开着不求饶：不扣、不记")
	# 旧回调：这一场已结，再开讨价 / 放托盘 / 付钱都不认
	b = _books(s)
	t.eq([s.set_haggle(true), s.put(figure), s.pay()["reason"]], [F.X_NO_EVENT, F.X_NO_EVENT, F.X_NO_EVENT], "旧回调：这一场已结，都不认")
	t.eq(_books(s), b, "旧回调：什么都不动")
	# 次数变化：开着时偷袭被用完（构造）→ 讨价不算、照付金币、不扣成负数
	s.open_event()
	s.set_haggle(true)
	var owed := int(s.current_quote()["due"])
	s.run.skills.uses_left[String(F.AMBUSH)] = 0
	t.eq([s.haggle_why(), int(s.current_quote()["haggle_off"]), int(s.current_quote()["due"])], [F.H_NO_AMBUSH, 0, int(s.event["base"])], "偷袭用完：讨价不算（开着时欠 %d）" % owed)
	b = _books(s)
	var base := int(s.event["base"])
	t.eq(s.pay()["reason"], "", "照原价付")
	t.eq([_books(s)["ambush"], _books(s)["coins"]], [0, int(b["coins"]) - base], "偷袭还是 0、付了原价 %d" % base)
	s.close()
	src.dispose()


static func run_order(t: TestCase) -> void:
	t.begin("QA-Faithless-Choice · 先后与重放：谈判按更贵的陶俑，和放的先后无关；拿下再放排到最后；同样的操作两遍结果一样")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	var s := _ready(src, [F.NEG, F.HAGGLE])
	var figure := _uid(s, 1)
	var fur := _uid(s, 2)
	s.put(figure)
	s.put(fur)
	t.eq(s.neg_item(), figure, "谈判按更贵的陶俑")
	s.take_back(figure)
	s.put(figure)
	t.eq([s.tray, s.neg_item()], [[fur, figure], figure], "陶俑拿下再放：排到最后，谈判仍按更贵的陶俑")
	var d := s.save()
	s.load_save(d)
	t.eq([s.tray, s.neg_item()], [[fur, figure], figure], "读回来顺序不变")
	s.close()
	var runs: Array = []
	for i in 2:
		var r := _ready(src, [F.NEG, F.HAGGLE])
		r.put(_uid(r, 1))
		r.set_haggle(true)
		r.pay()
		r.open_event()
		r.put(_uid(r, 2))
		r.put(_uid(r, 0))
		r.set_haggle(true)
		var got := r.pay()
		runs.append([_books(r), got["saved"], got["quote"]])
		r.close()
	t.eq(JSON.stringify(runs[0]), JSON.stringify(runs[1]), "同样的操作两遍：钱包、余次、物品、每场记录一样")
	src.dispose()
