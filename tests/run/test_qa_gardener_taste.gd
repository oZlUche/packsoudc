## QA-Gardener-Eligibility 06P4（Codex garden-a2 第六条，修复线）：尝鲜同时看原始亲采资格与入囊。
## 普通点须本章移栽（持 06P3、本章、前两种）；自然点本章亲采或经 06S2 带到下章；借土、嫁接只给入囊，不给亲采身份。
## 构造（注明）：honeydew 用 _add_piece 写成本章普通点亲搜件（固定普通点没有可生吃样本，标准普通池有），同检验线 pool.gd。
extends RefCounted

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")


## One sample: [counted before eating, eat result, xp]
static func _one(cards: Array, src: String, pre_o2: bool, note: bool, graft: bool) -> Array:
	var p := P.open(cards)
	if pre_o2:
		p.search("o2")     # 白菜、薄荷占满前两种
	var u := P._add_piece(p.record, "honeydew", src, "o1")     # 构造来源
	if note:
		R.note_plain(p.record, "honeydew")
	if graft:
		p.search("n2")
		var give := int(p.event()["uids"][0])
		p.graft(give, u)
	var counted := R.counts(p.pouch(), u)
	var eat := p.eat(u)
	return [counted, eat, int(p.record["xp"])]


static func run_graft_plain(t: TestCase) -> void:
	t.begin("QA-Gardener-Eligibility 06P4 · 普通点只靠嫁接入囊：生吃 0；本章移栽合格：3")
	t.eq(_one(["06P4", "06S4"], R.SRC_PLAIN, false, true, true), [true, "", 0], "持 06P4、06S4，无移栽：嫁接后计入，生吃 0")
	t.eq(_one(["06P4", "06S4", "06P3"], R.SRC_PLAIN, true, true, true), [true, "", 0], "加持 06P3 但前两种已满（第三种）：嫁接后计入，生吃 0")
	t.eq(_one(["06P4", "06S4", "06P3"], R.SRC_PLAIN, false, true, false), [true, "", 3], "持 06P3、前两种内（合格移栽）：3")
	t.eq(_one(["06P4", "06S4", "06P3"], R.SRC_PLAIN, false, true, true), [true, "", 3], "合格移栽再被嫁接：仍按移栽 3（不因嫁接失去资格）")
	t.eq(_one(["06P4", "06S4"], R.SRC_GIFT, false, false, true), [true, "", 0], "赠品嫁接：0")
	t.eq(_one(["06P4", "06S4"], R.SRC_SHOP, false, false, true), [true, "", 0], "购买件嫁接：0")


static func run_natural(t: TestCase) -> void:
	t.begin("QA-Gardener-Eligibility 06P4 · 自然点：本章亲采 3；06S2 带到下章 3；旧章自然件只靠嫁接 0")
	var p := P.open(["06P4", "06S2"])
	p.search("n3")
	var uid := int(p.event()["uids"][2])
	t.eq(p.end_chapter(uid), "", "收种带到第二章")
	t.eq(p.eat(uid), "", "第二章生吃")
	t.eq(int(p.record["xp"]), 3, "自然收种跨章：3")
	var q := P.open(["06P4", "06S4"])
	var old := P._add_piece(q.record, "honeydew", R.SRC_NATURAL, "n1")     # 构造：第一章自然点亲采
	t.eq(q.end_chapter(), "", "不收种，换到第二章")
	q.search("n5")     # 第二章自然点
	var give := int(q.event()["uids"][0])
	q.graft(give, old)
	t.check(R.counts(q.pouch(), old), "旧章自然件经嫁接计入")
	t.eq(q.eat(old), "", "生吃")
	t.eq(int(q.record["xp"]), 0, "旧章自然件只靠嫁接：0")
	var r := P.open(["06P4"])
	var now := P._add_piece(r.record, "honeydew", R.SRC_NATURAL, "n1")
	t.eq([r.eat(now), int(r.record["xp"])], ["", 3], "本章自然亲采：3")


static func run_own_pick(t: TestCase) -> void:
	t.begin("QA-Gardener-Eligibility 06P4 · own_pick 不读在手（进食先离手）；赠品、购买、自带、加工都不是亲采")
	var rec := P.open().record
	var gone := {"uid": 9, "id": "honeydew", "src": R.SRC_NATURAL, "ch": 1, "held": false}
	t.check(R.own_pick(rec, [], gone, 1), "已离手的本章自然件：仍是亲采")
	for src in [R.SRC_GIFT, R.SRC_SHOP, R.SRC_OWN, R.SRC_MADE]:
		t.check(not R.own_pick(rec, ["06P3", "06S2"], {"uid": 9, "id": "honeydew", "src": src, "ch": 1}, 1), "%s：不是亲采" % src)
