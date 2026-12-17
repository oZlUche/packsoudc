## MOD-12：遭遇开关层（键表与版本清单、只读输入、关逃跑 / 关偷取 / 缺共享次数、旧档待结偷取、四秒预览）
extends RefCounted

const E := preload("res://tests/run/test_p07_encounter_actions.gd")
const T := preload("res://tests/run/test_p07_theft_settlement.gd")
const L := preload("res://core/run/faith/p07_action_ledger.gd")


static func _cfg(raw: Dictionary = {}) -> Mod12Config:
	return Mod12Config.from(raw)


static func _left(run: RunState) -> int:
	return P07EncounterActions.chances(run).x


## 这一趟里开关层不该碰的东西：遭遇记录、偷取记录、次数、战利品编号、等着的那一场
static func _sig(run: RunState) -> String:
	return JSON.stringify([run.encounter_actions, run.theft_settlement, run.skills.to_dict() if run.skills != null else {},
		run.loot_commits, run.events.pending_battle.keys()])


## 拿掉共享次数服务（随机应变）：换一份没有技能的技能表
static func _drop_pool(run: RunState) -> void:
	if run.skills != null:
		run.skills.dispose()
	var rs := RunSkills.new()
	rs.setup(run, [] as Array[RunSkill])
	run.skills = rs


static func run_config(t: TestCase) -> void:
	t.begin("MOD-12 A1 · 键表：本版三项默认开，不在三项一律关（absent）；坏值沿用原基线；旧键迁移；未知键保留；版本清单与实查一致")
	var d := _cfg()
	for key in [Mod12Keys.ESCAPE, Mod12Keys.THEFT, Mod12Keys.FOUR_SECOND]:
		t.check(d.on(key) and bool(d.query(key)["present"]), "%s 本版有、默认开" % key)
	for key in [Mod12Keys.WEALTH, Mod12Keys.RECEIPT, Mod12Keys.BAGS]:
		var q := d.query(key)
		t.check(not d.on(key) and String(q["reason"]) == "absent" and not bool(q["present"]), "%s 本版不在：关，原因 absent" % key)
	var inv := Mod12Keys.inventory()
	t.eq(inv.size(), 6, "版本清单六项")
	for row in inv:
		t.eq(bool(row["found"]), bool(row["listed"]), "清单与实查一致：%s" % row["key"])
	var bad := _cfg({String(Mod12Keys.THEFT): "no", "expedition_bags": true, "zzz": "x"})
	t.check(bad.on(Mod12Keys.THEFT) and bool(bad.query(Mod12Keys.THEFT)["invalid"]), "非布尔：不生效，沿用原基线（开），记 invalid")
	t.eq(String(bad.query(Mod12Keys.BAGS)["source"]), "legacy:expedition_bags", "借包旧键迁移")
	t.check(not bad.on(Mod12Keys.BAGS), "借包配置开也关：本版不在")
	t.eq(bad.unknown, {"zzz": "x"}, "未知键原样保留")
	var back := Mod12Config.from_dict(JSON.parse_string(JSON.stringify(bad.to_dict())))
	t.eq(back.effective, bad.effective, "快照往返：有效值不变")
	t.eq(back.unknown, bad.unknown, "快照往返：未知键不丢")
	var off := _cfg({String(Mod12Keys.ESCAPE): false})
	t.eq(String(off.query(Mod12Keys.ESCAPE)["reason"]), "disabled", "关的原因 disabled")
	t.eq(off.disabled().has(Mod12Keys.ESCAPE), true, "关掉的键列出")


static func run_facts(t: TestCase) -> void:
	t.begin("MOD-12 A1 · 只读输入：遭遇身份与共享次数照本版记录现抄，读多少次本趟一格不动")
	var c := T._content()
	var f := T._at_point(c)
	if f == null:
		t.check(false, "到战点")
		return
	var run := f.run
	var before := _sig(run)
	var a := Mod12Facts.of(run)
	var b := Mod12Facts.of(run)
	t.eq(_sig(run), before, "读两次：本趟记录、次数、战利品编号都没变")
	t.eq(a, b, "两次读到的一样")
	var h := P07EncounterActions.handoff(run)
	t.check(bool(a["on"]) and bool(a["andreus"]) and bool(a["pool"]), "开着、安德烈乌斯、有共享次数")
	t.eq(String(a["enemy"]), String(h["enemy"]), "敌人身份 = 本版记录")
	t.eq(int(a["enc"]), int(h["enc"]), "接敌编号 = 本版记录")
	t.eq(Vector2i(int(a["left"]), int(a["cap"])), P07EncounterActions.chances(run), "次数 = 技能里的真实次数")
	t.eq(int(a["node"]), T._node(f).id, "点 = 等着的那一场")
	a["left"] = 99
	t.eq(_left(run) != 99, true, "改抄出来的不影响本趟")
	var off := E._begin(c, &"andreus", false)
	t.eq(bool(Mod12Facts.of(off.run)["on"]), false, "宿主候选开关关着：没有遭遇记录")


static func run_escape_off(t: TestCase) -> void:
	t.begin("MOD-12 A1 · 关逃跑：照旧退回、不留人不再入；有资格时偷取照常，只扣真实那一次")
	var c := T._content()
	var f := T._at_point(c)
	if f == null:
		t.check(false, "到战点")
		return
	var run := f.run
	var cfg := _cfg({String(Mod12Keys.ESCAPE): false})
	var real := P07EncounterActions.escape_view(run)
	t.check(bool(real["shown"]), "本版这一页本来给逃跑")
	var v := Mod12Gate.escape_view(run, cfg)
	t.check(not bool(v["shown"]) and String(v["why"]) == Mod12Gate.X_OFF, "关：不给逃跑（照旧退回）")
	var before := _sig(run)
	var r := Mod12Gate.escape(run, cfg, real)
	t.check(not bool(r["ok"]) and String(r["why"]) == Mod12Gate.X_OFF, "拿本版那一页硬按：拒绝")
	t.eq(_sig(run), before, "拒绝：记录、次数、等着的一场都没动")
	t.eq(Mod12Gate.rechallenge(run, cfg), Mod12Gate.X_OFF, "再入也关")
	var sv := Mod12Gate.steal_view(run, cfg)
	t.check(bool(sv["shown"]) and String(sv["why"]) == "", "偷取照常给")
	var left := _left(run)
	var s := Mod12Gate.steal(run, cfg, sv)
	t.check(bool(s["ok"]), "偷取照常结")
	t.eq(_left(run), left - 1, "只扣这一次")
	var again := Mod12Gate.steal(run, cfg, sv)
	t.check(bool(again["replay"]), "同一凭据再按：回原结果")
	t.eq(_left(run), left - 1, "不再扣")


static func run_theft_off(t: TestCase) -> void:
	t.begin("MOD-12 A1 · 关偷取：不锁不掷不扣，打赢给完整原战利品（同种子 = 开着没偷）；逃跑照常且不要次数")
	var c := T._content()
	var f := T._at_point(c)
	var g := T._at_point(c)
	if f == null or g == null:
		t.check(false, "到战点")
		return
	var run := f.run
	var cfg := _cfg({String(Mod12Keys.THEFT): false})
	var real := P07TheftSettlement.view(run)
	var sv := Mod12Gate.steal_view(run, cfg)
	t.check(bool(real["shown"]) and not bool(sv["shown"]) and String(sv["why"]) == Mod12Gate.X_OFF, "关：不给偷取")
	var before := _sig(run)
	var left := _left(run)
	var r := Mod12Gate.steal(run, cfg, real)
	t.check(not bool(r["ok"]) and String(r["why"]) == Mod12Gate.X_OFF, "拿本版那一页硬按：拒绝")
	t.eq(_sig(run), before, "没锁、没掷、没写")
	t.eq(_left(run), left, "共享次数不扣")
	t.eq((run.theft_settlement.get("foes", {}) as Dictionary).size(), 0, "没有锁定的批次")
	var ev := Mod12Gate.escape_view(run, cfg)
	t.check(bool(ev["shown"]) and String(ev["act"]) == L.A_FREE and int(ev["cost"]) == 0, "逃跑照常：白逃，不要次数")
	var node := T._node(f)
	var corpse := GridInventory.new(Vector2i(4, 4), 0, false)
	t.check(Mod12Gate.won_corpse(run, cfg, node, corpse) == corpse, "胜利结算：尸体原样交出")
	var off_loot := T._win(f)
	var on_loot := T._win(g)
	t.check(not off_loot.is_empty(), "关偷取打赢有战利品")
	t.eq(off_loot, on_loot, "关偷取的战利品 = 同种子开着没偷（完整原批次）")


static func run_no_pool(t: TestCase) -> void:
	t.begin("MOD-12 A1 · 缺共享次数服务：只停偷取（要扣次数），白逃照常")
	var c := T._content()
	var f := T._at_point(c)
	if f == null:
		t.check(false, "到战点")
		return
	var run := f.run
	_drop_pool(run)
	var cfg := _cfg()
	t.eq(bool(Mod12Facts.of(run)["pool"]), false, "只读输入：没有共享次数")
	var sv := Mod12Gate.steal_view(run, cfg)
	t.eq(String(sv.get("block", "")), Mod12Gate.X_NO_POOL, "偷取：标出缺共享次数")
	var before := _sig(run)
	var s := Mod12Gate.steal(run, cfg, P07TheftSettlement.view(run))
	t.check(not bool(s["ok"]) and String(s["why"]) == Mod12Gate.X_NO_POOL, "偷取拒绝：缺共享次数")
	t.eq(_sig(run), before, "拒绝不锁不写")
	var ev := Mod12Gate.escape_view(run, cfg)
	t.check(bool(ev["shown"]) and not ev.has("block") and String(ev["act"]) == L.A_FREE, "白逃不要次数：照常给")
	var r := Mod12Gate.escape(run, cfg, ev)
	t.check(bool(r["ok"]) and String(r["outcome"]) == L.O_STAY, "白逃照常结：人留在点上")
	t.check(Mod12Facts.needs_pool(L.A_SLIP) and Mod12Facts.needs_pool(L.A_STEAL) and not Mod12Facts.needs_pool(L.A_FREE)
		and not Mod12Facts.needs_pool(L.A_FLEE), "价目表：偷取、偷后脱身要次数；白逃、普通逃跑不要")


static func run_old_save(t: TestCase) -> void:
	t.begin("MOD-12 A2 · 旧档待结偷取：没有开关快照按默认；即使读档后关偷取，原凭据只结一次、已付候选能拿完、新偷取被挡")
	var c := T._content()
	var f := T._at_point(c)
	if f == null:
		t.check(false, "到战点")
		return
	var run := f.run
	var v := f.steal_view()
	var left := _left(run)
	var r := f.steal(v)
	t.check(bool(r["ok"]) and bool(r["hit"]), "本版偷中，待选")
	t.eq(_left(run), left - 1, "扣了一次")
	var b := E._back(run)
	b.module_inputs.erase(Mod12Run.INPUT)
	var old := Mod12Run.config_of(b)
	t.eq(String(old.query(Mod12Keys.THEFT)["source"]), "missing", "旧档没有快照：记 missing")
	t.check(old.on(Mod12Keys.THEFT), "旧档按默认（开）")
	var cfg := _cfg({String(Mod12Keys.THEFT): false})
	var again := Mod12Gate.steal(b, cfg, v)
	t.check(bool(again["ok"]) and bool(again["replay"]), "读档后关偷取：原凭据回原结果")
	t.eq(again["offer"], r["offer"], "同样的候选")
	t.eq(_left(b), left - 1, "不再扣")
	var k := String((r["offer"] as Array)[0])
	var inst := Mod12Gate.pick(b, cfg, k)
	t.check(inst != null, "已付的候选拿得到")
	t.eq(_left(b), left - 1, "拿取不扣")
	var more := Mod12Gate.steal(b, cfg, P07TheftSettlement.view(b))
	t.eq(String(more["why"]), Mod12Gate.X_OFF, "新的偷取被挡")
	t.eq(_left(b), left - 1, "仍只扣过那一次")


static func run_four_second(t: TestCase) -> void:
	t.begin("MOD-12 A2 · 关四秒预览：只回 shown / why，不读敌人；开着按本版资格；算多少次都不改本趟与真实行动")
	var c := T._content()
	var f := T._at_point(c)
	var g := T._at_point(c)
	if f == null or g == null:
		t.check(false, "到战点")
		return
	var node := T._node(f)
	var off := Mod12Gate.four_second(f.run, _cfg({String(Mod12Keys.FOUR_SECOND): false}), node)
	t.eq(off.keys(), ["shown", "why"], "关：只有 shown / why")
	t.eq(String(off["why"]), Mod12Gate.X_OFF, "原因 off")
	var before := JSON.stringify(f.run.to_dict())
	var on := Mod12Gate.four_second(f.run, _cfg(), node)
	t.check(bool(on["shown"]) and P07FourSecond.shown(f.run, node), "开：安德烈乌斯的普通战点按本版资格给")
	t.check(bool(on["shown"]) and (on["est"] as Dictionary).has("rows"), "开：有估算")
	Mod12Gate.four_second(f.run, _cfg(), node, {"rush": true})
	t.eq(JSON.stringify(f.run.to_dict()), before, "算过（含抢先）本趟存档一字不差")
	var rf := Mod12Gate.escape(f.run, _cfg(), Mod12Gate.escape_view(f.run, _cfg()))
	var rg := Mod12Gate.escape(g.run, _cfg({String(Mod12Keys.FOUR_SECOND): false}), Mod12Gate.escape_view(g.run, _cfg()))
	t.eq([rf["ok"], rf["outcome"], rf["roll"]], [rg["ok"], rg["outcome"], rg["roll"]], "看过预览与关掉预览：逃跑结果一样")
	var blank := MapNode.new()
	blank.type = &"battle"
	blank.content = {}
	var unknown := Mod12Gate.four_second(f.run, _cfg(), blank)
	t.check(not bool(unknown["shown"]) and not unknown.has("est"), "没有敌人的点：不给、不估算")
	var other := E._begin(c, &"marcus")
	if other != null:
		var on2 := E._point(other.run)
		t.eq(bool(Mod12Gate.four_second(other.run, _cfg(), on2)["shown"]), false, "非安德烈乌斯：沿用本版资格，不给")


## 按接线点存读：本趟存档外带开关快照（宿主接线后的样子），两边都过一次 JSON
static func _host_back(run: RunState) -> RunState:
	var d := {"run": run.to_dict(), "mod12": Mod12Run.save_of(run)}
	var j: Dictionary = JSON.parse_string(JSON.stringify(d))
	var back := RunState.from_dict(j["run"], run.chapter, run.items, run.enemies, run.sets)
	if back != null and run.character != null:
		back.set_character(run.character)
	Mod12Run.load_into(back, j.get("mod12"))
	return back


static func run_saves(t: TestCase) -> void:
	t.begin("MOD-12 A2 · 开关快照随本趟存读两次不变")
	var c := T._content()
	var f := T._at_point(c)
	if f == null:
		t.check(false, "到战点")
		return
	var cfg := _cfg({String(Mod12Keys.THEFT): false, String(Mod12Keys.ESCAPE): true, "zzz": "x"})
	Mod12Run.stamp(f.run, cfg)
	var b1 := _host_back(f.run)
	var b2 := _host_back(b1)
	var r2 := Mod12Run.config_of(b2)
	t.eq(Mod12Run.config_of(E._back(f.run)).query(Mod12Keys.THEFT)["source"], "missing", "本版存档不带 module_inputs：不经接线点读回 = 旧档默认（记作接线点）")
	t.eq(r2.effective, cfg.effective, "两次读回：有效值不变")
	t.eq(r2.unknown, cfg.unknown, "两次读回：未知键不丢")
	t.eq(bool(Mod12Gate.steal_view(b2, r2)["shown"]), false, "读回后照样关偷取")
	t.check(Mod12Run.HOST_POINTS.size() >= 8, "宿主接线点列出（交 MOD-14）")
