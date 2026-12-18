## MOD-226 行动耗时与事件原因的同步传递（[Mod226Config] [Mod226Relay] [Mod226Run]），真实 ActionClock / 真实 free_mode 开局移动：
## 逐笔对照原因、累计与原 advanced 顺序；免费与负数、同一步连续花费、监听内嵌套 spend、读回再花费；
## 原 last_reason 在 advanced 里读到的是上一笔（对照），本层不串笔；不多推侵蚀，不把上局原因带入新局。
extends RefCounted

const R := preload("res://core/run/mod_226/mod226_relay.gd")
const CS := preload("res://tests/run/test_character_skills.gd")


## 收 relay.step 与原 advanced（顺序合在一张表里）
static func tap(clock: ActionClock, relay: Mod226Relay) -> Array:
	var trail: Array = []
	clock.advanced.connect(func(total: int, delta: int) -> void: trail.append(["adv", total, delta, String(clock.last_reason())]))
	relay.step.connect(func(total: int, delta: int, reason: StringName, source: String) -> void: trail.append(["step", total, delta, String(reason), source]))
	return trail


static func run_config(t: TestCase) -> void:
	t.begin("MOD-226 · 开关：缺省开，关 / 非布尔只停原因明细，未知键留着")
	t.eq(Mod226Config.from({}).why(), "", "缺省开")
	t.eq(Mod226Config.from({"clock.reason_detail": false}).why(), "off", "关")
	t.eq(Mod226Config.from({"clock.reason_detail": 0}).why(), "invalid", "非布尔")
	t.eq(Mod226Config.from({"a.b": 1}).unknown, {"a.b": 1}, "未知键原样留")
	t.eq(Mod226Run.restore(Mod226Run.save(Mod226Config.from({"clock.reason_detail": false}))).why(), "off", "开关存读")
	t.eq(Mod226Run.restore({}).why(), "", "旧档：开")


## 同一步连续花费：每笔原因跟自己走；原 last_reason 在 advanced 里是上一笔
static func run_sequence(t: TestCase) -> void:
	t.begin("MOD-226 · 连续花费：原因不串笔")
	var clock := ActionClock.new(0)
	var relay := Mod226Relay.new()
	relay.attach(clock)
	var trail := tap(clock, relay)
	relay.spend(2, &"step")
	relay.spend(1, &"search")
	relay.spend(3, &"wait")
	t.eq(relay.rows.map(func(r: Dictionary) -> Array: return [r["total"], r["delta"], r["reason"], r["source"]]),
		[[2, 2, "step", "relay"], [3, 1, "search", "relay"], [6, 3, "wait", "relay"]], "逐笔：累计、本次、原因同一次")
	var adv: Array = trail.filter(func(x: Array) -> bool: return x[0] == "adv").map(func(x: Array) -> String: return x[3])
	t.eq(adv, ["", "step", "search"], "对照：原 advanced 里读 last_reason 拿到的是上一笔")
	t.eq(clock.last_reason(), &"wait", "原 last_reason 照原样后写")
	t.eq(clock.total, 6, "时钟照走")
	var order: Array = trail.map(func(x: Array) -> String: return x[0])
	t.eq(order, ["step", "adv", "step", "adv", "step", "adv"], "每笔：本层与原监听在同一次发出里，一笔一笔不交错")


## 免费与负数：不花、不发、不记
static func run_free(t: TestCase) -> void:
	t.begin("MOD-226 · 免费与负数")
	var clock := ActionClock.new(4)
	var relay := Mod226Relay.new()
	relay.attach(clock)
	var trail := tap(clock, relay)
	relay.spend(0, &"free_step")
	relay.spend(-2, &"back")
	t.eq([clock.total, trail.size(), relay.rows.size()], [4, 0, 0], "0 / 负数：不花、不发、不记")
	relay.spend(1, &"step")
	t.eq(relay.rows[0]["reason"], "step", "之后那一笔原因是自己的，不是免费那笔")


## 监听里嵌套 spend：内外各认各的
static func run_nested(t: TestCase) -> void:
	t.begin("MOD-226 · 监听内嵌套 spend")
	var clock := ActionClock.new(0)
	var box := {"done": false}
	var relay := Mod226Relay.new()
	# 先接的原有监听：第一次花费时再花 2（例如走到点上触发了扎营）
	clock.advanced.connect(func(_total: int, _delta: int) -> void:
		if not bool(box["done"]):
			box["done"] = true
			relay.spend(2, &"camp"))
	relay.attach(clock)
	relay.spend(3, &"step")
	var got: Array = relay.rows.map(func(r: Dictionary) -> Array: return [r["total"], r["delta"], r["reason"]])
	t.eq(got, [[3, 3, "step"], [5, 2, "camp"]], "本层排在最前：外层先记（累计 3），内层后记（累计 5），各带自己的原因")
	t.eq(clock.total, 5, "时钟 3 + 2")
	# 监听里直接调原 spend（没走本层）：原因不明，不拿外层或上一笔补
	var c2 := ActionClock.new(0)
	var b2 := {"done": false}
	c2.advanced.connect(func(_total: int, _delta: int) -> void:
		if not bool(b2["done"]):
			b2["done"] = true
			c2.spend(3, &"direct"))
	var r2 := Mod226Relay.new()
	r2.attach(c2)
	r2.spend(3, &"step")
	var got2: Array = r2.rows.map(func(r: Dictionary) -> Array: return [r["total"], r["delta"], r["reason"], r["source"]])
	t.eq(got2, [[3, 3, "step", "relay"], [6, 3, "?", "direct"]], "同数目的直接嵌套：外层认领过了，直接那笔记「不明」")


## 对照：原 advanced 排在嵌套监听后面的，收到的是嵌套之后的累计（原信号的传参就是这样）；本层不受影响
static func run_original_total(t: TestCase) -> void:
	t.begin("MOD-226 · 原 advanced 嵌套后累计对照")
	var clock := ActionClock.new(0)
	var box := {"done": false}
	clock.advanced.connect(func(_total: int, _delta: int) -> void:
		if not bool(box["done"]):
			box["done"] = true
			clock.spend(2, &"camp"))
	var late: Array = []
	clock.advanced.connect(func(total: int, delta: int) -> void: late.append([total, delta]))
	var relay := Mod226Relay.new()
	relay.attach(clock)     # 挂上后本层排最前，原两个监听先后不变
	relay.spend(3, &"step")
	t.eq(late, [[5, 2], [5, 3]], "原：排在后面的监听收到外层那次时累计已是 5（不是 3）")
	t.eq(relay.rows.map(func(r: Dictionary) -> Array: return [r["total"], r["delta"], r["reason"]]), [[3, 3, "step"], [5, 2, "?"]], "本层：外层累计 3；嵌套那笔直接调原 spend，原因不明")
	t.eq(clock.advanced.get_connections().size(), 3, "两个原监听都还在")


## 停原因明细：时间照走，原因空着
static func run_off(t: TestCase) -> void:
	t.begin("MOD-226 · 停原因明细不停时间")
	var clock := ActionClock.new(0)
	var relay := Mod226Relay.new()
	relay.attach(clock, Mod226Config.from({"clock.reason_detail": false}))
	relay.spend(2, &"step")
	t.eq([clock.total, relay.rows[0]["delta"], relay.rows[0]["reason"]], [2, 2, ""], "关：时间照走、消费者照收本次与累计、原因空")
	t.eq(clock.last_reason(), &"step", "原 last_reason 照写")
	relay.cfg = Mod226Config.from({"clock.reason_detail": "x"})
	relay.spend(1, &"wait")
	t.eq([clock.total, relay.rows[1]["reason"]], [3, ""], "非布尔：同样只停原因")


## 读回再花费；跨局不带原因
static func run_reload(t: TestCase) -> void:
	t.begin("MOD-226 · 读回再花费与跨局")
	var clock := ActionClock.new(0)
	var relay := Mod226Relay.new()
	relay.attach(clock)
	relay.spend(4, &"step")
	var d := clock.to_dict()
	for i in 2:
		var back := ActionClock.from_dict(JSON.parse_string(JSON.stringify(d)))
		t.eq([back.total, String(back.last_reason())], [4 + i, ""], "第 %d 轮读回：累计在、原 last_reason 不进存档" % (i + 1))
		relay.attach(back)
		t.check(not clock.advanced.is_connected(relay._on_advanced), "第 %d 轮：从旧钟上摘掉" % (i + 1))
		var before := relay.rows.size()
		relay.spend(1, &"search")
		t.eq(relay.since(before).map(func(r: Dictionary) -> Array: return [r["total"], r["reason"]]), [[5 + i, "search"]], "第 %d 轮读回后再花：原因是这一笔的" % (i + 1))
		d = back.to_dict()
		clock = back
	var fresh := Mod226Relay.new()
	var nc := ActionClock.new(0)
	fresh.attach(nc)
	nc.spend(1)
	t.eq(fresh.rows[0]["reason"], "?", "新局第一笔直接花：不明，不带上局的 search")


## 真实开局移动：原 travel.apply 直接调原 spend（不明）；接上本层的节点行动有原因；侵蚀与时钟和不挂本层的同局一样
static func run_real_move(t: TestCase) -> void:
	t.begin("MOD-226 · 真实移动接节点行动")
	var c := TestSupport.load_content("free_mode")
	var a := CS._start(c, null)
	var b := CS._start(c, null)
	var relay := Mod226Relay.new()
	relay.attach(a.travel.clock)
	var moves := a.travel.available_moves()
	t.check(not moves.is_empty(), "前提：有路可走")
	var to: int = moves[0]
	var ok_a := a.travel.step_to(to)
	var ok_b := b.travel.step_to(to)
	t.eq(ok_a, ok_b, "两局同样走一步")
	if a.travel.is_holding():
		a.travel.finish_arrival()
		b.travel.finish_arrival()
	var cost := int(a.travel.last_cost)
	if cost > 0:
		t.eq([relay.rows[0]["delta"], relay.rows[0]["source"], relay.rows[0]["reason"]], [cost, "direct", "?"], "原 apply 直接花：记本次，原因不明（不拿 last_reason 补）")
	else:
		t.eq(relay.rows.size(), 0, "这一步免费：不记")
	var before := relay.rows.size()
	# 节点行动（宿主接线后 wait 改走 relay.spend）：照原 wait 的顺序 —— 先花，再推侵蚀，再结算脚下
	relay.spend(2, &"search")
	if a.travel.erosion != null:
		a.travel.erosion.on_action(a.travel.clock, a.map)
		if a.map.has_node(a.travel.current_id):
			a.travel._settle_penalty(a.map.get_node(a.travel.current_id), false)
	b.travel.wait(2, &"search")
	t.eq(relay.since(before).map(func(r: Dictionary) -> Array: return [r["delta"], r["reason"], r["source"]]), [[2, "search", "relay"]], "节点行动：原因是这一笔的")
	t.eq(a.travel.to_dict(), b.travel.to_dict(), "时钟、位置与原 wait 一样")
	t.eq(JSON.stringify(a.map.to_dict()), JSON.stringify(b.map.to_dict()), "侵蚀与地图和原 wait 一样（不多推）")
