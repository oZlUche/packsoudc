## MOD-289 事件奖励冻结、显示和实际定价（[Mod289Config] [Mod289Reward] [Mod289Run]）：真实一局（free_mode，出生点旁的事件点）、
## 真实药摊事件与真实奖励池，原 EventRewards.freeze_all / ensure / params / price_of 与 NodeEvents.set_pending / option_state / choose；
## 多键、多件、同键重看、空池、倍率取整与最低价；挂起后改深度与难度、取消重进、存读，交付与价格都来自本次冻结，换节点不复用。
extends RefCounted

const Pools := preload("res://tests/run/test_event_reward_pools.gd")


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["events", "node_rules"])


## 停在 [param def] 上（挂起 = 原 set_pending 冻结）
static func _at(c: TestSupport.Content, def: EventDef, money: int = 5000) -> Dictionary:
	var f := Pools._run_with(c, def)
	if f.is_empty():
		return {}
	var s: RunState = f["run"]
	s.wallet.earn(money, &"test")
	s.step_to(int(f["next"]))
	return {"run": s, "node": s.map.get_node(int(f["next"]))}


## 多键多件：A 付 med（×1）+ 给 med 1 件 + 付 loot（×0.37）+ 给 loot 3 件；B 空池；C 付 cheap（×0.0001，最低价）+ 给 cheap；D 走
static func _multi() -> EventDef:
	var def := EventDef.new()
	def.id = &"t289_multi"
	def.title = "摊"
	var a := EventOption.new()
	a.label = "买{reward_name}（{reward_price}）"
	var pay_med := ChangeMoney.new()
	pay_med.reward_key = &"med"
	var give_med := GivePoolItem.new()
	give_med.pool = &"medicine"
	give_med.key = &"med"
	var pay_loot := ChangeMoney.new()
	pay_loot.reward_key = &"loot"
	pay_loot.reward_price_mult = 0.37
	var give_loot := GivePoolItem.new()
	give_loot.pool = &"light_salvage"
	give_loot.key = &"loot"
	give_loot.count = 3
	a.outcomes = [pay_med, give_med, pay_loot, give_loot] as Array[EventOutcome]
	var b := EventOption.new()
	b.label = "空"
	var give_none := GivePoolItem.new()
	give_none.pool = &"no_such_pool"
	give_none.key = &"none"
	b.outcomes = [give_none] as Array[EventOutcome]
	var cc := EventOption.new()
	cc.label = "贱卖{reward_price}"
	var pay_cheap := ChangeMoney.new()
	pay_cheap.reward_key = &"cheap"
	pay_cheap.reward_price_mult = 0.0001
	var give_cheap := GivePoolItem.new()
	give_cheap.pool = &"food_supply"
	give_cheap.key = &"cheap"
	cc.outcomes = [pay_cheap, give_cheap] as Array[EventOutcome]
	var d := EventOption.new()
	d.label = "走"
	def.options = [a, b, cc, d] as Array[EventOption]
	return def


static func _row(look: Dictionary, i: int, kind: String, key: String) -> Dictionary:
	for r in look["options"][i]["rows"]:
		if String(r["kind"]) == kind and String(r.get("key", "")) == key:
			return r
	return {}


static func run_config(t: TestCase) -> void:
	t.begin("MOD-289 · 开关：缺省开，关 / 非布尔只停明细（直接原 choose），存读")
	t.eq(Mod289Config.from({}).why(), "", "缺省开")
	t.eq(Mod289Config.from({"reward.freeze_detail": false}).why(), "off", "关")
	t.eq(Mod289Config.from({"reward.freeze_detail": 2}).why(), "invalid", "非布尔")
	t.eq(Mod289Run.restore(Mod289Run.save(Mod289Config.from({"reward.freeze_detail": false}))).why(), "off", "存读")
	var c := _content()
	var at := _at(c, c.events[&"event_herbalist"])
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var frozen := EventRewards.frozen(at["node"], &"med")
	var m0 := s.wallet.balance
	var price := EventRewards.price_of(at["node"], c.events[&"event_herbalist"].options[0].outcomes[0], c.items)
	var r := Mod289Reward.choose(s.events, 0, "anything", Mod289Config.from({"reward.freeze_detail": false}))
	t.eq([bool(r["ok"]), String(r["why"]), s.wallet.balance], [true, "plain:off", m0 - price], "关：原 choose 照扣")
	t.check(not frozen.is_empty(), "原药摊冻结了一件")


static func run_herbalist(t: TestCase) -> void:
	t.begin("MOD-289 · 真实药摊：挂起时冻结 med 一件；选项文字的名字 / 价、明细的每件定价 × 倍率、原 price_of 三处一致；买下交付的是冻结那件、扣的是那个价")
	var c := _content()
	var def: EventDef = c.events[&"event_herbalist"]
	var at := _at(c, def)
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	var lk := Mod289Reward.look(s.events)
	t.eq([bool(lk["ok"]), String(lk["event"]), lk["never"]], [true, "event_herbalist", []], "挂起中、全冻结")
	var med := String(EventRewards.frozen(node, &"med")[0])
	var pay := _row(lk, 0, "pay", "med")
	t.eq([String(pay["state"]), pay["items"], int(pay["price"]), int(pay["mine"])], ["frozen", [med], int(pay["mine"]), maxi(1, ItemValue.of(c.items.get_def(StringName(med))))], "定价 = 那件 × 1")
	t.eq(int(lk["options"][0]["params"]["reward_price"]), int(pay["price"]), "文字里的价 = 扣款依据")
	t.check(String(lk["options"][0]["params"]["reward_name"]).contains(Names.of(c.items.get_def(StringName(med)))), "文字里的名字是那件")
	t.eq(_row(lk, 1, "give", "med")["items"], [med], "草药换的是同一份")
	t.check(bool(lk["options"][0]["state"]["ok"]), "钱够")
	var m0 := s.wallet.balance
	var r := Mod289Reward.choose(s.events, 0, String(lk["stamp"]))
	t.eq([bool(r["ok"]), r["delivered"], int(r["paid"]), s.wallet.balance], [true, [med], -int(pay["price"]), m0 - int(pay["price"])], "交付与扣款都来自冻结：%s" % str(r.get("diff", [])))


static func run_multi(t: TestCase) -> void:
	t.begin("MOD-289 · 多键多件：med 1 件 + loot 3 件（有放回）各自冻结；loot 价 = 三件定价和 × 0.37 取整；空池冻结为空（empty，选项灰）；最低价兜到 1；一次买下两键都对")
	var c := _content()
	var def := _multi()
	var at := _at(c, def)
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	var lk := Mod289Reward.look(s.events)
	t.eq([String(lk["keys"]["med"]["state"]), (lk["keys"]["loot"]["items"] as Array).size(), String(lk["keys"]["none"]["state"]), String(lk["keys"]["cheap"]["state"])],
		["frozen", 3, "empty", "frozen"], "四个键：med 1、loot 3、none 空、cheap 1")
	var loot := _row(lk, 0, "pay", "loot")
	var sum := 0
	for v in loot["values"]:
		sum += int(v)
	t.eq([int(loot["price"]), int(loot["mine"])], [maxi(1, roundi(sum * 0.37)), maxi(1, roundi(sum * 0.37))], "loot：%d × 0.37 = %.2f → %d" % [sum, sum * 0.37, int(loot["price"])])
	var none: Dictionary = lk["options"][1]
	t.eq([bool(none["has_never"]), bool(none["state"]["ok"]), String(none["state"]["why"])], [false, false, UiText.t("cond.reward_empty")], "空池：已冻结为空，原选项灰掉")
	var cheap := _row(lk, 2, "pay", "cheap")
	t.eq([int(cheap["price"]), bool(cheap["floor"])], [1, true], "×0.0001 → 最低价 1（兜底）")
	t.check(float(cheap["scaled"]) < 0.5, "原始 %.4f 不到半个钱" % float(cheap["scaled"]))
	t.eq(int(lk["options"][0]["params"]["reward_price"]), int(loot["price"]), "观察：一个选项两笔按奖励定价的钱，原 params 的 {reward_price} 只剩最后一笔（loot），不是合计")
	var want: Array = lk["keys"]["med"]["items"] + lk["keys"]["loot"]["items"]
	var m0 := s.wallet.balance
	var r := Mod289Reward.choose(s.events, 0, String(lk["stamp"]))
	var total := int(_row(lk, 0, "pay", "med")["price"]) + int(loot["price"])
	t.eq([bool(r["ok"]), r["expect_items"], s.wallet.balance], [true, want, m0 - total], "两键一起：交付 4 件、扣两笔：%s" % str(r.get("diff", [])))
	t.eq(EventRewards.frozen(node, &"loot").size(), 3, "买完冻结那份还在节点上（存档里留痕）")


static func run_relook(t: TestCase) -> void:
	t.begin("MOD-289 · 同键重看：反复 look / 原 params / 原 option_state 不重抽，节点内容与凭据不变")
	var c := _content()
	var at := _at(c, _multi())
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	var snap := JSON.stringify(node.content)
	var a := Mod289Reward.look(s.events)
	for i in 4:
		s.events.option_state(i)
		EventRewards.params(node, s.events.pending_event().options[i], c.items)
	var b := Mod289Reward.look(s.events)
	t.eq([String(a["stamp"]), JSON.stringify(a["keys"])], [String(b["stamp"]), JSON.stringify(b["keys"])], "两次一样")
	t.eq(JSON.stringify(node.content), snap, "节点内容没动")


static func run_never(t: TestCase) -> void:
	t.begin("MOD-289 · 从未冻结 vs 已冻结为空：抹掉 med 冻结（模拟没走挂起入口的旧档）→ 本卡 look 标 never、不问 option_state、不抽；choose 拒（unfrozen）；对照：原 option_state 会经 ensure 现抽一份")
	var c := _content()
	var def: EventDef = c.events[&"event_herbalist"]
	var at := _at(c, def)
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	(node.content[EventRewards.KEY] as Dictionary).erase("med")
	var snap := JSON.stringify(node.content)
	var lk := Mod289Reward.look(s.events)
	t.eq([lk["never"], bool(lk["options"][0]["has_never"]), lk["options"][0].has("state"), bool(lk["ok"])], [["med"], true, false, true], "never、跳过 option_state")
	t.eq([int(_row(lk, 0, "pay", "med")["price"]), JSON.stringify(node.content) == snap], [0, true], "没冻结时原 price_of = 0；look 没抽")
	var m0 := s.wallet.balance
	var r := Mod289Reward.choose(s.events, 0, String(lk["stamp"]))
	t.eq([bool(r["ok"]), String(r["why"]), s.wallet.balance, EventRewards.has_frozen(node, &"med")], [false, "unfrozen", m0, false], "拒、没抽、没扣")
	s.events.option_state(0)
	t.check(EventRewards.has_frozen(node, &"med"), "对照：原 option_state（blocked_reason → ensure）在预览时现抽了一份")


static func run_drift(t: TestCase) -> void:
	t.begin("MOD-289 · 挂起后改深度与难度（进阶 12）、取消重进（原 set_pending 再挂一次）：冻结内容、价、凭据都不变；买下交付与扣款来自挂起那次")
	var c := _content()
	var def := _multi()
	var at := _at(c, def)
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	var a := Mod289Reward.look(s.events)
	var lv0 := int(a["options"][0]["rows"][1]["level"])
	var hard: DifficultyDef = null
	for d in GameFlow.load_difficulties():
		if d.id == &"ascension_12":
			hard = d
	s.events.difficulty_def = hard
	s.events._depths[node.id] = 0.99
	t.check(hard != null and s.events._event_ctx(node).difficulty_level != lv0, "难度真改了（%d → %d）" % [lv0, s.events._event_ctx(node).difficulty_level if hard != null else -1])
	s.events.pending = {}
	s.events.set_pending(node, def, &"event")
	var b := Mod289Reward.look(s.events)
	t.eq([String(b["stamp"]), JSON.stringify(b["keys"])], [String(a["stamp"]), JSON.stringify(a["keys"])], "重进：冻结与凭据不变")
	t.eq([int(b["options"][0]["rows"][1]["level"]), int(_row(b, 0, "pay", "loot")["price"])], [lv0, int(_row(a, 0, "pay", "loot")["price"])], "记的仍是挂起那次的难度、价不变")
	var m0 := s.wallet.balance
	var r := Mod289Reward.choose(s.events, 0, String(a["stamp"]))
	t.eq([bool(r["ok"]), r["expect_items"], m0 - s.wallet.balance], [true, a["keys"]["med"]["items"] + a["keys"]["loot"]["items"], int(_row(a, 0, "pay", "med")["price"]) + int(_row(a, 0, "pay", "loot")["price"])], "交付与价都是挂起那次的")


static func run_reload(t: TestCase) -> void:
	t.begin("MOD-289 · 存读：读档回来冻结与凭据同原；拿存档前的凭据在读档后的局上买，交付与扣款同冻结")
	var c := _content()
	var def := _multi()
	var at := _at(c, def)
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	var a := Mod289Reward.look(s.events)
	var back := RunState.from_dict(s.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	back.event_defs[def.id] = def
	back.events.event_defs[def.id] = def
	if back.events.pending.is_empty():
		back.events.set_pending(back.map.get_node(node.id), def, &"event")
	var b := Mod289Reward.look(back.events)
	t.eq([String(b["stamp"]), JSON.stringify(b["keys"])], [String(a["stamp"]), JSON.stringify(a["keys"])], "读档：冻结与凭据同原")
	var m0 := back.wallet.balance
	var r := Mod289Reward.choose(back.events, 0, String(a["stamp"]))
	t.eq([bool(r["ok"]), r["expect_items"], m0 - back.wallet.balance], [true, a["keys"]["med"]["items"] + a["keys"]["loot"]["items"], int(_row(a, 0, "pay", "med")["price"]) + int(_row(a, 0, "pay", "loot")["price"])], "读档后买：同冻结")


static func run_other_node(t: TestCase) -> void:
	t.begin("MOD-289 · 换节点不复用：同一事件挂到另一个点 —— 那个点自己冻结一份（按它的 content_seed），凭据不同；旧凭据拒（stale）；原节点的冻结不动")
	var c := _content()
	var def := _multi()
	var at := _at(c, def)
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	var a := Mod289Reward.look(s.events)
	var keep := JSON.stringify(node.content.get(EventRewards.KEY, {}))
	var other: MapNode = null
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if id != node.id and n.type == &"event" and not n.content.has(EventRewards.KEY):
			other = n
			break
	t.check(other != null, "找得到另一个事件点")
	if other == null:
		return
	s.events.pending = {}
	s.events.set_pending(other, def, &"event")
	var b := Mod289Reward.look(s.events)
	t.eq([int(b["node"]), String(b["stamp"]) != String(a["stamp"]), String(b["keys"]["med"]["state"])], [other.id, true, "frozen"], "另一点自己冻结、凭据不同")
	var m0 := s.wallet.balance
	t.eq([String(Mod289Reward.choose(s.events, 0, String(a["stamp"]))["why"]), s.wallet.balance], ["stale", m0], "旧凭据拒、没扣")
	t.eq(JSON.stringify(node.content.get(EventRewards.KEY, {})), keep, "原节点的冻结不动")
	t.eq(Mod289Reward.look(null)["why"], "no_pending", "没挂起")
