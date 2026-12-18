## MOD-84 返程整批换与单件拆前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_84_exchange.gd > table.md
## 开关清单与调用点；同种子一批（持 07S1 + 07S3）在四种开关下的等选、报价与可交项；每种开关下换 / 拆 / 留的回执、
## 原件去向、新 UID、地面数；报价后关项、战中暂存、连点、存档失败重试、回执核对。退出码 0。
extends SceneTree

const C := preload("res://tests/run/test_p07_scavenger_return_cards.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")
const P := preload("res://core/run/faith/p07_scavenger_return_practice.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")
const AT := 4
const CFGS := {"都开": {}, "关换": {"return.swap": false}, "关拆": {"return.split": false}, "都关": {"return.swap": false, "return.split": false}, "换坏值": {"return.swap": "x"}}


func _init() -> void:
	var out: Array[String] = ["# MOD-84 返程整批换料和单件拆分（L2-08 演练 LOOP 图，MOD-69 之上）", "",
		"## 开关", "", "| 键 | 归属 | 牌 | 默认 | 依赖 | 存档 | 在 |", "|---|---|---|---|---|---|---|"]
	for e in Mod84Keys.inventory():
		out.append("| %s | %s | %s | %s | %s | %s | %s |" % [e["key"], e["owner"], e["card"], e["default"], str(e["dep"]), e["save"], e["present"]])
	out.append_array(["", "## 调用点", ""])
	for hp in Mod84Run.HOST_POINTS:
		out.append("- %s → `%s`" % [hp["at"], hp["use"]])
	for b in Mod84Exchange.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	var s := C.split_seed()
	out.append_array(["", "## 同种子 %d：4 → 0 → 4 命中（持 07S1 + 07S3）" % s, "",
		"| 开关 | 等选 | 换报价 | 拆报价 | 换 | 拆 | 留 | 地面 |", "|---|---|---|---|---|---|---|---|"])
	for name in CFGS:
		out.append(_row(name, s, Mod84Config.from(CFGS[name])))
	var none := P.open(M.LOOP, [], {"seed": s})
	C.back(none)
	out.append("| 未持（原演练） | — | — | — | — | — | — | %s |" % "、".join(C.ids_on(none.ground_of(AT))))
	out.append_array(["", "## 其它情形", ""])
	var on := Mod84Config.from({})
	var p := _open(s, on)
	var q := Mod84Exchange.quote(p, on)
	var both := Mod84Config.from(CFGS["都关"])
	var bk := Mod84Exchange.new_book()
	var u0 := int((q["split"] as Dictionary).keys()[0])
	var a1 := Mod84Exchange.swap(p, both, bk, Mod84Exchange.ticket_of(q, {"id": q["swap"]["id"]}))
	var a2 := Mod84Exchange.split(p, both, bk, Mod84Exchange.ticket_of(q, {"uid": u0, "pair": q["split"][u0]["pair"]}))
	var a3 := Mod84Exchange.keep(p, both, bk, Mod84Exchange.ticket_of(q))
	out.append("- 报价后两项都关：换 %s、拆 %s、留 %s（落地 %d，地面 %s）" % [_w(a1), _w(a2), _w(a3), int(a3.get("landed", 0)), "、".join(C.ids_on(p.ground_of(AT)))])
	var h := P.open(M.LOOP, [K.S1, K.S3], {"seed": s})
	Mod84Exchange.step(h, on, AT)
	Mod84Exchange.step(h, on, 0)
	h.set_encounter(AT)
	var hr := Mod84Exchange.step(h, on, AT)
	var hq := Mod84Exchange.quote(h, on, 0)
	var hs := String(h.batch(0)["state"]) if bool(hr["held"]) else "?"
	var hg := h.ground_of(AT).item_count()
	var he := Mod84Exchange.end_encounter(h, on)
	out.append("- 战中暂存：命中后批状态 %s、报价 %s、地面 %d；遭遇结束后报价 %s（换 %s）" % [hs, _w(hq),
		hg, _w(he["choice"]), String(he["choice"].get("swap", {}).get("id", ""))])
	var c := _open(s, on)
	var cq := Mod84Exchange.quote(c, on)
	var cb := Mod84Exchange.new_book()
	var c1 := Mod84Exchange.swap(c, on, cb, Mod84Exchange.ticket_of(cq, {"id": cq["swap"]["id"]}))
	var c2 := Mod84Exchange.split(c, on, cb, Mod84Exchange.ticket_of(cq, {"uid": u0, "pair": cq["split"][u0]["pair"]}))
	var c3 := Mod84Exchange.swap(c, on, cb, Mod84Exchange.ticket_of(cq, {"id": cq["swap"]["id"]}))
	out.append("- 连点：先换 %s（新 UID %d），再拆 %s、再换 %s；地面 %d 件" % [_w(c1), int(c1["uid"]), _w(c2), _w(c3), c.ground_of(AT).item_count()])
	var r := _open(s, on)
	var rb := Mod84Exchange.new_book()
	var saved := JSON.stringify(Mod84Run.save(r, on, rb))
	var rq := Mod84Exchange.quote(r, on)
	var tk := Mod84Exchange.ticket_of(rq, {"id": rq["swap"]["id"], "rid": "r1"})
	var r1 := Mod84Exchange.swap(r, on, rb, tk)
	var rr := Mod84Exchange.swap(r, on, rb, tk)
	var back := Mod84Run.restore(JSON.parse_string(saved))
	var r2 := Mod84Exchange.swap(back[0], back[1], back[2], tk)
	out.append("- 存档失败重试：首交 UID %d；同号重发 replay=%s UID %d；回到存前重交 UID %d、演练一字不差 %s" % [int(r1["uid"]), rr.get("replay", false), int(rr["uid"]), int(r2["uid"]),
		"是" if JSON.stringify((back[0] as P07ScavengerReturnPractice).to_dict()) == JSON.stringify(r.to_dict()) else "否"])
	var x := _open(s, on)
	var xq := Mod84Exchange.quote(x, on)
	var bv := Mod84Exchange.ticket_of(xq, {"id": xq["swap"]["id"]})
	bv["ver"] = "x"
	var bu := Mod84Exchange.ticket_of(xq, {"id": xq["swap"]["id"]})
	(bu["uids"] as Array).append(999)
	out.append("- 回执核对：版本不对 %s；UID 集不对 %s；换的目标不对 %s" % [_w(Mod84Exchange.swap(x, on, rb, bv)), _w(Mod84Exchange.swap(x, on, rb, bu)),
		_w(Mod84Exchange.swap(x, on, rb, Mod84Exchange.ticket_of(xq, {"id": "no_such"})))])
	out.append("- 绿换两白：%d 号 %s（卖价 %d）→ %s（合计 %d）" % [u0, String(q["split"][u0]["id"]), int(q["split"][u0]["price"]), "、".join(q["split"][u0]["pair"]), int(q["split"][u0]["sum"])])
	print("\n".join(out))
	quit(0)


static func _open(s: int, cfg: Mod84Config) -> P07ScavengerReturnPractice:
	var p := P.open(M.LOOP, [K.S1, K.S3], {"seed": s})
	Mod84Exchange.step(p, cfg, AT)
	Mod84Exchange.step(p, cfg, 0)
	Mod84Exchange.step(p, cfg, AT)
	return p


static func _w(r: Dictionary) -> String:
	var why := String(r.get("why", ""))
	return "成" if why == "" else why


static func _row(name: String, s: int, cfg: Mod84Config) -> String:
	var res: Array = []
	var ground := ""
	var q0: Dictionary = {}
	for act in ["swap", "split", "keep"]:
		var p := _open(s, cfg)
		var q := Mod84Exchange.quote(p, cfg)
		if act == "swap":
			q0 = q
		var b := Mod84Exchange.new_book()
		if q["why"] != "":
			res.append("—")
			ground = "、".join(C.ids_on(p.ground_of(AT)))
			continue
		var r: Dictionary
		if act == "swap":
			r = Mod84Exchange.swap(p, cfg, b, Mod84Exchange.ticket_of(q, {"id": String(q["swap"]["id"])}))
		elif act == "split":
			var us: Array = (q["split"] as Dictionary).keys()
			var u := int(us[0]) if not us.is_empty() else -1
			r = Mod84Exchange.split(p, cfg, b, Mod84Exchange.ticket_of(q, {"uid": u, "pair": q["split"][u]["pair"] if u >= 0 else []}))
		else:
			r = Mod84Exchange.keep(p, cfg, b, Mod84Exchange.ticket_of(q))
		res.append(_w(r) + ("（%s）" % "、".join(C.ids_on(p.ground_of(AT))) if String(r["why"]) == "" else ""))
	var sw := "—" if q0.get("why", "") != "" else (String(q0["swap"]["id"]) if q0["swap"]["why"] == "" else String(q0["swap"]["why"]))
	var sp := "—" if q0.get("why", "") != "" else (str((q0["split"] as Dictionary).size()) + " 件" if q0["split_why"] == "" else String(q0["split_why"]))
	return "| %s | %s | %s | %s | %s | %s | %s | %s |" % [name, "是" if q0.get("why", "") == "" else "否（直接落地）", sw, sp, res[0], res[1], res[2], ground if ground != "" else "见各列"]
