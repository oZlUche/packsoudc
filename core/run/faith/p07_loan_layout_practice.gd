## P07-L2-18 A2 practice: the sample routes over [P07LoanLayoutTrip], the keys a step offers (greyed ones with their
## reason), and every visible line in Chinese and English. One practice = one account copy; nothing reaches the
## real game.
##
## Act ids: open, close, swap:<slot>:rack<i> (rack copy index), unload:<slot>, put_back:<slot>, restore, undo, carry:<i> (index among the
## warehouse copy items not packed yet), depart, pin, pick:<item id>, map, save, load, drop:<slot>, entrust:item<i>, protect:item<i>, try:<act>:<slot> or
## try:<act>:item<i>, extract, defeat, again (settle once more), legacy.
class_name P07LoanLayoutPractice
extends RefCounted

const L := preload("res://core/run/faith/p07_loan_layout.gd")
const T := preload("res://core/run/faith/p07_loan_layout_trip.gd")

const ROUTES := {
	"marcus_new": {"ch": "marcus", "old": false, "acts": ["open", "close", "open", "carry:0", "carry:0", "depart", "pin",
		"pick:copper_ingot", "map", "save", "load", "extract", "again", "load", "open"]},
	"marcus_old": {"ch": "marcus", "old": true, "acts": ["open", "swap:A:rack0", "depart", "try:sell:A", "try:sell:B",
		"extract", "again", "open"]},
	"andreus_defeat": {"ch": "andreus", "old": true, "acts": ["open", "carry:1", "carry:2", "carry:0", "depart",
		"try:sell:A", "try:dismantle:A", "try:entrust:A", "try:protect:A", "try:sell:item0", "entrust:item0",
		"protect:item0", "drop:A", "drop:C", "defeat", "again", "open"]},
	"brutus_prep": {"ch": "brutus", "old": false, "rack": [&"bag_leather"], "acts": ["open", "unload:C", "put_back:C",
		"unload:B", "restore", "undo", "close", "open", "swap:B:rack0", "depart", "try:sell:B", "extract", "open"]},
	"brutus_legacy": {"ch": "brutus", "old": true, "acts": ["legacy", "extract", "open", "depart", "extract"]},
}
const ROUTE_ORDER := ["marcus_new", "marcus_old", "andreus_defeat", "brutus_prep", "brutus_legacy"]
## The steps each route takes on purpose to show a refusal (step index from 0 → reason); every other step goes through
const REFUSE := {
	"marcus_new": {12: "settled", 13: "settled"},
	"marcus_old": {4: "loan", 6: "settled"},
	"andreus_defeat": {5: "loan", 6: "loan", 7: "loan", 8: "loan", 12: "not_empty", 15: "settled"},
	"brutus_prep": {},
	"brutus_legacy": {},
}

## Free keys offered per phase (besides the route's next step)
const KEYS_NONE := ["open", "legacy"]
const KEYS_PREP := ["unload:A", "unload:B", "unload:C", "put_back:A", "put_back:B", "put_back:C", "swap:A:rack0",
	"carry:0", "carry:1", "restore", "undo", "close", "depart"]
const KEYS_RUN := ["pin", "pick:copper_ingot", "map", "save", "load", "drop:C", "entrust:item0", "protect:item0", "try:sell:A",
	"try:sell:B", "try:sell:item0", "extract", "defeat"]
const KEYS_OVER := ["again", "load", "open"]

const TEXT := {
	"zh": {
		"marcus_new": "马库斯 · 新存档首趟撤离", "marcus_old": "马库斯 · 老存档换首赠皮革包",
		"andreus_defeat": "安德烈乌斯 · 老存档托付、保护、丢包、战败", "brutus_prep": "布鲁图斯 · 卸包、恢复、放弃、换自购包",
		"brutus_legacy": "布鲁图斯 · 老存档里没走完的远征",
		"open": "打开出征准备", "close": "关闭准备页（放弃本趟准备）", "swap": "%s 换成自有%s", "unload": "卸下 %s",
		"put_back": "放回 %s", "restore": "恢复推荐摆法", "undo": "撤销", "carry": "带上%s", "depart": "出发",
		"pin": "军功牌挪进皮革包", "pick": "路上拾到%s", "map": "进入下一张图", "save": "存档", "load": "读回存档",
		"drop": "把空的 %s 留在地图上", "entrust": "托付送回%s", "try": "试：%s %s", "act_entrust": "托付送回", "protect": "保护%s", "extract": "撤离", "defeat": "战败",
		"again": "再结算一次", "legacy": "继续老存档里没走完的远征",
		"head": "%s · %s · %s", "save_new": "新存档", "save_old": "老存档",
		"ph_none": "未开准备页", "ph_prep": "第 %d 趟 · 出征准备", "ph_run": "第 %d 趟 · 远征中 · 第 %d 张图",
		"ph_over": "第 %d 趟 · 已结算（%s）", "ph_legacy": "老存档里没走完的远征", "ph_legacy_over": "老存档里的远征 · 已结算（%s）",
		"room": "包内 %d 格 · 空 %d 格（真实棋盘空 %d 格）",
		"loans": "带着的借包：%s", "owns": "带着的自有包：%s", "left": "卸下不带的借包：%s", "ground": "留在地图上的包：%s",
		"issues": "借出记录 %d 条：%s", "rack": "包架（副本）：%s", "store": "仓库（副本）：%s",
		"codex": "图鉴（副本）：%s", "none": "无", "bag": "包",
		"g_settle": "离场去向（先结算内容，再收空借包）", "row": "%s · %s · %s → %s%s",
		"in": "在 %s", "own_base": "自带底板", "on_map": "地图上", "off_board": "出发时卸下", "sim_tag": "（模拟）",
		"diff_ok": "去向差集：全空", "diff_bad": "去向差集：%s",
		"may_ok": "可以（按原规则，模拟）", "item_n": "物品 %d",
		"refused": "没做成：%s", "done": "做到了：%s", "next": "下一步：%s", "end": "这条路线走完了",
	},
	"en": {
		"marcus_new": "Marcus · new save, first trip, extract", "marcus_old": "Marcus · old save, first-gift leather bag",
		"andreus_defeat": "Andreus · send home, protect, drop, lose", "brutus_prep": "Brutus · unload, give up, own bag",
		"brutus_legacy": "Brutus · an unfinished old expedition",
		"open": "Open the preparation page", "close": "Close the page, give it up",
		"swap": "Own %s in %s", "unload": "Take %s off", "put_back": "Put %s back", "restore": "Back to the plan",
		"undo": "Undo", "carry": "Pack %s", "depart": "Set out", "pin": "Phalera into the leather bag",
		"pick": "Find %s", "map": "Next map", "save": "Save", "load": "Read the save back",
		"drop": "Leave the empty %s on the map", "entrust": "Send %s home", "try": "Try: %s %s", "act_entrust": "send home", "protect": "Protect %s", "extract": "Extract",
		"defeat": "Defeat", "again": "Settle once more", "legacy": "Go on with the old expedition",
		"head": "%s · %s · %s", "save_new": "new save", "save_old": "old save",
		"ph_none": "No preparation open", "ph_prep": "Trip %d · preparing", "ph_run": "Trip %d · under way · map %d",
		"ph_over": "Trip %d · settled (%s)", "ph_legacy": "Unfinished old expedition", "ph_legacy_over": "Old expedition · settled (%s)",
		"room": "Bags %d cells · %d free (real board %d free)",
		"loans": "Lent bags carried: %s", "owns": "Own bags carried: %s", "left": "Lent bags not taken: %s",
		"ground": "Bags left on the map: %s", "issues": "%d lending record(s): %s", "rack": "Bag rack (copy): %s",
		"store": "Warehouse (copy): %s", "codex": "Codex (copy): %s", "none": "none", "bag": "bag",
		"g_settle": "Where everything goes (contents first, then the emptied lent bags)", "row": "%s · %s · %s → %s%s",
		"in": "in %s", "own_base": "own base", "on_map": "on the map", "off_board": "taken off before setting out", "sim_tag": " (simulated)",
		"diff_ok": "Differences: none", "diff_bad": "Differences: %s",
		"may_ok": "Allowed (usual rules, simulated)", "item_n": "item %d",
		"refused": "Not done: %s", "done": "Done: %s", "next": "Next: %s", "end": "This route is finished",
	},
}

var route := ""
var ch := ""
var old := false
var acc: Dictionary = {}
var at := 0
var history: Array = []
var last: Dictionary = {}
var settle_rows: Array = []
var settle_want: Dictionary = {}
var settle_trip := -1
var db: ItemDatabase = null


static func tx(key: String, lang: String) -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, key))


static func open(route_id: String, items: ItemDatabase = null) -> P07LoanLayoutPractice:
	var p := P07LoanLayoutPractice.new()
	p.db = items
	if p.db == null:
		p.db = ItemDatabase.new()
		p.db.load_dir()
	p.reset(route_id)
	return p


func reset(route_id: String) -> void:
	route = route_id if ROUTES.has(route_id) else ROUTE_ORDER[0]
	ch = String(ROUTES[route]["ch"])
	old = bool(ROUTES[route]["old"])
	acc = T.account(load("res://data/characters/%s.tres" % ch) as CharacterDef, old, ROUTES[route].get("rack", []))
	at = 0
	history = []
	last = {}
	settle_rows = []
	settle_want = {}
	settle_trip = -1


func next_id() -> String:
	var acts: Array = ROUTES[route]["acts"]
	return String(acts[at]) if at < acts.size() else ""


#region acts
## The uid of the bag at [param i] on the rack copy
func _rack(i: int) -> int:
	var g: Array = acc["rack"]
	return int(g[i]["uid"]) if i < g.size() else -1


func _item(i: int) -> int:
	var trip: Dictionary = acc["trip"]
	if trip.is_empty():
		return -1
	var own: Array = []
	for e in trip["lay"]["items"]:
		if String(e["src"]) != L.PIN:
			own.append(int(e["uid"]))
	return int(own[i]) if i < own.size() else -1


## The warehouse copy without what is already packed on the board being prepared (packed items leave it on setting
## out)
func _unpacked() -> Array:
	var trip: Dictionary = acc["trip"]
	if trip.is_empty() or String(trip["phase"]) != T.PREP:
		return acc["store"]
	var on := {}
	for e in trip["lay"]["items"]:
		on[int(e["uid"])] = true
	return (acc["store"] as Array).filter(func(e): return not on.has(int(e["uid"])))


func _slot_uid(slot: String) -> int:
	var trip: Dictionary = acc["trip"]
	if trip.is_empty():
		return -1
	for e in trip["lay"]["bags"]:
		if String(e["slot"]) == slot:
			return int(e["uid"])
	return -1


func _thing(word: String) -> int:
	if word.begins_with("item"):
		return _item(int(word.substr(4)))
	return _slot_uid(word)


## What [param id] would do on [param a] (pure): the act's result.
func run_on(a: Dictionary, id: String) -> Dictionary:
	var keep := acc
	acc = a
	var parts := id.split(":")
	var r: Dictionary
	match parts[0]:
		"open":
			r = T.open(a)
		"close":
			r = T.close(a)
		"swap":
			r = T.lay(a, db, "swap", [parts[1], _rack(int(parts[2].substr(4)))])
		"unload", "put_back":
			r = T.lay(a, db, parts[0], [parts[1]])
		"restore", "undo":
			r = T.lay(a, db, parts[0])
		"carry":
			var store := _unpacked()
			var i := int(parts[1])
			r = T.carry(a, db, int(store[i]["uid"])) if i < store.size() else T._refuse(a, T.WHY_NO_THING)
		"depart":
			r = T.depart(a)
		"pin":
			r = T.move_pin(a, db)
		"pick":
			r = T.pick(a, db, StringName(parts[1]))
		"map":
			r = T.next_map(a)
		"save":
			r = T.save(a)
		"load":
			r = T.load_back(a)
		"drop":
			r = T.drop(a, db, parts[1])
		"entrust":
			r = T.entrust(a, _thing(parts[1]))
		"protect":
			r = T.protect(a, _thing(parts[1]))
		"try":
			r = T.may(a, parts[1], _thing(parts[2]))
		"extract":
			r = T.settle(a, db, T.EXTRACT)
		"defeat":
			r = T.settle(a, db, T.DEFEAT)
		"again":
			var o := String(a["trip"].get("outcome", "")) if not (a["trip"] as Dictionary).is_empty() else ""
			r = T.settle(a, db, o if o != "" else T.EXTRACT)
		"legacy":
			r = T.legacy_trip(a, db)
		_:
			r = T._refuse(a, T.WHY_NO_THING)
	acc = keep
	return r


## Do [param id]: its label is taken before it runs; the account moves on only when it succeeds.
func do(id: String) -> Dictionary:
	var label_zh := label_of(id, "zh")
	var label_en := label_of(id, "en")
	var r := run_on(acc, id)
	if r["ok"]:
		acc = r["acc"]
		var note: Dictionary = r["note"]
		if note.has("rows"):
			settle_rows = note["rows"]
			settle_want = note["want"]
			settle_trip = int(acc["trip"]["n"])
	if id == next_id():
		at += 1
	last = {"id": id, "ok": bool(r["ok"]), "why": String(r["why"]), "note": r["note"], "names": {"zh": label_zh, "en": label_en}}
	history.append(last)
	return r


func step_next() -> Dictionary:
	var id := next_id()
	if id == "":
		return {}
	return do(id)


## Keys for now: the route's next step first, then the free keys of this phase; each {id, label, why} (why = the
## reason it would be refused, "" when it would work).
func buttons(lang: String) -> Array:
	var ids: Array = []
	var nid := next_id()
	if nid != "":
		ids.append(nid)
	var p := T.phase(acc)
	var free: Array = KEYS_NONE if p == "" else (KEYS_PREP if p == T.PREP else (KEYS_RUN if p == T.RUN else KEYS_OVER))
	for id in free:
		if not ids.has(id):
			ids.append(id)
	var out: Array = []
	for id in ids:
		var r := run_on(acc, String(id))
		out.append({"id": String(id), "label": label_of(String(id), lang), "why": "" if r["ok"] else String(r["why"])})
	return out
#endregion


#region texts
func _name(id: StringName, lang: String) -> String:
	var d := db.get_def(id)
	if d == null:
		return String(id)
	return d.display_name if lang == "zh" else String(d.display_names.get(lang, d.display_name))


func label_of(id: String, lang: String) -> String:
	var parts := id.split(":")
	match parts[0]:
		"swap":
			var g := _rack(int(parts[2].substr(4)))
			var gid := StringName("")
			for e in acc["rack"]:
				if int(e["uid"]) == g:
					gid = StringName(e["id"])
			var bag := _name(gid, lang) if gid != &"" else tx("bag", lang)
			if lang == "zh":
				return tx("swap", lang) % [parts[1], bag]
			return tx("swap", lang) % [bag, parts[1]]
		"unload", "put_back", "drop":
			return tx(parts[0], lang) % parts[1]
		"carry":
			var store := _unpacked()
			var i := int(parts[1])
			return tx("carry", lang) % (_name(StringName(store[i]["id"]), lang) if i < store.size() else "?")
		"pick":
			return tx("pick", lang) % _name(StringName(parts[1]), lang)
		"entrust", "protect":
			return tx(parts[0], lang) % _thing_name(parts[1], lang)
		"try":
			var verb := tx("act_" + parts[1], lang) if TEXT[lang if TEXT.has(lang) else "zh"].has("act_" + parts[1]) else T.text(parts[1], lang)
			return tx("try", lang) % [verb, _thing_name(parts[2], lang)]
	return tx(parts[0], lang)


func _thing_name(word: String, lang: String) -> String:
	var uid := _thing(word)
	var trip: Dictionary = acc["trip"]
	if uid < 0 or trip.is_empty():
		return word
	for e in trip["lay"]["bags"]:
		if int(e["uid"]) == uid:
			return "%s %s" % [String(e["slot"]), _name(StringName(e["id"]), lang)]
	for e in trip["lay"]["items"]:
		if int(e["uid"]) == uid:
			return _name(StringName(e["id"]), lang)
	return word


static func why_text(why: String, lang: String) -> String:
	return T.text(why, lang)


func _list(names: PackedStringArray, lang: String) -> String:
	return tx("none", lang) if names.is_empty() else ("、" if lang == "zh" else ", ").join(names)


## The lines of the right column: where the trip stands, the board, what is carried, the account copies, the last
## settlement with its differences, the last step's result.
func lines(lang: String) -> Array:
	var out: Array = []
	var trip: Dictionary = acc["trip"]
	var p := T.phase(acc)
	var ph := tx("ph_none", lang)
	if p != "":
		var n := int(trip["n"])
		if bool(trip.get("legacy", false)):
			ph = tx("ph_legacy", lang) if p != T.OVER else tx("ph_legacy_over", lang) % T.text(String(trip["outcome"]), lang)
		elif p == T.PREP:
			ph = tx("ph_prep", lang) % n
		elif p == T.RUN:
			ph = tx("ph_run", lang) % [n, int(trip["map"])]
		else:
			ph = tx("ph_over", lang) % [n, T.text(String(trip["outcome"]), lang)]
	out.append(tx("head", lang) % [L.text(ch, lang), tx("save_old" if old else "save_new", lang), ph])
	if p == T.PREP or p == T.RUN:
		var s: Dictionary = trip["lay"]
		var rm := L.room(s, db)
		out.append(tx("room", lang) % [rm["raw"], rm["free"], rm["real_free"]])
		var c := L.carried(s)
		var loans := PackedStringArray()
		for e in c["loans"]:
			loans.append(String(e["loan"]))
		out.append(tx("loans", lang) % _list(loans, lang))
		var owns := PackedStringArray()
		for e in s["bags"]:
			if String(e["kind"]) == L.OWN:
				owns.append("%s %s" % [String(e["slot"]), _name(StringName(e["id"]), lang)])
		out.append(tx("owns", lang) % _list(owns, lang))
		var left := PackedStringArray()
		for e in c["left"]:
			left.append(String(e["loan"]))
		out.append(tx("left", lang) % _list(left, lang))
		var ground := PackedStringArray()
		for e in c["ground"]:
			ground.append(String(e["loan"]) if String(e["loan"]) != "" else String(e["slot"]))
		if not ground.is_empty():
			out.append(tx("ground", lang) % _list(ground, lang))
	var recs := PackedStringArray()
	for rec in acc["issues"]:
		var tags := PackedStringArray()
		for e in rec["loans"]:
			tags.append(String(e["loan"]))
		recs.append(" ".join(tags))
	out.append(tx("issues", lang) % [(acc["issues"] as Array).size(), _list(recs, lang)])
	var rack := PackedStringArray()
	for e in acc["rack"]:
		rack.append("%s（%s）" % [_name(StringName(e["id"]), lang), T.text(String(e["src"]), lang)] if lang == "zh"
			else "%s (%s)" % [_name(StringName(e["id"]), lang), T.text(String(e["src"]), lang)])
	out.append(tx("rack", lang) % _list(rack, lang))
	var store := PackedStringArray()
	for e in _unpacked():
		store.append(_name(StringName(e["id"]), lang))
	out.append(tx("store", lang) % _list(store, lang))
	var codex := PackedStringArray()
	var keys: Array = (acc["codex"] as Dictionary).keys()
	keys.sort()
	for k in keys:
		codex.append("%s ×%d" % [_name(StringName(k), lang), int(acc["codex"][k])])
	out.append(tx("codex", lang) % _list(codex, lang))
	if not last.is_empty():
		var nm := String(last["names"][lang])
		out.append(tx("done", lang) % nm if bool(last["ok"]) else tx("refused", lang) % ("%s · %s" % [nm, why_text(String(last["why"]), lang)]))
		if String(last["id"]).begins_with("try:") and bool(last["ok"]):
			out.append(tx("may_ok", lang))
	var nid := next_id()
	out.append(tx("next", lang) % label_of(nid, lang) if nid != "" else tx("end", lang))
	return out


## The board copy as text rows (slot letters, lower case under an item, M for a fixed item); empty with no trip
## being prepared or under way.
func board_rows() -> Array:
	var trip: Dictionary = acc["trip"]
	if trip.is_empty() or String(trip["phase"]) == T.OVER:
		return []
	return Array(L.diagram(trip["lay"], db))


## The last settlement, one line per thing, and its differences.
func settle_lines(lang: String) -> Array:
	var out: Array = []
	if settle_rows.is_empty():
		return out
	for r in settle_rows:
		var was := String(r["was"])
		var where := tx("own_base", lang) if was == "" else (tx("on_map", lang) if was == "map" else (tx("off_board", lang) if was == "off" else tx("in", lang) % was))
		var src := String(r["src"])
		var src_txt := src if src.begins_with("t") and src.contains(":") else T.text(src, lang)
		out.append(tx("row", lang) % [_name(StringName(r["id"]), lang), T.text("loan_k" if String(r["kind"]) == T.K_LOAN else String(r["kind"]), lang),
			src_txt + " · " + where, T.text(String(r["to"]), lang), tx("sim_tag", lang) if bool(r["sim"]) else ""])
	out.append(diff_line(lang))
	return out


func diff_now() -> Dictionary:
	if settle_trip < 0:
		return {}
	return T.diff(acc, settle_trip, settle_rows, settle_want)


func diff_line(lang: String) -> String:
	var d := diff_now()
	if d.is_empty():
		return ""
	if T.diff_empty(d):
		return tx("diff_ok", lang)
	var bad := PackedStringArray()
	for k in d:
		if not (d[k] as Array).is_empty():
			bad.append("%s %s" % [k, str(d[k])])
	return tx("diff_bad", lang) % "; ".join(bad)
#endregion


## Walk a whole route; each step {id, label (taken before it ran), ok, why, lines, settle}.
static func run_route(route_id: String, lang: String = "zh", items: ItemDatabase = null) -> Dictionary:
	var p := P07LoanLayoutPractice.open(route_id, items)
	var steps: Array = []
	while p.next_id() != "":
		var id := p.next_id()
		var label := p.label_of(id, lang)
		var r := p.step_next()
		steps.append({"id": id, "label": label, "ok": bool(r["ok"]), "why": String(r["why"]), "lines": p.lines(lang),
			"board": p.board_rows(), "settle": p.settle_lines(lang)})
	return {"practice": p, "steps": steps}
