## MOD-253 资源阈值逐次求值对照表（真规则引擎；构造条件 + 真实规则求援号角 + 真实整场）：
##     godot --headless --path . --script res://tools/mod_253_threshold_ledger.gd -- --table
## 退出 0 = 表写完了，挂账与不挂账整场逐事件一样，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_253/mod253_threshold_ledger.gd")
const T := preload("res://tests/battle/test_mod_253_threshold_ledger.gd")
const H := preload("res://tests/battle/test_effect_system.gd")
const C := preload("res://tests/battle/test_components_batch_2.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const SEED := 20262530

static var all_same := true


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 挂账整场 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "同" if all_same else "不同"])
	finish(0 if same_rand and same_uid and same_files and all_same else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _n(v: Variant) -> String:
	return str(snappedf(StatMath.to_float(int(v)), 0.01))


const RES := {"fired": "发", "cadence": "冷却挡", "refused": "付不起", "no_match": "不中"}
const MODE := {"below": "以下（含）", "above": "以上（含）", "full": "回满"}
const HEAD := ["| 时刻 | 变化 | 事件里的值 | 求值时读到 | 上限 | 阈值 | 方向 | 匹配 | 结果 |", "|---|---|---|---|---|---|---|---|---|"]


static func _row(r: Dictionary) -> String:
	var why := String(RES.get(r["result"], r["result"]))
	if r["result"] == Q.REFUSED:
		why += "（缺%s）" % {"UsesCost": "次数", "ResourceCost": "资源"}.get(String((r.get("short", {}) as Dictionary).get("cost", "")), "")
	return "| %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [_n(r["t"]), _n(r["delta"]), _n(r["event_current"]), _n(r["eval_current"]),
		_n(r["max"]), _n(r["threshold"]), MODE.get(r["mode"], r["mode"]), "是" if bool(r["matched"]) else "否", why]


static func _part(rows: Array[String], title: String, rs: Array, note: String = "") -> void:
	rows.append_array(["", "## " + title, ""])
	rows.append_array(HEAD)
	for r in rs:
		rows.append(_row(r))
	if note != "":
		rows.append_array(["", note])


static func _counts(n: Dictionary) -> String:
	return "血变事件 %d · 求值 %d · 匹配 %d · 实发 %d · 冷却挡 %d · 付不起 %d" % [n["events"], n["evals"], n["matched"], n["fired"], n["cadence"], n["refused"]]


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var rows: Array[String] = ["说明：阈值是「这一刻在不在线的那一侧」的状态判定，不是越线判定；求值读派发那一刻的资源。"]
	var ctx := T.one(T.trig(0, 50.0))
	var l := Q.attach(ctx)
	for d in [-40.0, -10.0, -5.0, 25.0]:
		T.step(ctx, d)
	_part(rows, "A. 绝对值 50 以下（我方血 100，每次变化后立刻派发）", T.mine(l), _counts(l.counts(0, 1)))
	l.detach()
	ctx = T.one(T.trig(0, 50.0))
	l = Q.attach(ctx)
	T.hit(ctx, -60.0)
	T.hit(ctx, 30.0)
	ctx.drain()
	_part(rows, "B. 同一刻先掉 60 再回 30，然后才派发", T.mine(l))
	l.detach()
	ctx = C._ctx([H._rule(T.trig(80, 0.0, true), Always.new(), [C._mark()]),
		H._rule(T.trig(0, 0.0, true, true), Always.new(), [C._apply(C._buff("full"), 1, CombatEffect.Target.SELF)])])
	l = Q.attach(ctx)
	for d in [-60.0, 40.0, 10.0, 10.0]:
		T.step(ctx, d)
	_part(rows, "C. 同一件两条：80% 以上、回满", l.of_rule(0, 1).filter(func(r): return r["result"] != Q.OTHER_SIDE))
	l.detach()
	ctx = T.one(T.trig(0, 50.0), H._cooldown(5.0))
	l = Q.attach(ctx)
	T.step(ctx, -60.0)
	T.step(ctx, -5.0)
	H._advance_to(ctx, 5.0)
	T.step(ctx, -5.0)
	T.step(ctx, -5.0)
	_part(rows, "D. 50 以下、冷却 5 秒", T.mine(l), _counts(l.counts(0, 1)))
	l.detach()
	ctx = H._battle(H._spec(100.0, []), T.horn_spec(200.0))
	l = Q.attach(ctx)
	var rt := ctx.sides[1].rules[0]
	for d in [-90.0, -10.0, -150.0]:
		T.hit(ctx, d, 1)
		ctx.drain()
	_part(rows, "E. 真实规则求援号角（生命 50% 以下回 108，每场 1 次；敌方血 200）", l.of_rule(1, 0, rt.order).filter(func(r): return r["result"] != Q.OTHER_SIDE),
		"第三行是号角回血带起的那条变化：求值时已经回满，不中。")
	l.detach()
	rows.append_array(["", "## F. 真实整场（核心守卫 强度 3，敌方带求援号角，60 秒）：挂不挂账", "",
		"| 种子 | 事件条数 | 逐事件一样 | 号角 求值 / 匹配 / 实发 / 付不起 | 回血事件 |", "|---|---|---|---|---|"])
	var c = NodeScreens._content()
	var pool: EnemyPool = load(ContentPaths.asset_file("enemy_pools", "standard_ruins"))
	for s in [12, 31]:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var content: Dictionary = EnemyPlacer.build_content(c.enemies.enemy(&"core_guardian"), pool, c.items, 3, rng).get("content", {})
		var a := EnemyKit.spec_of(content, c.enemies, pool, c.items)
		var boosted := content.duplicate(true)
		boosted[EnemyKit.REINFORCE_KEY] = {"guard": 9, "buff": "guard_horn", "link": ""}
		var b := EnemyKit.spec_of(boosted, c.enemies, pool, c.items)
		var ra := RandomNumberGenerator.new()
		ra.seed = s
		var plain := BattleSim.run(a, b, ra, 60.0)
		var rb := RandomNumberGenerator.new()
		rb.seed = s
		var got := Q.run(a, b, rb, {}, 60.0)
		var r: BattleResult = got["result"]
		var lg: Mod253ThresholdLedger = got["ledger"]
		var same: bool = T._events(r) == T._events(plain)
		all_same = all_same and same
		var hr := lg.rows.filter(func(x): return int(x["side"]) == 1 and int(x["uid"]) == 0 and x["result"] != Q.OTHER_SIDE)
		var heals := r.log.filter(func(e): return e.name == BattleEvent.RESOURCE_CHANGED and e.side == 1 and e.get_name(&"key") == BattleStats.RES_HP and e.get_int(&"delta") >= T.fp(108.0)).size()
		rows.append("| %d | %d | %s | %d / %d / %d / %d | %d |" % [s, plain.log.size(), "是" if same else "否", hr.size(),
			hr.filter(func(x): return bool(x["matched"])).size(), hr.filter(func(x): return x["result"] == Q.FIRED).size(),
			hr.filter(func(x): return x["result"] == Q.REFUSED).size(), heals])
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)
