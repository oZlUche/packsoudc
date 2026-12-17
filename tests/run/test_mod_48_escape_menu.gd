## MOD-48 普通逃跑与趁乱脱身同一张选单：[Mod48EscapeMenu] 挂在 L2-16 演练上，逃跑三行交 MOD-30，趁乱一行交 MOD-26。
## A1：同一批已取实例、实格、负重、探头、阶段出选单，逐行核概率、费用、原因与凭据；切一键只拿掉本项；仍可迎战；
## 没 01S5 不补；趁乱只走原 Host.submit，普通逃跑不碰 L2-16 的取样。
## A2：未偷、已偷余量 1 与 0、选物中、强制战斗、其他角色；轻装一格带探头 85%，掷 84 走、85 转战斗；关普通逃跑不减趁乱概率，
## 关趁乱不免溜走费用；确认前再偷、换敌、换章、变负重、关本项都拒；已判定同号读回只结一次；未判定禁项不扣不掷。
## MOD-30 与 L2-13 原选单是临时配测（#1856），不在时整组跳过。
extends RefCounted

const M := preload("res://core/run/mod_48/mod48_escape_menu.gd")
const K26 := preload("res://core/run/mod_26/mod26_chaos_keys.gd")
const T := preload("res://core/run/faith/p07_escape_odds_try.gd")


static func _ready(t: TestCase) -> bool:
	if not M.present():
		t.skip("MOD-30 / L2-13 action choice not present (temporary test files from #1856)")
		return false
	return true


static func _keys26(on: bool) -> Dictionary:
	return K26.resolve({} if on else {K26.KEY: false})


static func _cfg(on: bool) -> Variant:
	return M.config30({} if on else {"action.escape": false})


## 第一个对遭遇 1 掷出 [param roll] 的种子
static func _seed_for(roll: int) -> int:
	var sd := 1
	while T.roll_of(T.fresh(P07EscapeOddsPractice.ENEMY, sd), 1) != roll:
		sd += 1
	return sd


static func _one_cell_key() -> String:
	for k in P07EscapeOddsPractice.loot_keys():
		if int(P07EscapeOddsPractice.loot_row(String(k))["cells"]) == 1:
			return String(k)
	return ""


static func _open(esc: bool = true, chaos: bool = true, o: Dictionary = {}, sd: int = -1) -> Mod48EscapeMenu:
	var p := P07EscapeOddsPractice.open()
	if sd >= 0:
		p.seed_value = sd
		p.try_state = T.fresh(P07EscapeOddsPractice.ENEMY, sd)
	p.face()
	return M.over(p, _cfg(esc), _keys26(chaos), o)


## 轻装、带探头、偷一件一格并整理回页
static func _stolen(m: Mod48EscapeMenu) -> Mod48EscapeMenu:
	m.p.pay_probe(1)
	m.p.steal(_one_cell_key())
	m.p.take()
	return m


static func _ids(m: Mod48EscapeMenu) -> Array:
	return m.rows().map(func(r): return String(r["id"]))


static func run_menu(t: TestCase) -> void:
	if not _ready(t):
		return
	var m := _open()
	t.eq(_ids(m), ["free", "chaos", "fight", "steal"], "nothing stolen: free, chaos, fight, steal")
	t.eq([String(m.row("free")["why"]), int(m.row("free")["cost"]), String(m.row("chaos")["why"]), int(m.row("chaos")["pct"])],
		["", 0, T.X_NONE, -1], "free is free; chaos greyed, no rate")
	t.eq(m.ticket("chaos"), {}, "greyed chaos gives no ticket")
	_stolen(m)
	t.eq(_ids(m), ["slip", "chaos", "fight", "steal"], "stolen: slip, chaos, fight, steal")
	t.eq([int(m.row("slip")["cost"]), int(m.row("slip")["pct"]), String(m.row("chaos")["src"]), int(m.row("chaos")["pct"])],
		[1, 100, "mod26", 85], "slip 1 chance 100; light one cell with probe 85 from MOD-26")
	t.eq(int(m.row("chaos")["pct"]), int(m.host26.odds_now()["pct"]), "the row is MOD-26's own rate")
	var tk := m.ticket("slip")
	t.eq([tk["taken"], int(tk["cells"]), int(tk["weight"]), int(tk["probe"]), int(tk["left"])],
		[[_one_cell_key()], 1, m.p.weight(), 1, 2], "ticket: same taken instances, cells, load, probe and chances")
	# 没持 01S5：不列、不补
	var nc := _stolen(_open())
	nc.p.card = false
	t.eq([_ids(nc).has("chaos"), nc.hidden().has("chaos")], [false, false], "no 01S5: no chaos row, nothing added")


static func run_combos(t: TestCase) -> void:
	if not _ready(t):
		return
	for esc in [true, false]:
		for chaos in [true, false]:
			var m := _stolen(_open(esc, chaos))
			var ids := _ids(m)
			var tag := "escape %s chaos %s" % [esc, chaos]
			t.eq([ids.has("slip"), ids.has("chaos"), ids.has("fight"), String(m.row("fight")["why"])], [esc, chaos, true, ""], tag + ": only the own row leaves; fight stays")
			if chaos:
				t.eq(int(m.row("chaos")["pct"]), 85, tag + ": chaos rate unchanged")
			if esc:
				t.eq(int(m.row("slip")["cost"]), 1, tag + ": slip still costs 1")
				var r := m.submit(m.ticket("slip"))
				t.eq([String(r["go"]), m.p.left], ["leave", 1], tag + ": slip paid once")
			t.eq((m.hidden() as Dictionary).keys().size(), int(not esc) + int(not chaos), tag + ": hidden rows")


static func run_stages(t: TestCase) -> void:
	if not _ready(t):
		return
	var one := _stolen(_open())
	one.p.left = 1
	t.eq([String(one.row("slip")["why"]), String(one.row("chaos")["why"])], ["", ""], "stolen, 1 left: slip and chaos open")
	var zero := _stolen(_open())
	zero.p.left = 0
	t.eq([String(zero.row("slip")["why"]), String(zero.row("chaos")["why"]), int(zero.row("chaos")["pct"])], ["left", "", 85], "0 left: slip greyed, chaos still tries")
	var pick := _open()
	pick.p.pay_probe(1)
	pick.p.steal(_one_cell_key())
	t.eq([String(pick.row("chaos")["why"]), String(pick.row("fight")["why"])], [T.X_BUSY, "picking"], "picking: chaos busy, nothing goes")
	var forced := _open()
	forced.p.miss()
	t.eq([String(forced.row("free")["why"]), String(forced.row("chaos")["why"]), String(forced.row("fight")["why"])], ["forced", T.X_FORCED, ""], "forced fight: only fight")
	var other := _open(true, true, {"role": "other"})
	t.eq([_ids(other), int(other.row("flee")["pct"])], [["flee", "fight"], 50], "other hero: flee 50, no chaos")
	var r := other.submit(other.ticket("flee"))
	t.eq([int(r["roll"]) >= 0, other.draws, (other.p.try_state["tries"] as Dictionary).size()], [true, 1, 0], "flee rolls once here, never in L2-16")


static func run_rolls(t: TestCase) -> void:
	if not _ready(t):
		return
	for c in [[84, "leave", "escaped"], [85, "battle", "fight"]]:
		var m := _stolen(_open(true, true, {}, _seed_for(int(c[0]))))
		var r := m.submit(m.ticket("chaos"))
		t.eq([int(r["pct"]), int(r["roll"]), String(r["go"]), m.p.stage, m.draws], [85, c[0], c[1], c[2], 0], "roll %d at 85" % int(c[0]))
		t.eq((m.p.try_state["tries"] as Dictionary).size(), 1, "one roll in L2-16")


static func run_stale(t: TestCase) -> void:
	if not _ready(t):
		return
	for id in ["slip", "chaos"]:
		var cases: Array = ["steal again", "other enemy", "other chapter", "heavier"]
		for c in cases:
			var m := _stolen(_open())
			var tk := m.ticket(id)
			_change(m, String(c))
			var left := m.p.left
			var r := m.submit(tk)
			t.eq([bool(r["ok"]), m.p.left, (m.p.try_state["tries"] as Dictionary).size(), m.draws], [false, left, 0, 0], "%s, %s: refused, nothing spent or rolled" % [id, c])
		var off := _stolen(_open())
		var tk2 := off.ticket(id)
		if id == "slip":
			off.cfg30 = _cfg(false)
		else:
			off.host26.res = _keys26(false)
		var r2 := off.submit(tk2)
		t.eq([bool(r2["ok"]), String(r2["why"]) != "", off.p.left, (off.p.try_state["tries"] as Dictionary).size()], [false, true, 2, 0], id + ": turned off before confirm: refused with the off reason, no charge, no roll")


static func _change(m: Mod48EscapeMenu, what: String) -> void:
	match what:
		"steal again":
			for k in P07EscapeOddsPractice.loot_keys():
				if String(k) != _one_cell_key():
					m.p.steal(String(k))
					break
			m.p.take()
		"other enemy":
			m.enemy = 2
		"other chapter":
			m.chapter = 2
		"heavier":
			m.p.toggle("heavier")


static func _trip(m: Mod48EscapeMenu, esc: bool = true, chaos: bool = true) -> Mod48EscapeMenu:
	var d: Dictionary = JSON.parse_string(JSON.stringify(m.to_dict()))
	return M.from_dict(d, _cfg(esc), _keys26(chaos))


static func run_once(t: TestCase) -> void:
	if not _ready(t):
		return
	for id in ["slip", "chaos"]:
		var m := _stolen(_open())
		var tk := m.ticket(id)
		var first := m.submit(tk)
		var back := _trip(m)
		var again := back.submit(tk)
		t.eq([bool(again["replay"]), String(again["go"]), back.p.left], [true, String(first["go"]), m.p.left], id + ": same request after reading back: first result, nothing spent")
		var back2 := _trip(back, false, false)
		t.eq(bool(back2.submit(tk)["replay"]), true, id + ": keys off later: a judged request still replays")
		var s1 := back.settle(1)
		var s2 := _trip(back).settle(1)
		t.eq([bool(s1["ok"]), String(s1["go"]), bool(s2["ok"])], [true, String(first["go"]), false], id + ": settled once, read back refuses a second")
	var none := _open()
	t.eq(String(none.settle(1)["why"]), M.WHY_NO_RESULT, "nothing judged: nothing to settle")
