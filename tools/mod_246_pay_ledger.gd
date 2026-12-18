## MOD-246 逐次付费对照表（真规则引擎；可控推进 + 真实整场）：
##     godot --headless --path . --script res://tools/mod_246_pay_ledger.gd -- --table
## 退出 0 = 表写完了，挂账与不挂账整场逐事件一样，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_246/mod246_pay_ledger.gd")
const T := preload("res://tests/battle/test_mod_246_pay_ledger.gd")
const H := preload("res://tests/battle/test_effect_system.gd")
const SEED := 20262460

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


static func _res(r: Dictionary) -> String:
	match String(r["result"]):
		Q.FIRED:
			return "放"
		Q.FREE:
			return "免费放"
		Q.CADENCE:
			return "没轮到"
	var s: Dictionary = r["short"]
	return "拒（缺%s）" % {"ChargeCost": "蓄力", "UsesCost": "次数", "ResourceCost": "耐力"}.get(String(s.get("cost", "")), String(s.get("cost", "")))


static func _row(r: Dictionary) -> String:
	var sp: Dictionary = r["spent"]
	return "| %s | %d | %s | %d → %d | %s | %d → %d | %s | %s | %s |" % [_n(r["t"]), int(r["uid"]), _res(r), int(r["charges_before"]),
		int(r["charges_after"]), str(r["charges_at_pay"]) if r["result"] == Q.FIRED and int(r["charge_n"]) > 0 else "",
		int(r["uses_before"]), int(r["uses_after"]), _n(sp.get("stamina", 0)), _n((r["have"] as Dictionary).get("stamina", 0)),
		_n(r["ready_at"]) if int(r["ready_at"]) >= 0 else ""]


const HEAD := ["| 时刻 | 件 | 结果 | 蓄力 前 → 后 | 攒到几才付 | 次数 前 → 后 | 实扣耐力 | 记账时耐力 | 下次就绪 |",
	"|---|---|---|---|---|---|---|---|---|"]


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var rows: Array[String] = ["## A. 蓄 3 次、每放要 10 耐力（上限 15），1 秒一轮；第 7 秒后补 10 耐力", ""]
	rows.append_array(HEAD)
	var ctx := H._battle(T.charged_spec(), H._spec(100.0, []))
	var l := Q.attach(ctx)
	H._advance_to(ctx, 7.0)
	ctx.sides[0].resources.change(BattleStats.RES_STAMINA, T.fp(10.0), BattleEvent.REASON_REGEN)
	H._advance_to(ctx, 8.0)
	for r in l.rows:
		rows.append(_row(r))
	l.detach()
	rows.append_array(["", "## B. 每场限 2 次，1 秒一轮；然后下一场", ""])
	rows.append_array(HEAD)
	for k in 2:
		var c := H._battle(T.uses_spec(), H._spec(100.0, []))
		var lu := Q.attach(c)
		H._advance_to(c, 4.0 if k == 0 else 1.0)
		if k == 1:
			rows.append("| 下一场 |  |  |  |  |  |  |  |  |")
		for r in lu.rows:
			rows.append(_row(r))
		lu.detach()
	rows.append_array(["", "## C. 同名两件共用一条规则（蓄 2 次）", ""])
	rows.append_array(HEAD)
	var ct := H._battle(T.twin_spec(), H._spec(100.0, []))
	var lt := Q.attach(ct)
	H._advance_to(ct, 4.0)
	for r in lt.rows:
		rows.append(_row(r))
	lt.detach()
	rows.append_array(["", "## D. 真实整场（A 件 + B 件同带，敌 60 血，30 秒）：挂不挂账", "",
		"| 种子 | 事件条数 | 逐事件一样 | 胜方 | 时长（秒） | 蓄力件 放 / 拒 / 实扣耐力 | 限次件 放 / 拒 |", "|---|---|---|---|---|---|---|"])
	var a := H._spec(200.0, [T.charged_spec().items[0], T.uses_spec().items[0]])
	for s in [3, 11]:
		var ra := RandomNumberGenerator.new()
		ra.seed = s
		var plain := BattleSim.run(a, H._spec(60.0, []), ra, 30.0)
		var rb := RandomNumberGenerator.new()
		rb.seed = s
		var got := Q.run(a, H._spec(60.0, []), rb, {}, 30.0)
		var r: BattleResult = got["result"]
		var lg: Mod246PayLedger = got["ledger"]
		var same: bool = T._events(r) == T._events(plain) and r.winner == plain.winner and r.duration == plain.duration
		all_same = all_same and same
		var t1 := lg.totals(0, 1)
		var t7 := lg.totals(0, 7)
		rows.append("| %d | %d | %s | %s | %s | %d / %d / %s | %d / %d |" % [s, plain.log.size(), "是" if same else "否",
			["攻方", "防方"][r.winner] if r.winner in [0, 1] else "平", _n(r.duration),
			t1[Q.FIRED], t1[Q.REFUSED], _n((t1["spent"] as Dictionary).get("stamina", 0)), t7[Q.FIRED], t7[Q.REFUSED]])
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)
