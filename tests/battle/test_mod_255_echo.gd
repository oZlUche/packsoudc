## MOD-255 元素回响的触发窗口与实际补层（[Mod255Config] [Mod255Tap] [Mod255Echo] [Mod255Run]）：现有通用回响（[method LevelModule.echo_def]
## 现拼的那条规则）+ 真实元素印（灼伤 / 寒冷）与非元素状态（剧毒），原 BattleSim.run_context；冷却内与到点、首次窗口、
## 同刻两种印（原印被反应吃掉）、非元素、目标倒下、回响不递归、触发来源缺失记未知、回看不加层、关明细战果相同。
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const S := preload("res://tests/battle/test_status_synergy.gd")

const T := StatMath.ONE     # 一秒（定点）


static func _b(id: String) -> BuffDef:
	return ContentLibrary.buffs().get(StringName(id), null)


static func _echo_rule(extra_stacks: int = 0) -> AbilityRule:
	var lv := LevelModule.new()
	lv.taken = {"card_element_echo": 1}
	if extra_stacks > 0:
		lv.taken["card_echo_stacks"] = extra_stacks
	return lv.echo_def().rules[0]


## 一场：本方一件（开战那一下 [param opener]、每 [param cd] 秒一下 [param tick]），回响挂在本方套装规则；对手 [param foe_hp] 血
static func _ctx(opener: Array, tick: Array, cd: float, foe_hp: float = 100000.0, extra_stacks: int = 0) -> BattleContext:
	var rules: Array = []
	if not opener.is_empty():
		rules.append(S._opener(opener))
	if not tick.is_empty():
		rules.append(H._rule(OnSchedule.new(), H._cooldown(cd), tick))
	var a := H._spec(1000.0, [H._compiled(1, "a", {}, rules)])
	a.set_rules.append(_echo_rule(extra_stacks))
	var b := H._spec(foe_hp, [])
	return H._battle(a, b, 7)


static func _s(v: Variant) -> int:
	return roundi(float(v) / T)


static func _fight(ctx: BattleContext, sec: float, cfg: Mod255Config = null) -> Dictionary:
	return Mod255Echo.fight(ctx, sec, cfg)


static func _outcomes(rows: Array) -> Array:
	return rows.map(func(r: Dictionary) -> String: return "%d:%s:%s" % [_s(r["at"]), String(r["buff"]), String(r["outcome"])])


static func run_config(t: TestCase) -> void:
	t.begin("MOD-255 · 开关：缺省开，关 / 非布尔只停明细，未知键留着，存读")
	t.eq(Mod255Config.from({}).why(), "", "缺省开")
	t.eq(Mod255Config.from({"echo.detail": false}).why(), "off", "关")
	t.eq(Mod255Config.from({"echo.detail": "yes"}).why(), "invalid", "非布尔")
	t.eq(Mod255Config.from({"echo.detail": true, "x": 1}).unknown, {"x": 1}, "未知键留着")
	t.eq(Mod255Run.restore(Mod255Run.save(Mod255Config.from({"echo.detail": false}))).why(), "off", "存读")
	t.eq(Mod255Run.restore({}).why(), "", "旧档：开")


static func run_watch(t: TestCase) -> void:
	t.begin("MOD-255 · 认出现有回响规则：拿本体 8 秒 1 层、不吃急速；多拿两张「重」= 3 层")
	var ctx := _ctx([], [], 1.0)
	var w := Mod255Echo.watch(ctx)
	t.eq(w.size(), 1, "一条回响规则")
	t.eq([int(w[0]["side"]), float(w[0]["seconds"]), int(w[0]["stacks"]), bool(w[0]["haste"])], [0, float(LevelRules.load_rules().echo_seconds), 1, false], "本方、整秒数、1 层、不吃急速")
	var w3 := Mod255Echo.watch(_ctx([], [], 1.0, 100000.0, 2))
	t.eq(int(w3[0]["stacks"]), 3, "多两层")


static func run_window(t: TestCase) -> void:
	t.begin("MOD-255 · 每秒一层灼伤打 20 秒：第一下只开冷却（被跳过），第 9 秒到点补 1 层；冷却内都跳过；回响补的那一下也落在冷却里（不递归）")
	var ctx := _ctx([], [S._apply(_b("scorch"), 1)], 1.0)
	var out := _fight(ctx, 20.0)
	var rows: Array = out["rows"]
	var w: Array = out["watch"]
	var key := String(w[0]["key"])
	var sec := int(w[0]["seconds"])
	t.eq(Mod255Echo.check(rows, w), [], "对账无错")
	var first: Dictionary = rows[0]
	t.eq([int(first["at"]), String(first["outcome"]), int(first["ready_at"])], [T, "cooldown", T + sec * T], "第 1 秒那一下：首次求值起算整冷却，本身跳过")
	var eff := Mod255Echo.first_effective(rows)
	t.eq(int(eff["at"]), T + sec * T, "首次有效 = 第 %d 秒（到点那一刻）" % (1 + sec))
	t.eq([int(eff["orig"]), int(eff["echo"]["requested"]), int(eff["echo"]["added"]), int(eff["net"]), String(eff["why"])], [1, 1, 1, 2, ""], "原印 1、请求 1、补上 1、净 +2")
	var just_before := rows.filter(func(r: Dictionary) -> bool: return int(r["at"]) == sec * T)
	t.eq([String(just_before[0]["outcome"]), int(just_before[0]["wait"])], ["cooldown", T], "到点前一秒：冷却内跳过，还差 1 秒")
	var own := rows.filter(func(r: Dictionary) -> bool: return bool(r["from_echo"]))
	t.check(own.size() >= 2, "回响自己补的那几下也是触发机会：%d 次" % own.size())
	t.check(own.all(func(r: Dictionary) -> bool: return String(r["outcome"]) == "cooldown"), "都落在冷却里：不递归")
	var fires := Mod255Echo.fired(rows)
	t.eq(fires.map(func(r: Dictionary) -> int: return _s(r["at"])), [1 + sec, 1 + 2 * sec], "到点就出：第 %d、%d 秒" % [1 + sec, 1 + 2 * sec])
	var win := Mod255Echo.windows(rows, key)
	t.eq(win.map(func(x: Dictionary) -> String: return "%s@%d→%d/%d" % [String(x["opened_by"]), _s(x["opened_at"]), _s(x["ready_at"]), int(x["skipped"])]),
		["first_seen@1→%d/%d" % [1 + sec, sec], "fired@%d→%d/%d" % [1 + sec, 1 + 2 * sec, sec], "fired@%d→%d/%d" % [1 + 2 * sec, 1 + 3 * sec, 20 - (1 + 2 * sec) + 1]],
		"三段窗口：首段跳过 %d 下；之后每段跳过 %d 下（含回响自己那一下）" % [sec, sec])
	var orig_sum := 0
	var echo_sum := 0
	for r in rows:
		if not bool(r["from_echo"]):
			orig_sum += int(r["orig"])
		if r["echo"] != null:
			echo_sum += int(r["echo"]["added"])
	t.eq(ctx.sides[1].stacks_of(&"scorch"), orig_sum + echo_sum, "目标身上 = 原印合计 %d + 回响合计 %d" % [orig_sum, echo_sum])
	t.eq(Mod255Echo.by_applier(rows, 0).size(), rows.size(), "按施加方：都是本方")
	t.eq(Mod255Echo.by_target(rows, 1).size(), rows.size(), "按目标：都在对手身上")
	t.eq(int(Mod255Echo.by_trigger(rows, int(eff["seq"]))["at"]), int(eff["at"]), "按触发事件查到同一行")


static func run_stacks3(t: TestCase) -> void:
	t.begin("MOD-255 · 「重」两张：到点补 3 层，净 +4")
	var out := _fight(_ctx([], [S._apply(_b("scorch"), 1)], 1.0, 100000.0, 2), 12.0)
	var eff := Mod255Echo.first_effective(out["rows"])
	t.eq([int(eff["echo"]["requested"]), int(eff["echo"]["added"]), int(eff["net"])], [3, 3, 4], "请求 3、补 3、净 +4")
	t.eq(Mod255Echo.check(out["rows"], out["watch"]), [], "对账无错")


static func run_same_instant(t: TestCase) -> void:
	t.begin("MOD-255 · 同刻两种印：开战灼伤 1 开窗口；到点那一刻先灼伤、再寒冷 —— 寒冷少：吃掉一层灼伤后回响照补；寒冷多：灼伤被吃光，回响出手但原印已消失，剩下的寒冷落在冷却里")
	var sec := float(LevelRules.load_rules().echo_seconds)
	var few := _fight(_ctx([S._apply(_b("scorch"), 1)], [S._apply(_b("scorch"), 2), S._apply(_b("chill"), 1)], sec), sec + 0.5)
	var r1 := Mod255Echo.first_effective(few["rows"])
	t.eq(int(r1["at"]), int(sec) * T, "到点那一刻出手")
	t.eq([int(r1["orig"]), int(r1["after_orig"]), int(r1["echo"]["before"]), int(r1["echo"]["lost_before"]), int(r1["echo"]["added"]), int(r1["echo"]["after"]), int(r1["net"])],
		[2, 3, 2, 1, 1, 3, 2], "原印 +2 → 3 层；同刻寒冷反应吃掉 1 → 回响前 2；补 1 → 3；净 +2")
	t.check(not (few["rows"] as Array).any(func(r: Dictionary) -> bool: return String(r["buff"]) == "chill"), "寒冷被反应吃光：没有寒冷的触发机会")
	t.eq(Mod255Echo.check(few["rows"], few["watch"]), [], "对账无错")
	var ctx2 := _ctx([S._apply(_b("scorch"), 1)], [S._apply(_b("scorch"), 1), S._apply(_b("chill"), 3)], sec)
	var many := _fight(ctx2, sec + 0.5)
	var at := (many["rows"] as Array).filter(func(r: Dictionary) -> bool: return int(r["at"]) == int(sec) * T)
	t.eq(at.map(func(r: Dictionary) -> String: return "%s:%s:%s" % [String(r["buff"]), String(r["outcome"]), String(r["why"])]),
		["scorch:fired:mark_gone", "chill:cooldown:"], "灼伤那一下出手（原印已消失，冷却照走）；寒冷余量那一下跳过")
	t.eq(int(at[0]["echo"]["added"]), 0, "原印消失：回响没补")
	t.eq(ctx2.sides[1].stacks_of(&"scorch"), 0, "灼伤确实没了")
	t.eq(ctx2.sides[1].stacks_of(&"chill"), 1, "寒冷剩 1")
	t.eq(Mod255Echo.check(many["rows"], many["watch"]), [], "对账无错")


static func run_not_element(t: TestCase) -> void:
	t.begin("MOD-255 · 非元素状态（剧毒）：也是一次触发机会，到点时照样走掉冷却但不补；同刻随后的灼伤落在冷却里。只放灼伤对照：补上")
	var sec := float(LevelRules.load_rules().echo_seconds)
	var vir := _fight(_ctx([S._apply(_b("scorch"), 1)], [S._apply(_b("virulent"), 1), S._apply(_b("scorch"), 1)], sec), sec + 0.5)
	var at := (vir["rows"] as Array).filter(func(r: Dictionary) -> bool: return int(r["at"]) == int(sec) * T)
	t.eq(at.map(func(r: Dictionary) -> String: return "%s:%s:%s:%s" % [String(r["buff"]), String(r["element"]), String(r["outcome"]), String(r["why"])]),
		["virulent::fired:not_element", "scorch:fire:cooldown:"], "剧毒出手不补；灼伤跳过")
	t.check(Mod255Echo.first_effective(vir["rows"]).is_empty(), "这一场一次都没补上")
	var plain := _fight(_ctx([S._apply(_b("scorch"), 1)], [S._apply(_b("scorch"), 1)], sec), sec + 0.5)
	t.eq(int(Mod255Echo.first_effective(plain["rows"])["echo"]["added"]), 1, "对照：只放灼伤，到点补 1")
	t.eq(Mod255Echo.check(vir["rows"], vir["watch"]), [], "对账无错")


static func run_target_dead(t: TestCase) -> void:
	t.begin("MOD-255 · 目标倒下：到点那一下先灼伤、再一击打死 —— 回响出手（冷却走了）但不补层")
	var sec := float(LevelRules.load_rules().echo_seconds)
	var ctx := _ctx([S._apply(_b("scorch"), 1)], [S._apply(_b("scorch"), 1), S._flat(99999.0)], sec, 500.0)
	var out := _fight(ctx, sec + 0.5)
	var r := Mod255Echo.fired(out["rows"])
	t.eq(r.size(), 1, "出手一次")
	t.eq([String(r[0]["why"]), int(r[0]["echo"]["added"]), int(r[0]["net"])], ["target_dead", 0, 1], "倒下了：不补，净只有原印")
	t.check(ctx.sides[1].dead, "目标确实倒下")
	t.eq(ctx.sides[1].stacks_of(&"scorch"), 2, "身上灼伤 = 1 + 1，没有回响那一层")
	t.eq(Mod255Echo.check(out["rows"], out["watch"]), [], "对账无错")


static func run_capped(t: TestCase) -> void:
	t.begin("MOD-255 · 替身：不可叠、有时长的元素印 —— 灼伤开窗口，到点时第一次上它（触发），回响那一下只刷新时长，不补（capped）；再上一次是刷新，根本不算触发机会")
	var x := S._buff("x_mark", 1)
	x.element = &"fire"
	x.duration_sec = 30.0
	var lib := ContentLibrary.buffs().duplicate()
	lib[&"x_mark"] = x
	var sec := float(LevelRules.load_rules().echo_seconds)
	var out := _fight(_ctx([S._apply(_b("scorch"), 1)], [S._apply(x, 1)], sec), 2.0 * sec + 0.5)
	var rows := Mod255Echo.read((out["tap"] as Mod255Tap).heard, out["watch"], lib)
	t.eq(_outcomes(rows), ["0:scorch:cooldown", "%d:x_mark:fired" % int(sec)], "开窗口一下 + 到点一下；第二次上 x 是刷新，没有行")
	var r: Dictionary = rows[1]
	t.eq([String(r["why"]), int(r["echo"]["added"]), bool(r["echo"]["capped"]), int(r["net"])], ["capped", 0, true, 1], "只刷新：不补，净 +1")
	t.eq(Mod255Echo.check(rows, out["watch"]), [], "对账无错")


static func run_unknown(t: TestCase) -> void:
	t.begin("MOD-255 · 触发记录缺失：去掉首次有效那一下的「被施加」事件 —— 那次出手留成未知（施加方 / 印都是 unknown），不猜；别的行照旧")
	var out := _fight(_ctx([], [S._apply(_b("scorch"), 1)], 1.0), 12.0)
	var eff := Mod255Echo.first_effective(out["rows"])
	var entries: Array = (out["tap"] as Mod255Tap).heard.filter(func(e: Dictionary) -> bool: return not (String(e["kind"]) == "event" and int(e["seq"]) == int(eff["seq"])))
	var rows := Mod255Echo.read(entries, out["watch"])
	var u := Mod255Echo.by_trigger(rows, int(eff["seq"]))
	t.eq([str(u["applier"]), String(u["buff"]), String(u["outcome"]), String(u["why"]), int(u["echo"]["added"])], ["unknown", "unknown", "fired", "unknown_trigger", 0], "未知：出手照记，不认补了哪种印")
	t.eq(rows.size(), (out["rows"] as Array).size(), "行数不变")
	t.eq(Mod255Echo.check(rows, out["watch"]), [], "对账无错")


static func run_lookback(t: TestCase) -> void:
	t.begin("MOD-255 · 回看：同一份记录读两遍结果相同；读不碰战斗（目标层数不变、记录条数不变）")
	var ctx := _ctx([], [S._apply(_b("scorch"), 1)], 1.0)
	var out := _fight(ctx, 20.0)
	var tap: Mod255Tap = out["tap"]
	var n := tap.heard.size()
	var st := ctx.sides[1].stacks_of(&"scorch")
	var saved: Array = JSON.parse_string(JSON.stringify(tap.heard))     # 存下来再读（数字回来变浮点）
	var again := Mod255Echo.read(saved, out["watch"])
	t.eq(str(_outcomes(again)), str(_outcomes(out["rows"])), "存读后回看：行一致")
	t.eq(str(Mod255Echo.read(tap.heard, out["watch"])), str(out["rows"]), "再读一遍：一模一样")
	t.eq([ctx.sides[1].stacks_of(&"scorch"), tap.heard.size()], [st, n], "层数、记录都没动")


static func run_off(t: TestCase) -> void:
	t.begin("MOD-255 · 关 / 非布尔：不挂旁听、没有明细；同种子战果（目标层数、生命、时长）与开着相同")
	var on := _ctx([], [S._apply(_b("scorch"), 1)], 1.0)
	var r_on: BattleResult = _fight(on, 20.0)["result"]
	for v in [false, 3]:
		var off := _ctx([], [S._apply(_b("scorch"), 1)], 1.0)
		var o := _fight(off, 20.0, Mod255Config.from({"echo.detail": v}))
		t.eq([o["tap"], (o["rows"] as Array).size()], [null, 0], "%s：没明细" % str(v))
		t.eq([off.sides[1].stacks_of(&"scorch"), S._hp(off, 1), (o["result"] as BattleResult).duration],
			[on.sides[1].stacks_of(&"scorch"), S._hp(on, 1), r_on.duration], "%s：战果相同" % str(v))
	t.check(on.trace == null, "开着打完：原 trace 换回（原来是空）")
