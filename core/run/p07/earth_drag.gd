class_name P07EarthDrag
extends RefCounted
## P07-1U 在地图背包里拖盾时看清谁获得防护（docs/collaboration/推进/发布/P07-1U.md）。
##
## 只读：拿起那一刻（东西还在棋盘上）抄一份原布局、按战斗编译取出战与休眠（[method RunState.compile_player] 的
## `earth_input`，同一口径，不拿演示的全员出战），原位置的大地守护分配按本趟当前生效的规则算一次：
## 接受了试用（[method P07EarthTrial.active]）才按 1A 分担（[method P07EarthTrial.shared_grants]），否则只算原规则。
## 悬停到合法空位时（单件、同一背包内、不交换不合成）在原布局的抄本上把这一件挪过去，再按同样的规则算一次，
## 按来源实例逐个比较「原位置 / 拟放位置」的实际贡献，写成一行。只在格位、方向或规则变了时重算。
## 不动真实棋盘、实例、编号、发现、偏好、随机流或存档。

const TEXT := {
	"head": {"zh": "大地守护·", "en": "Earth Guard · "},
	"self": {"zh": "自身", "en": "itself"},
	"sep_to": {"zh": "：", "en": ": "},
	"sep_row": {"zh": "，", "en": ", "},
	"sep_src": {"zh": "；", "en": "; "},
	"more": {"zh": "等", "en": " and more"},
	"no_neighbour": {"zh": "没有相邻的出战盾", "en": "No adjacent shield in the fight"},
	"dormant_neighbour": {"zh": "相邻的盾在休眠", "en": "The adjacent shield is dormant"},
	"why": {"zh": "（%s）", "en": " (%s)"},
}
## 一行里最多写几个来源（多的收成「等」）
const MAX_SOURCES := 2

const REASON_OFF := "off"
const REASON_SAME := "same"
const REASON_BAD_SPOT := "bad_spot"
const REASON_CHANGED := "changed"
const REASON_NONE := "none"

var run: RunState = null
var uid := GridInventory.EMPTY_UID
var _original: GridInventory = null
var _fighters: Array[int] = []
var _dormant: Dictionary = {}
var _home := Vector2i.ZERO
var _home_rot := 0
var _rules := ""
var _base: Dictionary = {}
var _cache: Dictionary = {}
## P07-L1-02：拿起那一刻的编译（有效格挡的「原位置」；规则变了就不再给有效格挡）
var _spec: CombatantSpec = null
## 一共算过几次拟放位置（测试核对「只在格位 / 方向 / 规则变了时重算」）
var computed := 0


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


## 开局启用了大地试验（出发时建的 1B 状态属于这一局）、当前有效奉大地、有棋盘
static func applies(r: RunState) -> bool:
	if r == null or r.board == null or r.earth_trial.is_empty():
		return false
	if String(r.earth_trial.get("run_key", "")) != r.run_id:
		return false
	return r.active_faith_id() == TempLayers.EARTH


## 拿起 [param item_uid] 之前（它还在 [member RunState.board] 上）调。不适用返回 null
static func begin(r: RunState, item_uid: int) -> P07EarthDrag:
	if not applies(r) or not r.board.has_item(item_uid):
		return null
	var spec := r.compile_player(true)
	if spec == null or spec.earth_input.is_empty():
		return null     # 不是有效奉大地（编译口径）
	var d := P07EarthDrag.new()
	d.run = r
	d.uid = item_uid
	d._original = r.board.layout_copy()
	d._fighters.assign(spec.earth_input["fighters"])
	d._dormant = (spec.earth_input["dormant"] as Dictionary).duplicate()
	var inst := r.board.get_item(item_uid)
	d._home = inst.origin
	d._home_rot = inst.rotation
	d._rules = rules_key(r)
	d._base = d._contrib(d._original)
	d._spec = spec
	return d


## 本趟生效的规则：接受了试用 = 分担；改信 / 试用失效时换键（缓存作废）
static func rules_key(r: RunState) -> String:
	return "%s|%s" % [String(r.active_faith_id()), "shared" if P07EarthTrial.active(r) else "plain"]


func shared() -> bool:
	return _rules.ends_with("|shared")


## 拟放到 [param origin]、方向 [param rot]：{reason, rows, text}。
## rows：每条 {from, to, before, after}，只列有变化的，按来源、接收者编号升序
func at(origin: Vector2i, rot: int) -> Dictionary:
	if run == null or not applies(run):
		return _out(REASON_OFF, [], "")
	var key := rules_key(run)
	if key != _rules:
		_rules = key
		_cache.clear()
		_spec = null     # P07-L1-02：拿起时的编译按旧规则，不再拿来比有效格挡
		_base = _contrib(_original)
	var ck := Vector3i(origin.x, origin.y, rot)
	if _cache.has(ck):
		return _cache[ck]
	var res := _compute(origin, rot)
	_cache[ck] = res
	return res


## 拖拽层的一行提示（空串 = 不写）
func note(origin: Vector2i, rot: int) -> String:
	return String(at(origin, rot)["text"])


func _compute(origin: Vector2i, rot: int) -> Dictionary:
	computed += 1
	if origin == _home and rot == _home_rot:
		return _out(REASON_SAME, [], "")
	var layout := _original.layout_copy()
	var moved := layout.remove(uid)
	if moved == null or not layout.can_place_def(moved.def, origin, rot) or not layout.place(moved, origin, rot):
		return _out(REASON_BAD_SPOT, [], "")
	var now := _contrib(layout)
	var rows := _diff(_base, now)
	var why := _lonely_why(layout)
	if rows.is_empty() and why == "":
		return _out(REASON_NONE, [], "")
	var out := _out(REASON_CHANGED if not rows.is_empty() else REASON_NONE, rows, _text(rows, why, layout))
	if not rows.is_empty() and _spec != null:     # P07-L1-02：同一份编译，只把大地守护的分配换成拟放位置的，交战斗侧取最高层
		var blk := {"now": P07EarthBlock.side_of(_spec, _original), "after": P07EarthBlock.shifted(_spec, layout, _received(_base), _received(now))}
		out["block"] = blk
		if int(blk["now"]["top"]) != int(blk["after"]["top"]):     # 最高层变了才多写一句
			out["text"] = String(out["text"]) + tx("sep_src") + P07EarthBlock.tx("line_drag") % [int(blk["now"]["top"]), int(blk["after"]["top"])]
	return out


## P07-L1-02：每面盾从全部来源拿到的大地守护 {接收者编号: 合计}
static func _received(contrib: Dictionary) -> Dictionary:
	var out := {}
	for from in contrib:
		var to_map: Dictionary = contrib[from]
		for to in to_map:
			out[int(to)] = int(out.get(int(to), 0)) + int(to_map[to])
	return out


## 这一份布局按本趟规则：{来源编号: {接收者编号: 额外格挡}}
func _contrib(board: GridInventory) -> Dictionary:
	var grants := BuildLayers.earth_guard_grants(board, _fighters, _dormant)
	if shared():
		grants = P07EarthTrial.shared_grants(board, _fighters, _dormant, grants)
	var out := {}
	for g in grants:
		var from := int(g["from"])
		if not out.has(from):
			out[from] = {}
		var to_map: Dictionary = out[from]
		to_map[int(g["to"])] = int(to_map.get(int(g["to"]), 0)) + int(g["amount"])
	return out


## 两份贡献逐来源比较（按实例编号去重，接收者来自规则本身，不自己挑）
static func _diff(before: Dictionary, after: Dictionary) -> Array:
	var sources := {}
	for k in before:
		sources[k] = true
	for k in after:
		sources[k] = true
	var keys := sources.keys()
	keys.sort()
	var rows: Array = []
	for from in keys:
		var b: Dictionary = before.get(from, {})
		var a: Dictionary = after.get(from, {})
		var tos := {}
		for t in b:
			tos[t] = true
		for t in a:
			tos[t] = true
		var tk := tos.keys()
		tk.sort()
		for to in tk:
			var x := int(b.get(to, 0))
			var y := int(a.get(to, 0))
			if x != y:
				rows.append({"from": int(from), "to": int(to), "before": x, "after": y})
	return rows


## 拿着的这件是出战的大地守护来源、拟放处是支柱、规则没给它选出邻盾：说为什么（四邻只有休眠的盾 / 没有出战盾）；否则空串
func _lonely_why(layout: GridInventory) -> String:
	if not _fighters.has(uid) or _dormant.has(uid):
		return ""
	var inst := layout.get_item(uid)
	if inst == null or StringName(String(TempLayers.of(inst).get("kind", ""))) != TempLayers.EARTH_GUARD:
		return ""
	if EarthHeaven.roles(layout, true).get(uid, &"") != EarthHeaven.PILLAR:
		return ""
	if BuildLayers.pillar_target(layout, uid, _fighters, _dormant) != GridInventory.EMPTY_UID:
		return ""
	var awake := _fighters.filter(func(f: int) -> bool: return not _dormant.has(f))
	var with_dormant: Array[int] = []
	with_dormant.assign(_fighters)
	if BuildLayers.pillar_target(layout, uid, with_dormant, {}) != GridInventory.EMPTY_UID and awake.size() < _fighters.size():
		return tx("dormant_neighbour")     # 把休眠的也算上才有邻盾 = 邻盾在休眠
	return tx("no_neighbour")


func _text(rows: Array, why: String, layout: GridInventory) -> String:
	var parts: Array[String] = []
	var order: Array[int] = []
	var by_src := {}
	for r in rows:
		var from := int(r["from"])
		if not by_src.has(from):
			by_src[from] = []
			order.append(from)
		(by_src[from] as Array).append(r)
	var shown := 0
	for from in order:
		if shown >= MAX_SOURCES:
			parts[parts.size() - 1] += tx("more")
			break
		var cells: Array[String] = []
		for r in by_src[from]:
			var to := int(r["to"])
			var who := tx("self") if to == from else label(layout, to)
			cells.append("%s %s→%s" % [who, _num(int(r["before"])), _num(int(r["after"]))])
		parts.append(label(layout, from) + tx("sep_to") + tx("sep_row").join(cells))
		shown += 1
	var line := tx("head") + tx("sep_src").join(parts) if not parts.is_empty() else ""
	if why != "":
		line = (line + tx("why") % why) if line != "" else why
	return line


static func _num(n: int) -> String:
	return "+%d" % n if n > 0 else str(n)


## 名字；同一份布局里有同名的就带格位（拟放后的格位）
static func label(layout: GridInventory, item_uid: int) -> String:
	var inst := layout.get_item(item_uid)
	if inst == null:
		return "#%d" % item_uid
	var name := Names.of(inst.def)
	var twins := 0
	for other in layout.items():
		if (other as ItemInstance).def != null and (other as ItemInstance).def.id == inst.def.id:
			twins += 1
	if twins > 1:
		return UiText.t("fact.earth_at") % [name, inst.origin.x, inst.origin.y]
	return name


static func _out(reason: String, rows: Array, text: String) -> Dictionary:
	return {"reason": reason, "rows": rows, "text": text}
