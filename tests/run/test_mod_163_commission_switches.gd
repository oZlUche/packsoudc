extends RefCounted
## MOD-163：委托汇入与告示栏独立子键。键表、步骤决定与原宿主差异；真实一局在局外副本上按四组合与总关预演，
## 对照原宿主结算（全开、总关）、战败、计时到期、首次开放、同局重复、两轮读档。

const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const T10 := preload("res://tests/run/test_mod_10_settle.gd")
const K := preload("res://core/run/mod_163/mod163_keys.gd")
const ST := preload("res://core/run/mod_163/mod163_steps.gd")
const F := preload("res://core/run/mod_163/mod163_flow.gd")
const R := preload("res://core/run/mod_163/mod163_run.gd")
const R342 := preload("res://tests/meta/test_reputation_342.gd")
const PREFIX := "mod163_"

const COMBOS := [
	["全开", {}],
	["只停汇入", {K.MERGE: false}],
	["只停告示栏", {K.BOARD: false}],
	["两子都停", {K.MERGE: false, K.BOARD: false}],
	["总关子开", {K.MASTER: false, K.MERGE: true, K.BOARD: true}],
]


static func _row(res: Dictionary, id: String) -> Dictionary:
	for r in res["steps"]:
		if r["id"] == id:
			return r
	return {}


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-163 · 键表：缺子项继承、总关不能反开、子项非布尔只停该项；差异只在两步")
	var r := K.resolve({})
	t.check(K.on(r, K.MERGE) and K.on(r, K.BOARD), "全缺：子项继承开")
	t.eq(r[K.MERGE]["source"], K.SRC_INHERIT, "来源 inherit")
	r = K.resolve({K.MASTER: false, K.MERGE: true, K.BOARD: true})
	t.check(not K.on(r, K.MERGE) and not K.on(r, K.BOARD), "总关：子项不能反开")
	t.eq(r[K.MERGE]["why"], K.WHY_MASTER_OFF, "原因 master_off")
	r = K.resolve({K.MASTER: false})
	t.eq(r[K.BOARD]["source"], K.SRC_INHERIT, "总关缺子项：继承")
	t.check(not K.on(r, K.BOARD), "继承关")
	r = K.resolve({K.MERGE: "no"})
	t.check(not K.on(r, K.MERGE), "汇入非布尔：停")
	t.eq(r[K.MERGE]["why"], K.WHY_BAD, "原因 bad_value")
	t.check(K.on(r, K.BOARD) and K.on(r, K.MASTER), "其它项不受影响")
	r = K.resolve({K.MASTER: "x"})
	t.check(K.on(r, K.MASTER) and K.on(r, K.MERGE), "总键非布尔：沿 MOD-05 原处理（按未配置）")
	t.eq(ST.differences(K.resolve({})), [], "全开：与原宿主无差异")
	t.eq(ST.differences(K.resolve({K.MASTER: false})), [], "总关：与原宿主无差异")
	var d := ST.differences(K.resolve({K.MERGE: false}))
	t.eq(d.map(func(x): return x["id"]), [ST.MERGE], "只停汇入：差异仅汇入")
	d = ST.differences(K.resolve({K.BOARD: false}))
	t.eq(d.map(func(x): return x["id"]), [ST.BOARD_REFRESH, ST.BOARD_FIRST], "只停告示栏：差异仅两步告示栏")
	var rr := K.resolve({K.MERGE: false, K.BOARD: false})
	for id in [ST.FORMAL, ST.ARRIVE, ST.FACILITIES]:
		t.eq(ST.decide(rr, id)["why"], ST.WHY_REQUIRED, "%s 必需" % id)
	t.check(ST.decide(rr, ST.AUTO_TAKE)["run"], "停两子项不连带自动接单")
	t.eq(ST.decide(rr, "nope")["why"], "unknown", "未登记的步不跑")
	t.eq((R.dump({})[R.KEY]["steps"] as Array).size(), ST.STEPS.size(), "导出每步一行")


## 后勤部队到了、开了常规（告示栏能贴）
static func _open(c: TestSupport.Content, tag: String) -> GameFlow:
	var f := T10._flow(c, tag, false)
	R342._open_legion(f.meta.commissions)
	f.meta.commissions.arrived["legion"] = 0
	f.meta.market_seed = 7
	Commissions.active = f.meta.commissions
	return f


static func _ready(c: TestSupport.Content, tag: String, seed_: int, walk: bool, win: bool) -> GameFlow:
	var f := _open(c, tag)
	NoticeBoard.first_fill(f.meta)
	for nid in NoticeBoard.posted(f.meta.commissions):     # 接一张纸条：这一局带着委托（汇入有东西可并）
		if f.take_commission(StringName(nid)) == "":
			break
	var s := f.begin_direct(c.chapter, seed_)
	if s == null:
		return null
	f.pick_spawn(s.map.entry_ids[0])
	if walk:
		f.step_to(s.map.neighbors(s.map.entry_ids[0])[0])
		S.settle(f)
	if win:
		s.force_extract()
	else:
		s.fail(&"time_out")
	return f


static func run_settle(t: TestCase) -> void:
	t.begin("MOD-163 · 撤离：四组合 + 总关预演；全开 / 总关与原宿主结算的委托簿逐项一致；撤离数与到来各组合相同")
	ItemInstance.reset_uid_counter()
	var c := GF._content()
	var seed_ := int(GF._seed_with(c, &"battle").get("seed", 3))
	var f := _ready(c, "settle", seed_, true, true)
	t.not_null(f, "开局撤离")
	if f == null:
		return
	var real_before := f.meta.to_dict()
	var notes0: Dictionary = f.meta.commissions.notes.duplicate(true)
	var pins0: Array = f.meta.commissions.pins.duplicate()
	var res := {}
	for cs in COMBOS:
		res[cs[0]] = F.settle(f, cs[1])
	t.eq(f.meta.to_dict(), real_before, "预演不动真局外")
	var on: Dictionary = res["全开"]
	t.check(_row(on, ST.FORMAL)["run"], "全开：记撤离数")
	for cs in COMBOS:
		var r: Dictionary = res[cs[0]]
		t.eq(r["formal"], on["formal"], "%s：撤离数相同" % cs[0])
		t.eq(r["arrived"], on["arrived"], "%s：到来相同" % cs[0])
		t.eq(r["book"]["arrived"], on["book"]["arrived"], "%s：到来记录相同" % cs[0])
	t.check(not notes0.is_empty(), "栏上原有 %d 张纸条" % notes0.size())
	for name in ["只停告示栏", "两子都停", "总关子开"]:
		var r: Dictionary = res[name]
		t.eq(r["book"]["notes"], notes0, "%s：纸条不扣时限" % name)
		t.eq(r["book"]["pins"], pins0, "%s：不补位" % name)
		t.check(not _row(r, ST.BOARD_REFRESH)["run"], "%s：告示栏步骤不跑" % name)
	for name in ["只停汇入", "两子都停", "总关子开"]:
		var r: Dictionary = res[name]
		t.eq(r["merged"], {}, "%s：不汇入" % name)
		t.check(not _row(r, ST.MERGE)["run"], "%s：汇入步骤不跑" % name)
	t.eq(res["只停汇入"]["book"]["notes"], on["book"]["notes"], "只停汇入：告示栏与全开同样刷新")
	t.check(not (on["merged"] as Dictionary).is_empty(), "全开：汇入了 %s" % [on["merged"]])
	var entries0: Variant = (real_before["commissions"] as Dictionary).get("entries") if real_before.get("commissions") is Dictionary else f.meta.commissions.to_dict()["entries"]
	for name in ["只停汇入", "两子都停", "总关子开"]:
		t.eq(res[name]["book"]["entries"], entries0, "%s：旧计数与进度原样" % name)
	t.eq(res["只停告示栏"]["book"]["entries"], on["book"]["entries"], "只停告示栏：汇入与全开一样")
	t.eq(_row(res["总关子开"], ST.MERGE)["why"], K.WHY_MASTER_OFF, "总关：原因 master_off")
	# 原宿主：全开
	var host_on := _ready(c, "host_on", seed_, true, true)
	host_on._settle_run()
	var cand_on := F.settle(f, {})
	t.eq(cand_on["book"], host_on.meta.commissions.to_dict(), "全开：候选 = 原宿主")
	var host_off := _ready(c, "host_off", seed_, true, true)
	host_off.module_switches = {K.MASTER: false}
	host_off._settle_run()
	t.eq(F.settle(f, {K.MASTER: false})["book"], host_off.meta.commissions.to_dict(), "总关：候选 = 原宿主")
	# 同局重复：宿主结过之后再预演
	var dup := F.settle(host_on, {})
	t.eq(_row(dup, ST.MERGE)["why"], F.WHY_DUPLICATE, "同局重复：duplicate")
	t.eq(dup["book"], host_on.meta.commissions.to_dict(), "同局重复：一项不动")
	# 两轮读档：局外存读两次，预演同结果
	var m := f.meta
	for i in 2:
		var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), c.items, f.meta_rules, f.tech_defs)
		f.meta = back
		m = back
	for cs in COMBOS:
		t.eq(F.settle(f, cs[1])["book"], res[cs[0]]["book"], "两轮读档：%s 同结果" % cs[0])
	for tag in ["settle", "host_on", "host_off"]:
		S.cleanup(PREFIX + tag)
		S.cleanup("mod10_" + tag)


static func run_defeat_expire(t: TestCase) -> void:
	t.begin("MOD-163 · 战败不记撤离数；计时到期只在告示栏开时撤下；首次开放只在告示栏开时补位")
	ItemInstance.reset_uid_counter()
	var c := GF._content()
	var seed_ := int(GF._seed_with(c, &"battle").get("seed", 3))
	var f := _ready(c, "lose", seed_, true, false)
	if f == null:
		t.check(false, "开局")
		return
	var r := F.settle(f, {})
	t.check(not _row(r, ST.FORMAL)["run"], "战败：不记撤离数")
	t.eq(_row(r, ST.FORMAL)["why"], F.WHY_NOT_EXTRACTED, "原因 not_extracted")
	t.eq(r["formal"], f.meta.commissions.formal_extractions, "撤离数不变")
	var book := f.meta.commissions
	var nid := ""
	for p in book.pins:
		if String(p) != "" and book.state_of(StringName(String(p))) == "":
			nid = String(p)
			break
	t.check(nid != "", "栏上有纸条")
	if nid != "":
		book.notes[nid]["left"] = 1
		var on := F.settle(f, {})
		var off := F.settle(f, {K.BOARD: false})
		t.check(int(on["board"].get("expired", 0)) >= 1, "开：到期撤下")
		t.check(not (on["book"]["notes"] as Dictionary).has(nid), "开：纸条没了")
		t.eq(int(off["book"]["notes"][nid]["left"]), 1, "关：时限不扣")
	# 首次开放：栏还没贴过
	var g := _open(c, "first")
	var c_on := F.camp(g, {})
	var c_off := F.camp(g, {K.BOARD: false})
	var c_master := F.camp(g, {K.MASTER: false})
	t.eq(c_off["posted"], 0, "告示栏关：首次不补位")
	t.eq(c_off["book"]["board_init"], g.meta.commissions.board_init, "告示栏关：不标已贴")
	t.eq(c_off["taken"], c_on["taken"], "告示栏关：自动接单照旧")
	t.eq(c_master["taken"], [] as Array[StringName], "总关：不自动接单")
	t.eq(_row(c_master, ST.BOARD_FIRST)["why"], K.WHY_MASTER_OFF, "总关：首次补位 master_off")
	t.check(int(c_on["posted"]) == int(NoticeBoard.first_fill(F.copy_meta(g))), "开：与原首次补位同数（%d）" % int(c_on["posted"]))
	t.eq(g.meta.commissions.board_init, false, "预演不标真局外")
	for tag in ["lose", "first"]:
		S.cleanup("mod10_" + tag)
