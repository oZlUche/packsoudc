## MOD-193 奖励暂存与腾位后入库（[Mod193Config] [Mod193Pending] [Mod193Run]），真实 GameFlow / MetaState.store_pending / 仓库 rescue / 券夹：
## 与原入库逐项对照（仓库、券夹、待存清单）；满仓临时加页、放不下的留待存、同名不同 UID、券与实物、重复进入、提醒关不碍入库、
## 存档失败同号补存、读回入库前那份再入一次、对账不过待核；待存与已入互斥、券只入账一次、无丢件、不新编 uid、教程领取等其余存档不动。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const P := preload("res://core/run/mod_193/mod193_pending.gd")
const PREFIX := "mod193_"


static func _rules(c: TestSupport.Content) -> MetaRules:
	var r: MetaRules = c.meta_rules.duplicate() if c.meta_rules != null else MetaRules.new()
	r.warehouse_size = Vector2i(2, 2)
	return r


static func _flow(c: TestSupport.Content, tag: String, keep := false) -> GameFlow:
	var f := Support.flow(c, PREFIX + tag, 10000.0, _rules(c), keep)
	Support.pass_tutorials(f)
	return f


static func _fits(def: ItemDef, page: Vector2i) -> bool:
	for rot in 4:
		var s := def.shape.size_rotated(rot)
		if s.x <= page.x and s.y <= page.y:
			return true
	return false


## {one: 1×1 可留的, ticket: 券, big: 一页放不下的可留的}
static func _defs(c: TestSupport.Content) -> Dictionary:
	var out := {}
	for id in c.items.all_ids():
		var d := c.items.get_def(id)
		if d == null or d.shape == null:
			continue
		if d.is_ticket():
			if not out.has("ticket"):
				out["ticket"] = d
			continue
		if not MetaState.keeps(d):
			continue
		if not out.has("one") and d.shape.cells_rotated(0).size() == 1:
			out["one"] = d
		if not out.has("big") and not _fits(d, Vector2i(2, 2)):
			out["big"] = d
	return out


## 塞满第一页，再按顺序放进待存：同名两件、券一张（叠 2）、一页放不下的一件。返回 {uids}
static func _setup(f: GameFlow, d: Dictionary, with_big := true) -> Dictionary:
	var meta := f.meta
	while true:
		var x := ItemInstance.create(d["one"], 0)
		x.uid = meta.allocate_uid()
		if not meta.warehouse.page(0).try_add(x, true):
			break
	var out := {}
	for k in ["a", "b"]:
		var it := ItemInstance.create(d["one"], 0)
		it.uid = meta.allocate_uid()
		meta.reward_pending.append(it)
		out[k] = it.uid
	var t := ItemInstance.create(d["ticket"], 0)
	t.uid = meta.allocate_uid()
	t.set_stack(2)
	meta.reward_pending.append(t)
	if with_big:
		var g := ItemInstance.create(d["big"], 0)
		g.uid = meta.allocate_uid()
		meta.reward_pending.append(g)
		out["big"] = g.uid
	return out


static func _m(f: GameFlow) -> Array:
	var d := f.meta.to_dict()
	return [JSON.stringify(d.get("warehouse")), JSON.stringify(d.get("reward_pending")), JSON.stringify(f.meta.tickets), d.get("next_uid", 0)]


## 存档里除了仓库、待存、券夹以外的部分（教程领取、修复单等）
static func _rest(f: GameFlow) -> String:
	var d := f.meta.to_dict()
	for k in ["warehouse", "reward_pending", "tickets"]:
		d.erase(k)
	return JSON.stringify(d)


static func _pair(tag: String, with_big := true) -> Array:
	var c := TestSupport.load_content("free_mode")
	var d := _defs(c)
	var out: Array = []
	for side in ["a", "b"]:
		ItemInstance.reset_uid_counter()
		var f := _flow(c, tag + side)
		_setup(f, d, with_big)
		out.append(f)
	out.append(d)
	out.append(c)
	return out


static func _done(tag: String) -> void:
	Support.cleanup(PREFIX + tag + "a")
	Support.cleanup(PREFIX + tag + "b")


static func run_config(t: TestCase) -> void:
	t.begin("MOD-193 · 配置：只有可选提醒 reward.pending_notice（默认开）；非布尔只停提醒；未知键留")
	t.eq(Mod193Config.from({}).notice_why(), "", "默认开")
	t.eq(Mod193Config.from({"reward.pending_notice": false}).notice_why(), "off", "关")
	var bad := Mod193Config.from({"reward.pending_notice": "x", "zz": 1})
	t.eq([bad.notice_why(), bad.unknown], ["invalid", {"zz": 1}], "非布尔 = invalid；未知键留")
	t.eq(Mod193Config.from_dict(bad.to_dict()).raw, bad.raw, "存读原样")


static func run_match(t: TestCase) -> void:
	t.begin("MOD-193 · 与原入库对照：满一页临时加页收两件同名、券入券夹、放不下的留待存；预期 = 实际；互斥、券一次、不新编 uid")
	var p := _pair("m")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var d: Dictionary = p[2]
	t.check(d.has("one") and d.has("ticket") and d.has("big"), "有 1 格件、券、一页放不下的件")
	var ids := {}
	for r in P.rows(b.meta):
		ids[int(r["uid"])] = String(r["def"])
	t.eq(P.rows(b.meta).size(), 4, "待存 4 行")
	var rest := _rest(b)
	var tk0 := b.meta.ticket_count(StringName(d["ticket"].id))
	var nu: int = b.meta.to_dict().get("next_uid", 0)
	var look := P.look(b)
	t.eq([bool(look["ok"]), look["stored"].size(), look["pocketed"], look["left"].size()], [true, 2, [{"def": String(d["ticket"].id), "n": 2}], 1], "预期：进仓 2、券 2、留 1")
	var cfg := Mod193Config.from({})
	var book := P.new_book()
	var r := P.store(b, cfg, book, "e1")
	a.meta.store_pending()
	a.save_meta()
	t.eq(r["why"], "", "入库 + 存档")
	t.eq(_m(b), _m(a), "与原入库一样（仓库、待存、券夹、uid）")
	var rc: Dictionary = r["receipt"]
	for k in ["stored", "pocketed", "left", "tickets", "pages_added"]:
		t.eq(JSON.stringify(rc[k]), JSON.stringify(look[k]), "回执 = 预期：" + k)
	t.check(int(rc["pages_added"]) >= 1, "第一页满：原 rescue 临时加页")
	var su: Array = rc["stored"].map(func(x: Dictionary) -> int: return int(x["uid"]))
	su.sort()
	t.eq(su.size(), 2, "同名两件按 UID 各一行")
	t.check(su[0] != su[1], "两件 UID 不同")
	for u in su:
		t.check(b.meta.warehouse.has_item(u) and not P.rows(b.meta).any(func(x: Dictionary) -> bool: return int(x["uid"]) == u), "进仓的不在待存：%d" % u)
	t.eq(b.meta.ticket_count(StringName(d["ticket"].id)), tk0 + 2, "券只入账一次（+2）")
	t.eq(int(b.meta.to_dict().get("next_uid", 0)), nu, "没新编 uid")
	t.eq(P.rows(b.meta).map(func(x: Dictionary) -> String: return String(x["def"])), [String(d["big"].id)], "放不下的留待存")
	t.eq(_rest(b), rest, "其余存档（教程领取、修复单等）不动")
	t.eq(r["notice"], {"stored": 2, "pocketed": 1, "left": 1}, "提醒开：给三项数")
	_done("m")


static func run_repeat(t: TestCase) -> void:
	t.begin("MOD-193 · 重复进入：同号重发 = 原回执不再入；换号 = 只剩放不下的那件，与原入库再来一次一样；没待存 = nothing")
	var p := _pair("r")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var cfg := Mod193Config.from({})
	var book := P.new_book()
	P.store(b, cfg, book, "e1")
	a.meta.store_pending()
	a.save_meta()
	var m1 := _m(b)
	t.eq([P.store(b, cfg, book, "e1")["why"], _m(b)], [P.PREFIX + P.X_DONE, m1], "同号：原回执，不动")
	var r2 := P.store(b, cfg, book, "e2")
	a.meta.store_pending()
	a.save_meta()
	t.eq([r2["why"], r2["receipt"]["stored"].size(), r2["receipt"]["left"].size()], ["", 0, 1], "换号：放不下的仍留")
	t.eq(_m(b), _m(a), "与原再入一次一样（原 rescue 失败也会加空页，见记录）")
	var q := _pair("r2", false)
	var b2: GameFlow = q[1]
	P.store(b2, cfg, book, "f1")
	t.eq(P.store(b2, cfg, book, "f2")["why"], P.PREFIX + P.X_NONE, "全进了：再进入 = 没待存")
	t.eq(P.look(b2)["why"], P.PREFIX + P.X_NONE, "预期：没待存")
	t.eq(P.store(b2, cfg, book, "")["why"], P.PREFIX + P.X_NO_RID, "没请求号拒")
	_done("r")
	_done("r2")


static func run_notice_off(t: TestCase) -> void:
	t.begin("MOD-193 · 提醒关 / 非布尔：不给提醒，入库照常，与提醒开结果一样")
	var p := _pair("n")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	P.store(a, Mod193Config.from({}), P.new_book(), "e1")
	var rb := P.store(b, Mod193Config.from({"reward.pending_notice": false}), P.new_book(), "e1")
	t.eq([rb["why"], rb["notice"], String(rb["receipt"]["notice_off"])], ["", {}, "off"], "关：没提醒，入了库")
	t.eq(_m(b), _m(a), "关与开入库一样")
	var q := _pair("n2")
	var rq := P.store(q[1], Mod193Config.from({"reward.pending_notice": 3}), P.new_book(), "e1")
	t.eq([rq["why"], rq["notice"], String(rq["receipt"]["notice_off"])], ["", {}, "invalid"], "非布尔：只停提醒")
	t.eq(_m(q[1]), _m(a), "同")
	_done("n")
	_done("n2")


static func run_save_retry(t: TestCase) -> void:
	t.begin("MOD-193 · 存档失败：记 unsaved；同号重试只补存不再入；读回入库前那份 = 再入一次，券仍只入一次")
	var p := _pair("s")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var d: Dictionary = p[2]
	var c: TestSupport.Content = p[3]
	t.check(b.save_meta(), "先存入库前那份")
	var cfg := Mod193Config.from({})
	var book := P.new_book()
	var r := P.store(b, cfg, book, "e1", {"save": func() -> bool: return false})
	t.eq([r["why"], String(book["jobs"]["e1"]["state"])], [P.PREFIX + P.X_UNSAVED, "unsaved"], "存档失败：unsaved")
	a.meta.store_pending()
	t.eq(_m(b), _m(a), "内存里已入库一次")
	var m1 := _m(b)
	t.eq(P.store(b, cfg, book, "e1", {"save": func() -> bool: return false})["why"], P.PREFIX + P.X_UNSAVED, "再失败：仍 unsaved")
	var r2 := P.store(b, cfg, book, "e1")
	t.eq([r2["why"], bool(r2["receipt"]["saved_late"]), _m(b)], ["", true, m1], "同号补存：不再入")
	var disk := MetaSave.read(c.items, b.meta_path, b.meta_rules)
	t.eq([JSON.stringify(disk.tickets), P.rows(disk).size()], [JSON.stringify(b.meta.tickets), 1], "读回：券一次、留 1")
	# 读回入库前那份（存档没写成就退出）
	var q := _pair("s2")
	var b2: GameFlow = q[1]
	var a2: GameFlow = q[0]
	b2.save_meta()
	var bk := P.new_book()
	P.store(b2, cfg, bk, "e1", {"save": func() -> bool: return false})
	var back := Mod193Run.round_trip(cfg, bk)
	b2.meta = MetaSave.read(c.items, b2.meta_path, b2.meta_rules)
	t.eq(P.rows(b2.meta).size(), 4, "读回：入库前那份（待存 4）")
	var r3 := P.store(b2, back[0], back[1], "e1")
	a2.meta.store_pending()
	t.eq(r3["why"], "", "同号：认出是入库前那份，再入一次")
	t.eq(_m(b2), _m(a2), "与原入一次一样（券 +2 一次）")
	t.eq(b2.meta.ticket_count(StringName(d["ticket"].id)), a2.meta.ticket_count(StringName(d["ticket"].id)), "券只入一次")
	# unsaved 后档又变了（既非入库前也非入库后）
	var q3 := _pair("s3")
	var b3: GameFlow = q3[1]
	var bk3 := P.new_book()
	P.store(b3, cfg, bk3, "e1", {"save": func() -> bool: return false})
	b3.meta.add_ticket(StringName(d["ticket"].id), 1)
	var m3 := _m(b3)
	t.eq([P.store(b3, cfg, bk3, "e1")["why"], _m(b3), String(bk3["jobs"]["e1"]["why"])], [P.PREFIX + P.X_CHECK, m3, P.X_CHANGED], "档又变了：待核，不补存不再入")
	_done("s")
	_done("s2")
	_done("s3")


static func run_check(t: TestCase) -> void:
	t.begin("MOD-193 · 对账不过：待核；同号再来仍待核；回执本两轮存读一致")
	var p := _pair("k")
	var b: GameFlow = p[1]
	var cfg := Mod193Config.from({})
	var book := P.new_book()
	var r := P.store(b, cfg, book, "e1", {"break_check": "test"})
	t.eq([r["why"], String(book["jobs"]["e1"]["state"])], [P.PREFIX + P.X_CHECK + ":test", "check"], "待核")
	t.eq(P.store(b, cfg, book, "e1")["why"], P.PREFIX + P.X_CHECK, "再来仍待核")
	var back := Mod193Run.round_trip(cfg, book)
	var back2 := Mod193Run.round_trip(back[0], back[1])
	t.eq(JSON.stringify(back2[1]), JSON.stringify(back[1]), "两轮存读一致")
	t.eq(JSON.stringify(Mod193Run.restore({})[1]), JSON.stringify(P.new_book()), "旧档没有 mod193：空本")
	_done("k")
