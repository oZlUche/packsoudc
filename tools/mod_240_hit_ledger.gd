## MOD-240 逐击实收对照表（真伤害管线；可控单包 + 同敌同种子整场换盾 / 换甲）：
##     godot --headless --path . --script res://tools/mod_240_hit_ledger.gd -- --table
## 退出 0 = 表写完了，挂账与不挂账整场结果一样，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_240/mod240_hit_ledger.gd")
const T := preload("res://tests/battle/test_mod_240_hit_ledger.gd")
const P := preload("res://tests/battle/test_damage_pipeline.gd")
const H := preload("res://tests/battle/test_effect_system.gd")
const SEED := 20262400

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


static func _hit(name: String, h: Dictionary) -> String:
	return "| %s | %s | %s | %s | %s | %s | %s → %s | %s | %s → %s | %s | %s | %s |" % [name, _n(h["raw"]), _n(h["block"]),
		_n(h["aegis"]), _n(h["final"]), "是" if bool(h["penetration"]) else "", _n(h["armor_before"]), _n(h["armor_after"]),
		_n(h["absorbed"]), _n(h["hp_before"]), _n(h["hp_after"]), _n(h["hp_lost"]), _n(h["overkill"]), _n(h["healed"])]


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var rows: Array[String] = ["## 可控单包（防方 护甲 30、格挡 5）", "",
		"| 情形 | 入伤 | 格挡 | 庇护 | 最终 | 穿透 | 护甲 前 → 后 | 吸收 | 血 前 → 后 | 扣血 | 过量 | 治疗 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var ctx := H._battle(P._attacker(1.0), P._defender({"max_armor": 30.0, "block": 5.0}))
	P._start(ctx)
	var l := Q.attach(ctx)
	rows.append(_hit("4 物理（全挡）", T.shot(ctx, l, T.pk(ctx, 4.0))[0]))
	rows.append(_hit("20 物理（部分吸收）", T.shot(ctx, l, T.pk(ctx, 20.0))[0]))
	rows.append(_hit("50 物理（护甲耗尽）", T.shot(ctx, l, T.pk(ctx, 50.0))[0]))
	ctx.sides[1].resources.change(BattleStats.RES_ARMOR, T.fp(10.0), &"tool")
	rows.append(_hit("补甲 10 后 12 穿透", T.shot(ctx, l, T.pk(ctx, 12.0, DamageTypes.PHYSICAL, true))[0]))
	var e := T.pk(ctx, 9.0)
	e.pure = true
	rows.append(_hit("9 真实伤害", T.shot(ctx, l, e)[0]))
	var f := T.pk(ctx, 6.0, DamageTypes.POISON)
	f.inverted = true
	f.route = DamagePacket.Route.EFFECT
	rows.append(_hit("6 毒（反转成治疗）", T.shot(ctx, l, f)[0]))
	ctx.sides[1].resources.change(BattleStats.RES_ARMOR, -ctx.sides[1].resources.current(BattleStats.RES_ARMOR), &"tool")
	rows.append(_hit("清甲后 500 物理（过量）", T.shot(ctx, l, T.pk(ctx, 500.0))[0]))
	l.detach()
	rows.append_array(["", "## 真实整场（攻方 14 伤武器，种子 7，30 秒）：防方只换盾 / 只换甲", "",
		"| 防方 | 胜方 | 时长（秒） | 挂账整场同不挂 | 挨打 | 格挡合计 | 每击格挡 | 护甲吸收 | 扣血 | 过量 |",
		"|---|---|---|---|---|---|---|---|---|---|"])
	var samples: Array[String] = []
	for c in [["基线 甲 20 盾 3", {"max_armor": 20.0, "block": 3.0}], ["换盾 甲 20 盾 8", {"max_armor": 20.0, "block": 8.0}],
			["换甲 甲 60 盾 3", {"max_armor": 60.0, "block": 3.0}]]:
		var ra := RandomNumberGenerator.new()
		ra.seed = 7
		var plain := BattleSim.run(P._attacker(14.0), P._defender(c[1]), ra, 30.0)
		var rb := RandomNumberGenerator.new()
		rb.seed = 7
		var got := Q.run(P._attacker(14.0), P._defender(c[1]), rb, {}, 30.0)
		var r: BattleResult = got["result"]
		var lg: Mod240HitLedger = got["ledger"]
		var same := T._same(plain, r)
		all_same = all_same and same
		var tot := lg.totals(1)
		var per := "" if int(tot["hits"]) == 0 else _n(roundi(float(tot["block"]) / float(tot["hits"])))
		rows.append("| %s | %s | %s | %s | %d | %s | %s | %s | %s | %s |" % [c[0], ["攻方", "防方"][r.winner] if r.winner in [0, 1] else "平", snappedf(r.duration / 1000.0, 0.01),
			"是" if same else "否", tot["hits"], _n(tot["block"]), per, _n(tot["absorbed"]), _n(tot["hp_lost"]), _n(tot["overkill"])])
		var vic := lg.of_victim(1)
		for i in mini(3, vic.size()):
			samples.append(_hit("%s 第 %d 击（%ss）" % [c[0], i + 1, snappedf(float(vic[i]["t"]) / 1000.0, 0.01)], vic[i]))
	rows.append_array(["", "## 整场前三击明细", "",
		"| 情形 | 入伤 | 格挡 | 庇护 | 最终 | 穿透 | 护甲 前 → 后 | 吸收 | 血 前 → 后 | 扣血 | 过量 | 治疗 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|"])
	rows.append_array(samples)
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)
