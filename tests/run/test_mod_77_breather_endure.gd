## MOD-77 喘息减损与硬撑跨场结算（[Mod77Config] [Mod77Settle]）：原 loss_of / layers_after / breather_why 与原战斗。
## 核：损失 0/1/4 × 科技 0/1/2 × 预约与否（减免取高、正损最低 1）；未存活不加层；封顶 5；重复战果；核心战不能喘息；
## 背包预设、开战锁定、战中不能改；层数下一场才装；关硬撑冻结旧层、不新积不回血；两层恰好 40% 不回、首次低于 40% 回 10、致死不回。
extends RefCounted

const S := preload("res://core/run/mod_77/mod77_settle.gd")
const R := preload("res://core/run/faith/p07_brutus_load.gd")
const F := preload("res://core/run/faith/p07_brutus_load_fight.gd")
const E := preload("res://core/run/faith/p07_brutus_load_effect.gd")

const BOTH := ["03P3", "03S3"]


static func _on() -> Mod77Config:
	return Mod77Config.from({})


static func run_config(t: TestCase) -> void:
	var c := Mod77Config.from({"loss.breather": false, "loss.endure": "x", "zz": 1})
	t.eq([c.on(Mod77Keys.BREATHER), c.on(Mod77Keys.ENDURE), c.sources[Mod77Keys.ENDURE], c.off_cards(), c.unknown],
		[false, true, "invalid", ["03S3"] as Array[String], {"zz": 1}], "breather off; bad endure value stays on; unknown kept")
	t.eq(Mod77Config.from({}, false).off_cards().size(), 2, "service absent: both off")
	t.eq(Mod77Config.from_dict(Mod77Config.from({"loss.endure": false}).to_dict()).on(Mod77Keys.ENDURE), false, "config round trip")


static func run_loss_table(t: TestCase) -> void:
	var rows: Array = []
	for cost in [0, 1, 4]:
		for tech in [0, 1, 2]:
			for s3 in [false, true]:
				var st := S.fresh()
				S.preset(st, s3)
				S.begin(st, _on(), BOTH, "f", "battle", cost, tech)
				var r := S.settle(st, "f", true)
				rows.append(int(r["lost"]))
	t.eq(rows, [0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 4, 3, 3, 3, 2, 2],
		"loss 0 / 1 / 4 x tech 0 / 1 / 2 x booked: the higher cut, a positive loss at least 1")
	var st2 := S.fresh()
	S.preset(st2, true)
	var lk := S.begin(st2, _on(), BOTH, "c", "core", 3)
	t.eq([lk["booked"], lk["why"], int(S.settle(st2, "c", true)["lost"])], [false, R.U_NOT_FIGHT, 3], "core fight: no breather")
	var st3 := S.fresh()
	S.preset(st3, true)
	var off := S.begin(st3, Mod77Config.from({"loss.breather": false}), BOTH, "e", "elite", 4, 2)
	t.eq([off["booked"], off["why"], int(S.settle(st3, "e", true)["lost"])], [false, "disabled", 2], "breather off: the tech cut still applies")
	var st4 := S.fresh()
	S.preset(st4, true)
	t.eq([S.begin(st4, _on(), ["03P3"], "n", "battle", 2)["why"], int(S.settle(st4, "n", true)["lost"])], [R.W_NOT_HELD, 2], "not held: no cut")


static func run_layers(t: TestCase) -> void:
	var st := S.fresh()
	var on := _on()
	var lk := S.begin(st, on, BOTH, "1", "elite", 4)
	var r := S.settle(st, "1", true)
	t.eq([int(lk["layers_in"]), int(r["lost"]), int(r["layers_out"]), int(st["vit"])], [0, 4, 4, F.VITALITY - 4], "survived: layers by the real loss, next fight")
	var again := S.settle(st, "1", true)
	t.eq([again["replay"], int(st["vit"]), int(st["layers"])], [true, F.VITALITY - 4, 4], "the same result twice: nothing more")
	t.eq(int(S.begin(st, on, BOTH, "2", "battle", 2)["layers_in"]), 4, "layers on at the next fight")
	t.eq(int(S.settle(st, "2", true)["layers_out"]), 5, "cap 5")
	var low := S.fresh(2)
	S.begin(low, on, BOTH, "x", "elite", 2)
	var dead := S.settle(low, "x", true)
	t.eq([int(dead["vit"]), int(dead["layers_out"]), S.begin(low, on, BOTH, "y", "battle")["why"]], [0, 0, S.X_DOWN], "not survived: no layers, no next fight")
	var won := S.fresh()
	S.begin(won, on, BOTH, "w", "battle", 1)
	t.eq([int(S.settle(won, "w", false)["lost"]), int(won["layers"])], [0, 0], "a won fight: no loss, no layers")


static func run_freeze(t: TestCase) -> void:
	var st := S.fresh()
	var on := _on()
	var off := Mod77Config.from({"loss.endure": false})
	S.begin(st, on, BOTH, "1", "battle", 2)
	S.settle(st, "1", true)
	var lk := S.begin(st, off, BOTH, "2", "battle", 2)
	var r := S.settle(st, "2", true)
	t.eq([int(lk["layers_in"]), lk["endure"], (lk["held"] as Array).has("03P3"), int(r["layers_out"]), int(st["layers"])], [0, false, false, 2, 2],
		"endure off: old layers frozen, none carried into the fight, none added")
	t.eq(int(S.begin(st, on, BOTH, "3", "battle", 1)["layers_in"]), 2, "back on: the frozen layers again")
	var hp_off := S.play(st, "3", "a2_endure_below")
	t.check(not hp_off["endure"].is_empty(), "back on: the endure line plays")
	var st2 := S.fresh()
	st2["layers"] = 2
	S.begin(st2, off, BOTH, "a", "battle", 1)
	t.eq(S.play(st2, "a", "a2_endure_below")["endure"], {}, "off: no heal in the fight")


static func run_lock(t: TestCase) -> void:
	var st := S.fresh()
	S.preset(st, true)
	t.eq(bool(S.begin(st, _on(), BOTH, "1", "battle", 2)["booked"]), true, "booked at the start")
	t.eq([S.preset(st, false), bool(st["s3"]), S.begin(st, _on(), BOTH, "2", "battle")["why"]], [S.X_OPEN, true, S.X_OPEN], "in a fight: no preset change, no new fight")
	var re := S.begin(st, Mod77Config.from({"loss.breather": false}), BOTH, "1", "battle", 2)
	t.eq([re["replay"], re["booked"]], [true, true], "same fight again with the key off: the lock")
	t.eq(int(S.settle(st, "1", true)["lost"]), 1, "locked booking: 2 - 1")
	t.eq([S.preset(st, false), S.begin(st, _on(), BOTH, "2", "battle")["why"]], ["", "not_set"], "after the fight: preset off, next fight unbooked")
	var back := S.round_trip(S.round_trip(st))
	t.eq([JSON.stringify(back), S.settle(back, "1", true)["replay"]], [JSON.stringify(st), true], "two read-backs: same state, the settled fight replays")


static func run_heal(t: TestCase) -> void:
	var on := _on()
	var got: Array = []
	for c in [["a2_endure_40", 2], ["a2_endure_below", 2], ["a2_endure_lethal", 5]]:
		var st := S.fresh()
		st["layers"] = int(c[1])
		S.begin(st, on, ["03P3"], "f", "battle")
		var out := S.play(st, "f", String(c[0]))
		var e: Dictionary = out["endure"]
		got.append([String(e.get("act", "")), int(float(e.get("want", 0)) / StatMath.ONE)])
	t.eq(got, [["", 0], [E.A_ENDURE, 10], [E.A_ENDURE_DEAD, 0]], "two layers: exactly 40% nothing, first below 40% asks 10; lethal nothing")


## 两键交叉关闭：喘息与硬撑都不起作用，不屈科技照旧；重开照旧层
static func run_both_off(t: TestCase) -> void:
	var both := Mod77Config.from({"loss.breather": false, "loss.endure": false})
	var st := S.fresh()
	S.preset(st, true)
	S.begin(st, _on(), BOTH, "0", "battle", 2)
	S.settle(st, "0", true)
	var lk := S.begin(st, both, BOTH, "1", "elite", 4, 1)
	var r := S.settle(st, "1", true)
	t.eq([lk["booked"], lk["endure"], int(lk["layers_in"]), int(r["cut"]), String(r["by"]), int(r["lost"]), int(r["layers_out"])],
		[false, false, 0, 1, "tech", 3, 1], "both off: no breather, no layers carried or added, the tech cut stays")
	t.eq([int(S.begin(st, _on(), BOTH, "2", "battle")["layers_in"]), bool(S.fresh()["s3"])], [1, false], "both back on: the old layer; a new trip starts unbooked")
