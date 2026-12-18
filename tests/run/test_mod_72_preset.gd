## MOD-72 阵型背包预设（[Mod72Bag] [Mod72Preset] [Mod72Flow] [Mod72Run]）：a2_gear（持 02S1 / 02S3 / 02S4，剑斧为目标）与
## 多格盾（鸢盾 2×3，a1_hold 持 02S2）样例上核旋转、卸下、装回、同名换件、旧档缺字段、换趟、双读回；
## 计划与自动开场读同一份有效预设；主动目标失效时被动照常（a2_edges 的 5 秒、6 秒边界）；开战后改开关只影响下场。
extends RefCounted

const P := preload("res://core/run/faith/p07_marcus_formation_practice.gd")
const GEAR := {"s1": ["sword", "axe"], "s3": "axe", "s3_sec": 0.5, "s4": ["axe", "sword"]}
const GEAR_HELD := ["02S1", "02S3", "02S4"]


static func _cfg(raw := {}) -> Mod72Config:
	return Mod72Config.from(raw)


static func _gear() -> Dictionary:
	var st := Mod72Flow.fresh("a2_gear", GEAR_HELD, Mod72Bag.fresh("line"))
	Mod72Flow.write(st, GEAR)
	return st


## 一场打完：[计划, 回执]
static func _one(st: Dictionary, cfg: Mod72Config) -> Array:
	Mod72Flow.start(st, cfg)
	var plan: Dictionary = st["plan"]
	var out := Mod72Flow.fight(st)
	Mod72Flow.end(st)
	return [plan, out]


static func _picks(plan: Dictionary) -> Array:
	return [plan.get("s1", []), int(plan.get("s3", 0)), plan.get("s4", [])]


static func _acts(out: Dictionary, acts: Array) -> Array:
	var res: Array = []
	for l in out["lines"]:
		if acts.has(String(l["act"])):
			res.append([int(l["t"]), String(l["act"]), int(l.get("add", l.get("take", 0)))])
	return res


static func run_config(t: TestCase) -> void:
	t.begin("MOD-72 · 配置：没写开；false 关；坏值只停本项；未知键留；阵型八键交 MOD-23")
	t.check(Mod72Keys.present(), "原演练与 MOD-23 在")
	t.eq(_cfg().off_keys(), [] as Array[String], "默认全开")
	var bad := _cfg({"formation.preset": 1, "layout.step": false, "zz": 2})
	t.eq([bad.why_off(Mod72Keys.PRESET), bad.c23.on(Mod23Keys.STEP), bad.unknown], ["invalid", false, {"zz": 2}], "坏值只停本项；layout.step 交 MOD-23；未知键原样")
	t.eq(Mod72Config.from({}, false).why_off(Mod72Keys.PRESET), "absent", "原演练不在：absent")
	var back := Mod72Config.from_dict(JSON.parse_string(JSON.stringify(_cfg({"formation.preset": false, "order.relay": false}).to_dict())))
	t.eq(back.off_keys(), ["formation.preset", "order.relay"] as Array[String], "JSON 读回一致")


static func run_gear(t: TestCase) -> void:
	t.begin("MOD-72 · a2_gear：预设有效 → 计划与自动开场同一份目标；= 原演练不 drop 的那一场")
	var cfg := _cfg()
	var st := _gear()
	var its := Mod72Bag.items(st["bag"])
	var lk := Mod72Flow.look(st, cfg)
	t.eq([lk["check"]["whole"], lk["check"]["valid"], lk["check"]["rev_same"]], ["", ["s1", "s3", "s4"], true], "三槽有效，布局修订相同")
	var r := _one(st, cfg)
	var want := [[int(its["sword"]["uid"]), int(its["axe"]["uid"])], int(its["axe"]["uid"]), [int(its["axe"]["uid"]), int(its["sword"]["uid"])]]
	t.eq([_picks(lk["plan"]), _picks(r[0]), _picks(r[1]["plan"])], [want, want, want], "背包预览、开场计划、实打计划目标一致（按 UID）")
	var orig := P.play("a2_gear", 1, {"drop": []})
	t.eq([r[1]["sig"], r[1]["foe_hp"]], [orig["sig"], orig["foe_hp"]], "与原演练同件同目标（不卸下）的一场逐事件相同")
	t.eq(int(st["fights"]), 1, "打完回背包，场次 +1")


static func run_unequip(t: TestCase) -> void:
	t.begin("MOD-72 · 卸下斧：依赖斧的槽停，不凭空多装；装回同一把恢复；原演练 drop 对照")
	var cfg := _cfg()
	var st := _gear()
	var n0 := Mod72Bag.count(st["bag"])
	t.eq(Mod72Flow.bag_do(st, "unequip", "axe"), "", "背包里卸下斧")
	var c := Mod72Preset.check(st["bag"], st["preset"])
	t.eq([c["slots"], c["valid"], c["rev_same"], Mod72Bag.count(st["bag"])], [{"s1": "gone", "s3": "gone", "s4": "gone"}, [], false, n0 - 1], "三槽都依赖斧：gone；件数 −1")
	var r := _one(st, cfg)
	t.eq([_picks(r[0]), _acts(r[1], ["step", "stagger", "relay"]), r[1]["keys"].has("axe")], [[[], 0, []], [], false], "三张牌不出手，斧不在场上")
	var orig := P.play("a2_gear")
	t.eq([(orig["plan"]["s1"] as Array).size(), orig["dropped"]], [2, ["axe"]], "对照：原演练先选后卸，计划仍指着已卸的斧")
	t.eq(Mod72Flow.bag_do(st, "equip", "axe"), "", "装回卸下的那把")
	var c2 := Mod72Preset.check(st["bag"], st["preset"])
	t.eq([c2["valid"], Mod72Bag.count(st["bag"]), Mod72Flow.bag_do(st, "equip", "axe"), Mod72Bag.count(st["bag"])], [["s1", "s3", "s4"], n0, "already", n0], "恢复有效、件数回原数；再装回 already，不多一件")
	t.eq(Mod72Flow.bag_do(st, "equip", "spear"), "unknown", "原布局没有的件装不了")


static func run_swap(t: TestCase) -> void:
	t.begin("MOD-72 · 同名换斧：replaced，不改绑；关 formation.preset = 原演练按件名自动当目标")
	var st := _gear()
	var old := int(Mod72Bag.items(st["bag"])["axe"]["uid"])
	t.eq(Mod72Flow.bag_do(st, "swap", "axe"), "", "原位换上一把同名新斧")
	var its := Mod72Bag.items(st["bag"])
	t.eq([int(its["axe"]["uid"]) != old, its["axe"]["def"], Mod72Bag.count(st["bag"])], [true, "hand_axe", 4], "新斧 UID 不同、同名、件数不变")
	t.eq(Mod72Preset.check(st["bag"], st["preset"])["slots"], {"s1": "replaced", "s3": "replaced", "s4": "replaced"}, "三槽 replaced")
	var on := Mod72Flow.look(st, _cfg())
	var off := Mod72Flow.look(st, _cfg({"formation.preset": false}))
	t.eq([_picks(on["plan"]), (off["plan"]["s1"] as Array).size(), off["plan"].has("s3")], [[[], 0, []], 2, true], "开：目标清空；关：原演练按件名把新斧当目标")
	t.eq(Mod72Flow.write(st, GEAR), "", "回背包重选（玩家明确写）才绑新斧")
	t.eq(Mod72Preset.check(st["bag"], st["preset"])["valid"], ["s1", "s3", "s4"], "重写后有效")


static func run_turn(t: TestCase) -> void:
	t.begin("MOD-72 · 多格盾旋转（鸢盾 2×3，02S2 守线）：moved 只停 s2；转回原朝向恢复")
	var st := Mod72Flow.fresh("a1_hold", ["02S2", "02P2"], Mod72Bag.fresh("line"))
	t.eq(Mod72Flow.write(st, {"s2": "kite"}), "", "s2 = 鸢盾")
	var c0 := Mod72Flow.look(st, _cfg())
	t.eq([c0["check"]["valid"], int(c0["plan"].get("s2", 0)) != 0], [["s2"], true], "有效，计划有 s2")
	t.eq(Mod72Flow.bag_do(st, "turn", "kite", Vector2i.ZERO, 1), "", "鸢盾转一下")
	var c1 := Mod72Flow.look(st, _cfg())
	t.eq([c1["check"]["slots"], c1["plan"].has("s2"), c1["plan"].has("p2")], [{"s2": "moved"}, false, true], "moved：s2 停；02P2 被动照常算")
	t.eq(Mod72Flow.bag_do(st, "turn", "kite", Vector2i.ZERO, 0), "", "转回")
	var c2 := Mod72Flow.look(st, _cfg())
	t.eq([c2["check"]["valid"], c2["check"]["rev_same"], int(st["bag"]["rev"])], [["s2"], false, 2], "同一件、同位置朝向：恢复有效（修订号已变，另报）")
	t.eq(Mod72Flow.bag_do(st, "move", "kite", Vector2i(7, 5), 0), "blocked", "放不下：不动")


static func run_whole(t: TestCase) -> void:
	t.begin("MOD-72 · 整份失效：旧档缺字段 old_save / 换趟 other_trip / 换人 other_char；被动照常")
	var st := _gear()
	var pre: Dictionary = st["preset"]
	for f in Mod72Preset.FIELDS:
		var d := pre.duplicate(true)
		d.erase(f)
		var c := Mod72Preset.check(st["bag"], Mod72Preset.from_dict(d))
		t.eq([c["whole"], c["valid"]], ["old_save", []], "缺 %s：old_save，全槽停" % f)
	t.eq(Mod72Preset.check(st["bag"], {})["whole"], "none", "没有预设：none")
	var b2: Dictionary = (st["bag"] as Dictionary).duplicate(true)
	Mod72Bag.next_trip(b2)
	t.eq(Mod72Preset.check(b2, pre)["whole"], "other_trip", "换趟")
	var b3: Dictionary = (st["bag"] as Dictionary).duplicate(true)
	b3["char"] = "andreus"
	t.eq(Mod72Preset.check(b3, pre)["whole"], "other_char", "换人")
	var e := Mod72Flow.fresh("a2_edges", ["02P2", "02P4", "02S1"], Mod72Bag.fresh("line"))
	Mod72Flow.write(e, {"s1": ["sword", "axe"]})
	var dd: Dictionary = (e["preset"] as Dictionary).duplicate(true)
	dd.erase("rev")
	e["preset"] = dd
	var r := _one(e, _cfg())
	var base := P.play("a2_edges")
	t.eq([_acts(r[1], ["step"]), _acts(r[1], ["shield", "guard_off", "cover"]) == _acts(base, ["shield", "guard_off", "cover"])], [[], true], "旧档：齐步不出，盾阵与掩护同原演练")


static func run_edges(t: TestCase) -> void:
	t.begin("MOD-72 · 主动目标失效时被动照常：a2_edges 5 秒（盾阵格挡止）与 6 秒（掩护止）边界")
	var held := ["02P2", "02P4", "02S1", "02S4"]
	var st := Mod72Flow.fresh("a2_edges", held, Mod72Bag.fresh("line"))
	Mod72Flow.write(st, {"s1": ["sword", "axe"], "s4": ["axe", "sword"]})
	var ok := _one(st, _cfg())
	Mod72Flow.bag_do(st, "swap", "sword")
	var bad := _one(st, _cfg())
	var base := P.play("a2_edges")
	t.eq([_picks(bad[0]), bad[1]["sig"]], [[[], 0, []], base["sig"]], "换剑后两槽失效：与只持两张被动的原演练逐事件相同")
	t.eq(_acts(bad[1], ["shield_up", "guard_on", "guard_off", "shield", "cover"]), _acts(base, ["shield_up", "guard_on", "guard_off", "shield", "cover"]), "被动行一致")
	var blocks := {}
	for h in bad[1]["taken"]:
		blocks[int(h["t"])] = int(h["block"])
	t.eq([blocks[49000], blocks[50000]], [110000, 90000], "4.9 秒仍在盾阵（格挡 11），5.0 秒已止（格挡 9）")
	var covers: Array = _acts(bad[1], ["cover"]).map(func(a: Array) -> int: return int(a[0]))
	t.eq([covers.max() < 60000, covers.has(54000)], [true, true], "掩护最后一次在 5.4 秒，6 秒起不再加")
	t.check(not _acts(ok[1], ["step", "relay"]).is_empty(), "预设有效那场齐步 / 接力出手")
	var okc: Array = _acts(ok[1], ["cover"]).map(func(a: Array) -> int: return int(a[0]))
	t.eq([okc.max() < 60000, _acts(ok[1], ["guard_off"])], [true, [[50000, "guard_off", 0]]], "有效那场边界相同")


static func run_lock(t: TestCase) -> void:
	t.begin("MOD-72 · 开打冻结：战中改开关 / 写预设 / 改背包不影响这一场，只影响下场")
	var cfg := _cfg()
	var st := _gear()
	Mod72Flow.start(st, cfg)
	var frozen: Dictionary = (st["tune"] as Dictionary).duplicate(true)
	var cfg2 := _cfg({"layout.step": false, "formation.preset": false})
	t.eq([Mod72Flow.write(st, {"s1": ["axe", "sword"]}), Mod72Flow.bag_do(st, "unequip", "axe"), Mod72Flow.start(st, cfg2)], ["not_in_bag", "not_in_bag", "not_in_bag"], "战中写预设、改背包、再开打都拒")
	var out := Mod72Flow.fight(st)
	var ref := _one(_gear(), cfg)
	t.eq([out["sig"], st["tune"] == frozen, out["off"]], [ref[1]["sig"], true, {}], "这一场照开打时冻结的开关与目标")
	Mod72Flow.end(st)
	var nxt := _one(st, cfg2)
	t.eq([nxt[1]["off"], (nxt[0]["off"] as Array)], [{"02S1": "disabled"}, ["02S1"]], "下一场：齐步关闭生效")
	t.eq([Mod72Flow.fight(st)["why"], Mod72Flow.end(st)], ["not_in_fight", "not_in_fight"], "不在战中：不能打、不能结束")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-72 · 存读：背包中、战中各 JSON 往返两次；旧状态无 mod72 = 全开无预设")
	var cfg := _cfg({"order.relay": false})
	var st := _gear()
	Mod72Flow.bag_do(st, "unequip", "sword")
	Mod72Flow.bag_do(st, "equip", "sword")
	Mod72Flow.bag_do(st, "swap", "axe")
	var a := Mod72Run.round_trip(cfg, st)
	var b := Mod72Run.round_trip(a[0], a[1])
	t.eq([(b[0] as Mod72Config).off_keys(), Mod72Preset.check(b[1]["bag"], b[1]["preset"]), Mod72Bag.items(b[1]["bag"])],
		[cfg.off_keys(), Mod72Preset.check(st["bag"], st["preset"]), Mod72Bag.items(st["bag"])], "背包中两次读回：开关、有效性、件与 UID 相同")
	var f := _gear()
	Mod72Flow.start(f, cfg)
	var ref := Mod72Flow.fight(f.duplicate(true))
	var f2 := Mod72Run.round_trip(cfg, f)
	var f3 := Mod72Run.round_trip(f2[0], f2[1])
	var again := Mod72Flow.fight(f3[1])
	t.eq([String(f3[1]["phase"]), again["sig"], again["off"]], ["fight", ref["sig"], ref["off"]], "战中两次读回：照冻结打，结果逐事件相同")
	var old := Mod72Run.restore({"other": 1})
	t.eq([(old[0] as Mod72Config).off_keys(), old[1]], [[] as Array[String], {}], "旧档：全开、无状态")
