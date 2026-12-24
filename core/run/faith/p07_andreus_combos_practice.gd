## P07-L2-17 A2 · 三趟对照的演练：拿着一趟的状态，一步步按动作号操作（请求号自动编），给窗口和工具同一份可见文字。
## 不存档、不碰正式局；种子只喂给本趟的隔离取样。
class_name P07AndreusCombosPractice
extends RefCounted

const C := preload("res://core/run/faith/p07_andreus_combos.gd")
const AC := preload("res://core/run/faith/p07_action_choice.gd")
const SC := preload("res://core/run/faith/p07_andreus_combos_scout.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const P := preload("res://core/run/faith/p07_theft_pool.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")
const T := preload("res://core/run/faith/p07_escape_odds_try.gd")
const M := preload("res://core/run/faith/p07_escape_odds_ransom.gd")
const TR := preload("res://core/run/faith/p07_andreus_combos_trip.gd")

## 每趟的样例路线（工具和截图用）：名字 → [运气好的种子?, 开局随机应变（-1 = 默认）, 动作号…]
const ROUTES := {
	1: {
		"give_up": [true, -1, "walk:A", "walk:E", "free"],
		"raid_win": [true, -1, "walk:A", "walk:E", "ambush", "win"],
		"marks_probe_raid_lose": [true, -1, "walk:A", "walk:C", "walk:B", "probe:3", "walk:E", "ambush", "lose", "tray:t70",
			"tray:t40", "pay"],
		"probe_then_detour": [true, -1, "walk:A", "probe:3", "walk:C", "walk:B", "walk:E", "ambush", "win"],
		"plain_fight": [true, -1, "walk:A", "walk:E", "fight", "win"],
	},
	2: {
		"give_up": [true, -1, "walk:A", "probe:2", "walk:E", "free"],
		"vanish_ok": [true, -1, "walk:A", "probe:2", "walk:E", "steal", "pick:first", "chaos"],
		"vanish_fail": [false, -1, "walk:A", "probe:2", "walk:E", "steal", "pick:first", "chaos", "lose", "tray:t40",
			"tray:t70", "pay"],
		"steal_feint": [true, -1, "walk:A", "walk:E", "steal", "pick:first", "feint", "win"],
		"escape_back": [true, -1, "walk:A", "walk:E", "free", "walk:B", "walk:E", "steal", "pick:first", "slip"],
	},
	3: {
		"give_up": [true, -1, "walk:A", "walk:E", "free"],
		"feint_win": [true, -1, "walk:A", "walk:E", "feint", "win"],
		"feint_lose_neg": [true, -1, "walk:A", "walk:E", "feint", "lose", "tray:t70", "haggle", "pay"],
		"fight_lose_haggle": [true, -1, "walk:A", "walk:E", "fight", "lose", "tray:t40", "haggle", "pay"],
		"zero_left": [true, 0, "walk:A", "walk:E", "fight", "lose", "tray:t40", "haggle", "pay"],
	},
}

var trip := 1
var lucky := true
var left0 := -1
var state: Dictionary = {}
var req_no := 0
var last: Dictionary = {}
var history: Array = []


static func open(trip_id: int = 1, good_seed: bool = true, left: int = -1) -> P07AndreusCombosPractice:
	var p := P07AndreusCombosPractice.new()
	p.reset(trip_id, good_seed, left)
	return p


func reset(trip_id: int, good_seed: bool, left: int = -1) -> void:
	trip = trip_id if TR.TRIPS.has(trip_id) else 1
	lucky = good_seed
	left0 = left
	state = TR.fresh(trip, TR.seed_for(trip, lucky))
	if left >= 0:
		state["left"] = left
	req_no = 0
	last = {}
	history = []


## 一步操作：动作号如 walk:A、probe:3、steal、pick:first（第一件候选）、tray:t70、pay
func do(id_in: String) -> Dictionary:
	var id := id_in
	var parts := id.split(":", true, 1)
	var q := {"act": parts[0]}
	if parts.size() > 1:
		match parts[0]:
			TR.A_WALK:
				q["to"] = parts[1]
			TR.A_PROBE:
				q["n"] = int(parts[1])
			TR.A_PICK:
				q["key"] = first_offer() if parts[1] == "first" else parts[1]
				id = "%s:%s" % [TR.A_PICK, q["key"]]
			TR.A_TRAY:
				q["key"] = parts[1]
	req_no += 1
	q["req"] = "q%d" % req_no
	# 键名按按下那一刻（之后同一个键可能变成「拿下」「关讨价」）
	var names := {"zh": act_label(id, "zh"), "en": act_label(id, "en")}
	var r := TR.act(state, q)
	if bool(r["ok"]):
		state = r["state"]
	last = {"id": id, "ok": bool(r["ok"]), "why": String(r["why"]), "res": (r["res"] as Dictionary).duplicate(true), "names": names}
	history.append(last.duplicate(true))
	return r


## 同一请求再发一次（重放）：应回首次结果、不改状态
func resend() -> Dictionary:
	var q := {"req": "q%d" % req_no, "act": String(last.get("id", "")).split(":", true, 1)[0]}
	return TR.act(state, q)


func first_offer() -> String:
	var rec := H.hand_rec(state["pool"], int(state["pool"]["hand"]))
	var offer: Array = rec.get("offer", [])
	return String(offer[0]) if not offer.is_empty() else ""


## 当前能点的：[{id, why, label}]
func buttons(lang: String = "zh") -> Array:
	var out: Array = []
	var acts := TR.acts(state)
	var keys := acts.keys()
	for k in keys:
		out.append({"id": String(k), "why": String(acts[k]), "label": act_label(String(k), lang)})
	return out


func act_label(id: String, lang: String) -> String:
	var parts := id.split(":", true, 1)
	match parts[0]:
		TR.A_WALK:
			return text("walk", lang) % parts[1]
		TR.A_PROBE:
			return text("probe", lang) % int(parts[1])
		TR.A_PICK:
			return text("pick", lang) % item_name(parts[1], lang)
		TR.A_TRAY:
			var on := parts[1] in (state["tray"] as Array)
			return text("tray_off" if on else "tray_on", lang) % tray_name(parts[1], lang)
		TR.A_HAGGLE:
			return text("haggle_off" if bool(state["haggle_on"]) else "haggle_on", lang)
		TR.A_WIN, TR.A_LOSE, TR.A_PAY:
			return text(parts[0], lang)
	return AC.text(parts[0], lang)


## 一步在历史里的键名（按下那一刻的）
static func label_of(step: Dictionary, lang: String) -> String:
	return String((step.get("names", {}) as Dictionary).get(lang, step.get("id", "")))


func item_name(key: String, lang: String) -> String:
	var e := P.entry(state["pool"], key)
	var def := TR.item_def(String(e.get("id", "")))
	return Names.of(def, lang) if def != null else key


func tray_name(key: String, lang: String) -> String:
	for row in TR.TRAY:
		if String(row[1]) == key:
			var def := TR.item_def(String(row[0]))
			return "%s %d" % [Names.of(def, lang) if def != null else key, int(row[2])]
	return key


static func why_text(why: String, lang: String) -> String:
	for src in [TEXT, SC.TEXT]:
		var t: Dictionary = (src as Dictionary).get(lang, {})
		if t.has(why):
			return String(t[why])
	for f in [Callable(AC, "text"), Callable(H, "text"), Callable(T, "text"), Callable(M, "text")]:
		var s := String(f.call(why, lang))
		if s != why:
			return s
	return why


static func secs(tenths: int, lang: String) -> String:
	return text("secs", lang) % [floori(tenths / 10.0), tenths % 10]


## 可见文字：窗口和重放比对用同一份
func lines(lang: String = "zh") -> Array:
	var s := state
	var out: Array = []
	var names: Array = (s["cards"] as Array).map(func(id): return C.name_of(String(id), lang))
	out.append(text("head", lang) % [trip, text("sep", lang).join(PackedStringArray(names))])
	out.append(text("wallet", lang) % [int(s["countdown"]), int(s["left"]), TR.LEFT, int(s["coins"]), int(s["weight"]),
		int(s["capacity"])])
	var sc: Dictionary = s["scout"]
	out.append(text("scout", lang) % [String(sc["at"]), (sc["marks"] as Array).size(), int(sc["probe"]), TR.insight(s)])
	match String(s["stage"]):
		TR.ST_PAGE, TR.ST_PICK:
			for r in TR.page_rows(s):
				out.append(page_line(r, lang))
			if String(s["stage"]) == TR.ST_PICK:
				var rec := H.hand_rec(s["pool"], int(s["pool"]["hand"]))
				var offer: Array = (rec.get("offer", []) as Array).map(func(k): return item_name(String(k), lang))
				out.append(text("offer", lang) % text("sep", lang).join(PackedStringArray(offer)))
		TR.ST_FIGHT, TR.ST_RANSOM, TR.ST_END:
			if not (s["fight"] as Dictionary).is_empty():
				out.append_array(fight_lines(lang))
	if String(s["stage"]) == TR.ST_RANSOM or (String(s["stage"]) == TR.ST_END and String(s["outcome"]) == TR.O_PAID):
		out.append_array(ransom_lines(lang))
	if String(s["outcome"]) != "" and String(s["stage"]) in [TR.ST_MAP, TR.ST_END]:
		out.append(outcome_line(lang))
	if not last.is_empty():
		out.append(last_line(lang))
	return out


func page_line(r: Dictionary, lang: String) -> String:
	var name := AC.text(String(r["id"]), lang)
	if String(r["why"]) != "":
		return text("row_no", lang) % [name, why_text(String(r["why"]), lang)]
	var tail: Array = []
	tail.append(AC.text("free_cost", lang) if int(r["cost"]) == 0 else AC.text("cost", lang) % int(r["cost"]))
	if int(r["pct"]) >= 0:
		tail.append(AC.text("pct", lang) % int(r["pct"]))
	return text("row_ok", lang) % [name, text("sep", lang).join(PackedStringArray(tail))]


func fight_lines(lang: String) -> Array:
	var f: Dictionary = state["fight"]
	var out: Array = []
	out.append(text("fight", lang) % [AC.text(String(f["mode"]), lang), int(f["start_hp"]), TR.FOE_HP,
		secs(int(f["foe_first"]), lang), secs(int(f["me_first"]), lang)])
	if not (f["hide"] as Dictionary).is_empty():
		var h: Dictionary = f["hide"]
		out.append(text("hide", lang) % [int(h["pct"]), int(h["by_cells"]), int(h["by_load"])])
	out.append(text("dodge", lang) % [D.panel(f["before"], lang)["line"], D.panel(f["after"], lang)["line"]])
	out.append(text("result", lang) % [int(f["sure"]), int(f["lost"]), int(f["head"])])
	return out


func ransom_lines(lang: String) -> Array:
	var p := TR.ransom_plan(state, bool(state["haggle_on"]))
	var tray: Array = (state["tray"] as Array).map(func(k): return tray_name(String(k), lang))
	var out: Array = []
	out.append(text("ransom", lang) % [TR.PRICE, text("sep", lang).join(PackedStringArray(tray)) if not tray.is_empty() else "—"])
	if int(p["neg_extra"]) > 0:
		out.append(M.text("neg", lang) % [tray_name(String(p["top_key"]), lang), int(p["neg_extra"])])
	out.append(M.haggle_line(p, lang))
	out.append(M.text("pay", lang) % int(p["coins"]))
	if int(p["waste"]) > 0:
		out.append(M.text("waste", lang) % int(p["waste"]))
	return out


func outcome_line(lang: String) -> String:
	match String(state["outcome"]):
		TR.O_STAY:
			var kept := 0
			for row in state["taken"]:
				kept += 1 if int((row as Dictionary)["enc"]) == int(state["enc"]) else 0
			return text("gave_up", lang) if kept == 0 else text("got_away", lang) % kept
		TR.O_WON:
			return text("won", lang)
		TR.O_PAID:
			return text("paid", lang)
	return ""


func last_line(lang: String) -> String:
	if bool(last["ok"]):
		var res: Dictionary = last["res"]
		if res.has("roll") and res.has("pct") and String(last["id"]).begins_with(AC.A_CHAOS):
			return text("chaos_res", lang) % [int(res["pct"]), int(res["roll"]), text("ok" if bool(res["ok"]) else "fail", lang)]
		if res.has("roll") and res.has("pct"):
			return text("steal_res", lang) % [int(res["pct"]), int(res["roll"]), text("ok" if bool(res.get("hit", false)) else "fail", lang)]
		return text("did", lang) % label_of(last, lang)
	return text("refused", lang) % why_text(String(last["why"]), lang)


#region 文字
const TEXT := {
	"zh": {
		"head": "第 %d 趟 · %s", "sep": "、", "wallet": "倒计时 %d · 随机应变 %d/%d · 金币 %d · 负重 %d/%d",
		"scout": "在 %s · 暗记 %d · 探头 %d · 洞察 %d/5", "secs": "%d.%d 秒",
		"walk": "走到 %s", "probe": "探头 %d", "pick": "拿%s", "tray_on": "放上%s", "tray_off": "拿下%s",
		"haggle_on": "开讨价", "haggle_off": "关讨价", "win": "打赢了（演练）", "lose": "打输了（演练）", "pay": "成交",
		"row_ok": "%s：%s", "row_no": "%s：%s", "offer": "候选：%s",
		"fight": "%s · 敌人开战 %d/%d · 敌方首动 %s · 己方首动 %s", "hide": "躲藏 %d%%（空格 %d ＋ 负重 %d）",
		"dodge": "开战 %s → 结束 %s", "result": "必闪用 %d 次 · 掉血 %d · 先手准备 ＋%d",
		"ransom": "求饶开价 %d · 托盘：%s",
		"gave_up": "放弃：留在原点，敌人仍在", "got_away": "脱身：带走 %d 件，敌人仍在", "won": "打赢了", "paid": "求饶成交",
		"chaos_res": "趁乱脱身 %d%% · 取样 %d · %s", "steal_res": "偷取 %d%% · 取样 %d · %s", "ok": "成功", "fail": "失败",
		"did": "已%s", "refused": "不行：%s",
		TR.X_BAD: "这一步不存在", TR.X_STAGE: "现在不能这么做", TR.X_COUNTDOWN: "倒计时不够", TR.X_SAME_REQ: "同一请求换了动作",
		TR.X_SHORT: "金币不够",
	},
	"en": {
		"head": "Trip %d · %s", "sep": ", ", "wallet": "Countdown %d · Wits %d/%d · Gold %d · Load %d/%d",
		"scout": "At %s · Marks %d · Peek %d · Insight %d/5", "secs": "%d.%d s",
		"walk": "Walk to %s", "probe": "Peek %d", "pick": "Take %s", "tray_on": "Put %s on", "tray_off": "Take %s off",
		"haggle_on": "Haggle", "haggle_off": "Stop haggling", "win": "Won (practice)", "lose": "Lost (practice)", "pay": "Deal",
		"row_ok": "%s: %s", "row_no": "%s: %s", "offer": "Offered: %s",
		"fight": "%s · foe starts %d/%d · foe first strike %s · yours %s", "hide": "Hide %d%% (cells %d + load %d)",
		"dodge": "Start %s → end %s", "result": "Sure dodges used %d · Health lost %d · Head Start +%d",
		"ransom": "Ransom asks %d · tray: %s",
		"gave_up": "Gave up: still here, the foe stays", "got_away": "Got away with %d, the foe stays", "won": "Won",
		"paid": "Ransom paid",
		"chaos_res": "Vanish %d%% · roll %d · %s", "steal_res": "Steal %d%% · roll %d · %s", "ok": "success", "fail": "failed",
		"did": "Done: %s", "refused": "Not now: %s",
		TR.X_BAD: "No such step", TR.X_STAGE: "Not at this point", TR.X_COUNTDOWN: "Not enough countdown",
		TR.X_SAME_REQ: "Same request, different act", TR.X_SHORT: "Not enough gold",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, key))
#endregion


## 跑一条样例路线：返回演练（状态已走完）和每步的可见文字
static func run_route(trip_id: int, name: String, lang: String = "zh") -> Dictionary:
	var r: Array = ROUTES[trip_id][name]
	var p := open(trip_id, bool(r[0]), int(r[1]))
	var steps: Array = []
	for i in range(2, r.size()):
		var id := String(r[i])
		if id == "%s:first" % TR.A_PICK:
			id = "%s:%s" % [TR.A_PICK, p.first_offer()]
		var label := p.act_label(id, lang)
		var res := p.do(id)
		steps.append({"id": id, "label": label, "ok": bool(res["ok"]), "why": String(res["why"]), "lines": p.lines(lang)})
	return {"practice": p, "steps": steps}
