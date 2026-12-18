## MOD-223：切局时按局解绑与迟到回调保护，对照 [method RunState.dispose]（解环：hook 表、模块、系统、局对象身上的连接）
## 与 [method GameFlow._drop_run]（换局后下一帧才 dispose）。一局一份会话：
## - [method guard]：把要晚点才跑的回调包一层，会话关了就不跑（记一笔），旧局零写入
## - [method close]：先标关（迟到回调立刻失效），再走原版 dispose —— `deferred` 保留原版下一帧的时点，`now` 当场；
##   重复关不再 dispose；另把共享对象（存档、章节、内容库、角色）上**指向本局对象**的连接断掉，别人的不碰；
##   关完放掉对局的引用，局能被回收
## - [method census]：局对象与共享对象各挂几条连接、共享对象上有几条指向本局
## 不做终局结算（MOD-212 管）；不改原释放入口。
class_name Mod223Session
extends RefCounted

var run: RunState
var closed := false
var disposed := false
var late_dropped := 0
var cleared := 0     # 清掉的旧会话回调
var shared: Array = []
var trace: Array = []
var _owned_ids: Dictionary = {}


## 开一份会话。[param p_shared] = 和别的局共用的对象（存档、章节、内容库…），不给就按局上挂的认
static func open(p_run: RunState, p_shared: Array = []) -> Mod223Session:
	var s := Mod223Session.new()
	s.run = p_run
	s.shared = p_shared.duplicate() if not p_shared.is_empty() else shared_of(p_run)
	return s


static func shared_of(r: RunState) -> Array:
	var out: Array = []
	for o in [r.meta, r.chapter, r.items, r.enemies, r.sets, r.character]:
		if o != null:
			out.append(o)
	return out


## 局自己的对象（同原版 dispose 断连接的那一串，再加模块与 hook 表）
static func owned_of(r: RunState) -> Array:
	var out: Array = []
	var ev := r.events
	for o in [r, ev, ev.current_search if ev != null else null, ev.current_shop if ev != null else null,
			r.travel, r.travel.clock if r.travel != null else null, r.board, r.storage, r.wallet, r.vitality, r.pending_loot, r.hooks]:
		if o != null:
			out.append(o)
	for m in r.modules.values():
		out.append(m)
	return out


static func _conns(o: Object) -> Array:
	var out: Array = []
	for sig in o.get_signal_list():
		for c in o.get_signal_connection_list(sig["name"]):
			out.append({"signal": sig["name"], "callable": c["callable"]})
	return out


func _mark_owned() -> void:
	if run == null:
		return
	for o in owned_of(run):
		_owned_ids[(o as Object).get_instance_id()] = true


## {owned: 局对象上的连接数, shared: 共享对象上的连接数, shared_to_run: 其中指向本局的}
func census() -> Dictionary:
	_mark_owned()
	var owned := 0
	if run != null:
		for o in owned_of(run):
			owned += _conns(o).size()
	var sh := 0
	var to_run := 0
	for o in shared:
		for c in _conns(o):
			sh += 1
			var tgt: Object = (c["callable"] as Callable).get_object()
			if tgt != null and _owned_ids.has(tgt.get_instance_id()):
				to_run += 1
	return {"owned": owned, "shared": sh, "shared_to_run": to_run}


func alive() -> bool:
	return not closed


## 包一个迟到回调：会话还开着才跑
func guard(fn: Callable) -> Callable:
	return func(args: Array = []) -> Variant:
		if closed:
			late_dropped += 1
			return null
		return fn.callv(args)


## 关：{ok, why, before, after, cut_shared}
func close(mode: String = "now", cfg: Variant = null) -> Dictionary:
	var on := bool(Mod223Keys.resolve(cfg)["on"])
	if closed:
		return {"ok": false, "why": "already_closed"}
	var before := census()
	var objs: Array = owned_of(run) if run != null else []
	closed = true
	var cut := _cut_shared()
	var out := {"ok": true, "why": mode, "cut_shared": cut, "before": before if on else {}}
	if mode == "deferred":
		_dispose_now.call_deferred()
	else:
		_dispose_now()
		var left := 0
		for o in objs:
			left += _conns(o).size()
		out["after"] = {"owned": left, "shared_to_run": census()["shared_to_run"]} if on else {}
		if on:
			trace.append(out)
	return out


## 原版 dispose；只跑一次，跑完放掉对局的引用
func _dispose_now() -> void:
	if disposed or run == null:
		return
	disposed = true
	var ev := run.events
	var sessions: Array = [ev.current_search, ev.current_shop] if ev != null else []
	run.dispose()
	for o in sessions:
		cleared += _drop_callables(o)
	run = null


## 原版 dispose 只断会话的信号；会话身上存着的回调（掷赐福、造遭遇…）抓着节点事件，节点事件又抓着会话 —— 成环放不掉。
## 这里把旧会话上存的回调清空（只动已关的旧局自己的会话）
static func _drop_callables(o: Object) -> int:
	if o == null:
		return 0
	var n := 0
	for p in o.get_property_list():
		if int(p["type"]) == TYPE_CALLABLE and (int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
			if (o.get(p["name"]) as Callable).is_valid():
				n += 1
			o.set(p["name"], Callable())
	return n


## 共享对象上指向本局对象的连接断掉，别人的留着
func _cut_shared() -> int:
	_mark_owned()
	var n := 0
	for o in shared:
		for c in _conns(o):
			var cb: Callable = c["callable"]
			var tgt: Object = cb.get_object()
			if tgt != null and _owned_ids.has(tgt.get_instance_id()):
				(o as Object).disconnect(c["signal"], cb)
				n += 1
	return n


## 原版下一帧时点到了（测试里没有帧循环时手动推进）；重复调不会再 dispose
func flush() -> bool:
	if not closed or disposed:
		return false
	_dispose_now()
	return true
