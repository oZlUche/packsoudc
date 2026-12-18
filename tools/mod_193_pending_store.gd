## MOD-193：奖励暂存与腾位后入库对照（真实 GameFlow + 原 MetaState.store_pending：先 pocket 收券，再 warehouse.rescue）。
##
##     godot --headless --path . --script res://tools/mod_193_pending_store.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_193_pending.gd")
const P := preload("res://core/run/mod_193/mod193_pending.gd")


func _row(name: String, r: Dictionary, f: GameFlow, twin: Array) -> String:
	var rc: Dictionary = r.get("receipt", {})
	return "| %s | %s | %d | %d | %d | %s | %d | %d | %s |" % [name, String(r["why"]) if String(r["why"]) != "" else "入库 + 存档",
		(rc.get("stored", []) as Array).size(), (rc.get("pocketed", []) as Array).size(), (rc.get("left", []) as Array).size(),
		str(rc.get("pages_added", "—")), f.meta.warehouse.page_count(), P.rows(f.meta).size(), "一样" if T._m(f) == twin else "不同"]


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var out: Array[String] = ["# MOD-193 奖励暂存与腾位后入库（原 MetaState.store_pending；仓库一页 2×2，第一页塞满）", "",
		"待存原顺序：同名 1 格两件（不同 UID）→ 券一张（叠 2）→ 一页放不下的一件。「原对照」= 另一份同样的档直接调原 store_pending。", "", "## 调用点", ""]
	for k in Mod193Run.HOST_POINTS:
		out.append("- %s：%s" % [k["at"], k["use"]])
	out.append_array(["", "| 情形 | 结果 | 进仓 | 收券 | 仍待存 | 这次加页 | 仓库页数 | 待存行 | 与原对照 |", "|---|---|---|---|---|---|---|---|---|"])
	var cfg := Mod193Config.from({})
	var p := T._pair("tool")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var book := P.new_book()
	var r := P.store(b, cfg, book, "e1")
	a.meta.store_pending()
	a.save_meta()
	out.append(_row("第一次进基地", r, b, T._m(a)))
	out.append(_row("同号重发", P.store(b, cfg, book, "e1"), b, T._m(a)))
	r = P.store(b, cfg, book, "e2")
	a.meta.store_pending()
	a.save_meta()
	out.append(_row("换号再进（放不下的那件）", r, b, T._m(a)))
	r = P.store(b, Mod193Config.from({"reward.pending_notice": false}), book, "e3")
	a.meta.store_pending()
	a.save_meta()
	out.append(_row("提醒关再进", r, b, T._m(a)))
	var q := T._pair("tool2")
	var b2: GameFlow = q[1]
	var a2: GameFlow = q[0]
	var bk := P.new_book()
	r = P.store(b2, cfg, bk, "e1", {"save": func() -> bool: return false})
	a2.meta.store_pending()
	out.append(_row("存档失败", r, b2, T._m(a2)))
	out.append(_row("同号补存", P.store(b2, cfg, bk, "e1"), b2, T._m(a2)))
	var k := T._pair("tool3")
	var rk := P.store(k[1], cfg, P.new_book(), "e1", {"break_check": "test"})
	(k[0] as GameFlow).meta.store_pending()
	out.append(_row("对账不过（测试注入，入库已落、不存档）", rk, k[1], T._m(k[0])))
	out.append_array(["", "券夹：第一次入库后 %s；原对照 %s。" % [JSON.stringify(b.meta.tickets), JSON.stringify(a.meta.tickets)], "",
		"观察：待存里有一页放不下的件时，原 rescue 每次进基地都把临时页加满（每次 %d 页）且留着，页数随进入次数涨；本卡照原样核算（「这次加页」列），不收页，交一线 / 检验线看。" % Warehouse.RESCUE_PAGES])
	for tag in ["tool", "tool2", "tool3"]:
		T._done(tag)
	var text := "\n".join(out) + "\n"
	if path != "":
		var fa := FileAccess.open(path, FileAccess.WRITE)
		fa.store_string(text)
	print(text)
	quit(0)
