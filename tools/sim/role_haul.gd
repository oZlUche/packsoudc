## ROLE-EVEN-01 角色升级牌强弱普查（走图的一半）：照 encumbrance_sim.gd 的机器人，每名角色走小图，仗都算打赢，
## 开局就拿到要量的牌，量走一趟带出多少：棋盘上的东西按价值、加钱包（收藏家按闭展以后真正到手的算），经验另记。
## 同一组种子，拿和不拿各走一遍。另给每名角色随机抽若干副第 12 级的牌，看整个人。
##
## 平时跑 `python3 tools/sim/role_sweep.py`。单独跑：
##     godot --headless --path . --script res://tools/sim/role_haul.gd -- <第几份>/<几份> <几局> <随机几副> [角色,角色] [牌,牌] [small|medium]
##
## 机器人不会押注、改星、种地、逛商店，这些牌按「一次值多少 × 一趟用几次」算（见报告），不在这里。
extends "res://tools/sim/encumbrance_sim.gd"

const GENERIC := ["", "card_carry", "card_vitality", "card_next_search", "card_rest"]
## 机器人走得出差别的牌
const CARDS := {
	"astrologer": "constellation",
	"brutus": "home light packer straps",
	"scavenger": "sample eye return again bind light clean",
	"marcus": "march",
	"collector": "light handbook tour crowd plain craft wild dazzle",
	"gambler": "change",
	"gardener": "light pluck herbs botany fence",
	"tamer": "cage trail",
	"merchant": "rush ramp regular split double choice haggle porter",
}
const AFTER := {"again": "return"}

var deck: Array = []
var who := &""
var scale := &"small"


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var part := String(args[0]).split("/")
	var trips := int(args[1])
	var random := int(args[2])
	var roles: Array = Array(String(args[3]).split(",", false)) if args.size() > 3 else []
	var only: Array = Array(String(args[4]).split(",", false)) if args.size() > 4 else []
	c = TestSupport.load_content("free_mode", ["buffs", "events", "faiths", "recipes", "loadouts", "characters",
		"hunter_defs", "difficulties", "meta_rules"])
	if args.size() > 5:
		scale = StringName(args[5])
	var kit: LoadoutDef = c.loadouts.filter(func(l: LoadoutDef) -> bool: return l.id == &"standard")[0]
	var job := -1
	for ch: CharacterDef in c.characters:
		if not roles.is_empty() and not roles.has(String(ch.id)):
			continue
		who = ch.id
		for i in trips:
			job += 1
			if job % int(part[1]) != int(part[0]):
				continue
			var plain := {}
			for g: String in GENERIC:
				if g == "" or only.is_empty() or only.has(g):
					var got := _trip(ch, kit, i, [g] if g != "" else [])
					if g == "":
						plain = got
					print("HAUL\t%s\t%d\t%s\t%d\t%.1f\t%d" % [who, i, g, got["value"], got["xp"], got["steps"]])
			for key in String(CARDS.get(String(who), "")).split(" ", false):
				if not only.is_empty() and not only.has(key):
					continue
				var cid := "card_%s_%s" % [who, key]
				var base := plain
				var need: Array = []
				if AFTER.has(key):
					need = ["card_%s_%s" % [who, AFTER[key]]]
					base = _trip(ch, kit, i, need)
				var got := _trip(ch, kit, i, need + [cid])
				print("HAUL\t%s\t%d\t%s\t%d\t%.1f\t%d" % [who, i, cid, got["value"], got["xp"], got["steps"]])
				if not need.is_empty():
					print("HAUL\t%s\t%d\t%s\t%d\t%.1f\t%d" % [who, i, "-" + cid, base["value"], base["xp"], base["steps"]])
		for n in random:
			job += 1
			if job % int(part[1]) == int(part[0]):
				var got := _trip(ch, kit, 500 + n, ["?"])
				print("WHOLE\t%s\t%d\t%d\t%.1f\t%d" % [who, n, got["value"], got["xp"], got["steps"]])
	quit(0)


func _trip(ch: CharacterDef, kit: LoadoutDef, i: int, cards: Array) -> Dictionary:
	deck = cards
	var seed_ := 1000 + i * 7919
	rng.seed = seed_ * 31 + 7
	var snap := _one_run(scale, ch, kit, seed_)
	if int(snap.get("steps", 0)) < 5:
		printerr("SHORT\t%s\t%d\t%s\t%s" % [who, i, cards, String(snap.get("why", "")) + " " + String(snap.get("reason", ""))])
	return {"value": int(snap.get("got", 0)), "xp": float(snap.get("xp", 0.0)), "steps": int(snap.get("steps", 0))}


func _begun(f: GameFlow) -> void:
	var run := f.run
	var lv := LevelModule.of(run)
	if run.character_id == &"tamer":     # 走了几步的驯兽师总有两三只
		for id: StringName in [&"pet_ram_lamb", &"pet_viper_hatchling"]:
			run.board.try_add(ItemInstance.create(run.items.get_def(id)))
	if deck == ["?"]:
		lv.xp = lv.rules().total_for(12)
		for _i in 40:
			if lv.pending() <= 0:
				break
			var cards := lv.offer()
			if cards.is_empty() or lv.pick(rng.randi_range(0, cards.size() - 1), 0) == &"":
				break
		lv.xp = 0.0     # 牌已经拿到手，经验从头记
		return
	for cid: String in deck:
		var role := RoleRun.of(run)
		if role.card_claimed(run, lv, StringName(cid), 0):
			role.card_chosen(run, StringName(cid), 0)
			lv.taken[cid] = lv.count_of(StringName(cid)) + 1
			lv._apply_now(StringName(cid))
			lv.picked.emit(StringName(cid))


## 行商：地上的承运货先装上
func _stepped(f: GameFlow) -> void:
	var run := f.run
	if run.character_id != &"merchant":
		return
	for it: ItemInstance in run.storage.items().duplicate():
		if not it.def.has_tag(MerchantRoute.CARGO_TAG) or InventoryService.transfer_auto(run.storage, it.uid, run.board):
			continue
		for _i in 3:
			var worst := _worst(run)
			if worst == null:
				break
			run.board.remove(worst.uid)
			run.storage.admit(worst)
			if InventoryService.transfer_auto(run.storage, it.uid, run.board):
				break


## 行商：顺路送货、进商店
func _nearest_target(run: RunState, visited: Dictionary) -> int:
	if run.character_id == &"merchant":
		var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
		for id in _stops(run):
			if dist.has(id) and int(dist[id]) <= 5:
				return id
		for id: int in dist:
			if not visited.has(id) and int(dist[id]) <= 2 and NodeEvents.effective_type(run.map.get_node(id)) == &"shop":
				return id
	return super(run, visited)


func _stops(run: RunState) -> Array[int]:
	var out: Array[int] = []
	for o in MerchantRoute.open_orders(run):
		if int(o.get("to", -1)) != run.travel.current_id:
			out.append(int(o["to"]))
	return out


func _ended(f: GameFlow, r: RunState, snap: Dictionary) -> void:
	var worth := 0
	for row: Array in snap["items"]:     # 倒计时算漏了没走出去的也照算：那是机器人的事，不是牌的事
		if not row[4]:
			worth += int(row[6])
	worth += r.wallet.balance if f.result == null or not bool(snap["extracted"]) else f.result.balance
	if f.result != null and f.result.exhibit_auction > 0:     # 展柜里的归收藏家，到手的是拍卖那一半
		worth += f.result.exhibit_auction - f.result.exhibit_total
	snap["got"] = worth
	var lv := LevelModule.of(r)
	snap["xp"] = lv.xp if lv != null else 0.0
