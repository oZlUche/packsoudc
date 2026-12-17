## MOD-37 求饶抵物与讨价前后表（只读，不存档，不动正式钱包）：
##     godot --headless --path . --script res://tools/mod_37_ransom_tray.gd > table.md
## 每种情形：开关、托盘、每件归属、全开报价 / 当前实付、实省（相对两牌都不算）、剩余机会、成交号、讨价原因、多抵。退出码 0。
extends SceneTree

const R := preload("res://core/run/faith/p07_escape_odds_ransom.gd")

const A := {"key": "A", "value": 40, "ordinary": true}
const A2 := {"key": "A2", "value": 40, "ordinary": true}
const B := {"key": "B", "value": 70, "ordinary": true}


func _init() -> void:
	var out: Array[String] = ["# MOD-37 求饶抵物与讨价前后表（L2-16 原 plan / deal；两张牌都持有，玩家开着讨价）", "",
		"| 情形 | 关 | 原价 | 钱包 / 机会 | 托盘 | 结果 | 归属 | 全开报价 | 实付 | 实省 | 余机会 | 成交号 | 讨价 | 谈判多抵 | 多抵不找零 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var n := Mod37Keys.NEG
	var h := Mod37Keys.HAGGLE
	var cases := [
		["只交 A：全开", [], 100, 40, 1, [A]], ["只交 A：仅谈判", [h], 100, 40, 1, [A]],
		["只交 A：仅讨价", [n], 100, 40, 1, [A]], ["只交 A：全关", [n, h], 100, 40, 1, [A]],
		["只交 B：开谈判", [], 100, 40, 1, [B]], ["只交 B：开谈判、关讨价", [h], 100, 40, 1, [B]],
		["同价先入 A、A2", [], 100, 40, 1, [A, A2]], ["重复实例 A、A", [], 100, 40, 1, [A, A]],
		["钱包 39：仅谈判", [h], 100, 39, 1, [A]], ["钱包 39：全开", [], 100, 39, 1, [A]],
		["原价 2", [], 2, 40, 1, []], ["零机会", [], 100, 40, 0, [A]],
	]
	for c in cases:
		var s := R.fresh(int(c[4]), int(c[3]))
		var q := {"req": "r1", "price": c[2], "tray": c[5], "cards": {"neg": true, "haggle": true}, "haggle_on": true}
		var cfg := Mod37Config.without(c[1])
		var o := Mod37Tray.deal(s, cfg, q)
		var rc := Mod37Tray.receipt(s, o, q, ["A", "A2", "B"])
		var lk := Mod37Tray.look(s, cfg, q)
		out.append(_row(c[0], cfg, int(c[2]), s, c[5], rc, lk))
	out.append_array(["", "## 预览后关项与重发", "", "| 步 | 动作 | 结果 | 实付 | 钱包 / 余机会 | 备注 |", "|---|---|---|---|---|---|"])
	var s0 := R.fresh(1, 40)
	var q0 := {"req": "r1", "price": 100, "tray": [A], "cards": {"neg": true, "haggle": true}, "haggle_on": true}
	var lk0 := Mod37Tray.look(s0, Mod37Config.from({}), q0)
	out.append("| 1 | 全开预览 | — | %d | 40 / 1 | 戳 %s |" % [int(lk0["coins"]), lk0["stamp"]])
	var off := Mod37Config.without([Mod37Keys.HAGGLE])
	var st := Mod37Tray.deal(s0, off, q0, lk0)
	out.append("| 2 | 关讨价后按旧预览确认 | 拒 %s | — | %d / %d | 新预览实付 %d，原因 %s |" % [st["why"], int(st["state"]["coins"]), int(st["state"]["left"]), int(st["fresh"]["coins"]), JSON.stringify(st["fresh"]["off"])])
	var ok := Mod37Tray.deal(s0, off, q0, st["fresh"])
	out.append("| 3 | 按新预览确认 | 成 | %d | %d / %d | 成交号 r1 |" % [int(ok["res"]["coins"]), int(ok["state"]["coins"]), int(ok["state"]["left"])])
	var re := Mod37Tray.deal(ok["state"], Mod37Config.from({}), q0, lk0)
	out.append("| 4 | 重开讨价、同号重发 | 成（原结果） | %d | %d / %d | 重发 %s，不再扣 |" % [int(re["res"]["coins"]), int(re["state"]["coins"]), int(re["state"]["left"]), str(re["res"]["replay"])])
	var q2 := q0.duplicate(true)
	q2["req"] = "r2"
	var d2 := Mod37Tray.deal(ok["state"], Mod37Config.from({}), q2)
	out.append("| 5 | 别的号再成交 | 拒 %s | — | %d / %d | 一张天平只成交一次 |" % [d2["why"], int(d2["state"]["coins"]), int(d2["state"]["left"])])
	print("\n".join(out))
	quit(0)


static func _row(name: String, cfg: Mod37Config, price: int, s: Dictionary, tray: Array, rc: Dictionary, lk: Dictionary) -> String:
	var keys: Array[String] = []
	for r in tray:
		keys.append(String((r as Dictionary)["key"]))
	var fates: Array[String] = []
	for k in ["A", "A2", "B"]:
		fates.append("%s %s" % [k, "交" if String(rc["fates"][k]) == "given" else "留"])
	var off := cfg.off_keys()
	return "| %s | %s | %d | %d / %d | %s | %s | %s | %d | %s | %s | %d | %s | %s | %d | %d |" % [name, "—" if off.is_empty() else " ".join(off), price,
		int(s["coins"]), int(s["left"]), " ".join(keys) if not keys.is_empty() else "空", "成" if bool(rc["ok"]) else "拒 " + String(rc["why"]),
		"，".join(fates), int(rc["quote_full"]), str(rc["paid"]) if bool(rc["ok"]) else "—", str(rc["saved"]) if bool(rc["ok"]) else "—",
		int(rc["left"]), String(rc["req"]) if String(rc["req"]) != "" else "—", String(lk["haggle_why"]) if String(lk["haggle_why"]) != "" else "用 1 次",
		int(lk["neg_extra"]), int(lk["waste"])]
