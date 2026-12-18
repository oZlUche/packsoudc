## MOD-226 行动耗时与原因同步：包住原 ActionClock.spend / advanced，不改它们。
##
## 原 spend 先发 advanced、后写 last_reason：在 advanced 里读 last_reason() 拿到的是**上一笔**的原因。
## 本层在 [method spend] 入口把本次原因压栈，再调原 spend 一次；原 advanced 发出时从栈顶取**同一次**的原因，
## 发自己的 [signal step]（total、delta、reason 同一次）。没走本层、直接调原 spend 的，原因记「不明」，
## 不拿 last_reason 补（那是上一笔的）。明细只在内存，不进存档；时钟、侵蚀、收费顺序都照原样。
class_name Mod226Relay
extends RefCounted

## 同一次花费的累计、本次、原因。[param source] = "relay"（走本层）/ "direct"（直接调原 spend，原因不明）
signal step(total: int, delta: int, reason: StringName, source: String)

const UNKNOWN := &"?"

var clock: ActionClock = null
var cfg: Mod226Config = Mod226Config.from({})
## 每次花费一行 {n, total, delta, reason, source}
var rows: Array = []
var _stack: Array = []     # 本层正在进行的 spend：{n, reason, seen}


## 挂到 [param c] 上（新局 / 读档后对当前时钟再调一次）。换钟会先从旧钟上摘掉
func attach(c: ActionClock, p_cfg: Mod226Config = null) -> void:
	if p_cfg != null:
		cfg = p_cfg
	if clock == c:
		return
	detach()
	clock = c
	_stack.clear()
	if clock != null:
		# 本层排在最前：原 advanced 传的累计是发出时读的成员，排在后面的监听若遇上嵌套 spend 会收到嵌套之后的累计。
		# 已有监听摘下再按原顺序、原标志接回，彼此先后不变
		var old: Array = clock.advanced.get_connections()
		for con in old:
			clock.advanced.disconnect(con["callable"])
		clock.advanced.connect(_on_advanced)
		for con in old:
			clock.advanced.connect(con["callable"], int(con["flags"]))


func detach() -> void:
	if clock != null and clock.advanced.is_connected(_on_advanced):
		clock.advanced.disconnect(_on_advanced)
	clock = null
	_stack.clear()


## 带原因花行动点：调原 spend 一次。0 与负数照原样不花、不发
func spend(n: int, reason: StringName = &"") -> void:
	if clock == null:
		return
	var entry := {"n": n, "reason": reason, "seen": false, "at": clock.total + n}     # 这一次发出时的累计
	_stack.append(entry)
	clock.spend(n, reason)     # 原入口
	_stack.erase(entry)


func _on_advanced(total: int, delta: int) -> void:
	var source := "direct"
	var reason: StringName = UNKNOWN
	# 栈顶是这一次的条件：还没认领、本次与累计都对得上。监听里嵌套的 spend 会压在更上面，先被它自己认领
	if not _stack.is_empty():
		var top: Dictionary = _stack.back()
		if not bool(top["seen"]) and int(top["n"]) == delta and int(top["at"]) == total:
			top["seen"] = true
			source = "relay"
			reason = top["reason"]
	if cfg.why() != "":
		reason = &""     # 停原因明细：时间照走，原因空着
	rows.append({"n": rows.size() + 1, "total": total, "delta": delta, "reason": String(reason), "source": source})
	step.emit(total, delta, reason, source)


## 某次之后的明细（不含这次）
func since(n: int) -> Array:
	return rows.slice(n)
