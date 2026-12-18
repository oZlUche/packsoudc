## MOD-157 候选接线：挂在 search_opened 上，原自动链路（RunState._search_found）跑完后按本层计划核一次，
## 同一点同一次搜索只记一份回执（重复通知回放、不重复加工）；回执随本层存档。无新增玩家操作。
class_name Mod157Run
extends RefCounted

const KEY := "mod157"
const BOOK_MAX := 64

const HOST_POINTS := {
	"eligibility": "RunState search_opened handler: Mod157Roll.eligibility(run, node, session) decides extra_ids (extra_bags) instead of the inline condition",
	"process": "RunState._search_found: Mod157Roll.process(run, node, session) (record source, original _stamp_new once, verify)",
	"rng": "NodeEvents._open_search: resume_search_rng stays = build_sample (not tied to items.extra_bags)",
	"save": "run save: to_dict under key mod157 (receipts per node@commit@kind, detached sessions add #open count)",
}

var run: RunState = null
var book: Dictionary = {}
var order: Array = []
## 脱离计数的会话（发掘等，次数每回从 0 起）按点和种类数第几回开：键里带上，重开新会话的第 0 次不当成上一回
var gens: Dictionary = {}
var notices: int = 0
var replays: int = 0


static func attach(p_run: RunState, saved: Variant = null) -> Mod157Run:
	var m := Mod157Run.new()
	m.run = p_run
	var d: Dictionary = saved if saved is Dictionary else {}
	if d.get("book", null) is Dictionary:
		m.book = Mod157Run._norm(d["book"])
	if d.get("order", null) is Array:
		m.order = (d["order"] as Array).duplicate()
	if d.get("gens", null) is Dictionary:
		m.gens = Mod157Run._norm(d["gens"])
	if p_run != null and p_run.events != null:
		p_run.events.search_opened.connect(m._on_opened)
	return m


func detach() -> void:
	if run != null and run.events != null and run.events.search_opened.is_connected(_on_opened):
		run.events.search_opened.disconnect(_on_opened)


func _on_opened(node: MapNode, session: SearchSession) -> void:
	if session == null:
		return
	tag(node, session)
	var wr: WeakRef = weakref(session)
	session.searched.connect(func(_f: Array[StringName], _m: Dictionary) -> void:
		var s := wr.get_ref() as SearchSession
		if s != null:
			observe(node, s))


## 开会话时记一次：普通搜索的次数随点存档，键 = 点@次@种类（同次会话与读档续接都认得出）；
## 脱离计数的会话每回从 0 起，另记第几回
func tag(node: MapNode, session: SearchSession) -> void:
	if session == null or node == null or not session.detached or session.has_meta(KEY):
		return
	var g := "%d@%s" % [node.id, String(session.kind)]
	gens[g] = int(gens.get(g, 0)) + 1
	session.set_meta(KEY, int(gens[g]))


static func key_of(node: MapNode, session: SearchSession) -> String:
	var key := "%d@%d@%s" % [node.id, session.searches_done - 1, String(session.kind)]
	if session.detached:
		key += "#%d" % int(session.get_meta(KEY, 0))
	return key


## 原链路跑完后核一次（重复通知 = 回放）
func observe(node: MapNode, session: SearchSession) -> Dictionary:
	var key := key_of(node, session)
	if book.has(key):
		replays += 1
		var rec: Dictionary = (book[key] as Dictionary).duplicate(true)
		rec["replay"] = true
		return rec
	notices += 1
	var el := Mod157Roll.eligibility(run, node, session)
	var res: Dictionary
	if session.kind != SearchSession.KIND_SEARCH:
		res = {"ok": true, "why": Mod157Roll.WHY_NOT_SEARCH, "rows": [], "after": {}}
	else:
		var fresh: Array = []
		for inst in session.last_new:
			fresh.append(inst)
		# 计划按「加工前」算：已带词条的这里看到的是加工后，按种子复算比对（had 只认本层之前就有的）
		var p := Mod157Roll.plan(run, fresh, node.id, session.searches_done - 1, false)
		for r in p["rows"]:
			var inst := Mod157Roll._find(run, int(r["uid"]))
			r["had"] = false
			r["affix"] = ItemAffixes.roll(inst.def, int(r["seed"]), Mod157Roll.SOURCE, run.items) if bool((el["affix_new"] as Dictionary)["on"]) and inst != null else {}
		res = Mod157Roll.check(run, p)
	res["eligibility"] = el
	res["extra_ids"] = Array(session.extra_ids).map(func(x): return String(x))     # 入池候选
	var drawn: Array = []     # 这次实际抽到的额外包（与入池分开记）
	for inst in session.last_new:
		if inst != null and session.extra_ids.has((inst as ItemInstance).def.id):
			drawn.append({"uid": (inst as ItemInstance).uid, "def": String((inst as ItemInstance).def.id)})
	res["extra_drawn"] = drawn
	res["key"] = key
	book[key] = res.duplicate(true)
	order.append(key)
	while order.size() > BOOK_MAX:
		book.erase(order.pop_front())
	return res


func to_dict() -> Dictionary:
	return {"book": book.duplicate(true), "order": order.duplicate(), "gens": gens.duplicate()}


static func _norm(v: Variant) -> Variant:
	if v is float and is_equal_approx(v, roundf(v)) and absf(v) < 1e15:
		return int(v)
	if v is Dictionary:
		var o := {}
		for k in v:
			o[k] = _norm(v[k])
		return o
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(_norm(x))
		return a
	return v
