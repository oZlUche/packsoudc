## P07-L2-20 A2 practice: try the phalera on a cell of a sample board and read the current spot against the trial,
## side by side ([P07MarcusHonorPreview]). One practice = one sample board that never changes: a try only moves the
## trial column; nothing reaches a run, the account or a save, and no honor is spent or given.
##
## Act ids: try:<x>,<y> (the phalera on that cell; a refused cell keeps the trial on the current spot and says why),
## win:<battle|elite|core> (the trial reads the points after one such win: the next fight only), pts:<n> (practice
## points; clears the trial), undo (one act back), reset (back to the sample as opened), reopen (close and open again).
class_name P07MarcusHonorPreviewPractice
extends RefCounted

const P := preload("res://core/run/faith/p07_marcus_honor_preview.gd")
const S := preload("res://core/run/faith/p07_marcus_honor_preview_samples.gd")

const ROUTES := {
	"into_bag": {"sample": "loan_empty", "points": 0, "acts": ["try:1,2", "try:3,2", "undo", "reset"]},
	"thresholds": {"sample": "loan_items", "points": 2,
		"acts": ["win:battle", "pts:7", "win:battle", "pts:14", "win:battle", "pts:24", "win:battle", "pts:7", "win:elite"]},
	"gold_edge": {"sample": "loan_items", "points": 8, "acts": ["try:0,2", "try:4,2", "try:0,2", "undo", "undo", "undo"]},
	"corners": {"sample": "loan_items", "points": 8,
		"acts": ["try:0,0", "try:7,5", "try:8,2", "try:0,2", "try:2,2", "try:3,2"]},
	"bronze_only": {"sample": "loan_items", "points": 0, "acts": ["try:0,2", "win:core"]},
	"belt": {"sample": "belt", "points": 3, "acts": ["try:5,4", "try:4,2"]},
	"reopen": {"sample": "loan_empty", "points": 0, "acts": ["try:1,2", "pts:8", "reopen"]},
}
const ROUTE_ORDER := ["into_bag", "thresholds", "gold_edge", "corners", "bronze_only", "belt", "reopen"]
## The steps each route takes on purpose to show a refusal (step index from 0 -> reason)
const REFUSE := {"into_bag": {1: P.WHY_SAME}, "corners": {2: P.WHY_OUT, 4: P.WHY_TAKEN, 5: P.WHY_SAME},
	"belt": {0: P.WHY_BAG}}
## What the window shows after the opening (index 0) and after each step: the trial spot (null = where the phalera
## is), free bag cells and stage (current, trial), and new, kept and lost beneficiaries by the sample's short names
const WANT := {
	"into_bag": [
		{"at": null, "free": [17, 17], "stage": [0, 0]}, {"at": Vector2i(1, 2), "free": [17, 16], "stage": [0, 0]},
		{"at": null, "free": [17, 17]}, {"at": Vector2i(1, 2), "free": [17, 16]}, {"at": null, "free": [17, 17]}],
	"thresholds": [
		{"stage": [0, 0], "free": [5, 5]}, {"stage": [0, 1], "g": [], "k": ["K1", "K2"], "l": []}, {"stage": [1, 1]},
		{"stage": [1, 2], "g": ["K3"], "k": ["K1", "K2"]}, {"stage": [2, 2]}, {"stage": [2, 3], "g": ["K4"]},
		{"stage": [3, 3]}, {"stage": [3, 4], "g": [], "k": ["K1", "K2", "K3", "K4"]}, {"stage": [1, 1]},
		{"stage": [1, 2], "g": ["K3"], "k": ["K1", "K2"]}],
	"gold_edge": [
		{"at": null, "free": [5, 5]}, {"at": Vector2i(0, 2), "g": ["K4"], "k": ["K3"], "l": ["K1", "K2"], "free": [5, 4]},
		{"at": Vector2i(4, 2), "g": ["K5"], "k": ["K1"], "l": ["K2", "K3"], "free": [5, 5]},
		{"at": Vector2i(0, 2), "g": ["K4"], "k": ["K3"], "l": ["K1", "K2"], "free": [5, 4]},
		{"at": Vector2i(4, 2), "g": ["K5"]}, {"at": Vector2i(0, 2), "g": ["K4"]}, {"at": null, "g": [], "l": []}],
	"corners": [
		{"at": null}, {"at": Vector2i(0, 0), "k": ["K3"], "l": ["K1", "K2"], "clip": 5},
		{"at": Vector2i(7, 5), "g": [], "k": [], "l": ["K1", "K2", "K3"], "clip": 5}, {"at": null, "g": [], "l": []},
		{"at": Vector2i(0, 2), "g": ["K4"], "l": ["K1", "K2"]}, {"at": null, "g": [], "l": []}, {"at": null, "g": [], "l": []}],
	"bronze_only": [
		{"at": null, "stage": [0, 0]}, {"at": Vector2i(0, 2), "stage": [0, 0], "g": ["K4"], "l": ["K1", "K2"], "free": [5, 4]},
		{"at": Vector2i(0, 2), "stage": [0, 1], "g": ["K4"], "l": ["K1", "K2"]}],
	"belt": [{"at": null, "free": [20, 20]}, {"at": null, "free": [20, 20]}, {"at": Vector2i(4, 2), "free": [20, 20]}],
	"reopen": [
		{"at": null, "stage": [0, 0]}, {"at": Vector2i(1, 2), "free": [17, 16]}, {"at": null, "stage": [2, 2], "free": [17, 17]},
		{"at": null, "stage": [0, 0], "free": [17, 17]}],
}
const POINT_KEYS := [0, 3, 8, 15, 25]
const WIN_TYPES := ["battle", "elite", "core"]
const WHY_NO_UNDO := "no_undo"
const WHY_BAD := "bad_act"

const TEXT := {
	"zh": {
		"into_bag": "空包：挪进皮革包中心", "thresholds": "门槛：差一点升阶", "gold_edge": "金阶挪到左边再换回",
		"corners": "角落、出界、重叠、原位", "bronze_only": "铜阶只有位置", "belt": "药水带不收军功牌（构造）",
		"reopen": "关闭后重开",
		"try": "试摆到 %s", "win": "预览胜一场%s", "battle": "普通战", "elite": "精英", "core": "核心", "pts": "演练点数 %d",
		"undo": "撤销", "reset": "重置", "reopen_k": "关闭后重开",
		"at": "第 %d 列第 %d 行", "head": "军功 %d 点 · %s阶 · %s", "next_up": "再 %d 点升%s阶", "full": "已到最高阶",
		"col_now": "当前", "col_trial": "试摆", "pos": "位置：%s", "stage": "阶位：%s（%d 点）",
		"cover": "覆盖：%d 格", "cover_cut": "覆盖：%d 格（%d 格在棋盘外或缺格）", "lit": "受益：%s", "bonus": "加成：%s",
		"spare": "包内空格：%d", "none": "无", "position_only": "铜阶只有位置",
		"gained": "新增受益：%s", "kept": "保留受益：%s", "lost": "失去受益：%s", "same_list": "受益名单不变",
		"skipped": "在圈里但不受益：%s", "spare_delta": "包内空格 %d → %d", "bronze_note": "铜阶只有位置变化，圈内武器暂无加成",
		"refused": "%s 没放：%s。试摆列保持原摆", "win_note": "胜一场%s +%d 点：%d → %d，从下一场起按%s阶（只预览，不发军功）",
		"stage_up": "阶位 %s → %s，加成按新阶，不叠加", "drill": "操练常驻：%d 件武器%s、重量 %d%%，与军功牌位置无关",
		"drill_none": "棋盘上没有武器，操练暂不生效",
		"next": "下一步：%s", "end": "这条路线走完了", "change": "%s：%s", "opened": "与打开时相同",
		"no_undo": "没有可撤销的", "bad_act": "这一步不认识",
		"real": "实际摆法", "constructed": "构造样例",
	},
	"en": {
		"into_bag": "Lent bags: into the leather bag", "thresholds": "One point short of a stage", "gold_edge": "Gold: to the left and back",
		"corners": "Corners, off board, overlap, same spot", "bronze_only": "Bronze shows cells only", "belt": "A potion belt refuses it (constructed)",
		"reopen": "Close and reopen",
		"try": "Try %s", "win": "Preview one %s win", "battle": "battle", "elite": "elite", "core": "core", "pts": "Practice %d pts",
		"undo": "Undo", "reset": "Reset", "reopen_k": "Close and reopen",
		"at": "col %d, row %d", "head": "Honor %d · %s · %s", "next_up": "%d more for %s", "full": "Top stage",
		"col_now": "Now", "col_trial": "Trial", "pos": "Spot: %s", "stage": "Stage: %s (%d pts)",
		"cover": "Covers %d cells", "cover_cut": "Covers %d cells (%d off board or missing)", "lit": "Gains: %s", "bonus": "Bonus: %s",
		"spare": "Free bag cells: %d", "none": "none", "position_only": "Bronze: cells only",
		"gained": "New: %s", "kept": "Kept: %s", "lost": "Lost: %s", "same_list": "Same weapons gain",
		"skipped": "In the circle, no gain: %s", "spare_delta": "Free bag cells %d → %d", "bronze_note": "Bronze changes only the cells; weapons there gain nothing yet",
		"refused": "Not placed at %s: %s. The trial stays where it is", "win_note": "One %s win +%d: %d → %d, %s from the next fight (preview only, no Honor given)",
		"stage_up": "Stage %s → %s; the new stage's bonus replaces the old", "drill": "Drill, always on: %d weapons %s, weight %d%%, wherever the Phalera is",
		"drill_none": "No weapon on the board; Drill has nothing to act on",
		"next": "Next: %s", "end": "This route is finished", "change": "%s: %s", "opened": "As when opened",
		"no_undo": "Nothing to undo", "bad_act": "Unknown step",
		"real": "real layout", "constructed": "constructed sample",
	},
}

var route := ""
var sample: Dictionary = {}
var points := 0
var trial_at := P.HERE
var trial_points := 0
var refused: Dictionary = {}
var stack: Array = []
var at := 0
var history: Array = []
var last: Dictionary = {}


static func tx(key: String, lang: String) -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, TEXT["zh"].get(key, key)))


## A reason in words: the preview's own refusals, then the practice's
static func why_text(why: String, lang: String) -> String:
	if P.WHYS.has(why):
		return P.text(why, lang)
	return tx(why, lang)


static func open(route_id: String) -> P07MarcusHonorPreviewPractice:
	var p := P07MarcusHonorPreviewPractice.new()
	p.reset(route_id)
	return p


func reset(route_id: String) -> void:
	route = route_id if ROUTES.has(route_id) else ROUTE_ORDER[0]
	sample = S.build(String(ROUTES[route]["sample"]))
	_to_opening()
	at = 0
	history = []
	last = {}


func _to_opening() -> void:
	points = int(ROUTES[route]["points"])
	trial_points = points
	trial_at = P.HERE
	refused = {}
	stack = []


func board() -> GridInventory:
	return sample["board"]


func pin_at() -> Vector2i:
	return board().get_item(S.PIN_UID).origin


func next_id() -> String:
	var acts: Array = ROUTES[route]["acts"]
	return String(acts[at]) if at < acts.size() else ""


#region acts
static func _cell(word: String) -> Vector2i:
	var xy := word.split(",")
	return Vector2i(int(xy[0]), int(xy[1])) if xy.size() == 2 else Vector2i(-9, -9)


## The comparison the window shows now: the current spot with the practice points against the trial
func compare_now(lang: String = "zh") -> Dictionary:
	return P.compare(board(), S.PIN_UID, points, trial_points, trial_at, lang)


func _keep() -> Dictionary:
	return {"points": points, "trial_points": trial_points, "trial_at": trial_at, "refused": refused.duplicate()}


func _restore(k: Dictionary) -> void:
	points = int(k["points"])
	trial_points = int(k["trial_points"])
	trial_at = k["trial_at"]
	refused = (k["refused"] as Dictionary).duplicate()


## What [param id] would do now, without doing it: {ok, why}
func check(id: String) -> Dictionary:
	var parts := id.split(":")
	match parts[0]:
		"try":
			var c := _cell(parts[1]) if parts.size() > 1 else Vector2i(-9, -9)
			var r := P.compare(board(), S.PIN_UID, points, trial_points, c)
			return {"ok": bool(r["ok"]), "why": String(r["why"])}
		"win":
			var kind := parts[1] if parts.size() > 1 else ""
			if not WIN_TYPES.has(kind):
				return {"ok": false, "why": WHY_BAD}
			var after := int(P.after_win(board().get_item(S.PIN_UID).def, points, StringName(kind))["after"])
			return {"ok": after != trial_points, "why": "" if after != trial_points else P.WHY_SAME}
		"pts":
			var n := int(parts[1]) if parts.size() > 1 else -1
			if n < 0:
				return {"ok": false, "why": P.WHY_BAD_POINTS}
			return {"ok": n != points or trial_at != P.HERE or trial_points != points or not refused.is_empty(), "why": P.WHY_SAME}
		"undo":
			return {"ok": not stack.is_empty(), "why": "" if not stack.is_empty() else WHY_NO_UNDO}
		"reset", "reopen":
			return {"ok": true, "why": ""}
	return {"ok": false, "why": WHY_BAD}


## Do [param id]. A try always changes what the window shows (a refused cell clears the trial and names the reason),
## so it is kept for undo either way; its "ok" says whether the phalera could go there.
func do(id: String) -> Dictionary:
	var names := {"zh": label_of(id, "zh"), "en": label_of(id, "en")}
	var before := compare_now()
	var parts := id.split(":")
	var ok := true
	var why := ""
	match parts[0]:
		"try":
			var c := _cell(parts[1]) if parts.size() > 1 else Vector2i(-9, -9)
			stack.append(_keep())
			var r := P.compare(board(), S.PIN_UID, points, trial_points, c)
			ok = bool(r["ok"])
			why = String(r["why"])
			if ok:
				trial_at = c if c != pin_at() else P.HERE
				refused = {}
			else:
				trial_at = P.HERE
				refused = {"at": c, "why": why}
		"win":
			var chk := check(id)
			ok = bool(chk["ok"])
			why = String(chk["why"])
			if ok:
				stack.append(_keep())
				trial_points = int(P.after_win(board().get_item(S.PIN_UID).def, points, StringName(parts[1]))["after"])
		"pts":
			var chk := check(id)
			ok = bool(chk["ok"])
			why = String(chk["why"])
			if ok:
				stack.append(_keep())
				points = int(parts[1])
				trial_points = points
				trial_at = P.HERE
				refused = {}
		"undo":
			ok = not stack.is_empty()
			why = "" if ok else WHY_NO_UNDO
			if ok:
				_restore(stack.pop_back())
		"reset", "reopen":
			_to_opening()
			if parts[0] == "reopen":
				sample = S.build(String(ROUTES[route]["sample"]))
		_:
			ok = false
			why = WHY_BAD
	if id == next_id():
		at += 1
	last = {"id": id, "ok": ok, "why": why, "before": before, "after": compare_now(), "names": names}
	history.append(last)
	return last


func step_next() -> Dictionary:
	var id := next_id()
	return do(id) if id != "" else {}


## The keys a step can offer besides the board cells: the route's next step first, then the free keys
func free_ids() -> Array:
	var ids: Array = []
	for t in WIN_TYPES:
		ids.append("win:" + String(t))
	for n in POINT_KEYS:
		ids.append("pts:%d" % n)
	ids.append("undo")
	ids.append("reset")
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
			var r := check(String(id))
			why = "" if r["ok"] else String(r["why"])
		res.append({"id": String(id), "label": label_of(String(id), lang), "why": why})
	return res
#endregion


#region texts
static func cell_text(c: Vector2i, lang: String) -> String:
	return tx("at", lang) % [c.x + 1, c.y + 1]


func label_of(id: String, lang: String) -> String:
	var parts := id.split(":")
	match parts[0]:
		"try":
			return tx("try", lang) % cell_text(_cell(parts[1]) if parts.size() > 1 else Vector2i(-9, -9), lang)
		"win":
			return tx("win", lang) % tx(parts[1] if parts.size() > 1 else "", lang)
		"pts":
			return tx("pts", lang) % (int(parts[1]) if parts.size() > 1 else 0)
		"undo", "reset":
			return tx(parts[0], lang)
		"reopen":
			return tx("reopen_k", lang)
	return id


## "匕首 2" for an item of the sample (the number is the sample's own short number)
func item_name(uid: int, lang: String) -> String:
	var inst := board().get_item(uid)
	var sn := S.short_of(sample, uid)
	var n := sn.substr(1) if sn.length() > 1 else ""
	var base := Names.of(inst.def, lang) if inst != null else "#%d" % uid
	return base + (" " + n if n != "" else "")


func _names(rows: Array, lang: String) -> String:
	var bits := PackedStringArray()
	for e in rows:
		bits.append(item_name(int(e["uid"]), lang))
	return ("、" if lang == "zh" else ", ").join(bits) if not bits.is_empty() else tx("none", lang)


func head_line(lang: String) -> String:
	var r := P.stage_row(board().get_item(S.PIN_UID).def, points, lang)
	var nxt := tx("full", lang) if int(r["next_after"]) < 0 else tx("next_up", lang) % [int(r["left"]), r["next_name"]]
	return tx("head", lang) % [points, r["name"], nxt]


func sample_line(lang: String) -> String:
	return "%s · %s" % [tx(route, lang), tx(String(sample["kind"]), lang)]


## The lines of one column (a view)
func column(v: Dictionary, lang: String) -> Array:
	var out: Array = []
	out.append(tx("pos", lang) % cell_text(v["at"], lang))
	out.append(tx("stage", lang) % [v["name"], int(v["points"])])
	var cut := (v["clipped"] as Array).size()
	out.append(tx("cover_cut", lang) % [(v["cells"] as Array).size(), cut] if cut > 0 else tx("cover", lang) % (v["cells"] as Array).size())
	out.append(tx("lit", lang) % _names(v["lit"], lang))
	out.append(tx("bonus", lang) % (tx("position_only", lang) if bool(v["position_only"]) else P.mods_text(v["mods"], lang)))
	out.append(tx("spare", lang) % int(v["free"]))
	return out


## Why the last cell tried was not taken ("" = it was, or nothing was tried); the window shows it at the top
func refused_line(lang: String) -> String:
	if refused.is_empty():
		return ""
	return tx("refused", lang) % [cell_text(refused["at"], lang), why_text(String(refused["why"]), lang)]


## What changes between the two columns, and why
func change_lines(lang: String) -> Array:
	var out: Array = []
	var r := compare_now(lang)
	var b: Dictionary = r["before"]
	var a: Dictionary = r["after"]
	if int(a["stage"]) != int(b["stage"]):
		out.append(tx("stage_up", lang) % [b["name"], a["name"]])
	if trial_points != points:
		var gain := trial_points - points
		var kind := ""
		for t in WIN_TYPES:
			if board().get_item(S.PIN_UID).def.growth.honor_for(StringName(t)) == gain:
				kind = tx(String(t), lang)
				break
		out.append(tx("win_note", lang) % [kind, gain, points, trial_points, a["name"]])
	var moved := (r["gained"] as Array).size() + (r["lost"] as Array).size()
	if moved == 0 and bool(r["ok"]):
		out.append(tx("same_list", lang))
	if not (r["gained"] as Array).is_empty():
		out.append(tx("gained", lang) % _names(r["gained"], lang))
	if not (r["kept"] as Array).is_empty() and bool(r["ok"]):
		out.append(tx("kept", lang) % _names(r["kept"], lang))
	if not (r["lost"] as Array).is_empty():
		out.append(tx("lost", lang) % _names(r["lost"], lang))
	if not (a["skipped"] as Array).is_empty():
		var bits := PackedStringArray()
		for e in a["skipped"]:
			bits.append("%s（%s）" % [item_name(int(e["uid"]), lang), P.text(String(e["why"]), lang)] if lang == "zh" \
				else "%s (%s)" % [item_name(int(e["uid"]), lang), P.text(String(e["why"]), lang)])
		out.append(tx("skipped", lang) % ("、" if lang == "zh" else ", ").join(bits))
	if int(a["free"]) != int(b["free"]):
		out.append(tx("spare_delta", lang) % [int(b["free"]), int(a["free"])])
	if bool(a["position_only"]) and bool(r["ok"]):
		out.append(tx("bronze_note", lang))
	var drill := P.drill_rows(board(), S.marcus())
	if drill.is_empty():
		out.append(tx("drill_none", lang))
	else:
		out.append(tx("drill", lang) % [drill.size(), P.mods_text(drill[0]["mods"], lang), int(drill[0]["weight_pct"])])
	return out


func last_lines(lang: String) -> Array:
	var out: Array = []
	if last.is_empty():
		return out
	var label := String(last["names"][lang])
	if bool(last["ok"]):
		var s := String(last["id"])
		if s == "reset" or s == "reopen":
			out.append(tx("change", lang) % [label, tx("opened", lang)])
		else:
			out.append(label)
	else:
		out.append(tx("change", lang) % [label, why_text(String(last["why"]), lang)])
	return out


func status_line(lang: String) -> String:
	var nid := next_id()
	return tx("next", lang) % label_of(nid, lang) if nid != "" else tx("end", lang)


## Each cell's mark and role for the window: {Vector2i: {"ch", "role", "now" (in the current circle), "trial"
## (in the trial circle)}}. Roles: pin (where it stands), trial (where it is tried), gained, kept, lost, skipped,
## item, bag (free bag cell), board, missing
func cells() -> Dictionary:
	var r := compare_now()
	var b: Dictionary = r["before"]
	var a: Dictionary = r["after"]
	var rows := S.diagram(sample)
	var role_of := {}
	for e in r["gained"]:
		role_of[int(e["uid"])] = "gained"
	for e in r["kept"]:
		role_of[int(e["uid"])] = "kept"
	for e in r["lost"]:
		role_of[int(e["uid"])] = "lost"
	for e in a["skipped"]:
		role_of[int(e["uid"])] = "skipped"
	var out := {}
	var g := board()
	for y in g.size.y:
		for x in g.size.x:
			var c := Vector2i(x, y)
			var uid := g.cell_uid(c)
			var role := "board"
			if g.is_blocked(c):
				role = "missing"
			elif uid == S.PIN_UID:
				role = "pin"
			elif uid != GridInventory.EMPTY_UID:
				role = String(role_of.get(uid, "item"))
			elif g.bag_at(c) != GridInventory.EMPTY_UID:
				role = "bag"
			if c == (a["at"] as Vector2i) and c != (b["at"] as Vector2i):
				role = "trial"
			out[c] = {"ch": String(rows[y])[x], "role": role, "now": (b["cells"] as Array).has(c), "trial": (a["cells"] as Array).has(c)}
	return out
#endregion


#region replay
## Everything a step shows, to compare a replay with the first run
func snapshot() -> Dictionary:
	var r := compare_now()
	var marks := {}
	var all := cells()
	for c in all:
		marks["%d,%d" % [c.x, c.y]] = "%s%s%s" % [all[c]["role"], "+" if all[c]["now"] else "", "*" if all[c]["trial"] else ""]
	return {"route": route, "at": at, "points": points, "trial_points": trial_points, "trial_at": str(trial_at),
		"ok": bool(r["ok"]), "why": String(r["why"]), "gained": P.lit_uids({"lit": r["gained"]}),
		"kept": P.lit_uids({"lit": r["kept"]}), "lost": P.lit_uids({"lit": r["lost"]}),
		"free": [int(r["before"]["free"]), int(r["after"]["free"])],
		"zh": [head_line("zh"), refused_line("zh")] + column(r["before"], "zh") + column(r["after"], "zh") + change_lines("zh")
			+ last_lines("zh"),
		"en": [head_line("en"), refused_line("en")] + column(compare_now("en")["before"], "en") + column(compare_now("en")["after"], "en")
			+ change_lines("en") + last_lines("en"),
		"marks": marks}


## What the window shows now, in the terms of [constant WANT]
func shown() -> Dictionary:
	var r := compare_now()
	var a: Dictionary = r["after"]
	var spot: Variant = null
	if trial_at != P.HERE:
		spot = trial_at
	return {"at": spot, "free": [int(r["before"]["free"]), int(a["free"])],
		"stage": [int(r["before"]["stage"]), int(a["stage"])], "g": S.shorts(sample, r["gained"]),
		"k": S.shorts(sample, r["kept"]), "l": S.shorts(sample, r["lost"]), "clip": (a["clipped"] as Array).size()}


## What differs from [constant WANT] for the step just shown ([param i] = 0 for the opening)
func misses(i: int) -> Array:
	var out: Array = []
	var w: Array = WANT.get(route, [])
	if i >= w.size():
		return ["no want for step %d" % i]
	var got := shown()
	var want: Dictionary = w[i]
	for k in want:
		if str(got[k]) != str(want[k]):
			out.append("%s: want %s, got %s" % [k, str(want[k]), str(got[k])])
	return out


## Walk a route from the start: [{id, ok, why, snap}] for each step after the opening snapshot
static func walk(route_id: String) -> Array:
	var p := open(route_id)
	var res: Array = [{"id": "", "ok": true, "why": "", "snap": p.snapshot()}]
	while p.next_id() != "":
		var id := p.next_id()
		var r := p.step_next()
		res.append({"id": id, "ok": bool(r["ok"]), "why": String(r["why"]), "snap": p.snapshot()})
	return res
#endregion
