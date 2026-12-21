extends SceneTree

const S := preload("res://tests/run/flow_support.gd")
const C := preload("res://tests/meta/test_canteen_355.gd")
const F := preload("res://tests/run/test_food_eat_458.gd")
const H := preload("res://tests/battle/test_effect_system.gd")
const U := StatMath.ONE
const HP := BattleStats.RES_HP
var first := ""
var count := 0


func check(ok: bool, label: String) -> void:
	if not ok and first.is_empty():
		first = label


func _initialize() -> void:
	var c := F.NodeScreens._content()
	for reverse in [false,true]:
		ItemInstance.reset_uid_counter()
		var flow := S.flow(c,"m648")
		S.pass_tutorials(flow)
		C._done(flow.meta.commissions,[&"greylamp_unsigned_letter",&"greylamp_check_scale",&"greylamp_check_medkits",&"greylamp_permit"])
		flow.meta.commissions.rep["greylamp"] = 25
		flow.sync_commissions()
		flow.report_commission(&"greylamp_canteen")
		for id in [&"mountain_yam",&"wild_berry"]:
			check(flow.meta.canteen.pot.try_add(C._inst(c.items,id,flow.meta.allocate_uid())),"pot")
		var r := flow.begin(c.chapter,F.NodeScreens._kit(c),7)
		flow.pick_spawn(r.map.entry_ids[0])
		var m := MealModule.of(r)
		var f := FoodModule.of(r)
		print("meal ",m.meal)
		check(m.satiety > 0,"meal")
		sample(r,"meal",Vector2(1,0))
		var ids := [&"wild_berry",&"honey_pomelo"]
		if reverse:
			ids.reverse()
		for id in ids:
			check(not f.eat(F._add(r,id)).is_empty(),"eat")
			if f.count() == 1:
				f.tick()
		print("fruit ",f.entries)
		if f.count()!=2:
			quit(1)
			return
		sample(r,"both",Vector2(2,5))
		sample(r,"cap",Vector2(2,5),1)
		for mask in [1,2,3,0]:
			var state := r.rng.to_dict().duplicate(true)
			r.set_module_enabled(FoodModule.ID,(mask & 1)==0)
			r.set_module_enabled(MealModule.ID,(mask & 2)==0)
			var status := [r.module_status(FoodModule.ID),r.module_status(MealModule.ID)]
			check(state == r.rng.to_dict() and status[0].enabled == ((mask & 1)==0) and status[1].enabled == ((mask & 2)==0),"switch")
			sample(r,"closed%d" % mask,[Vector2(2,5),Vector2(1,0),Vector2(1,5),Vector2.ZERO][mask])
		for id in [MealModule.ID,FoodModule.ID]:
			var service = r.modules.get(id)
			r.modules.erase(id)
			sample(r,"missing "+String(id),Vector2(1,5) if id == MealModule.ID else Vector2(1,0))
			r.modules[id] = service
		var old := f.entries.duplicate(true)
		# 构造临界倍率，区分合计后四舍五入和分份取整。
		var berry: Dictionary = f.entries[int(reverse)]
		berry.mult = 0.49
		var extra := berry.duplicate()
		f.entries.append(extra)
		sample(r,"fixture0.49+0.49",Vector2(1.98,5))
		extra.mult = 0.01
		sample(r,"fixture0.49+0.01",Vector2(1.5,5))
		f.entries.assign(old.duplicate(true))
		if reverse:
			while m.satiety > 0:
				m.step()
			sample(r,"hungry",Vector2(1,5))
		for step in 5:
			f.tick()
			var expected := Vector2.ZERO if reverse else Vector2(1,0)
			for e in old:
				if int(e.left) > step+1:
					expected += Vector2(1,0) if e.id=="wild_berry" else Vector2(0,5)
			sample(r,"tick%d" % (step+1),expected)
		S.cleanup("m648")
	print("samples=",count," first_difference=",first if first else "none")
	quit(int(not first.is_empty() or count != 33))


func sample(r: RunState, label: String, expected: Vector2, wound := 1000) -> void:
	var rng := r.rng.to_dict().duplicate(true)
	var f := FoodModule.of(r)
	var m := MealModule.of(r)
	var fruit := f.regen_hp() if f != null else Vector2.ZERO
	var meal := m.regen_hp() if m != null else Vector2.ZERO
	var parts := [meal]
	var separate := meal.round()
	if f != null and not f.paused:
		for e in f.entries:
			var v := f.fruit_regen_of(e)
			parts.append(v)
			separate += v.round()
	var layers := Vector2i(floori(expected.x+0.5),floori(expected.y+0.5))
	var preview := r.compile_player(true)
	var spec := r.compile_player()
	var axes := Vector2i(spec.axes.get(StatAxes.REGEN_HP,0),spec.axes.get(StatAxes.REGEN_HP_PCT,0))
	check((fruit+meal).is_equal_approx(expected),label+" raw")
	check(axes==layers and spec.axes==preview.axes and spec.axes==r.compile_player(true).axes,label+" layers")
	check(r.rng.to_dict()==rng,label+" rng")
	var ctx := H._battle(spec,H._spec(100,[]))
	ctx.emit(BattleEvent.BATTLE_START,-1,{})
	ctx.drain()
	var rt := ctx.sides[0]
	var pool := rt.resources
	var hp := pool.current(HP)
	var cap := pool.maximum(HP)
	pool.reset_regen_clock(0)
	var hit := DamagePacket.create(DamageTypes.PHYSICAL,wound*U,rt,1,0,DamagePacket.Route.ATTACK)
	hit.pure = true
	DamageResolver.resolve(ctx,hit)
	ctx.drain()
	var before := pool.current(HP)
	ctx.now = U
	rt.settle_regen(ctx.now)
	var after := pool.current(HP)
	var rate := layers.x*U+roundi(cap*layers.y/100.0)
	check(before==hp-wound*U and after==mini(cap,before+rate),label+" received")
	print(label," parts=",parts," sum=",fruit+meal," separate=",separate," axes=",axes," hp0=",hp," hurt0=",before," hp10000=",after," gain=",after-before," rate=",rate)
	count += 1
