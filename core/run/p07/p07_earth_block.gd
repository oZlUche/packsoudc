class_name P07EarthBlock
extends RefCounted
## P07-L1-02 看懂双盾的有效格挡（docs/collaboration/推进/发布/P07-L1-02.md）。
##
## 只读：把一点防护从强盾分给弱盾，最高的那层格挡可能反而变低。这里给「当前有效格挡 → 采用后」：
## - 同一布局、同一组出战与休眠（编译口径 [member CombatantSpec.earth_input]），只切换 [param source] 这一来源的大地守护分配；
##   其余来源照本趟当前规则。
## - 编译一次；「采用后」把这一来源的分配差（[method shifted]）按同一种加法修饰加到那几面盾的属性副本上，
##   再交战斗侧 [method CombatantRuntime.from_spec] 取层（取完换回原属性）：格挡不跨件相加，生效的是最高的那一层（并列按战斗侧的次序）。
## - 加固、破绽这类战斗里才定的变化不在编译里：编译带着这一轴时只列能核实的部分，标「战时另算」（partial）。
## - 没有可分给的邻盾时不给「采用后」（不显示正收益）。
## 不动棋盘、实例、编号、发现、偏好、随机流或存档。
##
##     var r := P07EarthBlock.for_run(run, source_uid)     # 普通试用 / 选用邀请
##     var r := P07EarthBlock.for_board(board, source_uid, shared_now)     # 双盾练习（借用棋盘）
## 返回 {reason, mode, source, target, now, after, partial}；now / after = {top, top_uid, layers: [{uid, id, value, name, cell}]}

const TEXT := {
	"line": {"zh": "当前有效格挡 %d → 采用后 %d", "en": "Effective Block now %d → %d if accepted"},
	"line_drag": {"zh": "有效格挡 %d→%d（只算大地守护）", "en": "Effective Block %d→%d (Earth Guard only)"},
	"line_demo": {"zh": "有效格挡：原规则 %d → 试用 %d", "en": "Effective Block: original %d → trial %d"},
	"why": {"zh": "为什么", "en": "Why"},
	"why_hide": {"zh": "收起", "en": "Hide"},
	"top_now": {"zh": "现在最高：%s %d", "en": "Highest now: %s %d"},
	"top_after": {"zh": "采用后最高：%s %d", "en": "Highest if accepted: %s %d"},
	"tie": {"zh": "（与%s并列）", "en": " (tied with %s)"},
	"rule": {"zh": "几面盾的格挡不相加，受击时只用最高的一层。", "en": "Shield Block doesn't add up. A hit only meets the highest one."},
	"partial": {"zh": "加固、破绽等战斗中的变化战时另算。", "en": "Fortified, Exposed and other in-battle changes count separately."},
	"other": {"zh": "其他来源", "en": "Another source"},
	"sep": {"zh": "、", "en": ", "},
	"detail_key": {"zh": "明细", "en": "Details"},
	"detail_layer": {"zh": "%s：格挡层 %d → %d（大地守护 %s）", "en": "%s: Block layer %d → %d (Earth Guard %s)"},
	"detail_hit": {"zh": "本场由这一层挡下 %d 次，共 %d 点", "en": "This layer blocked %d hits for %d this fight"},
	"detail_none": {"zh": "本场没有用到这一层（未触发）", "en": "This layer wasn't used this fight (not triggered)"},
	"detail_unknown": {"zh": "这场的记录看不出是哪一层挡的", "en": "This record doesn't say which layer blocked"},
}

const REASON_OK := "ok"
const REASON_OFF := "off"     # 没有局 / 不是有效奉大地 / 没有棋盘
const REASON_NO_SOURCE := "no_source"     # 这一来源不是出战的支柱守护盾
const REASON_NO_TARGET := "no_target"     # 没有可分给的邻盾（[P07EarthShare] 的原因另带在 why 里）

const MODE_ADOPT := "adopt"     # 现在按原规则，比「采用分担」
const MODE_REVERT := "revert"     # 现在已在分担，比「回到原规则」


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


#region 入口
## 本局：按 [method RunState.compile_player]（预览）的同一口径
static func for_run(run: RunState, source: int) -> Dictionary:
	if run == null or run.board == null:
		return _empty(REASON_OFF, source)
	var now := run.compile_player(true)
	if now == null or now.earth_input.is_empty():
		return _empty(REASON_OFF, source)
	return _compare(run.board, now, source)


## 借用棋盘（双盾练习）：全员出战、没有休眠，信仰 = 大地；[param shared_now] = 现在按分担规则编译
static func for_board(board: GridInventory, source: int, shared_now: bool) -> Dictionary:
	if board == null:
		return _empty(REASON_OFF, source)
	return _compare(board, _compile_board(board, shared_now), source)


static func _compile_board(board: GridInventory, shared_now: bool) -> CombatantSpec:
	var inp := CompileInput.new()
	inp.faith = FaithTags.tag_of(TempLayers.EARTH)
	if shared_now:
		inp.earth_share = P07EarthTrial.shared_grants
	return BattleCompiler.compile(board, inp)
#endregion


#region 比较
## [param now] 是这一局面的编译；「采用后」在它上面只切换这一来源（换上属性副本算完再换回，编译本身不变）
static func _compare(board: GridInventory, now: CombatantSpec, source: int) -> Dictionary:
	if now == null or now.earth_input.is_empty():
		return _empty(REASON_OFF, source)
	var fighters: Array[int] = []
	fighters.assign(now.earth_input.get("fighters", []))
	var dormant: Dictionary = now.earth_input.get("dormant", {})
	var cur := _grants_of(now.earth_grants, source)
	var res := _empty(REASON_OK, source)
	res["now"] = side_of(now, board)
	res["partial"] = partial(now)
	if cur.is_empty():
		res["reason"] = REASON_NO_SOURCE
		return res
	var shared_now := false
	for g in now.earth_grants:
		if int(g["from"]) == source and bool(g.get("trial", false)):
			shared_now = true
	var alt := {}
	if shared_now:
		res["mode"] = MODE_REVERT
		alt = _grants_of(BuildLayers.earth_guard_grants(board, fighters, dormant), source)
	else:
		var p := P07EarthShare.preview(board, fighters, dormant, source, true)
		if String(p["reason"]) != P07EarthShare.REASON_SHARED:
			res["reason"] = REASON_NO_TARGET
			res["why"] = String(p["reason"])
			return res
		alt = p["after"]
	for to in alt:
		if int(to) != source:
			res["target"] = int(to)
	for to in cur:
		if int(to) != source:
			res["target"] = int(to)
	res["after"] = shifted(now, board, cur, alt)
	return res


## 这一来源的分配：{接收者编号: 额外格挡}
static func _grants_of(grants: Array, source: int) -> Dictionary:
	var out := {}
	for g in grants:
		if int(g["from"]) == source:
			out[int(g["to"])] = int(out.get(int(g["to"]), 0)) + int(g["amount"])
	return out


## 把 [param spec] 里大地守护的分配从 [param cur] 换成 [param alt]（{接收者编号: 额外格挡}）后交战斗侧取层：
## 差值按编译里同一种加法修饰加到那几面盾的属性副本上，取完层换回原属性（[param spec] 不变）
static func shifted(spec: CombatantSpec, board: GridInventory, cur: Dictionary, alt: Dictionary) -> Dictionary:
	var delta := {}
	for to in cur:
		delta[int(to)] = int(delta.get(int(to), 0)) - int(cur[to])
	for to in alt:
		delta[int(to)] = int(delta.get(int(to), 0)) + int(alt[to])
	var keep := {}
	for it in spec.items:
		var d := int(delta.get(it.source_uid, 0))
		if d != 0:
			keep[it] = it.stats
			it.stats = it.stats.clone()
			StatModifier.make(BattleStats.BLOCK, StatModifier.Mode.ADD, d).apply_to(it.stats, 1)
	var side := side_of(spec, board)
	for it in keep:
		(it as CompiledItem).stats = keep[it]
	return side


## 一份编译交战斗侧取层：{top, top_uid, layers}，层按战斗侧的次序（最高在前；并列时战斗侧先取的在前）
static func side_of(spec: CombatantSpec, board: GridInventory) -> Dictionary:
	var rt := CombatantRuntime.from_spec(spec, 0)
	var layers: Array = []
	for l in rt.block_layers:
		var uid := int(l["uid"])
		var inst := board.get_item(uid) if board != null and uid > 0 else null
		layers.append({"uid": uid, "id": String(l["id"]), "value": roundi(StatMath.to_float(int(l["value"]))),
			"name": Names.of(inst.def) if inst != null else tx("other"), "cell": [inst.origin.x, inst.origin.y] if inst != null else []})
	var top := int(layers[0]["value"]) if not layers.is_empty() else 0
	return {"top": maxi(0, top), "top_uid": int(layers[0]["uid"]) if not layers.is_empty() else GridInventory.EMPTY_UID, "layers": layers}


## 编译里带着格挡轴（加固 / 破绽）：开战后的层另算
static func partial(spec: CombatantSpec) -> bool:
	return spec != null and int(spec.axes.get(StatAxes.BLOCK, 0)) != 0


static func _empty(reason: String, source: int) -> Dictionary:
	return {"reason": reason, "mode": MODE_ADOPT, "source": source, "target": GridInventory.EMPTY_UID, "why": "",
		"now": {}, "after": {}, "partial": false}


## 有「采用后」可比
static func ready(res: Dictionary) -> bool:
	return String(res.get("reason", "")) == REASON_OK and not (res.get("after", {}) as Dictionary).is_empty()
#endregion


#region 文字
## 「当前有效格挡 8 → 采用后 9」；没有可比的返回空串
static func line(res: Dictionary) -> String:
	if not ready(res):
		return ""
	return tx("line") % [int(res["now"]["top"]), int(res["after"]["top"])]


## 「为什么」展开的几行：两边最高的那层是哪件、在哪、多少（并列写出来），选取原因；编译带格挡轴时加「战时另算」
static func why_lines(res: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if not ready(res):
		return out
	for pair in [["now", "top_now"], ["after", "top_after"]]:
		var side: Dictionary = res[pair[0]]
		var layers: Array = side["layers"]
		if layers.is_empty():
			continue
		var all := _all_layers(res)
		var head := _label(layers[0], all)
		var s := tx(pair[1]) % [head, int(layers[0]["value"])]
		var ties: Array[String] = []
		for i in range(1, layers.size()):
			if int(layers[i]["value"]) == int(layers[0]["value"]):
				ties.append(_label(layers[i], all))
		if not ties.is_empty():
			s += tx("tie") % tx("sep").join(ties)
		out.append(s)
	out.append(tx("rule"))
	if bool(res.get("partial", false)):
		out.append(tx("partial"))
	return out


## 两边出现过的全部层（判断同名）
static func _all_layers(res: Dictionary) -> Array:
	var out: Array = []
	for k in ["now", "after"]:
		var side: Dictionary = res.get(k, {})
		out.append_array(side.get("layers", []))
	return out


## 物品名；同名的另一面盾也在场就带格位
static func _label(layer: Dictionary, all: Array) -> String:
	var n := String(layer["name"])
	var cell: Array = layer.get("cell", [])
	if cell.is_empty():
		return n
	for other in all:
		var o := other as Dictionary
		if int(o["uid"]) != int(layer["uid"]) and String(o["name"]) == n:
			return UiText.t("fact.earth_at") % [n, int(cell[0]), int(cell[1])]
	return n
#endregion


#region 战后明细
## 一条真实传递（[P07EarthEvents] 的事件 [param ev]）在这一场里的明细，只读这一场的编译 [param spec] 与记录 [param result]：
## 接收者在前、来源在后，每面盾一行 {uid, side: "to"/"from", gain, layer, without, hits, blocked, known}。
## layer = 这一场它的格挡层（战斗侧取层）；without = 同一份编译拿掉这份大地守护时的层；
## hits / blocked = 受击记录里生效的正是它这一层的次数与实际减掉的点数（[constant DamageResolver.BLOCK_UID]）；
## known = 记录里每一次格挡都写了是哪一层（旧记录没有这一项就是假，只报层的变化）。缺编译返回空表
static func battle_detail(spec: CombatantSpec, result: BattleResult, ev: Dictionary) -> Array:
	var out: Array = []
	if spec == null or ev.is_empty():
		return out
	var layers := _by_uid(side_of(spec, null))
	var pairs: Array = [["to", int(ev.get("to", 0)), int(ev.get("to_gain", 0))]]
	if int(ev.get("from", 0)) != int(ev.get("to", 0)):
		pairs.append(["from", int(ev.get("from", 0)), int(ev.get("from_gain", 0))])
	for p in pairs:
		var uid: int = p[1]
		var gain: int = p[2]
		var without := int(layers.get(uid, 0)) if gain == 0 else int(_by_uid(shifted(spec, null, {uid: gain}, {uid: 0})).get(uid, 0))
		out.append({"uid": uid, "side": p[0], "gain": gain, "layer": int(layers.get(uid, 0)), "without": without, "hits": 0, "blocked": 0, "known": true})
	if result == null:
		return out
	var fixed := {}
	for i in out.size():
		fixed[int(out[i]["uid"])] = 0
	for raw in result.log:
		var e := raw as BattleEvent
		if e == null or e.name != BattleEvent.DAMAGE or e.side != 0 or e.get_int(&"block") <= 0:
			continue
		if not e.payload.has(DamageResolver.BLOCK_UID):
			for r in out:
				r["known"] = false
			continue
		var by := e.get_int(DamageResolver.BLOCK_UID, 0)
		for r in out:
			if int(r["uid"]) == by:
				r["hits"] = int(r["hits"]) + 1
				fixed[by] = int(fixed[by]) + e.get_int(&"block")
	for r in out:
		r["blocked"] = StatMath.to_int(int(fixed[int(r["uid"])]))
	return out


static func _by_uid(side: Dictionary) -> Dictionary:
	var out := {}
	for l in side.get("layers", []):
		out[int(l["uid"])] = int(l["value"])
	return out


## 明细的两行：「钢圆盾：格挡层 7 → 9（大地守护 +2）」「本场由这一层挡下 3 次，共 27 点 / 没有用到（未触发）/ 记录看不出」
static func detail_lines(row: Dictionary, label: String) -> Array[String]:
	var g := int(row.get("gain", 0))
	var out: Array[String] = [tx("detail_layer") % [label, int(row.get("without", 0)), int(row.get("layer", 0)), ("+%d" % g) if g >= 0 else str(g)]]
	if int(row.get("hits", 0)) > 0:
		out.append(tx("detail_hit") % [int(row["hits"]), int(row.get("blocked", 0))])
	elif bool(row.get("known", true)):
		out.append(tx("detail_none"))
	else:
		out.append(tx("detail_unknown"))
	return out
#endregion
