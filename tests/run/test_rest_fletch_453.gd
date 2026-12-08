## 453 A（作者 2026-12-06 选 A）：休息点【削箭】—— 倒计时 −1，包里每一捆没满的箭各补回满捆的 25%～50%（各掷一次，向上取整，不超过满捆）；
## 一座休息点用一次；包里没有没满的箭就不露这一项
extends RefCounted

const EC := preload("res://tests/run/test_event_constructs.gd")


static func _fletch_index(def: EventDef) -> int:
	for i in def.options.size():
		for o in (def.options[i] as EventOption).outcomes:
			if o is RefillAmmo:
				return i
	return -1


static func _bundle(s: RunState, id: StringName, left: int) -> ItemInstance:
	var inst := ItemInstance.create(s.items.get_def(id), 0)
	inst.state[WearProfile.CHARGES_KEY] = left
	s.board.try_add(inst, true)
	return inst


static func run_rest_fletch(t: TestCase) -> void:
	t.begin("453 A：休息点削箭 —— 没箭不露；有没满的箭：各补回 25%～50%、扣一格倒计时、用一次就收起")
	var c := EC._content()
	var rest: EventDef = c.events.get(&"rest_default", null)
	t.not_null(rest, "有默认休息事件")
	if rest == null:
		return
	var idx := _fletch_index(rest)
	t.check(idx >= 0, "休息事件有削箭一项")
	var fr := EC._run_with(c, {}, &"rest_default", &"rest")
	t.check(not fr.is_empty(), "找得到出生点旁边是休息点的种子")
	if fr.is_empty() or idx < 0:
		return
	var s: RunState = fr["run"]
	var n := int(fr["next"])
	s.step_to(n)
	t.check(s.events.pending_event() == rest, "到了休息点，弹休息事件")
	t.check(not bool(s.events.option_state(idx)["ok"]), "包里没箭：削箭不能选（藏起来）")
	var wood := _bundle(s, &"arrows", 2)
	var pierce := _bundle(s, &"piercing_arrows", 14)
	t.check(bool(s.events.option_state(idx)["ok"]), "有没满的箭：能选")
	var cd := CountdownModule.of(s)
	var spent_before := cd.spent() if cd != null and cd.has_countdown() else -1
	t.check(s.events.choose(idx), "选了削箭")
	var gain := wood.charges() - 2
	t.check(gain >= ceili(30 * 0.25) and gain <= ceili(30 * 0.5), "木箭补回 %d 支（30 的 25%%～50%%）" % gain)
	t.eq(pierce.charges(), 15, "破甲箭只缺 1 支：补满为止，不超过")
	if spent_before >= 0:
		t.eq(cd.spent(), spent_before + 1, "倒计时 −1")
	t.check(NodeEvents.rest_part_used(s.map.get_node(n), &"fletch"), "这座休息点的削箭用掉了")
	wood.state[WearProfile.CHARGES_KEY] = 1
	if s.events.pending_event() == rest:
		t.check(not bool(s.events.option_state(idx)["ok"]), "同一座休息点不能再削")


static func run_refill_outcome_bounds(t: TestCase) -> void:
	t.begin("453 A：削箭的量 —— 每捆各掷一次，至少 1 支，不超过满捆；满的、别的东西不动")
	var db := ItemDatabase.new()
	db.load_dir()
	for seed_ in range(1, 30):
		var ctx := EventContext.new()
		ctx.node = MapNode.new()
		ctx.rng = RandomNumberGenerator.new()
		ctx.rng.seed = seed_
		var board := GridInventory.new(Vector2i(6, 6), 1, false)
		ctx.board = board
		var a := ItemInstance.create(db.get_def(&"arrows"), seed_ * 10 + 1)
		a.state[WearProfile.CHARGES_KEY] = 0
		board.try_add(a, true)
		var full := ItemInstance.create(db.get_def(&"fire_arrows"), seed_ * 10 + 2)
		board.try_add(full, true)
		var o := RefillAmmo.new()
		o.apply(ctx)
		if a.charges() < 8 or a.charges() > 15:
			t.check(false, "种子 %d：木箭从 0 补到 %d，不在 8～15" % [seed_, a.charges()])
			return
		if full.charges() != full.def.wear.max_charges:
			t.check(false, "满的火箭动了")
			return
		if not bool(ctx.node.content.get("used_fletch", false)):
			t.check(false, "没记用掉")
			return
	t.check(true, "29 个种子都在 8～15 之间，满的不动、记了用掉")
