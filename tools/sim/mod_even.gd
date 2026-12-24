## 出门条件普查（MOD-EVEN-01）：天候、战场地形、规矩，同一个种子有和没有各走一趟，比带出价值和撤离成功率。
##   godot --headless --path . --script res://tools/sim/mod_even.gd -- <章节> <哪几样，逗号分开> <局数> [从第几局起] [生命] [规模=medium]
## 哪几样：天候写 fog、rain……，地形写 soft_moss……，规矩写 rule_one_bag……；每个种子另外自动走一趟「没有」（plain；量地形时连本来掷到的也抹掉，叫 flat）
## 生命写 0 = 照平常，仗真打；写别的 = 战斗都当打赢了，只看搜刮。每趟一行：带出多少（撤离时的价值减出发时的，没撤出来是 0）、撤没撤出来、走了几步
## 机器人是 [code]encumbrance_sim.gd[/code] 那一个；会守规矩：不许丢的不换，一样一件的不拿第二件
extends "res://tools/sim/encumbrance_sim.gd"

const CAP := 2000     # 单件最多按这么多算：偶尔一件唯一或传说会盖过整张图

var _kind: StringName = &""
var _start := 0
var _seen: RunState = null


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var kinds: Array[StringName] = []
	for k in String(args[1]).split(","):
		kinds.append(StringName(k))
	var from := int(args[3]) if args.size() > 3 else 0
	hp = float(args[4]) if args.size() > 4 else 10000.0
	real_fights = hp < 10000.0
	var scale := StringName(args[5]) if args.size() > 5 else &"medium"
	c = TestSupport.load_content(args[0], ["buffs", "events", "faiths", "recipes", "loadouts", "characters", "hunter_defs", "difficulties", "meta_rules"])
	var kit: LoadoutDef = c.loadouts.filter(func(l: LoadoutDef) -> bool: return l.id == &"standard")[0]
	difficulty = c.difficulties.filter(func(d: DifficultyDef) -> bool: return d.id == &"normal")[0]
	var who: Array = c.characters.filter(func(x: CharacterDef) -> bool: return x.id in [&"marcus", &"brutus", &"andreus"])
	kinds.push_front(&"flat" if Terrain.ALL.has(kinds[0]) else &"plain")
	for i in range(from, from + int(args[2])):
		var row := {"map": args[0], "seed": i}
		for k in kinds:
			_kind = k
			var seed_ := 1000 + i * 7919
			rng.seed = seed_ * 31 + 7
			var mine := kit
			if k in [BoardVow.ONE_BAG, BoardVow.EACH_ONCE]:
				mine = kit.duplicate() as LoadoutDef
				var ids := kit.items.duplicate()
				ids.erase(&"bag_leather")
				if k == BoardVow.EACH_ONCE:
					ids.push_front(&"bag_small")
				mine.items = ids
			var rec := _one_run(scale, who[i % who.size()], mine, seed_)
			var sum := 0
			for it: Array in rec.get("items", []):
				sum += mini(int(it[6]), CAP)
			row[String(k)] = [maxi(0, sum - _start) if rec.get("extracted", false) else 0, int(rec.get("extracted", false)), int(rec.get("steps", 0)), rec.get("reason", rec.get("error", ""))]
		print("ROW ", JSON.stringify(row))
	quit()


## 开局之前：这一趟是哪种
func _one_run(scale: StringName, ch: CharacterDef, loadout: LoadoutDef, p_seed: int) -> Dictionary:
	_seen = null
	return super(scale, ch, loadout, p_seed)


func _begin(f: GameFlow) -> void:
	FS.pass_tutorials(f)
	f.meta.grant_unlock(StringName("main:" + String(c.chapter.id)))
	if Weather.ALL.has(_kind):
		f.next_weather = _kind
	if BoardVow.ALL.has(_kind):
		f.rule = _kind


## 每次看路之前问一遍；头一次时把地形换好，记下出发时值多少
func _nearest_extract(run: RunState) -> Dictionary:
	if _seen != run:
		_seen = run
		_start = 0
		for inst: ItemInstance in run.board.items():
			_start += mini(ItemValue.of(inst.def), CAP)
		if _kind == &"flat" or Terrain.ALL.has(_kind):
			for id in run.map.node_ids():
				var node := run.map.get_node(id)
				if node.content.has(Terrain.KEY):
					if _kind == &"flat":
						node.content.erase(Terrain.KEY)
					else:
						node.content[Terrain.KEY] = Terrain.make(_kind, int(node.content[Terrain.KEY].get("seed", 0)))
	return super(run)


func _pick(run: RunState, src: ItemContainer) -> void:
	if _kind == BoardVow.NO_DROP and src != null:     # 拿了就丢不掉：只拿放得下的，不换
		for it: ItemInstance in src.items().duplicate():
			InventoryService.transfer_auto(src, it.uid, run.board)
		return
	super(run, src)
