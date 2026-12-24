## 出征方提供当前激活的包、已开放型号和配方。禁止按外形猜测核心。
extends RefCounted

const Grid := preload("res://core/run/star_grid.gd")
const Armor := preload("res://core/run/star_armor.gd")
const Matcher := preload("res://core/inventory/star_match.gd")
const Distance := preload("res://core/inventory/star_distance.gd")

var distance := Distance.new()
var active_uid := 0
var models := {}
var elements := {}
var sealed := {}
## 分光镜改过属性的：uid → [第几条线, 字母]。只影响读线，不进存档，每次编译前重算
var recolor := {}
## 借星：线尾多读的盘外一件 [第几条线, uid, 字母]；空 = 没有。同上，每次编译前重算
var tail: Array = []
var recipes: Array = []
var calibration := 0


## 每份新编译输入调用一次。仅确认开战时提交，拖动、预估不提交。
## native_armor 仅指已由角色本体计入的负重前行，不含其他护甲。
func compile_into(input: CompileInput, run: RunState, commit: bool, native_armor: float) -> float:
	if input == null or run == null or run.board == null or active_uid <= 0 or sealed.has(active_uid):
		return 0.0
	var bag := run.board.get_item(active_uid)
	if bag == null or bag.def == null or not models.has(bag.def.id):
		return 0.0
	var amount := armor_of(hits(run, commit), run, native_armor)
	if amount > 0.0:
		var mod := StatModifier.new()
		mod.stat = BattleStats.MAX_ARMOR
		mod.amount = amount
		input.baseline_mods.append(mod)
	return amount


func armor_of(found: Array, run: RunState, native_armor: float) -> float:
	return Armor.bonus(found, run.carry_weight(), run.carry_capacity(), native_armor)


## 这块盘现在的每条线：{text, uids}，接上借星的线尾
func lines(run: RunState) -> Array:
	var bag := run.board.get_item(active_uid)
	return with_tail(Grid.read(run.board, active_uid, models[bag.def.id], elements, sealed, recolor), tail) if bag != null else []


static func with_tail(read: Array, extra: Array) -> Array:
	if not extra.is_empty() and not read.is_empty():
		read[extra[0]]["text"] += String(extra[2])
		read[extra[0]]["uids"].append(int(extra[1]))
	return read


## 每条线对上谁（换名还在冷却的，照旧名再对一次）
func hits(run: RunState, commit: bool) -> Array:
	return name_lines(lines(run), recipes, distance, commit, run.board)


## [param dist] = 这块盘自己的换名记录
func name_lines(read: Array, rows: Array, dist: Distance, commit: bool, board: GridInventory) -> Array:
	var out := dist.evaluate(read.map(func(l: Dictionary) -> Dictionary: return _hit(l, rows, board)), commit, calibration)
	for i in out.size():
		var locked := dist.locked_id(i)
		if out[i].is_empty() and not locked.is_empty():
			var allowed := rows.filter(func(r): return r is Dictionary and r.get("id") == locked)
			out[i] = _hit(read[i], allowed, board)
	return out


## 这条线对上哪张配方。不在名单上的道具断开了原来的线时，按只认名单的读法再对一次：旧摆法已经成形的线不会少（STAR-ELEM-01）
func _hit(line: Dictionary, rows: Array, board: GridInventory) -> Dictionary:
	var hit: Dictionary = Matcher.resolve([line], rows)[0]
	if not hit.is_empty():
		return hit
	var text := ""
	var uids: Array[int] = []
	for i in String(line["text"]).length():
		var it := board.get_item(int(line["uids"][i]))
		if String(line["text"])[i] == Matcher.ANY or it != null and elements.has(it.def.id):
			text += String(line["text"])[i]
			uids.append(int(line["uids"][i]))
	return Matcher.resolve([{"text": text, "uids": uids}], rows)[0]
