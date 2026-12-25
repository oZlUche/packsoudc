## FAVOR-01：八方声望走多快。用真的委托簿、告示栏、分批露面，一趟一趟走；每份要几趟照 [code]commission_table.gd[/code] 的算法：
##   godot --headless --path . --script res://tools/sim/favor_pace.gd -- <输出 json> <每种走法几个存档> <模拟 jsonl> [更多 jsonl…]
##
## 走法：
## - 专心：告示栏只接这一方的纸条，剧情先做这一方的，捎货只捎这一方的
## - 雨露均沾：谁的声望低先做谁的
## - 一趟里手头三张纸条都往前走，剧情最多往前走 [constant STORIES] 份；十趟撤离六趟
## - 猎盟、使团要打赢各自的首领才来：当第 4 趟、第 6 趟打赢；趟数从这一方来的那趟数起
extends "res://tools/sim/commission_table.gd"

const RUNS := 120
const STORIES := 2
const TOO_LONG := 8.0     # 要这么多趟的纸条不接
const OUT := 0.6
const CLEARS := {4: &"thunder_ridge", 6: &"clockwork_hourglass"}
const MARKS: Array[int] = [10, 25, 35, 50, 55, 75, 100, 125, 150]

var _trips := {}
var _rng := RandomNumberGenerator.new()


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	items = TestSupport.load_content("free_mode").items
	for path in args.slice(2):
		var from := FileAccess.open(path, FileAccess.READ)
		while not from.eof_reached():
			var s := from.get_line()
			if s != "":
				rows.append(JSON.parse_string(s))
	var out := {}
	var ways: Array = [""] + Commissions.factions().map(func(f: FactionDef) -> String: return String(f.id))
	for way: String in ways:
		var all: Array = []
		for i in int(args[1]):
			all.append(_walk(way, i + 1))
		out[way] = all
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	file.store_string(JSON.stringify(out))
	file.close()
	quit(0)


## 走一个存档。返回 {"here": {阵营: 第几趟来}, "at": {阵营: {声望: 第几趟到}}, "end": {阵营: 走完的声望}, "from": {阵营: {剧情 / 纸条 / 捎货: 点数}}}
func _walk(way: String, salt: int) -> Dictionary:
	_rng.seed = salt * 7919
	var meta := MetaState.new()
	meta.market_seed = salt
	meta.commissions.gated = true
	meta.pace = Pace.fresh()
	Pace.sync(meta)
	var book := meta.commissions
	Commissions.active = book
	var done := {}
	var at := {}
	var from := {}
	for run in range(1, RUNS + 1):
		_camp(meta, way, from)
		_take_notes(meta, way)
		meta.runs = run
		var out := _rng.randf() < OUT
		_go(meta, way, done, from)
		var cargo := Cargo.faction_of(StringName(String(Cargo.offer(meta, [&"forest"] as Array[StringName]).get("id", "")))) if Pace.open(meta, "cargo") else &""
		if cargo != &"" and out and (way == "" or way == String(cargo)):
			_count(from, cargo, "cargo", Cargo.REPS[Cargo.grade_of(meta, cargo)])
			Commissions.move_rep(meta, cargo, Cargo.REPS[Cargo.grade_of(meta, cargo)], items)
		if CLEARS.has(run):
			meta.core_clears.append(CLEARS[run])
		if out:
			book.formal_extractions += 1
		Commissions.arrive(book, run, meta.core_clears)
		Pace.count_run(meta)
		NoticeBoard.refresh(meta, items)
		_camp(meta, way, from)
		for f in Commissions.factions():
			var fid := String(f.id)
			for mark in MARKS:
				if book.rep_of(f.id) >= mark and not (at.get(fid, {}) as Dictionary).has(str(mark)):
					if not at.has(fid):
						at[fid] = {}
					at[fid][str(mark)] = run
	var here := {}
	for f in Commissions.factions():
		here[String(f.id)] = int(book.arrived.get(String(f.id), 0))
	Commissions.active = null
	return {"here": here, "at": at, "end": book.rep.duplicate(), "from": from}


static func _count(from: Dictionary, fid: StringName, kind: String, n: int) -> void:
	if not from.has(String(fid)):
		from[String(fid)] = {}
	from[String(fid)][kind] = int(from[String(fid)].get(kind, 0)) + n


func _trips_of(d: CommissionDef) -> float:
	var st := d.stages[0]
	var key := String(d.id) if not NoticeBoard.is_note(d.id) else JSON.stringify([st.goal, st.params, st.count])
	if not _trips.has(key):
		if BY_ID.has(d.id):
			_trips[key] = float(BY_ID[d.id][0]) * (st.count if d.id == &"legion_make_port" else 1)
		elif st.goal == &"one_trip":
			_trips[key] = float(_joint(JointNotes.ROWS[String(Commissions.active.notes[String(d.id)]["joint"])])["trips"])
		else:
			_trips[key] = float(_step(st.goal, st.params, st.count, d.chapters.map(func(c: StringName) -> String: return String(c)))["trips"])
	return _trips[key]


## 营地里当场能办的全办掉
func _camp(meta: MetaState, _way: String, from: Dictionary) -> void:
	for _i in 12:
		var any := false
		for d in Commissions.defs():
			if Commissions.is_story(d) and Commissions.why_not(meta.commissions, d) in ["", Commissions.WHY_PICK] and _trips_of(d) <= 0.0:
				_finish(meta, d, "story", from)
				any = true
		Commissions.auto_take(meta.commissions)
		if not any:
			return


func _finish(meta: MetaState, d: CommissionDef, kind: String, from: Dictionary) -> void:
	_count(from, d.faction, kind, Commissions.reputation_of(d))
	if d.partner != &"":
		_count(from, d.partner, kind, Commissions.reputation_of(d))
	Commissions._complete(meta, d, items)


## 先做谁的：专心的先做这一方；雨露均沾的先做声望低的
func _order(meta: MetaState, way: String, ds: Array) -> Array:
	var rank := func(d: CommissionDef) -> float:
		var mine := way in [String(d.faction), String(d.partner)]
		return (0.0 if mine else 1000.0) + _trips_of(d) if way != "" else meta.commissions.rep_of(d.faction) * 10.0 + _trips_of(d)
	var out := ds.duplicate()
	out.sort_custom(func(a: CommissionDef, b: CommissionDef) -> bool: return rank.call(a) < rank.call(b))
	return out


func _take_notes(meta: MetaState, way: String) -> void:
	var book := meta.commissions
	var ds: Array = NoticeBoard.posted(book).map(func(id: String) -> CommissionDef: return Commissions.def(StringName(id)))
	ds = ds.filter(func(d: CommissionDef) -> bool: return _trips_of(d) <= TOO_LONG and (way == "" or way in [String(d.faction), String(d.partner)]))
	for d: CommissionDef in _order(meta, way, ds):
		if Commissions.take(book, d):
			NoticeBoard.on_taken(book, d.id)


## 出去一趟：每份往前走一趟的量，运气在五成到一倍半之间
func _go(meta: MetaState, way: String, done: Dictionary, from: Dictionary) -> void:
	var stories := 0
	var held: Array = meta.commissions.in_hand().map(func(id: StringName) -> CommissionDef: return Commissions.def(id))
	for d: CommissionDef in _order(meta, way, held):
		var story := Commissions.is_story(d)
		if story:
			if stories >= STORIES:
				continue
			stories += 1
		done[d.id] = float(done.get(d.id, 0.0)) + _rng.randf_range(0.5, 1.5) / maxf(0.05, _trips_of(d))
		if float(done[d.id]) >= 1.0:
			done.erase(d.id)
			_finish(meta, d, "story" if story else "note", from)
