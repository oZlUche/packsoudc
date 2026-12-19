## MOD-452 证据：godot --headless --path . --script res://tools/mod_452_bag_outbound.gd -- --out <md>
extends SceneTree


static func _f(v: int) -> String:
	return "%s" % (float(v) / float(StatMath.ONE))


static func _st(g: Dictionary) -> String:
	return "%s / %s%% / %s" % [_f(int(g["stats"]["damage"]["flat"])), _f(int(g["stats"]["damage"]["percent"]) * 100), _f(int(g["stats"]["max_hp"]["flat"]))]


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var res := Mod452Outbound.look(Mod452Config.from({}))
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-452 包内给出者的外送倍率（工具 tools/mod_452_bag_outbound.gd 生成）")
	L.append("")
	L.append("4×2 棋盘，A 包 (0,0)、B 包 (2,0)，各 2×2；包的自身回复倍率 1、加次 0。给出的修饰：伤害加算 +3、乘算 +20%% 与 −5%%、生命上限加算 −2；附加规则一条（固定获得 %s）。接收者基础伤害 10、生命上限 10、暴击率 0。" % Mod452Outbound.RULE_GAIN)
	L.append("grant = 增益格（给出者给左右两格）；feed = 非轮读法杖的装载（晶石站在法杖左右两格）。数值为原值（定点 ÷ 10000）。")
	L.append("")
	L.append("| 途径 | 情形 | 给出者倍率 原 / 推算 | 伤害加算 / 乘算 / 生命加算 原 | 推算 | 附加规则（量） | 首次命中 原 / 推算 | 原件不变 | 一致 |")
	L.append("|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in res["cases"]:
		var g: Dictionary = r["got"]
		var w: Dictionary = r["want"]
		L.append("| %s | %s | %s / %s | %s | %s | %d %s | %s / %s | %s | %s |" % [r["path"], r["name"], str(g["mults"]), str(w["mults"]), _st(g), _st(w),
			int(g["attached"]), str(g["gains"]), _f(int(g["first"])), _f(int(w["first"])), "是" if r["intact"] else "否", "✓" if r["ok"] else "✗"])
		if not r["ok"]:
			bad += 1
	L.append("")
	L.append("## 受益格反例")
	L.append("")
	L.append("| 情形 | 提供者所在包倍率 | 伤害加算 / 乘算 原 | 推算 | 终值 原 / 推算 / 若一概套倍率 | 首次命中 | 一致 |")
	L.append("|---|---|---|---|---|---|---|")
	for r: Dictionary in res["receive"]:
		var g2: Dictionary = r["got"]
		var w2: Dictionary = r["want"]
		L.append("| %s | %s | %s | %s | %s / %s / %s | %s | %s |" % [r["name"], str(r["mults"]), _st(g2), _st(w2),
			_f(int(g2["damage"])), _f(int(w2["damage"])), _f(int(r["if_scaled"])), _f(int(g2["first"])), "✓" if r["ok"] else "✗"])
		if not r["ok"]:
			bad += 1
	L.append("")
	L.append("不符 %d 项" % bad)
	var text := "\n".join(L) + "\n"
	if out != "":
		FileAccess.open(out, FileAccess.WRITE).store_string(text)
	else:
		print(text)
	quit(0 if bad == 0 else 1)
