## MOD-491 证据：godot --headless --path . --script res://tools/mod_491_drop_chance_bounds.gd -- --out <md>
extends SceneTree

const X := preload("res://core/run/mod_491/mod491_chance.gd")


static func _n(v: float) -> String:
	return ("%.4f" % v).rstrip("0").trim_suffix(".") if v != 0.0 else "0"


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-491 同一组难度与幸运修正对两种掉率的影响（工具 tools/mod_491_drop_chance_bounds.gd 生成）")
	L.append("")
	L.append("规则取默认：基础掉率 [0.6, 0.45, 0.3, 0.15, 0.05, 0.02]，难度 0.05/级，幸运 0.02/点，珍宝 0.05、单档 4 一件。持有物一件（默认 2 档，不必掉）；关保底、BOSS、额外掉落。")
	L.append("「专用加成逐步」= 每次 add_drop_owned_chance 后的定点值（10000 = 1）；「末端钳」= 全部加完再钳一次的对照值。判定列写「随机值 → 结果」，三个种子各跑原 roll 两次。")
	L.append("")
	L.append("| 情形 | 共用加成 | 专用加成逐步 / 末端钳 | 倍率 | 持有物 原值 → 钳后 | 珍宝 原值 → 钳后 | 判定（持有物；珍宝） | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|")
	for r: Dictionary in X.look()["rows"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		var e: Dictionary = r["expect"]
		var st := " → ".join((e["steps"] as Array).map(func(x: Dictionary) -> String: return "%+d=%d" % [int(x["add"]), int(x["after"])])) if not (e["steps"] as Array).is_empty() else "—"
		var draws := "<br>".join((r["draws"] as Array).map(func(d: Dictionary) -> String:
			var w: Dictionary = d["want"]
			return "%d：%s → %s；%s → %s" % [int(d["seed"]), _n(float(w["r1"])), "掉" if bool(d["got"]["dropped"]) else "不掉", _n(float(w["r2"])), "中" if bool(d["got"]["treasure"]) else "不中"]))
		L.append("| %s | %s | %s / %d | %s | %s → %s | %s → %s | %s | %s |" % [r["name"], _n(float(e["common"])), st, int(e["end_clamp"]), _n(float(e["mult"])),
			_n(float(e["owned_raw"])), _n(float(r["owned"])), _n(float(e["treasure_raw"])), _n(float(r["treasure"])), draws, "一致" if ok else "**不一致** %s" % [r["bad"]]])
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮重放逐字一致：%s。同种子原 roll 两次判定逐字一致。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 持有物专用加成每次加完就钳：先减后加（−30%、+50%）得 0.5，只在末端钳是 0.2；先加越顶再减（+80%、+80%、−50%）得 0.5，末端钳是 1。同一组加成换个先后结果不同。")
	L.append("- 幸运为负时两种掉率都被压低，负值不像难度那样按 0 处理。")
	L.append("- 倍率在钳之前乘：倍率大于一时持有物 1.25 被截到 1，珍宝 0.625 未到顶；钳在乘倍率之后，不在加成之后。")
	L.append("- 缺上下文时专用加成、难度、幸运、倍率都不生效，roll 只掷一次珍宝。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)
