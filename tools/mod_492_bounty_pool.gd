## MOD-492 证据：godot --headless --path . --script res://tools/mod_492_bounty_pool.gd -- --out <md>
## 「配齐却无合法件」会让原 bounty_pick 每次 push_error，只在这里跑（测试套件不触发引擎报错）。
extends SceneTree

const X := preload("res://core/run/mod_492/mod492_bounty.gd")


static func _j(a: Array) -> String:
	return " ".join(a.map(func(x: Variant) -> String: return String(x) if String(x) != "" else "（空）")) if not a.is_empty() else "—"


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-492 节点额外奖励的有效档位与材料例外（工具 tools/mod_492_bounty_pool.gd 生成）")
	L.append("")
	L.append("库：w2 a2（普通）/ ore2（素材）/ gear2（零件）/ bag2（包）/ gold2（金银）为 2 档；w3 / ore3 为 3 档；r5 为 5 档；bag1 / gold1 / ore1 为 1 档。白名单默认只有 gear2。点类 elite，每情形同一随机数连抽 6 次（有放回）。")
	L.append("「有效池」= 跳过空档与非正权重后的「档（权重）：候选」；空池情形原入口每次报错，报错只在本工具里出现。")
	L.append("")
	L.append("| 情形 | 配置 | 白名单 | 原入口档位 / 权重 | 有效池 | 6 次抽取 | 下一随机值 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|")
	var rows: Array = X.look(null, true)["rows"]
	for r: Dictionary in rows:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		var sc := X.scene(String(r["name"]))
		var live: String = "；".join((r["mine"]["live"] as Array).map(func(l: Dictionary) -> String: return "%d（%s）：%s" % [int(l["rarity"]), str(l["weight"]), _j(l["pool"])])) if not (r["mine"]["live"] as Array).is_empty() else r["mine"]["state"]
		var verdict: String = "一致" if ok and (r["notes"] as Array).is_empty() else ("**不一致** %s" % [r["bad"]] if not ok else "观察：%s" % "；".join(r["notes"]))
		L.append("| %s | %s | %s | %s / %s | %s | %s | %.6f / %.6f | %s |" % [r["name"], str(sc["weights"]), str(sc.get("white", ["gear2"])), str(r["got"]["rarities"]), str(r["got"]["weights"]),
			live, _j(r["got"]["picks"]), float(r["mine"]["next"]), float(r["got"]["next"]), verdict])
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮重放逐字一致：%s。调换库插入序后候选次序、每次结果与随机消耗都不变。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 未配置与空池都返回空、都不消耗随机；但空池每次抽都 push_error，同一点连抽 6 次报 6 次。")
	L.append("- 包即使写进 bounty_materials 也被去掉（包的判断在白名单之前）；金银同样不受白名单影响。")
	L.append("- 档位键「3」和「03」：bounty_rarities 不去重，列两遍 3 档，权重都按「3」查，「03」写的 5 被忽略；该档实际权重翻倍。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)
