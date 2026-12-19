## MOD-603 工具：环图补缺中断后能否换种子出图并保留拒因。生成器副本（Mod603Gen）走完整 generate，逐次交派生种子、环号、缺口、拒因计数、末次诊断与最终图；
## 副本没停过的配置再跑原生成器逐次对照随机状态。
## godot --headless --path . --script res://tools/mod_603_quota_retry_trace.gd -- --out <文件>
extends SceneTree

var out_path := ""
var md: Array[String] = []
## 逐次全列的（配置名, 种子）
const DETAIL := [["精英下限 2", 3], ["精英下限 3", 1], ["商店下限 2", 3], ["三类各 1", 3], ["多类型抢位", 1]]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
	_go.call_deferred()


static func configs() -> Array:
	return [
		["原配置 medium", Mod603Run.real(&"medium"), [1, 2, 3, 4], "原配置（下限全 0）"],
		["原配置 large", Mod603Run.real(&"large"), [1, 2, 3, 4], "原配置（下限全 0）"],
		["三类各 1", Mod603Run.tight(), [1, 2, 3, 4, 5, 6], "可终止混抽：每环 elite / rest / shop 各 1"],
		["休息下限 2", Mod603Run.mk({"rest": [2, 2], "elite": [0, 2], "shop": [0, 1]}), [1, 2, 3, 4, 5, 6], "每环 rest 2"],
		["精英下限 2", Mod603Run.mk({"elite": [2, 2], "rest": [0, 1], "shop": [0, 1]}), [1, 2, 3, 4, 5, 6], "每环 elite 2"],
		["精英下限 3", Mod603Run.stall(), [1, 2], "每环 elite 3（MOD-537 / 586 卡住配置）"],
		["商店下限 2", Mod603Run.mk({"shop": [2, 2], "rest": [0, 2], "elite": [0, 2]}), [1, 2, 3, 4, 5, 6], "每环 shop 2"],
		["多类型抢位", Mod603Run.crowd(), [1, 2, 3], "每环 elite 2 + rest 2 + shop 1 同时要下限"],
	]


func _go() -> void:
	w("# MOD-603 环图补缺中断后能否换种子出图并保留拒因")
	w()
	w("生成器副本 Mod603Gen：generate（派生种子、至多 32 次、按最终校验重试）与 build 照原样，类型分配换 Mod603Typer —— 补下限照原循环（同一个混合候选池、同一次 randi_range），")
	w("只在候选池里只剩原类型时停止这一种类型的补缺，后续覆盖、相邻、撤离照常。「中途」= 补下限循环退出时的个数；「最终」= 整套分配后的个数。")
	w("副本在任何一次尝试里都没在「只有原类型」或保护上限处停过的配置，原流程可结束，另跑原生成器逐次对照；停过的只进副本。")
	var summary: Array[String] = []
	for c: Array in configs():
		var cfg: RingMapConfig = c[1]
		w()
		w("## %s（%s）" % [c[0], c[3]])
		w()
		w("| 种子 | 出图 | 尝试次数 | 停过（只有原类型）的尝试 | 保护上限 | 缺口分类（次） | 拒因计数（全部尝试） | 原流程对照 | 毫秒 |")
		w("|---|---|---|---|---|---|---|---|---|")
		for s in c[2]:
			var t := Mod603Run.trace(cfg, int(s), true)
			var stops := 0
			var kinds := {}
			for att: Dictionary in t["tries"]:
				if bool(att["stopped_same"]):
					stops += 1
				for gp: Dictionary in att["gaps"]:
					var k := "%s · %s" % [gp["why"], gp["kind"]]
					kinds[k] = int(kinds.get(k, 0)) + 1
			var host := "—（停过，原流程不结束，只进副本）"
			if bool(t["host_run"]):
				var h: Dictionary = t["host"]
				host = "尝试次数同 %s、每次随机状态同 %s、最终图同 %s、拒因同 %s" % [_yn(bool(h["attempts_same"])), _yn(bool(h["state_same"])), _yn(bool(h["graph_same"])), _yn(bool(h["tally_same"]))]
			w("| %d | %s | %d | %d | %s | %s | %s | %s | %d |" % [int(s), _yn(bool(t["ok"])), int(t["attempts"]), stops, _yn(bool(t["guard"])), _kv(kinds), _kv(t["tally"]), host, int(t["ms"])])
			summary.append("%s|%d|%s|%d|%d" % [c[0], int(s), _yn(bool(t["ok"])), int(t["attempts"]), stops])
			var want := false
			for d in DETAIL:
				want = want or (String(d[0]) == String(c[0]) and int(d[1]) == int(s))
			if want:
				_detail(String(c[0]), int(s), t)
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string("\n".join(md) + "\n")
		fa.close()
	else:
		print("\n".join(md))
	quit(0)


func _detail(name: String, s: int, t: Dictionary) -> void:
	w()
	w("### %s · 种子 %d 逐次" % [name, s])
	w()
	w("| 次 | 派生种子 | 造出图 | 中途缺口（环:类型 原因 中途→最终 / 下限，抽 / 白抽） | 分类 | 拒因计数 |")
	w("|---|---|---|---|---|---|")
	for att: Dictionary in t["tries"]:
		var gs: Array[String] = []
		var ks: Array[String] = []
		for gp: Dictionary in att["gaps"]:
			gs.append("%d:%s %s %d→%d / %d，%d / %d" % [int(gp["ring"]), gp["type"], gp["why"], int(gp["mid"]), int(gp["final"]), int(gp["need"]), int(gp["draws"]), int(gp["idle"])])
			if not ks.has(String(gp["kind"])):
				ks.append(String(gp["kind"]))
		w("| %d | %d | %s | %s | %s | %s |" % [int(att["i"]) + 1, int(att["seed"]), _yn(bool(att["built"])), "；".join(gs) if not gs.is_empty() else "无", "、".join(ks) if not ks.is_empty() else "—",
			_kv(att["tally"]) if not (att["tally"] as Dictionary).is_empty() else "通过"])
	w()
	w("- 末次诊断：" + (String(t["last_text"]).replace("\n", "；") if String(t["last_text"]) != "" else "通过"))
	if t.has("final"):
		var f: Dictionary = t["final"]
		var rs: Array[String] = []
		var rings: Array = (f["rings"] as Dictionary).keys()
		rings.sort()
		for r in rings:
			var x: Dictionary = f["rings"][r]
			rs.append("%d 环 精英 %d / 休息 %d / 商店 %d" % [int(r), int(x["elite"]), int(x["rest"]), int(x["shop"])])
		w("- 最终图：%d 点；%s；图摘要 %d" % [int(f["nodes"]), "，".join(rs), int(f["hash"])])
	else:
		w("- 最终图：无（%d 次用尽）" % int(t["attempts"]))


func w(s: String = "") -> void:
	md.append(s)


static func _kv(d: Dictionary) -> String:
	if d.is_empty():
		return "—"
	var keys: Array = d.keys()
	keys.sort_custom(func(a, b): return int(d[a]) > int(d[b]))
	var parts: Array[String] = []
	for k in keys:
		parts.append("%s ×%d" % [k, int(d[k])])
	return "，".join(parts)


static func _yn(b: bool) -> String:
	return "是" if b else "否"
