## MOD-120 散货锁定与换货保留（[Mod120Lock] [Mod120Run]），真实 GameFlow / Market 经 MOD-05 宿主：
## 锁两格后付费刷新、返营、解锁、同名换代、售出、越界和摊位缩减；原位保留、锁位排除、种子与次数；
## 停换货不清锁、不碍购买；停集市拒绝新写；重复设置不翻转。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const L := preload("res://core/run/mod_120/mod120_lock.gd")
const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const PREFIX := "mod120_"


static func _flow(tag: String, lv := 1) -> GameFlow:
	var c := TestSupport.load_content("free_mode")
	var f := Support.flow(c, PREFIX + tag)
	Support.pass_tutorials(f)
	f.meta.funds = 100000
	f.meta.facility_levels[Market.ID] = lv
	f.after_run_market()
	return f


static func _plain(f: GameFlow) -> int:
	for i in f.meta.market_stock.size():
		var d := Market.def_at(f.meta, f.items, i)
		if d != null and not d.is_bag and not Market.is_sold(f.meta, i):
			return i
	return -1


static func _ids(f: GameFlow) -> Array:
	return f.meta.market_stock.map(func(r: Dictionary) -> String: return String(r["id"]))


static func run_lock_refresh_return(t: TestCase) -> void:
	t.begin("MOD-120 · 锁两格 → 付费刷新 → 返营：原位保留、锁位不重抽、种子 +1、次数照原规则；重复设置不翻转")
	var f := _flow("a")
	var run := Mod120Run.open(f)
	var n := f.meta.market_stock.size()
	t.check(n >= 3, "散货摊 %d 格" % n)
	for i in [0, 2]:
		var r := run.set_lock(i, true, run.ticket_of(i))
		t.eq([r["why"], r["result"]], ["", L.LOCKED], "锁第 %d 格" % i)
	var again := run.set_lock(0, true, run.ticket_of(0))
	t.eq([again["why"], again["result"], Market.is_locked(f.meta, 0)], ["", L.SAME, true], "重复设锁：不动，不翻回")
	var plan := run.keep_plan()
	t.eq(plan["kept"].map(func(k: Dictionary) -> int: return int(k["slot"])), [0, 2], "预演：保证保留 0、2")
	var seed0 := f.meta.market_seed
	var funds0 := f.meta.funds
	t.eq([f.meta.market_seed, f.meta.funds], [seed0, funds0], "预演不抽、不收")
	var keep := [f.meta.market_stock[0]["id"], f.meta.market_stock[2]["id"]]
	t.eq(Mod05CampHost.new(f, K.snapshot({})).refresh_market(), "", "付费刷新（原入口）")
	t.eq(run.check_after(plan), "", "换后对照：原位同货仍锁、新货不重复、没多锁")
	t.eq([f.meta.market_seed, f.meta.market_refreshes], [seed0 + 1, 1], "种子 +1，次数 +1")
	t.eq([f.meta.market_stock[0]["id"], f.meta.market_stock[2]["id"]], keep, "两格原位")
	var ids := _ids(f)
	t.eq([ids.count(keep[0]), ids.count(keep[1])], [1, 1], "锁位排除：新货里不再出这两件")
	var plan2 := run.keep_plan()
	Mod05CampHost.new(f, K.snapshot({})).after_run_market()
	t.eq([run.check_after(plan2), f.meta.market_seed, f.meta.market_refreshes], ["", seed0 + 2, 0], "返营免费换：保留、种子 +1、次数归零")
	# 解锁
	var u := run.set_lock(2, false, run.ticket_of(2))
	t.eq([u["why"], u["result"], Market.is_locked(f.meta, 2)], ["", L.UNLOCKED, false], "解锁")
	t.eq(run.set_lock(2, false, run.ticket_of(2))["result"], L.SAME, "重复解锁：不动")
	# 对照：原 toggle_lock 连点两次 = 翻回去
	var was := Market.is_locked(f.meta, 1)
	Market.toggle_lock(f.meta, 1)
	Market.toggle_lock(f.meta, 1)
	t.eq(Market.is_locked(f.meta, 1), was, "对照：原入口连点两次翻回原样")
	Support.cleanup(PREFIX + "a")


static func run_stale_sold_invalid(t: TestCase) -> void:
	t.begin("MOD-120 · 同名换代、售出、越界：分开报，一格不动")
	var f := _flow("b")
	var run := Mod120Run.open(f)
	run.set_lock(0, true, run.ticket_of(0))
	var old := run.ticket_of(0)
	f.after_run_market()
	t.eq(String(f.meta.market_stock[0]["id"]), String(old["id"]), "锁着的那格换后同名")
	var st := JSON.stringify(f.meta.market_stock)
	var r := run.set_lock(0, false, old)
	t.eq([r["why"], JSON.stringify(f.meta.market_stock)], [L.PREFIX + L.X_STALE, st], "同名换代：旧凭据过期，不动")
	var i := _plain(f)
	if i == 0:
		run.set_lock(0, false, run.ticket_of(0))
	var tk := run.ticket_of(i)
	run.set_lock(i, true, tk)
	t.eq(f.buy_market(i), "", "买走（原入口）")
	t.eq([Market.is_sold(f.meta, i), Market.is_locked(f.meta, i)], [true, false], "原规则：买走就解锁")
	var st2 := JSON.stringify(f.meta.market_stock)
	t.eq([run.set_lock(i, true, run.ticket_of(i))["why"], JSON.stringify(f.meta.market_stock)], [L.PREFIX + L.X_SOLD, st2], "已售：拒")
	t.eq(run.set_lock(99, true, {"gen": f.meta.market_seed, "slot": 99, "id": "x"})["why"], L.PREFIX + L.X_INVALID, "越界：无效格")
	t.eq(run.set_lock(1, true, {"gen": f.meta.market_seed, "slot": 2, "id": "x"})["why"], L.PREFIX + L.X_BAD, "凭据格号不符")
	t.eq(run.set_lock(1, true, {})["why"], L.PREFIX + L.X_BAD, "没凭据")
	Support.cleanup(PREFIX + "b")


static func run_shrink(t: TestCase) -> void:
	t.begin("MOD-120 · 摊位缩减：锁在缩掉的格上 = 预演列为丢失，换后原规则也不留")
	var f := _flow("c", 2)
	var run := Mod120Run.open(f)
	var n2 := f.meta.market_stock.size()
	var n1 := f.market().slots_at(1)
	t.check(n2 > n1, "2 级 %d 格 > 1 级 %d 格" % [n2, n1])
	run.set_lock(0, true, run.ticket_of(0))
	run.set_lock(n2 - 2, true, run.ticket_of(n2 - 2))
	var lost_id := String(f.meta.market_stock[n2 - 2]["id"])
	var plan := run.keep_plan(1)
	t.eq([plan["slots_after"], plan["kept"].size(), plan["lost"]], [n1, 1, [{"slot": n2 - 2, "id": lost_id, "why": "shrunk"}]], "预演：缩掉的那格丢")
	f.meta.facility_levels[Market.ID] = 1
	f.after_run_market()
	t.eq([run.check_after(plan), f.meta.market_stock.size()], ["", n1], "换后与预演一致")
	Support.cleanup(PREFIX + "c")


static func run_switches(t: TestCase) -> void:
	t.begin("MOD-120 · 停换货不清锁、不碍购买；停集市 / 坏值拒绝新写")
	var f := _flow("d")
	var run := Mod120Run.open(f)
	run.set_lock(1, true, run.ticket_of(1))
	var st := JSON.stringify(f.meta.market_stock)
	var seed0 := f.meta.market_seed
	var host := Mod05CampHost.new(f, K.snapshot({K.BARTER: false}))
	t.eq([host.after_run_market(), JSON.stringify(f.meta.market_stock), f.meta.market_seed], [false, st, seed0], "停换货：返营不换、锁还在、种子不动")
	t.check(host.refresh_market() != "", "停换货：付费换货拒")
	var i := _plain(f)
	if i == 1:
		i = 0
	t.eq(f.buy_market(i), "", "停换货：照样买")
	var off := Mod120Run.open(f, {K.MARKET: false})
	var st2 := JSON.stringify(f.meta.market_stock)
	t.eq([off.set_lock(1, false, off.ticket_of(1))["why"], JSON.stringify(f.meta.market_stock)], [L.PREFIX + L.X_OFF + ":disabled", st2], "停集市：拒")
	t.eq(Mod120Run.open(f, {K.MARKET: "no"}).set_lock(1, false, run.ticket_of(1))["why"], L.PREFIX + L.X_OFF + ":invalid", "坏值：只停本项")
	t.eq(Mod120Run.open(f, {K.BARTER: false}).set_lock(1, false, run.ticket_of(1))["result"], L.UNLOCKED, "停换货仍能解锁")
	# 存读：锁随原存档
	run.set_lock(1, true, run.ticket_of(1))
	f.save_meta()
	var back := MetaState.from_dict(f.meta.to_dict(), f.items, f.meta_rules, f.tech_defs)
	t.eq([JSON.stringify(back.market_stock), back.market_seed], [JSON.stringify(f.meta.market_stock), f.meta.market_seed], "读回锁态与代次一致")
	Support.cleanup(PREFIX + "d")
