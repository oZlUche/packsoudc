## MOD-564：撤离确认面板的携带清单与地面余物（真实入口 MapScreen.extract → 面板 → confirm_extract / cancel_extract；
## 站上撤离点、钱、背包与地上的实物是注入的样例布置，账与结算走宿主原路）
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const Q := preload("res://core/run/mod_564/mod564_extract_ledger.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "mod_564"


static func open(root: Window) -> Array:
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = String(p["run"])
	game.meta_path = String(p["meta"])
	game.settings_path = String(p["settings"])
	root.add_child(game)
	var flow: GameFlow = game.flow
	for gch in flow.chapters:
		if gch.grants_unlock != &"":
			flow.meta.grant_unlock(gch.grants_unlock)
	flow.new_run()
	var setup = game.base()
	for gi in setup._chapters.size():
		if setup._chapters[gi].id == &"free_mode":
			setup.choose_chapter(gi)
	Support.depart(setup)
	var map = game.base()
	if flow.run != null and flow.run.phase == RunState.Phase.PICK_SPAWN:
		map.pick_spawn(flow.run.map.entry_ids[0])
	Support.skip_opening_pick(map, flow.run)
	return [game, flow, map]


## 站到一个撤离点上（注入位置）：[param paid] 选收费的；地上清空。返回点号，没有 -1
static func stand_on(run: RunState, paid: bool) -> int:
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if NodeEvents.effective_type(n) != &"extract" or (PaidExtracts.fee_of(n) > 0) != paid:
			continue
		run.travel.current_id = id
		run.travel.arrivals[id] = true
		n.state = MapNode.State.VISITED
		run.storage.clear()
		return id
	return -1


## 内容里第一件满足条件的定义
static func pick(flow: GameFlow, cond: Callable) -> ItemDef:
	for id in flow.items.ids():
		var d := flow.items.get_def(StringName(id))
		if d != null and not d.is_commission() and not d.is_bullion() and d.cell_count() <= 2 and cond.call(d):
			return d
	return null


static func _add(run: RunState, d: ItemDef, edit: Callable = Callable()) -> bool:
	if d == null:
		return false
	var inst := ItemInstance.create(d)
	if edit.is_valid():
		edit.call(inst)
	return run.board.try_add(inst)


## 样例：[名, 收费点?, 布置(run, flow) -> 说明, 动作 "confirm" / "reopen"]
static func cases() -> Array:
	return [
		["免费撤离", false, func(_r: RunState, _f: GameFlow) -> String: return "开局背包原样", "confirm"],
		["付费够", true, func(r: RunState, _f: GameFlow) -> String:
			r.wallet.balance = PaidExtracts.fee_of(r.current_node()) + 5
			return "钱 = 撤离费 + 5", "confirm"],
		["付费差一枚", true, func(r: RunState, _f: GameFlow) -> String:
			r.wallet.balance = PaidExtracts.fee_of(r.current_node()) - 1
			return "钱 = 撤离费 − 1", "confirm"],
		["同名多件", false, func(r: RunState, f: GameFlow) -> String:
			var d := f.items.get_def(&"knife")
			return "加两把 knife：%s %s" % [_add(r, d), _add(r, d)], "confirm"],
		["堆叠", false, func(r: RunState, f: GameFlow) -> String:
			var d := f.items.get_def(&"earth_crystal")     # 大地结晶：唯一可堆叠的
			return "加一摞 3 个 %s：%s" % [String(d.id) if d != null else "（无可堆叠）", _add(r, d, func(i: ItemInstance) -> void: i.set_stack(3))], "confirm"],
		["破损", false, func(r: RunState, f: GameFlow) -> String:
			var d := pick(f, func(x: ItemDef) -> bool: return x.wear != null and x.wear.max_charges > 0)
			return "加一件剩 0 次的 %s：%s" % [String(d.id) if d != null else "（无耐久）", _add(r, d, func(i: ItemInstance) -> void: i.state[WearProfile.CHARGES_KEY] = 0)], "confirm"],
		["地面有稀有物", false, func(r: RunState, f: GameFlow) -> String:
			var rare := pick(f, func(x: ItemDef) -> bool: return x.rarity >= 2)
			var plain := f.items.get_def(&"knife")
			r.storage.insert(ItemInstance.create(rare))
			r.storage.insert(ItemInstance.create(plain))
			return "地上放 %s（稀有 %d）+ knife" % [rare.id, rare.rarity], "confirm"],
		["取消后换装重开", false, func(r: RunState, f: GameFlow) -> String:
			_add(r, f.items.get_def(&"knife"))
			return "加一把 knife；开面板 → 取消 → 把它放回地上 → 重开", "reopen"],
	]


static func panel(map) -> Dictionary:
	var out := {"open": map.confirm_open(), "lines": [], "disabled": null, "tip": ""}
	if not out["open"]:
		return out
	var ledger := map._confirm.find_child("ExtractLedger", true, false) as LedgerRows
	if ledger != null:
		for row in ledger.rows():
			(out["lines"] as Array).append([String(row["label"]), String(row["value"])])
	for b in map._confirm.find_children("*", "Button", true, false):
		if (b as Button).text == UiText.t("map.extract_confirm"):
			out["disabled"] = (b as Button).disabled
			out["tip"] = (b as Button).tooltip_text
	return out


static func _cmp(e: Dictionary, got: Dictionary, tag: String, d: Array[String]) -> void:
	if not bool(got["open"]):
		d.append("%s：面板没开" % tag)
		return
	if got["lines"] != Q.lines(e):
		d.append("%s：面板 %s，复算 %s" % [tag, got["lines"], Q.lines(e)])
	if got["disabled"] != e["disabled"]:
		d.append("%s：确定键灰 %s，复算 %s" % [tag, got["disabled"], e["disabled"]])
	if (String(got["tip"]) != "") != bool(e["tip"]):
		d.append("%s：地上余物提示 %s，复算 %s" % [tag, got["tip"] != "", e["tip"]])


static func run_case(root: Window, c: Array) -> Dictionary:
	var got := open(root)
	var game = got[0]
	var flow: GameFlow = got[1]
	var map = got[2]
	var run: RunState = flow.run
	var rec := {"name": c[0], "diffs": [] as Array[String]}
	var d: Array[String] = rec["diffs"]
	rec["node"] = stand_on(run, c[1])
	if int(rec["node"]) < 0:
		d.append("没有%s撤离点" % ("收费" if c[1] else "免费"))
		game.queue_free()
		return rec
	rec["setup"] = (c[2] as Callable).call(run, flow)
	var node := run.current_node()
	if c[3] == "reopen":
		var e0 := Q.expect(run, node)
		map.extract()
		var p0 := panel(map)
		_cmp(e0, p0, "首开", d)
		rec["first"] = p0["lines"]
		map.cancel_extract()
		rec["cancel_closed"] = not map.confirm_open()
		var last: ItemInstance = null
		for inst in run.board.items():
			if (inst as ItemInstance).def.id == &"knife":
				last = inst
		if last != null:
			run.board.remove(last.uid)
			run.storage.insert(last)
	var e := Q.expect(run, node)
	rec["expect"] = e
	rec["opened"] = map.extract()
	var p := panel(map)
	_cmp(e, p, "面板", d)
	rec["panel"] = p
	var ok: bool = map.confirm_extract()
	rec["confirmed"] = ok
	var res: RunResult = flow.result
	rec["result"] = {} if res == null else {"extracted": res.is_extracted(), "carried": res.carried.size(), "value": res.value, "balance": res.balance,
		"uids": res.carried.map(func(i: ItemInstance) -> int: return i.uid)}
	d.append_array(Q.after(e, res if ok else null))
	if ok != bool(e["affordable"]):
		d.append("确认结果 %s，复算付得起 %s" % [ok, e["affordable"]])
	game.queue_free()
	Support.cleanup(PREFIX)
	return rec


static func collect(root: Window) -> Array:
	var out := []
	for c in cases():
		out.append(run_case(root, c))
	return out


static func frame_extract_ledger(t: TestCase, root: Window) -> void:
	t.begin("MOD-564 · 撤离确认：面板逐行账、确定键、地上余物按 uid 独立复算；确认后的实际带出与结算价值、余额对上；地上的不计入携带")
	var rows := collect(root)
	var by := {}
	for r in rows:
		by[r["name"]] = r
		t.check((r["diffs"] as Array).is_empty(), "%s：%s" % [r["name"], "；".join(r["diffs"])])
	var poor: Dictionary = by["付费差一枚"]
	t.check(not bool(poor.get("confirmed", true)) and (poor.get("result", {}) as Dictionary).is_empty(), "差一枚：确认不成、没有结算（不报带出）")
	t.check(bool(poor.get("panel", {}).get("disabled", false)), "差一枚：确定键灰")
	t.check(bool(by["付费够"].get("confirmed", false)), "付费够：撤成")
	var rare: Dictionary = by["地面有稀有物"]
	t.eq(int(rare["expect"]["rare"]), 1, "地上稀有以上 1 件")
	t.check(String(rare["panel"]["tip"]) != "", "地上有东西：确定键带提示")
	var many: Dictionary = by["同名多件"]
	var knives := (many["expect"]["carried"] as Array).filter(func(x: Dictionary) -> bool: return x["id"] == "knife").size()
	t.check(knives >= 2, "同名多件：按 uid 分开数（%d 把）" % knives)
	var st: Dictionary = by["堆叠"]
	var stack := (st["expect"]["carried"] as Array).filter(func(x: Dictionary) -> bool: return int(x["stack"]) > 1)
	t.check(stack.size() == 1 and int(stack[0]["settle"]) == int(stack[0]["label"]) * 3, "堆叠：面板按一个的标价，结算按 3 个算")
	var br: Dictionary = by["破损"]
	var broken := (br["expect"]["carried"] as Array).filter(func(x: Dictionary) -> bool: return bool(x["broken"]))
	t.check(broken.size() == 1 and int(broken[0]["settle"]) < int(broken[0]["label"]), "破损：结算价值低于面板标价")
	var re: Dictionary = by["取消后换装重开"]
	t.check(bool(re.get("cancel_closed", false)), "取消：面板关了")
	t.check(re.get("first", []) != re["panel"]["lines"], "换装后重开：账跟着变")
