## MOD-456 证据：godot --headless --path . --script res://tools/mod_456_shared_rule_state.gd -- --out <md>
extends SceneTree


static func _s(v: Variant) -> String:
	return str(v).replace("|", "/")


static func _t(a: Array) -> String:
	return ", ".join(a.map(func(x: int) -> String: return str(float(x) / float(StatMath.ONE)))) if not a.is_empty() else "—"


static func _sk(a: Array) -> String:
	return ", ".join(a.map(func(x: String) -> String: return "%s %s" % [float(int(x.split(":")[0])) / float(StatMath.ONE), x.split(":")[1]])) if not a.is_empty() else "—"


static func _block(L: PackedStringArray, name: String, a: Dictionary, b: Dictionary, w: Dictionary, ok: bool) -> void:
	L.append("### %s %s" % ["✓" if ok else "✗", name])
	L.append("")
	L.append("| 实例（侧 / UID / 次序键） | 出手 共用 / 副本 / 推算 | 跳过（共用） | 已用次数 共用 / 副本 / 推算 | 就绪时刻 共用 / 推算 |")
	L.append("|---|---|---|---|---|")
	var keys: Array = (a["inst"] as Dictionary).keys()
	keys.sort()
	for k: String in keys:
		var x: Dictionary = a["inst"][k]
		var y: Dictionary = b["inst"].get(k, {})
		var z: Dictionary = w["inst"].get(k, {})
		L.append("| %s | %s / %s / %s | %s | %d / %d / %d | %s / %s |" % [_s(k), _t(x["fires"]), _t(y.get("fires", [])), _t(z.get("fires", [])),
			_sk(x["skips"]), int(x["uses"]), int(y.get("uses", -1)), int(z.get("uses", -1)), _t([x["ready"]]), _t([z.get("ready", -1)])])
	for s in 2:
		L.append("- %d 方耐力差 共用 %s / 副本 %s / 推算 %s；生命差 %s / %s / %s" % [s, _t([a["res"][s]["stamina"]]), _t([b["res"][s]["stamina"]]), _t([w["res"][s]["stamina"]]),
			_t([a["res"][s]["hp"]]), _t([b["res"][s]["hp"]]), _t([w["res"][s]["hp"]])])
	L.append("")


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var res := Mod456Shared.look(Mod456Config.from({}))
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-456 共用规则定义时的战斗状态隔离（工具 tools/mod_456_shared_rule_state.gd 生成）")
	L.append("")
	L.append("同一个规则定义（冷却按件属性、全场限 %d 次、耗 %s 耐力、对对手 1 点固定伤害）给双方多件物品共用；同样的局面再用每件一份独立副本跑一遍，原 run_context 打 %s 秒。时刻为秒。" % [Mod456Shared.USES, Mod456Shared.PAY, Mod456Shared.HORIZON])
	L.append("")
	for r: Dictionary in res["rows"]:
		_block(L, r["name"], r["shared"], r["copies"], r["want"], r["ok"])
		L.append("- 共用 = 副本：%s；共用定义没变：%s" % ["是" if r["same"] else "否", "是" if r["intact"] else "否"])
		L.append("")
		if not r["ok"]:
			bad += 1
	var rb: Dictionary = res["rebuild"]
	_block(L, rb["name"] + " · 第一场", rb["first"], rb["second"], rb["want"], rb["ok"])
	L.append("- 上表「副本」列为第二场：两场相同 = %s；共用定义没变：%s" % ["是" if rb["first"] == rb["second"] else "否", "是" if rb["intact"] else "否"])
	if not rb["ok"]:
		bad += 1
	L.append("")
	L.append("不符 %d 项" % bad)
	var text := "\n".join(L) + "\n"
	if out != "":
		FileAccess.open(out, FileAccess.WRITE).store_string(text)
	else:
		print(text)
	quit(0 if bad == 0 else 1)
