extends SceneTree

const S := preload("res://tests/run/flow_support.gd")
const C := preload("res://tests/meta/test_canteen_355.gd")
const N := preload("res://tests/ui/test_node_screens.gd")
var errors := []
var rows := []
var first := {}
var quiet := "--quiet-ledger" in OS.get_cmdline_user_args()


func check(ok: bool, reason: String) -> void:
	if not ok:
		errors.append(reason)


func _initialize() -> void:
	var c := N._content()
	for mode in ["open","settled","new","unload","cancel","missing"]:
		for start in [1,2]:
			for mask in 4:
				probe(c,mode,start,mask)
	print("first=",first," rows=",rows.size()," errors=",errors.slice(0,6))
	print("sha256=",JSON.stringify(rows).sha256_text())
	quit(int(not errors.is_empty() or first.is_empty()))


func probe(c: TestSupport.Content, mode: String, start: int, mask: int) -> void:
	ItemInstance.reset_uid_counter()
	var flow := S.flow(c,"m649")
	S.pass_tutorials(flow)
	C._done(flow.meta.commissions,[&"greylamp_unsigned_letter",&"greylamp_check_scale",&"greylamp_check_medkits",&"greylamp_permit"])
	flow.meta.commissions.rep["greylamp"] = 25
	flow.sync_commissions()
	flow.report_commission(&"greylamp_canteen")
	if mode != "missing":
		check(flow.meta.canteen.pot.try_add(C._inst(c.items,&"mountain_yam",flow.meta.allocate_uid())),"pot")
	var r := flow.begin(c.chapter,N._kit(c),11)
	flow.pick_spawn(r.map.entry_ids[0])
	check(r.travel.current_id == 3 and r.map.get_node(2).type == &"rest","seed")
	var m := MealModule.of(r)
	var meal_on := mode != "missing" and (mask & 1) == 0
	if mode != "missing":
		check(m.satiety == 11 and m.meal.flat.carry == 3,"meal")
		while m.satiety > start and not m.paused:
			m.step()
	m.paused = not meal_on
	if mode == "missing":
		r.modules.erase(MealModule.ID)
		check(MealModule.of(r) == null,"missing")
	# 仅布置临界重量。角色、物品定义都用私有实例，原标准规则不动。
	var ch := CharacterDef.new()
	ch.weight_capacity = 1
	r.set_character(ch)
	var def := c.items.get_def(&"shortsword").duplicate() as ItemDef
	def.weight = 3
	var cargo := ItemInstance.create(def)
	r.board = GridInventory.new(Vector2i(6,6),0,false)
	check(r.board.try_add(cargo,true),"cargo")
	r.encumbrance = EncumbranceRules.standard() if (mask & 2) == 0 and mode != "missing" else null
	r.refresh_encumbrance()
	check(r.carry_weight() == 3 and r.carry_capacity() == (4 if meal_on else 1),"boundary")
	var warns := []
	m.warned.connect(func(left): warns.append(left))
	# 独立副本只按实际完成进点计一次，取消不登记。
	var seen := {3:true}
	var sat := start if mode != "missing" else 0
	var grace := false
	var copy_warn := 0
	var path := [2,3,2,3,2,1]
	if mode == "new":
		path = [2,1]
	if mode == "cancel":
		r.travel.arrival_gate = func(_i,_first): return true
	var history := []
	seed(649)
	var expected_rng := randi()
	seed(649)
	for i in path.size():
		if mode == "unload" and i == 2:
			r.board.remove(cargo.uid)
			r.refresh_encumbrance()
		var id: int = path[i]
		var bill := MapNavigator.resolve_step(r.map,r.travel.current_id,id)
		if bill == null:
			print("bad path ",r.travel.history," ",id)
			errors.append("path")
			break
		var cost: int = ActionPreview.of(r,[id]).get("actions",-1)
		var before := r.travel.clock.total
		var cap := 4 if meal_on and (sat > 0 or grace) else 1
		var mult := 2 if r.encumbrance != null and cap == 1 and r.carry_weight() == 3 else 1
		var predicted := bill.action_cost * mult
		var row := [id,r.carry_weight(),m.satiety,m.carry_grace,r.carry_capacity(),sat,grace,cap,cost,predicted]
		check(r.step_to(id),"step")
		var paid := r.travel.clock.total - before
		check(cost == paid,"preview")
		if mode == "cancel" and i == 0:
			check(r.travel.cancel_arrival(),"cancel")
			r.travel.arrival_gate = Callable()
		elif not seen.has(id):
			seen[id] = true
			if meal_on:
				grace = sat == 1
				sat = maxi(0,sat - 1)
			if sat == 1 and meal_on:
				copy_warn = 1
		row.append_array([paid,m.satiety,m.carry_grace,r.carry_capacity(),sat,grace,warns.size(),r.travel.arrivals.duplicate()])
		var after := 4 if meal_on and (sat > 0 or grace) else 1
		row.append([r.travel.action_cost_mult,after,copy_warn])
		if mode == "open" and mask == 0 and i == (3 if start == 1 else 5):
			check(cost == 2 and predicted == 1,"expected divergence")
		if mode == "new":
			check(sat == m.satiety and grace == m.carry_grace and after == r.carry_capacity(),"fresh")
		history.append(row)
		if first.is_empty() and (sat != m.satiety or grace != m.carry_grace):
			first = {"mode":mode,"start":start,"mask":mask,"step":i+1,"row":row}
		if mode == "settled" and i == 0:
			check(r.events.choose(0) and r.map.get_node(2).is_visited(),"settled")
		elif id == 2 and mode != "settled" and not r.travel.is_holding() and not (mode == "cancel" and i == 0):
			check(r.events.choose(7) and not r.map.get_node(2).is_visited(),"open "+mode+str(i))
		if mode in ["settled","missing"] or not meal_on:
			check(sat == m.satiety and grace == m.carry_grace and predicted == paid,"control")
	check(warns.size() <= 1,"warn")
	check(randi() == expected_rng,"rng "+mode)
	rows.append([mode,start,mask,history])
	if not quiet:
		print(mode," ",start," mask=",mask," path=",r.travel.history," ",history)
	r.dispose()
	S.cleanup("m649")
