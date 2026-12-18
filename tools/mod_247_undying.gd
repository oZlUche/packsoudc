## MOD-247：归零、坚持期与倒下的对照（测试配置：0 方 10 血带坚持，1 方 1000 血；原 BattleSim.run_context，种子 3）。
##
##     godot --headless --path . --script res://tools/mod_247_undying.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/battle/test_mod_247_death.gd")
const H := preload("res://tests/battle/test_effect_system.gd")


func _sec(v: int) -> String:
	return "%.2f" % StatMath.to_float(v)


func _line(name: String, f: Dictionary) -> String:
	var h: Dictionary = f["hero"]
	var u: Variant = h["undying"]
	var heals: PackedStringArray = []
	for x in h["heals_in_window"]:
		heals.append("%s +%s %s%s" % [_sec(int(x["at"])), _sec(int(x["delta"])), x["reason"], "（到期同刻，算上）" if bool(x["at_deadline"]) and bool(x["counted"]) else ""])
	return "| %s | %s | %s | %s | %s | %s | %s | %s | %d | %s |" % [name,
		" ".join((h["zeros"] as Array).map(func(z: int) -> String: return _sec(z))) if not (h["zeros"] as Array).is_empty() else "—",
		"%s → %s" % [_sec(int(u["at"])), _sec(int(u["until"]))] if u != null else "—",
		"；".join(heals) if not heals.is_empty() else "—",
		" ".join((h["rezero_in_window"] as Array).map(func(z: int) -> String: return _sec(z))) if not (h["rezero_in_window"] as Array).is_empty() else "—",
		"%s %s" % [_sec(int(h["verdict"]["at"])), h["verdict"]["kind"]] if h["verdict"] != null else "—",
		" ".join((h["died"] as Array).map(func(d: Dictionary) -> String: return _sec(int(d["at"])))) if not (h["died"] as Array).is_empty() else "—",
		String(h["outcome"]), int(f["result"].winner),
		"无差" if Mod247Death.check(f["read"], f["secs"]).is_empty() else ", ".join(Mod247Death.check(f["read"], f["secs"]))]


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var out: Array[String] = ["# MOD-247 致死伤害、坚持期与治疗救回", "",
		"0 方 10 血（坚持秒数见情形），1 方 1000 血；开场一击 50 打到 0。只读原 BattleSim 的日志：归零 = 生命 RESOURCE_CHANGED 降到 0，进坚持 = EFFECT_RESOLVED undying，倒下 = DIED。原时序同一刻：先补回复 → 判坚持到期 → 出手。", "",
		"| 情形 | 归零时刻 | 坚持期 | 期内回复 | 期内再归零 | 判定 | DIED | 结果 | 胜方 | 对账 |", "|---|---|---|---|---|---|---|---|---|---|"]
	out.append(_line("无坚持", T._fight(0.0, [], [T._opener(50.0)])))
	out.append(_line("坚持 2 秒、持续零血", T._fight(2.0, [], [T._opener(50.0)])))
	out.append(_line("坚持 2 秒、1.5 秒回 5（救回）、2.5 秒挨 12", T._fight(2.0, [T._every(1.5, [T._heal(5.0)])], [T._opener(50.0), T._every(2.5, [H._damage(12.0)])])))
	out.append(_line("坚持 2 秒、规则治疗正好 2 秒", T._fight(2.0, [T._every(2.0, [T._heal(5.0)])], [T._opener(50.0)])))
	out.append(_line("坚持 2 秒、每秒自然回 3", T._fight(2.0, [], [T._opener(50.0)], 3.0, 3.0)))
	out.append(_line("坚持 2.5 秒、期内再归零后救回", T._fight(2.5, [T._every(1.0, [T._heal(5.0)])], [T._opener(50.0), T._every(1.5, [H._damage(12.0)])], 2.8)))
	out.append(_line("坚持 2 秒、没归零", T._fight(2.0, [], [T._every(1.0, [H._damage(1.0)])], 3.0)))
	out.append(_line("坚持 5 秒、2 秒就结束", T._fight(5.0, [], [T._opener(50.0)], 2.0)))
	out.append("")
	out.append("到期同刻：自然回复在判定前补上（算上，救回）；规则治疗在判定后，倒下的一方这一刻不再出手（没有回血）。救回后再归零：坚持只用一次，当场倒下。坚持期里再归零不发 DIED。没归零就没有期限。胜方 −1 = 打满时限两边都活。")
	var text := "\n".join(out) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit()
