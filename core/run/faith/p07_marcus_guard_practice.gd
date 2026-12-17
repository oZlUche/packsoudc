## P07-L2-19 A2 practice: sample routes over [P07MarcusGuardBoard], the keys a step offers (greyed ones with their
## reason) and every visible line in Chinese and English. One practice = one equipment copy; nothing reaches a run,
## the account or a save.
##
## Act ids: put:<n> (first spot that fits) or put:<n>:<x>,<y>[:<rot>], take:<n>, move:<n>:<x>,<y>[:<rot>],
## pin:<x>,<y>, fail:<n>, restore:<n>, ch:<character>, other:<kind>:<points>, aegis:<points>, layout:<name>,
## cancel (back to the copy as it was opened), reopen (close and open the route again).
class_name P07MarcusGuardPractice
extends RefCounted

const G := preload("res://core/run/faith/p07_marcus_guard.gd")
const B := preload("res://core/run/faith/p07_marcus_guard_board.gd")

const R := &"round_shield"
const ROUTES := {
	"add_up": {"ch": "marcus", "layout": B.LOAN, "shields": [[R, Vector2i(1, 1)], [R, null], [R, null], [R, null]],
		"acts": ["put:2:3,1", "put:3:1,3", "put:4:3,3", "ch:andreus", "ch:marcus", "take:4"],
		"start": 5.0, "want": [7.0, 9.0, 11.0, 5.0, 11.0, 9.0]},
	"other_wins": {"ch": "marcus", "layout": B.LOAN, "others": {"innate": 14.0},
		"shields": [[&"kite_shield", Vector2i(1, 1)], [R, Vector2i(3, 1)], [R, null], [&"riposte_buckler", null]],
		"acts": ["put:3:3,3", "put:4:0,4:1", "other:innate:0", "other:temp:16", "other:temp:0"],
		"start": 14.0, "want": [14.0, 14.6, 14.6, 16.0, 14.6]},
	"fail_restore": {"ch": "marcus", "layout": B.LOAN,
		"shields": [[&"kite_shield", Vector2i(1, 1)], [R, Vector2i(3, 1)], [R, Vector2i(3, 3)]],
		"acts": ["fail:1", "restore:1", "fail:2", "ch:andreus", "ch:marcus", "restore:3", "restore:2"],
		"start": 13.0, "want": [7.0, 13.0, 11.0, 9.0, 11.0, 11.0, 13.0]},
	"main_swap": {"ch": "marcus", "layout": B.LOAN,
		"shields": [[R, Vector2i(1, 1)], [&"riposte_buckler", Vector2i(3, 1)], [&"steel_round_shield", null]],
		"acts": ["put:3:1,3", "take:3", "ch:brutus", "put:3:1,3", "ch:marcus"],
		"start": 6.6, "want": [10.6, 6.6, 5.0, 7.0, 10.6]},
	"aegis": {"ch": "marcus", "layout": B.LOAN,
		"shields": [[R, Vector2i(1, 1)], [R, Vector2i(3, 1)], [R, Vector2i(1, 3)], [R, Vector2i(3, 3)]],
		"acts": ["aegis:8", "aegis:12", "ch:andreus", "ch:marcus", "aegis:0"],
		"start": 11.0, "want": [11.0, 11.0, 5.0, 11.0, 11.0], "cut": [11.0, 12.0, 12.0, 12.0, 11.0]},
	"pin": {"ch": "marcus", "layout": B.LOAN,
		"shields": [[R, Vector2i(1, 1)], [R, Vector2i(3, 1)], [R, Vector2i(1, 3)], [R, Vector2i(3, 3)]],
		"acts": ["pin:7,5", "pin:1,1", "pin:0,4", "pin:0,2"],
		"start": 11.0, "want": [11.0, 11.0, 11.0, 11.0], "adj": [[], [], [3], [1]]},
	"scatter": {"ch": "marcus", "layout": B.SCATTER,
		"shields": [[R, Vector2i(0, 0)], [R, Vector2i(3, 0)], [R, Vector2i(6, 0)], [R, Vector2i(3, 3)]],
		"acts": ["ch:andreus", "ch:marcus", "layout:loan", "layout:scatter"],
		"start": 11.0, "want": [5.0, 11.0, 11.0, 11.0]},
	"cancel_reopen": {"ch": "marcus", "layout": B.LOAN, "shields": [[R, Vector2i(1, 1)], [R, null]],
		"acts": ["put:2:3,1", "other:temp:8", "cancel", "put:2:3,1", "reopen"],
		"start": 5.0, "want": [7.0, 8.0, 5.0, 7.0, 5.0]},
}
const ROUTE_ORDER := ["add_up", "other_wins", "fail_restore", "main_swap", "aegis", "pin", "scatter", "cancel_reopen"]
## The steps each route takes on purpose to show a refusal (step index from 0 → reason)
const REFUSE := {"fail_restore": {5: B.WHY_NOT_FAILED}, "pin": {1: B.WHY_PIN}}
## The independent sources and aegis the free keys offer, in whole points
const OFFER := {"innate": 14.0, "temp": 8.0, "faith": 6.0}
const OFFER_AEGIS := 8.0
const FAR_PIN := Vector2i(7, 5)

const TEXT := {
	"zh": {
		"add_up": "马库斯 · 一面一面加圆盾", "other_wins": "独立来源压过盾组：加盾为何不涨",
		"fail_restore": "主盾失效、副盾接替、恢复（同名两件）", "main_swap": "换主盾：钢圆盾顶上来",
		"aegis": "庇护比较（推演）", "pin": "贴着军功牌与不贴", "scatter": "四盾散放与方阵对照", "cancel_reopen": "取消与重开",
		"put": "移入%s", "put_at": "移入%s（%s）", "take": "移出%s", "move": "挪动%s（%s）", "pin_to": "军功牌挪到 %s",
		"pin_home": "军功牌挪回原位", "fail": "%s失效（推演）", "restore": "%s恢复", "ch": "换给%s",
		"other_set": "加上%s %s", "other_off": "去掉%s", "aegis_set": "加上庇护 %s（推演）", "aegis_off": "去掉庇护",
		"to_scatter": "改成散放（构造棋盘）", "to_loan": "改回借包方阵", "cancel": "取消，回到打开时", "reopen": "关闭后重开",
		"marcus": "马库斯", "andreus": "安德烈乌斯", "brutus": "布鲁图斯",
		"rule_marcus": "协防：主盾全额，其余每面盾 40%", "rule_other": "原规则：只取最高一层",
		"loan": "本趟借包 17 格重排", "scatter_l": "构造棋盘：四只小背包分开放（不是借包）",
		"head": "%s · %s", "layout_line": "棋盘：%s", "block": "格挡 %s · %s", "src_group": "盾组（主盾 %s）", "src_top": "最高一层 %s",
		"src_none": "没有格挡", "breakdown": "主盾 %s %s ＋ 副盾合计 %s × 40%% = %s → 盾组 %s",
		"breakdown_main": "只有主盾 %s %s → 盾组 %s", "parts": "副盾逐件：%s", "top_only": "只取最高一层：%s %s",
		"beaten": "当前由其他来源提供格挡：%s %s 不低于盾组 %s", "cmp_other": "同一套装备给其他角色：%s",
		"cmp_marcus": "同一套装备给马库斯：%s", "aegis_line": "推演（未接真实受击）：物理攻击 格挡 %s 对 庇护 %s → 用%s %s；火、冰、雷电只看庇护",
		"use_block": "格挡", "use_aegis": "庇护", "use_none": "都没有",
		"adj": "贴着军功牌的盾：%s（相邻不加成）", "adj_none": "没有盾贴着军功牌（相邻不加成）",
		"spares": "棋盘旁的备用盾：%s", "failed": "已失效（推演）：%s", "none": "无",
		"same_today": "按原规则算的结果与真实战斗单位一致", "fail_note": "有盾标了失效，真实战斗单位不知道，原规则同样按推演算",
		"change": "%s：%s → %s", "flat_other": "加盾没涨：当前由其他来源提供格挡", "flat_rule": "加盾没涨：原规则只取最高一层",
		"refused": "没做成：%s（%s）", "next": "下一步：%s", "end": "这条路线走完了", "opened": "与打开时逐项相同",
		"opened_bad": "与打开时不同：%s",
		"no_shield": "没有这面盾", "not_spare": "它已经在棋盘上", "not_on_board": "它不在棋盘上", "no_room": "那里放不下",
		"already_failed": "它已经失效", "not_failed": "它没有失效", "same": "和现在一样", "bad_value": "数值不对",
		"pin_no_room": "军功牌放不到那里", "needs_four": "不足四面盾",
		"innate": "天生格挡", "temp": "临时格挡", "faith": "信仰格挡", "at": "第 %d 列第 %d 行",
	},
	"en": {
		"add_up": "Marcus · add round shields one by one", "other_wins": "Another source beats the group",
		"fail_restore": "Main shield fails, a second takes over", "main_swap": "A new main shield",
		"aegis": "Aegis comparison (deduced)", "pin": "Touching the Phalera or not", "scatter": "Four shields apart or square",
		"cancel_reopen": "Cancel and reopen",
		"put": "Put in %s", "put_at": "Put in %s", "take": "Take out %s", "move": "Move %s (%s)", "pin_to": "Phalera to %s",
		"pin_home": "Phalera back", "fail": "%s fails (deduced)", "restore": "%s works again", "ch": "Give to %s",
		"other_set": "Add %s %s", "other_off": "Remove %s", "aegis_set": "Add Aegis %s (deduced)", "aegis_off": "Remove Aegis",
		"to_scatter": "Shields apart (constructed)", "to_loan": "Back to the lent bags", "cancel": "Cancel, back to the start", "reopen": "Close and reopen",
		"marcus": "Marcus", "andreus": "Andreus", "brutus": "Brutus",
		"rule_marcus": "Guard: main shield in full, 40% of each other", "rule_other": "Usual rule: highest layer only",
		"loan": "this trip's 17 lent cells, rearranged", "scatter_l": "constructed board: four small bags apart (not the lent bags)",
		"head": "%s · %s", "layout_line": "Board: %s", "block": "Block %s · %s", "src_group": "shield group (main: %s)", "src_top": "highest layer: %s",
		"src_none": "no block", "breakdown": "Main %s %s + others %s × 40%% = %s → group %s",
		"breakdown_main": "Only the main %s %s → group %s", "parts": "Each other shield: %s", "top_only": "Highest layer only: %s %s",
		"beaten": "Block currently comes from another source: %s %s, not below the group %s",
		"cmp_other": "Same gear on anyone else: %s", "cmp_marcus": "Same gear on Marcus: %s",
		"aegis_line": "Deduced (no real hit yet): a physical attack, Block %s vs Aegis %s → %s %s; fire, ice and lightning only see Aegis",
		"use_block": "Block", "use_aegis": "Aegis", "use_none": "neither",
		"adj": "Shields touching the Phalera: %s (no bonus for touching)", "adj_none": "No shield touches the Phalera (no bonus for touching)",
		"spares": "Spare shields beside the board: %s", "failed": "Not working (deduced): %s", "none": "none",
		"same_today": "The usual rule matches the real combat unit", "fail_note": "A shield is marked as failed; the real unit does not know, so the usual rule is deduced too",
		"change": "%s: %s → %s", "flat_other": "No gain: block comes from another source", "flat_rule": "No gain: the usual rule keeps only the highest layer",
		"refused": "Not done: %s (%s)", "next": "Next: %s", "end": "This route is finished", "opened": "Same as when opened, item by item",
		"opened_bad": "Not as when opened: %s",
		"no_shield": "No such shield", "not_spare": "Already on the board", "not_on_board": "Not on the board", "no_room": "It does not fit there",
		"already_failed": "Already failed", "not_failed": "It has not failed", "same": "Nothing would change", "bad_value": "Not a valid value",
		"pin_no_room": "The Phalera cannot go there", "needs_four": "Fewer than four shields",
		"innate": "Innate Block", "temp": "Temporary Block", "faith": "Faith Block", "at": "column %d, row %d",
	},
}

var route := ""
var state: Dictionary = {}
var opened: Dictionary = {}
var at := 0
var history: Array = []
var last: Dictionary = {}
var db: ItemDatabase = null


static func tx(key: String, lang: String) -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, key))


static func why_text(why: String, lang: String) -> String:
	return tx(why, lang)


static func open(route_id: String, items: ItemDatabase = null) -> P07MarcusGuardPractice:
	var p := P07MarcusGuardPractice.new()
	p.db = items
	if p.db == null:
		p.db = ItemDatabase.new()
		p.db.load_dir()
	p.reset(route_id)
	return p


static func fresh_of(route_id: String) -> Dictionary:
	var r: Dictionary = ROUTES[route_id]
	return B.fresh(String(r["ch"]), String(r["layout"]), r["shields"], r.get("others", {}), float(r.get("aegis", 0.0)))


func reset(route_id: String) -> void:
	route = route_id if ROUTES.has(route_id) else ROUTE_ORDER[0]
	state = fresh_of(route)
	opened = B.copy(state)
	at = 0
	history = []
	last = {}


func next_id() -> String:
	var acts: Array = ROUTES[route]["acts"]
	return String(acts[at]) if at < acts.size() else ""


#region acts
static func _cell(word: String) -> Vector2i:
	var xy := word.split(",")
	return Vector2i(int(xy[0]), int(xy[1])) if xy.size() == 2 else Vector2i(-1, -1)


## What [param id] does on [param s] (pure): the step's result. cancel / reopen give back a fresh look too.
func run_on(s: Dictionary, id: String) -> Dictionary:
	var parts := id.split(":")
	match parts[0]:
		"put":
			if parts.size() > 2:
				return B.put(s, db, int(parts[1]), _cell(parts[2]), int(parts[3]) if parts.size() > 3 else 0)
			return B.put(s, db, int(parts[1]))
		"take":
			return B.take(s, db, int(parts[1]))
		"move":
			return B.move(s, db, int(parts[1]), _cell(parts[2]) if parts.size() > 2 else Vector2i(-1, -1),
				int(parts[3]) if parts.size() > 3 else 0)
		"pin":
			return B.move_pin(s, db, _cell(parts[1]) if parts.size() > 1 else Vector2i(-1, -1))
		"fail", "restore":
			return B.set_failed(s, db, int(parts[1]), parts[0] == "fail")
		"ch":
			return B.switch_to(s, db, parts[1] if parts.size() > 1 else "")
		"other":
			return B.set_other(s, db, parts[1] if parts.size() > 1 else "", float(parts[2]) if parts.size() > 2 else -1.0)
		"aegis":
			return B.set_aegis(s, db, float(parts[1]) if parts.size() > 1 else -1.0)
		"layout":
			return B.relayout(s, db, parts[1] if parts.size() > 1 else "")
		"cancel", "reopen":
			var before := B.look(s, db)
			var back := B.copy(opened) if parts[0] == "cancel" else fresh_of(route)
			return {"ok": true, "why": "", "state": back, "before": before, "after": B.look(back, db)}
	var here := B.look(s, db)
	return {"ok": false, "why": B.WHY_BAD, "state": s, "before": here, "after": here}


## Do [param id]: its label is taken before it runs; the copy moves on only when it succeeds.
func do(id: String) -> Dictionary:
	var names := {"zh": label_of(id, "zh"), "en": label_of(id, "en")}
	var r := run_on(state, id)
	if r["ok"]:
		state = r["state"]
		if id == "reopen":
			opened = B.copy(state)
	if id == next_id():
		at += 1
	last = {"id": id, "ok": bool(r["ok"]), "why": String(r["why"]), "before": r["before"], "after": r["after"],
		"names": names}
	history.append(last)
	return r


func step_next() -> Dictionary:
	var id := next_id()
	return do(id) if id != "" else {}


## Every key a step can offer now: the route's next step first, then the free keys for this copy
func free_ids() -> Array:
	var ids: Array = []
	for e in B.spares(state):
		ids.append("put:%d" % int(e["n"]))
	for e in B.on_board(state):
		ids.append("take:%d" % int(e["n"]))
		ids.append(("restore:%d" if B.failed(state, int(e["uid"])) else "fail:%d") % int(e["n"]))
	for c in B.CHARS:
		ids.append("ch:" + String(c))
	for k in B.KINDS:
		ids.append("other:%s:%s" % [k, "0" if int(state["others"][k]) > 0 else str(OFFER[k])])
	ids.append("aegis:%s" % ("0" if int(state["aegis"]) > 0 else str(OFFER_AEGIS)))
	var home: Vector2i = B.LAYOUTS[state["layout"]]["pin"]
	var pin_at: Vector2i = state["pin"]["at"]
	ids.append("pin:%d,%d" % ([FAR_PIN.x, FAR_PIN.y] if pin_at == home else [home.x, home.y]))
	ids.append("layout:" + (B.SCATTER if String(state["layout"]) == B.LOAN else B.LOAN))
	ids.append("cancel")
	ids.append("reopen")
	return ids


## [{id, label, why}]: the route's next step first (always pressable), then the free keys with the reason they would
## be refused ("" = they go through)
func buttons(lang: String) -> Array:
	var res: Array = []
	var nid := next_id()
	var ids: Array = []
	if nid != "":
		ids.append(nid)
	for id in free_ids():
		if not ids.has(id):
			ids.append(id)
	for id in ids:
		var why := ""
		if id != nid:
			var r := run_on(state, String(id))
			why = "" if r["ok"] else String(r["why"])
		res.append({"id": String(id), "label": label_of(String(id), lang), "why": why})
	return res
#endregion


#region texts
func shield_name(n: int, lang: String) -> String:
	var e := B.shield(state, n)
	if e.is_empty():
		e = B.shield(opened, n)
	if e.is_empty():
		return "#%d" % n
	var d := db.get_def(StringName(e["id"])) if db != null else null
	return "%s %d" % [Names.of(d, lang) if d != null else String(e["id"]), n]


func _uid_name(uid: int, lang: String) -> String:
	for src in [state, opened]:
		for e in (src as Dictionary)["shields"]:
			if int(e["uid"]) == uid:
				return shield_name(int(e["n"]), lang)
	return "#%d" % uid


func label_of(id: String, lang: String) -> String:
	var parts := id.split(":")
	match parts[0]:
		"put":
			if parts.size() > 2:
				var c := _cell(parts[2])
				var tpl := tx("put_at", lang)     # English leaves the spot out (the key would not fit the column)
				if tpl.count("%s") < 2:
					return tpl % shield_name(int(parts[1]), lang)
				return tpl % [shield_name(int(parts[1]), lang), tx("at", lang) % [c.x + 1, c.y + 1]]
			return tx("put", lang) % shield_name(int(parts[1]), lang)
		"take":
			return tx("take", lang) % shield_name(int(parts[1]), lang)
		"move":
			var c := _cell(parts[2]) if parts.size() > 2 else Vector2i(-1, -1)
			return tx("move", lang) % [shield_name(int(parts[1]), lang), tx("at", lang) % [c.x + 1, c.y + 1]]
		"pin":
			var c := _cell(parts[1]) if parts.size() > 1 else Vector2i(-1, -1)
			if c == (B.LAYOUTS[state["layout"]]["pin"] as Vector2i):
				return tx("pin_home", lang)
			return tx("pin_to", lang) % (tx("at", lang) % [c.x + 1, c.y + 1])
		"fail", "restore":
			return tx(parts[0], lang) % shield_name(int(parts[1]), lang)
		"ch":
			return tx("ch", lang) % tx(parts[1] if parts.size() > 1 else "", lang)
		"other":
			var kind := parts[1] if parts.size() > 1 else ""
			var pts := float(parts[2]) if parts.size() > 2 else 0.0
			if pts <= 0.0:
				return tx("other_off", lang) % tx(kind, lang)
			return tx("other_set", lang) % [tx(kind, lang), G.shown(StatMath.from_float(pts))]
		"aegis":
			var pts := float(parts[1]) if parts.size() > 1 else 0.0
			if pts <= 0.0:
				return tx("aegis_off", lang)
			return tx("aegis_set", lang) % G.shown(StatMath.from_float(pts))
		"layout":
			return tx("to_scatter" if parts.size() > 1 and parts[1] == B.SCATTER else "to_loan", lang)
		"cancel", "reopen":
			return tx(parts[0], lang)
	return id


## "Block 7 · shield group (main: Round Shield 1)" for one guard result
func result_text(r: Dictionary, lang: String) -> String:
	var src := tx("src_none", lang)
	match String(r["win_from"]):
		G.WIN_GROUP:
			src = tx("src_group" if bool(r["on"]) else "src_top", lang) % _uid_name(int(r["win_uid"]), lang)
		G.WIN_OTHER:
			src = G.text(String(r["other_kind"]), lang)
	return tx("block", lang) % [G.shown(int(r["win"])), src]


## Every line the window shows on the right, from the copy now and the last step
func lines(lang: String) -> Array:
	var look := B.look(state, db)
	var g: Dictionary = look["guard"]
	var ch := String(state["ch"])
	var marcus := G.on_for(StringName(ch))
	var out: Array = []
	out.append(tx("head", lang) % [tx(ch, lang), tx("rule_marcus" if marcus else "rule_other", lang)])
	out.append(tx("layout_line", lang) % tx("scatter_l" if String(state["layout"]) == B.SCATTER else "loan", lang))
	out.append(result_text(g, lang))
	if marcus and int(g["main"]) > 0:
		if (g["seconds"] as Array).is_empty():
			out.append(tx("breakdown_main", lang) % [_uid_name(int(g["main"]), lang), G.shown(int(g["main_value"])),
				G.shown(int(g["group"]))])
		else:
			out.append(tx("breakdown", lang) % [_uid_name(int(g["main"]), lang), G.shown(int(g["main_value"])),
				G.shown(int(g["second_sum"])), G.shown(int(g["second_part"])), G.shown(int(g["group"]))])
			var parts := PackedStringArray()
			for sec in g["seconds"]:
				parts.append("%s · %s" % [_uid_name(int(sec["uid"]), lang), G.shown(int(sec["part"]))])
			out.append(tx("parts", lang) % ("、" if lang == "zh" else ", ").join(parts))
	elif not marcus and int(g["main"]) > 0:
		out.append(tx("top_only", lang) % [_uid_name(int(g["main"]), lang), G.shown(int(g["main_value"]))])
	if String(g["win_from"]) == G.WIN_OTHER and int(g["group"]) > 0:
		out.append(tx("beaten", lang) % [G.text(String(g["other_kind"]), lang), G.shown(int(g["other_value"])),
			G.shown(int(g["group"]))])
	var other_side := G.compute(_flip(look, not marcus))
	out.append(tx("cmp_marcus" if not marcus else "cmp_other", lang) % G.shown(int(other_side["win"])))
	var cut: Dictionary = look["cut"]
	if int(cut["aegis"]) > 0:
		out.append(tx("aegis_line", lang) % [G.shown(int(cut["block"])), G.shown(int(cut["aegis"])),
			tx("use_" + String(cut["use"]), lang), G.shown(int(cut["value"]))])
	var adj := PackedStringArray()
	for uid in look["adj"]:
		adj.append(_uid_name(int(uid), lang))
	out.append(tx("adj", lang) % ("、" if lang == "zh" else ", ").join(adj) if not adj.is_empty() else tx("adj_none", lang))
	var sp := PackedStringArray()
	for e in B.spares(state):
		sp.append(shield_name(int(e["n"]), lang))
	out.append(tx("spares", lang) % (("、" if lang == "zh" else ", ").join(sp) if not sp.is_empty() else tx("none", lang)))
	if not (state["fail"] as Array).is_empty():
		var fl := PackedStringArray()
		for uid in state["fail"]:
			fl.append(_uid_name(int(uid), lang))
		out.append(tx("failed", lang) % ("、" if lang == "zh" else ", ").join(fl))
		out.append(tx("fail_note", lang))
	elif bool(look["same_today"]):
		out.append(tx("same_today", lang))
	return out


## The guard input as the other kind of character would get it (Marcus ↔ anyone else)
func _flip(look: Dictionary, on: bool) -> Dictionary:
	var inactive := {}
	for uid in state["fail"]:
		inactive[int(uid)] = true
	var is_shield := {}
	for l in look["layers"]:
		if int(l["uid"]) > 0:
			is_shield[int(l["uid"])] = true
	return B._kinds(G.input_from_layers(look["layers"], on, is_shield, inactive))


## What the last step did: its change, why adding did not raise the block, or why it was refused
func last_lines(lang: String) -> Array:
	var out: Array = []
	if last.is_empty():
		return out
	var label := String(last["names"][lang])
	if not bool(last["ok"]):
		out.append(tx("refused", lang) % [label, why_text(String(last["why"]), lang)])
		return out
	var a: Dictionary = last["before"]["guard"]
	var b: Dictionary = last["after"]["guard"]
	out.append(tx("change", lang) % [label, result_text(a, lang), result_text(b, lang)])
	var adds := String(last["id"]).begins_with("put:") or String(last["id"]).begins_with("restore:")
	if adds and int(b["win"]) == int(a["win"]):
		if String(b["win_from"]) == G.WIN_OTHER:
			out.append(tx("flat_other", lang))
		elif not bool(b["on"]):
			out.append(tx("flat_rule", lang))
	if String(last["id"]) == "cancel" or String(last["id"]) == "reopen":
		var d := B.diff(state, opened)
		out.append(tx("opened", lang) if d.is_empty() else tx("opened_bad", lang) % ", ".join(PackedStringArray(d)))
	return out


func status_line(lang: String) -> String:
	var nid := next_id()
	return tx("next", lang) % label_of(nid, lang) if nid != "" else tx("end", lang)


func board_rows() -> Array:
	return B.diagram(state, db)


## Role of each mark on the board: "main", "second", "failed", "pin"
func roles() -> Dictionary:
	var look := B.look(state, db)
	var g: Dictionary = look["guard"]
	var res := {"M": "pin"}
	for e in B.on_board(state):
		var uid := int(e["uid"])
		var role := "second"
		if B.failed(state, uid):
			role = "failed"
		elif uid == int(g["main"]):
			role = "main"
		res[str(int(e["n"]))] = role
	return res
#endregion


#region replay
## Everything a step shows, to compare a replay with the first run
func snapshot() -> Dictionary:
	var look := B.look(state, db)
	return {"route": route, "at": at, "state": str(state), "win": int(look["guard"]["win"]),
		"from": String(look["guard"]["win_from"]), "uid": int(look["guard"]["win_uid"]), "cut": int(look["cut"]["value"]),
		"zh": lines("zh") + last_lines("zh"), "en": lines("en") + last_lines("en"), "board": board_rows()}


## Walk a route from the start: [{id, ok, why, snap}] for each step after the opening snapshot
static func walk(route_id: String, items: ItemDatabase = null) -> Array:
	var p := open(route_id, items)
	var res: Array = [{"id": "", "ok": true, "why": "", "snap": p.snapshot()}]
	while p.next_id() != "":
		var id := p.next_id()
		var r := p.step_next()
		res.append({"id": id, "ok": bool(r["ok"]), "why": String(r["why"]), "snap": p.snapshot()})
	return res
#endregion
