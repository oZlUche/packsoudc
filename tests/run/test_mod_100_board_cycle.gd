## MOD-100 委托告示栏按趟推进与旧单领取（[Mod100Board] [Mod100Run]），在真实 GameFlow、真实告示栏与委托服务上：
## 两趟连续返营与原告示栏逐项一致；同趟重放不再扣时限、不再补位；关闭时不倒计时、不补信，重开不追扣；不可见跳过；
## 关闭后领取旧单（只兑一次、不顺带自动接单）；查看只读；存读两轮后重试。
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const Support := preload("res://tests/run/flow_support.gd")
const G342 := preload("res://tests/meta/test_growers_342b3.gd")
const R342 := preload("res://tests/meta/test_reputation_342.gd")
const B := preload("res://core/run/mod_100/mod100_board.gd")
const PREFIX := "mod100_"


static func _flow(c: TestSupport.Content, tag: String, tutorials: bool = true) -> GameFlow:
	var f := Support.flow(c, PREFIX + tag)
	if tutorials:
		Support.pass_tutorials(f)
	f.meta.funds = 1000
	f.meta.market_seed = 77
	if tutorials:
		G342._open(f)
		R342._open_legion(f.meta.commissions)
		NoticeBoard.first_fill(f.meta)
	return f


static func on() -> Dictionary:
	return K.snapshot({})


static func off() -> Dictionary:
	return K.snapshot({K.COMMISSIONS: false})


static func _board(f: GameFlow) -> String:
	var cb := f.meta.commissions
	return JSON.stringify({"pins": cb.pins, "notes": cb.notes, "seq": cb.note_seq, "entries": cb.entries})


static func _lefts(f: GameFlow) -> Array:
	return B.view(f).filter(func(r: Dictionary) -> bool: return String(r["id"]) != "").map(func(r: Dictionary) -> int: return int(r["left"]))


static func run_two_trips(t: TestCase) -> void:
	t.begin("MOD-100 · 两趟连续返营：与原告示栏逐项一致（时限、撤下、补位、保底）；同趟重放不再扣、不再补")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var a := _flow(c, "a")
	ItemInstance.reset_uid_counter()
	var b := _flow(c, "b")
	t.check(a.meta.commissions.board_init and not NoticeBoard.posted(a.meta.commissions).is_empty(), "告示栏已贴第一批")
	t.eq(_board(b), _board(a), "两边起点一样")
	var book := B.fresh_book()
	for n in [1, 2]:
		a.meta.runs = n
		b.meta.runs = n
		var want := NoticeBoard.refresh(a.meta)
		var got := B.refresh(b, on(), book, B.trip_of(b))
		book = got["book"]
		t.eq([got["ok"], JSON.stringify(got["res"]), _board(b)], [true, JSON.stringify(want), _board(a)], "第 %d 趟：与原 refresh 一致" % n)
	var keep := _board(b)
	var again := B.refresh(b, on(), book, "r2")
	t.eq([again["ok"], again["why"], _board(b), JSON.stringify(again["book"])], [false, B.X_DONE, keep, JSON.stringify(book)], "同趟重放：回原记录，时限与钉位不动")
	var s1 := B.sync(b, on(), book, "r2")
	var s2 := B.sync(b, on(), s1["book"], "r2")
	t.eq([s1["ok"], s2["why"], s2["res"]], [true, B.X_DONE, s1["res"]], "自动接取同趟只跑一次")
	Support.cleanup(PREFIX + "a")
	Support.cleanup(PREFIX + "b")


static func run_off_and_reopen(t: TestCase) -> void:
	t.begin("MOD-100 · 关闭：不倒计时、不补信、不自动接；重开只从下一趟起算，不追扣；不可见同样跳过")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "off")
	var start := _lefts(f)
	var keep := _board(f)
	var book := B.fresh_book()
	f.meta.runs = 1
	var r := B.refresh(f, off(), book, "r1")
	var s := B.sync(f, off(), r["book"], "r1")
	t.eq([r["res"], s["res"], _board(f)], [{"skip": K.WHY_OFF}, {"skip": K.WHY_OFF}, keep], "关着那一趟：跳过，告示栏一字不动")
	book = s["book"]
	ItemInstance.reset_uid_counter()
	var g := _flow(c, "ref")
	f.meta.runs = 2
	g.meta.runs = 2
	var want := NoticeBoard.refresh(g.meta)
	var back := B.refresh(f, on(), book, "r2")
	t.eq([JSON.stringify(back["res"]), _board(f)], [JSON.stringify(want), _board(g)], "重开下一趟：只扣这一趟，与只跑一次的原告示栏一致")
	t.eq(B.refresh(f, on(), back["book"], "r1")["why"], B.X_DONE, "关着的那一趟重开后也不补跑")
	t.check(_lefts(f).size() > 0 and start.size() > 0, "钉位上有纸条")
	ItemInstance.reset_uid_counter()
	var h := _flow(c, "hid", false)
	h.profile = SliceProfile.SLICE
	var hk := _board(h)
	var hr := B.refresh(h, on(), B.fresh_book(), "r1")
	t.eq([h.commissions_visible(), hr["res"], _board(h)], [false, {"skip": B.X_HIDDEN}, hk], "委托簿不可见：跳过")
	for p in ["off", "ref", "hid"]:
		Support.cleanup(PREFIX + p)


static func _ready_one(f: GameFlow) -> StringName:
	var cb := f.meta.commissions
	var ids := cb.taken()
	if ids.is_empty():
		return &""
	(cb.entries[String(ids[0])] as Dictionary)["state"] = CommissionBook.READY
	return ids[0]


static func run_claim(t: TestCase) -> void:
	t.begin("MOD-100 · 领取旧单：关着也能领手上的；奖励与原领取一致；同请求只兑一次；领取不顺带自动接单与补信")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var a := _flow(c, "ca")
	ItemInstance.reset_uid_counter()
	var b := _flow(c, "cb")
	var id := _ready_one(a)
	t.eq(_ready_one(b), id, "两边同一张办成等领")
	if id == &"":
		t.skip("没有在做的委托")
		return
	var want := a.claim_commission(id)
	var board := _board(b)
	var taken := b.meta.commissions.taken().size()
	var got := B.claim(b, off(), B.fresh_book(), id, "q1")
	t.eq([got["ok"], b.meta.funds, b.meta.commissions.state_of(id)], [true, a.meta.funds, a.meta.commissions.state_of(id)], "关着领旧单：钱与状态与原领取一致")
	t.eq(JSON.stringify(got["res"]["got"]), JSON.stringify(JSON.parse_string(JSON.stringify(want["got"]))), "所得一致")
	var cb := b.meta.commissions
	t.eq([JSON.stringify(cb.pins), cb.taken().size() <= taken], [JSON.stringify(JSON.parse_string(board)["pins"]), true], "不补信、不自动接新单")
	var funds := b.meta.funds
	var re := B.claim(b, off(), got["book"], id, "q1")
	t.eq([re["ok"], re["why"], b.meta.funds], [true, B.X_REPLAY, funds], "同请求重发：回原结果，不再给")
	var two := B.claim(b, on(), got["book"], id, "q2")
	t.eq([two["ok"], two["why"], b.meta.funds], [false, "not_ready", funds], "另一请求：旧凭据已兑，拒")
	t.eq(B.claim(b, off(), B.fresh_book(), &"not_a_taken_one", "q3")["ok"], false, "手上没有的：拒")
	Support.cleanup(PREFIX + "ca")
	Support.cleanup(PREFIX + "cb")


static func run_view_and_save(t: TestCase) -> void:
	t.begin("MOD-100 · 查看只读不推进；存读两轮后同趟重试、同请求重发都不再生效；旧档空账本")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "sv")
	var before := JSON.stringify(f.meta.to_dict())
	for i in 3:
		B.view(f)
	t.eq(JSON.stringify(f.meta.to_dict()), before, "查看三次：局外存档一字不动")
	f.meta.runs = 1
	var r := B.refresh(f, on(), B.fresh_book(), "r1")
	var id := _ready_one(f)
	var book: Dictionary = r["book"]
	if id != &"":
		book = B.claim(f, on(), book, id, "q1")["book"]
	for i in 2:
		book = Mod100Run.restore(JSON.parse_string(JSON.stringify(Mod100Run.save(book))))
	var keep := _board(f)
	var funds := f.meta.funds
	t.eq([B.refresh(f, on(), book, "r1")["why"], _board(f)], [B.X_DONE, keep], "读回后同趟重试：不再扣")
	if id != &"":
		t.eq([B.claim(f, on(), book, id, "q1")["why"], f.meta.funds], [B.X_REPLAY, funds], "读回后同请求重发：不再给")
	t.eq(Mod100Run.restore({}), B.fresh_book(), "旧档：空账本")
	Support.cleanup(PREFIX + "sv")
