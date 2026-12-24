## 十二套构筑打一名首领各赢几成（MINE-BOSS-03）：不改摆法一列，看着他的本事改过一次摆法一列。
## godot --headless --path . --script res://tools/sim/boss_kits.gd -- lamp_foreman 200 [light] [fixed]（light = 每套多带一盏铜油灯；fixed = 摆法不影响他，不试别的摆法；with:道具+道具 = 每套多带这几件；worth = 不写胜率，写「打掉他几成 − 自己掉几成」）
extends SceneTree

const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const TIER := 3
const SIZE := Vector2i(6, 5)
## 走完一张主图的样子：生命、耐力
const BODY := {"max_hp": 330.0, "max_stamina": 140.0, "regen_stamina": 11.0}
const TRIES := 60
const KITS := {
	"重·钢巨剑圆盾": ["steel_greatsword", "steel_round_shield", "leather_armor"],
	"重·攻城锤": ["siege_hammer", "leather_armor", "quenched_dagger", "salve"],
	"重·骨巨斧锁甲": ["bone_great_axe", "chain_mail", "knife"],
	"重·两把摆刃": ["pendulum_blade", "pendulum_blade", "round_shield", "leather_armor"],
	"快·三把匕首": ["steel_stiletto", "steel_twin_blades", "quenched_dagger", "studded_leather"],
	"快·两把斧": ["steel_axe", "battle_axe", "steel_round_shield", "leather_armor"],
	"快·双斧短矛": ["steel_twin_axes", "short_spear", "leather_armor"],
	"快·弯刀阔剑": ["barbarian_scimitar", "steel_broadsword", "leather_armor", "salve"],
	"续·流血": ["bloodletter", "scimitar", "leather_armor"],
	"续·淬毒匕首": ["envenomed_gauntlet", "steel_stiletto", "quenched_dagger", "chain_mail", "salve"],
	"续·火法杖": ["mage_staff", "fire_crystal", "fire_crystal", "fire_crystal", "leather_armor"],
	"续·刺板厚甲": ["spiked_board", "iron_spear", "plate_cuirass", "steel_round_shield"],
}


## 船往哪边歪（只有船底的合唱认）：-1 左低、0 放平、1 右低
var low := 0


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var c := TestSupport.load_content("free_mode", ["carry"])
	var boss := StringName(args[0])
	var fights := int(args[1]) if args.size() > 1 else 60
	var more: Array = ["oil_lamp"] if args.has("light") else []
	low = -1 if args.has("left") else (1 if args.has("right") else 0)
	for a in args:
		if a.begins_with("with:"):
			more.append_array(Array(a.trim_prefix("with:").split("+", false)))
	var worth := args.has("worth")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var foes: Array[Dictionary] = []
	for i in fights:
		foes.append(Trio._build(c, boss, TIER, i)["content"])
	var sum := [0.0, 0.0]
	print("| 构筑 | 不改 | 改过摆法 | 打了几秒 |\n|---|---:|---:|---:|")
	for kit: String in KITS:
		var ids: Array = KITS[kit] + more
		var plain := _lay(c, ids, null)
		if plain == null:
			print("摆不下 ", kit)
			continue
		var a := _rate(c, plain, foes, worth)
		var best := plain
		var top: float = _rate(c, plain, foes.slice(0, 3), true)[0]
		for n in (0 if args.has("fixed") else TRIES):
			var other := _lay(c, ids, rng)
			var got: float = _rate(c, other, foes.slice(0, 3), true)[0] if other != null else -INF
			if got > top:
				top = got
				best = other
		var b := _rate(c, best, foes, worth)
		sum[0] += a[0]
		sum[1] += b[0]
		print("| %s | %d%% | %d%% | %.0f |" % [kit, roundi(a[0] * 100), roundi(b[0] * 100), a[1]])
	print("| 平均 | %.0f%% | %.0f%% | |" % [sum[0] / KITS.size() * 100, sum[1] / KITS.size() * 100])
	quit()


## 照先后往包里塞；[param rng] 给了就随机摆
func _lay(c: TestSupport.Content, ids: Array, rng: RandomNumberGenerator) -> GridInventory:
	for attempt in (1 if rng == null else 30):
		var board := GridInventory.new(SIZE, 0, false)
		var ok := true
		for id: String in ids:
			var item := ItemInstance.create(c.items.get_def(StringName(id)))
			var put := false
			if rng == null:
				put = board.try_add(item, true)
			else:
				for k in 60:
					if board.place(item, Vector2i(rng.randi_range(0, SIZE.x - 1), rng.randi_range(0, SIZE.y - 1)), rng.randi_range(0, 3)):
						put = true
						break
			ok = ok and put
		if ok:
			return board
	return null


## [胜率, 平均秒数]；[param worth] 真 = 换成「打掉他几成 − 自己掉几成」，挑摆法用
func _rate(c: TestSupport.Content, board: GridInventory, foes: Array[Dictionary], worth := false) -> Array:
	var body := CombatantBaseline.new()
	body.base_stats = BODY
	var me := BattleCompiler.compile(board, CompileInput.of(body))
	var won := 0.0
	var time := 0.0
	for i in foes.size():
		var foe := EnemyKit.spec_of(foes[i], c.enemies, c.pool, c.items)
		if foe.trick == &"lamp_sweep":
			LampSweep.aim(foe, board, me)
		elif foe.trick == &"hull_choir":
			HullChoir.aim(foe, board, me, low)
		var r := BattleSim.run(me, foe, Trio._rng(["fight", i]))
		time += StatMath.to_float(r.duration)
		if worth:
			won += r.final.sides[0].resources.hp[0] / float(me.max_hp_int()) - r.final.sides[1].resources.hp[0] / float(foe.max_hp_int())
		else:
			won += int(r.winner == 0)
	return [won / foes.size(), time / foes.size()]
