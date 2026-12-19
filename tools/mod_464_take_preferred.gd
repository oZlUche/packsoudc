## MOD-464 证据：godot --headless --path . --script res://tools/mod_464_take_preferred.gd -- --out <md>
extends SceneTree


static func _l(a: Array) -> String:
	return ", ".join(a) if not a.is_empty() else "—"


static func _w(w: Variant, pool: Array) -> String:
	if w is int:
		return "从 %s 中 %d 件" % [_l(pool), int(w)]
	return _l(w)


static func _row(r: Dictionary) -> String:
	var w: Dictionary = r["want"]
	var ws := _w(w["storage"], []) if not (w["storage"] is int) else "%d 件" % int(w["storage"])
	if int(w.get("storage_extra", 0)) > 0:
		ws += " + 并列组里没进首选的 %d 件" % int(w["storage_extra"])
	var wr := _w(w["remain"], []) if not (w["remain"] is int) else "%d 件" % int(w["remain"])
	if int(w.get("remain_extra", 0)) > 0:
		wr += " + 并列组里没进首选的 %d 件" % int(w["remain_extra"])
	return "| %s | %d / %d | %s | %s | %s | %s | %s | %s | %s | %s |" % [r["name"], int(r["res"]["board"]), int(r["res"]["storage"]),
		_l(r["got"]["board"]), _w(w["board"], w.get("board_in", [])), _l(r["got"]["storage"]), ws, _l(r["got"]["remain"]), wr,
		"到达 %s；地上 %s" % [_l(r["board_order"]), _l(r["stash_order"])], "✓" if r["ok"] else "✗"]


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var res := Mod464Take.look(Mod464Config.from({}))
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-464 批量拾取时首选与备用容器的分流（工具 tools/mod_464_take_preferred.gd 生成）")
	L.append("")
	L.append("通用战利品：DOT 单格、DOM 横两格、P 为 2×2 包；W* 带武器标签，其余带杂物标签。首选 = 临时棋盘，备用 = 临时地上（或另一块棋盘），来源 = 地上或尸体棋盘。原 transfer_all_prefer 拾取后按 UID 查所在容器重建去向。")
	L.append("")
	L.append("| 情形 | 返回 board / storage | 进首选 | 手算 | 进备用 | 手算 | 留在来源 | 手算 | 实际次序（同占格数并列只记不判） | 一致 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in res["rows"]:
		L.append(_row(r))
		if not r["ok"]:
			bad += 1
	var ag: Dictionary = res["again"]
	L.append(_row(ag))
	if not ag["ok"]:
		bad += 1
	L.append("")
	L.append("- 每行都核：每件只在一个容器里、没有丢，返回的两个数等于按 UID 数出来的去向")
	L.append("- 包与散件混排：拾取前首选（要包、没有包）放不放得下单格 = %s；包先进首选后，两件横两格按占格数先进，单格进备用" % str(res["rows"][4]["first_dot_before"]))
	L.append("- 再次拾取：第一次留在来源 %s，腾空备用后再拾一次，只数这一次新搬的" % _l(ag["first_round"]["got"]["remain"]))
	L.append("")
	L.append("不符 %d 项" % bad)
	var text := "\n".join(L) + "\n"
	if out != "":
		FileAccess.open(out, FileAccess.WRITE).store_string(text)
	else:
		print(text)
	quit(0 if bad == 0 else 1)
