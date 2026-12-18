## MOD-113：可替换的出发接收端 + 恢复协议，配 [Mod105Launch]。
## 出发前在盘上记一份待核记录（存档、趟、请求号、出发前的锅与账本摘要）；出发回调只把新趟、效果、用饭结果暂存进记录，
## 不放进局（[member live] 只在写盘成功、[method finish] 之后才有）。写盘由 [method writer] 做：存档（局外 + MOD-105 账本）落盘后
## 记录标成 written。重启后 [method recover] 按盘上内容分三种：
## - 未写（盘上账本没有这一请求）：还原（锅、上次吃饭本来就没动），清记录，效果丢弃；不自动改成空腹出发；
## - 已写未回调（盘上账本有回执，记录里的效果对得上回执）：只回放，把暂存的新趟与效果交出，不再吃一次；
## - 结果不明（记录或盘读不出、回执与暂存对不上、记录丢了但账本有回执等）：留待核记录，[method can_launch] 拒绝这一存档再出发。
class_name Mod113Receiver
extends RefCounted

const L := preload("res://core/run/mod_105/mod105_launch.gd")
const Run105 := preload("res://core/run/mod_105/mod105_run.gd")

const J := "mod113.journal"      # 待核记录
const W := "world"               # 存档：局外 + MOD-105 账本

const P_BEGIN := "begin"
const P_STAGED := "staged"
const P_WRITTEN := "written"
const P_UNKNOWN := "unknown"

const R_NONE := "none"
const R_UNWRITTEN := "unwritten"
const R_REPLAY := "replay"
const R_UNKNOWN := "unknown"

var store: Mod113Store = null
var save := ""
var live: Dictionary = {}          # 已交进局的一趟：{trip, effect, receipt}
var crash := ""                    # 测试用：在这一点「断电」（之后的步骤都不做）
var dead := false


func _init(p_store: Mod113Store, p_save: String) -> void:
	store = p_store
	save = p_save


func _die(at: String) -> bool:
	if crash == at:
		dead = true
	return dead


## 经过一次 JSON 往返再算（盘上读回的数字是浮点）
static func _hash(v: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(v))).sha256_text()


## 这个存档现在能不能出发：有待核记录（任何阶段）= 不能
func can_launch() -> bool:
	var j: Variant = store.read(J)
	return j == null


func pending() -> Dictionary:
	var j: Variant = store.read(J)
	return (j as Dictionary).duplicate(true) if j is Dictionary else {}


## 出发前：记下出发前状态。失败 = 不出发
func begin(flow: GameFlow, ticket: Dictionary) -> bool:
	if not can_launch():
		return false
	return store.write(J, {"phase": P_BEGIN, "save": save, "trip": String(ticket["trip"]), "req": String(ticket["req"]),
		"pre": _hash(flow.meta.canteen.to_dict()), "staged": {}})


## 给 Mod105Launch 的回调
func api() -> Dictionary:
	return {"ready": func(t: Dictionary) -> bool: return _ready(t),
		"depart": func(e: Dictionary, t: Dictionary) -> Dictionary: return _depart(e, t),
		"revoke": func(_e: Dictionary, t: Dictionary) -> void: _revoke(t)}


func _ready(t: Dictionary) -> bool:
	var j := pending()
	return not dead and String(j.get("phase", "")) == P_BEGIN and String(j.get("req", "")) == String(t["req"])


func _depart(e: Dictionary, t: Dictionary) -> Dictionary:
	if dead:
		return {"ok": false}
	var j := pending()
	j["phase"] = P_STAGED
	j["staged"] = {"trip": String(t["trip"]), "effect": e.duplicate(true), "ops": Array(t["ops"]), "effect_hash": JSON.stringify(e).sha256_text()}
	if not store.write(J, j):
		return {"ok": false}
	if _die("after_stage"):
		return {"ok": false}
	return {"ok": true, "trip": String(t["trip"])}


func _revoke(_t: Dictionary) -> void:
	if dead:
		return     # 断电了：什么都没做成，记录留在盘上
	store.erase(J)


## 写盘（交给 Mod105Launch 的 writer）：存档落盘后记录标成 written
func writer(flow: GameFlow, book_after: Callable) -> Callable:
	return func() -> bool:
		if _die("before_write"):
			return false
		var ok := store.write(W, {"meta": flow.meta.to_dict(), "book": Run105.save(book_after.call())})
		if not ok:
			return false
		if _die("after_write"):
			return false
		var j := pending()
		j["phase"] = P_WRITTEN
		return store.write(J, j)


## 出发成功、回执拿到之后：交进局，清记录
func finish(receipt: Dictionary) -> bool:
	if dead or _die("before_finish"):
		return false
	var j := pending()
	live = {"trip": String(receipt["trip"]), "effect": (j.get("staged", {}) as Dictionary).get("effect", {}), "receipt": receipt.duplicate(true)}
	return store.erase(J)


## 一次出发（接收端视角）：begin → Mod105Launch.launch（writer 落盘）→ finish。{ok, why, book}
func launch(flow: GameFlow, snap: Dictionary, chapter: ChapterDef, book: Dictionary, ticket: Dictionary) -> Dictionary:
	if not begin(flow, ticket):
		return {"ok": false, "why": "blocked", "book": book}
	if _die("before_depart"):
		return {"ok": false, "why": "crash", "book": book}
	var holder := {"book": book}
	var after := func() -> Dictionary:
		var b: Dictionary = holder["book"].duplicate(true)
		(b["reqs"] as Dictionary)[String(ticket["req"])] = {"req": String(ticket["req"]), "trip": String(ticket["trip"]), "save": save,
			"ops": Array(ticket["ops"]), "meal": int((ticket["meal"] as Dictionary).get("count", 0)), "effect": JSON.stringify(ticket["meal"]).sha256_text()}
		(b["trips"] as Dictionary)[String(ticket["trip"])] = String(ticket["req"])
		return b
	var r := L.launch(flow, snap, chapter, save, book, ticket, api(), writer(flow, after))
	if dead:
		return {"ok": false, "why": "crash", "book": book}
	if not bool(r["ok"]):
		store.erase(J)
		return {"ok": false, "why": String(r["why"]), "book": book}
	finish(r["receipt"])
	return {"ok": not dead, "why": "crash" if dead else "", "book": r["book"]}


## 重启后：按盘上内容恢复。返回 {kind, flow_meta?, book, live}
func recover(_flow: GameFlow) -> Dictionary:
	var j: Variant = store.read(J)
	var w: Variant = store.read(W)
	var world_ok := w == null or (w is Dictionary and not (w as Dictionary).has("__unreadable"))
	var book := L.fresh_book()
	if w is Dictionary and world_ok:
		book = Run105.restore((w as Dictionary).get("book", {}))
	if j == null:
		return {"kind": R_NONE, "book": book, "live": {}}
	if not (j is Dictionary) or (j as Dictionary).has("__unreadable") or not world_ok:
		_mark_unknown(j)
		return {"kind": R_UNKNOWN, "book": book, "live": {}}
	var jr: Dictionary = j
	var req := String(jr.get("req", ""))
	var reqs: Dictionary = book["reqs"]
	if not reqs.has(req):
		# 未写：盘上的锅就是出发前的锅（不然对不上 = 不明）
		var disk_meta: Dictionary = (w as Dictionary).get("meta", {}) if w is Dictionary else {}
		if w is Dictionary and _hash(disk_meta.get("canteen", {})) != String(jr.get("pre", "")):
			_mark_unknown(jr)
			return {"kind": R_UNKNOWN, "book": book, "live": {}}
		store.erase(J)
		return {"kind": R_UNWRITTEN, "book": book, "live": {}}
	var staged: Dictionary = jr.get("staged", {})
	var rc: Dictionary = reqs[req]
	if staged.is_empty() or String(staged.get("effect_hash", "")) != String(rc.get("effect", "")) or String(staged.get("trip", "")) != String(rc.get("trip", "")):
		_mark_unknown(jr)
		return {"kind": R_UNKNOWN, "book": book, "live": {}}
	live = {"trip": String(rc["trip"]), "effect": (staged["effect"] as Dictionary).duplicate(true), "receipt": rc.duplicate(true)}
	store.erase(J)
	return {"kind": R_REPLAY, "book": book, "live": live.duplicate(true)}


func _mark_unknown(j: Variant) -> void:
	var rec: Dictionary = (j as Dictionary).duplicate(true) if j is Dictionary and not (j as Dictionary).has("__unreadable") else {"save": save}
	rec["phase"] = P_UNKNOWN
	store.write(J, rec)


## 重启：只留盘上的存档。返回盘上的 MOD-105 账本（没有 = 空）
static func load_world(flow: GameFlow, p_store: Mod113Store) -> Dictionary:
	var w: Variant = p_store.read(W)
	if not (w is Dictionary) or (w as Dictionary).has("__unreadable"):
		return L.fresh_book()
	var m := MetaState.from_dict((w as Dictionary).get("meta", {}), flow.items, flow.meta.rules, flow.tech_defs)
	if m != null:
		flow.meta = m
	return Run105.restore((w as Dictionary).get("book", {}))


## 存一份当前存档（出发前的基线）
static func save_world(flow: GameFlow, p_store: Mod113Store, book: Dictionary) -> bool:
	return p_store.write(W, {"meta": flow.meta.to_dict(), "book": Run105.save(book)})


## 人工核过之后放行（结果不明的那条）
func resolve() -> bool:
	return store.erase(J)
