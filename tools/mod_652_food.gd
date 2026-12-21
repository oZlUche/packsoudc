extends SceneTree

const S := preload("res://tests/run/flow_support.gd")
const N := preload("res://tests/ui/test_node_screens.gd")
const F := preload("res://tests/run/test_food_eat_458.gd")
const Screen := preload("res://ui/game/altar_screen.gd")
var rows := []
var errors := []


func _initialize() -> void:
	go.call_deferred()


func check(ok: bool, why: String) -> void:
	if not ok:
		errors.append(why)


func go() -> void:
	var c := N._content()
	for lang in ["zh","en"]:
		for mode in ["one","five","mixed","cap","full","score","cancel","reject","marked","missing","paused","double","off","both"]:
			ItemInstance.reset_uid_counter()
			var game := S.flow(c,"m652")
			game.faith_defs = FaithDef.load_all()
			UiText.lang = lang
			sample(c,game,mode)
			game.run.dispose()
			S.cleanup("m652")
	print("rows=",rows.size()," hash=",JSON.stringify(rows).sha256_text()," errors=",errors.slice(0,5))
	quit(int(not errors.is_empty() or rows.size()!=28))


func sample(c: TestSupport.Content, game, mode: String) -> void:
	var flow: GameFlow = game
	var r := flow.begin(c.chapter,N._kit(c),11)
	flow.pick_spawn(r.map.entry_ids[0])
	S.follow(r,&"nature")
	r.faith_defs = r.faith_defs.duplicate()
	var god := r.active_faith().duplicate(true) as FaithDef
	r.faith_defs[&"nature"] = god
	var altar := AltarModule.of(r)
	var effect: AltarFoodVitalityPerk
	for p in god.perks:
		if p is AltarFoodVitalityPerk:
			effect = p
	check(effect != null and altar.perk(&"food_double") == null,"standard")
	if mode == "double":
		god.perks.append(FoodDoublePerk.new())
	if mode in ["off","both"]:
		god.perks.erase(effect)
	if mode == "both":
		r.modules.erase(LevelModule.ID)
	if not flow.step_to(2) or not flow.choose_event(3):
		errors.append("entry")
		return
	for i in 6:
		if flow.screen == GameFlow.Screen.ALTAR:
			break
		flow.resume()
	if flow.screen != GameFlow.Screen.ALTAR:
		errors.append("altar")
		return
	var screen := Screen.new()
	screen.flow = flow
	root.add_child(screen)
	screen.open(flow.last_payload)
	var n := r.current_node()
	var vit := r.vitality
	vit.current = vit.maximum if mode == "full" else (vit.maximum-1 if mode=="cap" else 1)
	if mode == "marked":
		n.content.altar_food_used = true
	if mode == "paused":
		altar.paused = true
	if mode == "missing":
		r.modules.erase(AltarModule.ID)
	var ids := [&"dried_fruit"]
	if mode in ["five","cap","double"]:
		ids.resize(5)
		ids.fill(&"dried_fruit")
	if mode in ["mixed","score"]:
		if mode == "score":
			ids.clear()
		for id in r.items.ids():
			var d := r.items.get_def(id)
			if d.tags.has(&"shield") and not d.tags.has(&"food") and god.offering_value(d)>0:
				ids.append(id)
				break
	if mode == "reject":
		ids = [&"shortsword"]
	var before := vit.current
	var old_mark := n.content.has("altar_food_used")
	var uids := []
	var food := 0
	var denied := mode in ["paused","missing","reject"]
	for id in ids:
		var item := F._add(r,id)
		uids.append(item.uid)
		if item.def.tags.has(&"food"):
			food += 1
		check(screen.put_on_table(item.uid) == (not denied),mode+" table")
	if mode == "cancel":
		check(screen.take_back(uids[0]),"cancel")
	var accepted := not denied and mode != "cancel"
	var earn := accepted and food>0 and not old_mark and mode not in ["off","both"]
	var expect := mini(vit.maximum-before,mini(3,food)*(2 if mode=="double" else 1)) if earn else 0
	var calls := []
	vit.changed.connect(func(_a,_b,_c,why):
		if why == &"altar":
			calls.append(effect.on_offered(r,[r.items.get_def(&"dried_fruit")],n)))
	seed(652)
	var rng := randi()
	seed(652)
	var result: Dictionary = screen.offer()
	var keep := []
	for uid in uids:
		keep.append(r.holder_of(uid)!=null)
	check(not keep.has(accepted) and result.count == (ids.size() if accepted else 0),mode+" items")
	check(vit.current-before==expect and n.content.has("altar_food_used")== (old_mark or earn),mode+" got")
	check(calls.size()==int(expect>0) and (calls.is_empty() or calls[0]==""),mode+" callback")
	check(randi()==rng,mode+" rng")
	check(not n.is_visited() and altar.used.has(n.id)==accepted,mode+" rest")
	var row := [UiText.lang,mode,ids,uids,keep,before,vit.current,old_mark,n.content.has("altar_food_used"),expect,result,calls]
	rows.append(row)
	if "--quiet-ledger" not in OS.get_cmdline_user_args():
		print(row)
	check(screen.offer().count==0,mode+" duplicate")
	if mode in ["one","full","score"]:
		vit.current = 1
		var defs := [r.items.get_def(&"dried_fruit")]
		check(effect.on_offered(r,defs,n).is_empty()==earn,"repeat")
		var other := MapNode.new()
		other.id=99
		other.type=&"rest"
		check(not effect.on_offered(r,defs,other).is_empty() and other.content.has("altar_food_used"),"next")
	screen.free()
