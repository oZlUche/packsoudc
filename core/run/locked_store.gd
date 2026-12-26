class_name LockedStore
extends RefCounted

## 一次选址只占用普通商队的位置。路线按普通边逐段报价，保留实际走法供复核。
const MARK := "q39_store_receipt"
const SOURCE := "locked_store"


static func offer(r: RunState) -> Dictionary:
	if not MagusLamp.is_chapter(r) or not r.library.is_empty() or not r.race.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("locked-store:%d" % r.run_seed)
	if rng.randi_range(0,99) >= 25:
		return {}
	var sites := []
	var exits := []
	var door := -1
	var guards := GuardianRack._guard_ids(r)
	for id in r.map.node_ids():
		var n := r.map.get_node(id)
		if n.content.has("eve") or n.content.has(MARK):
			return {}
		if n.type == &"extract" and NodeEvents.effective_type(n) == n.type and PaidExtracts.fee_of(n) == 0:
			exits.append(id)
		if n.content.has("caravan_until"):
			if door >= 0 or not CaravanStop.ordinary(n):
				return {}
			door = id
		if id in r.map.entry_ids or id in r.map.goal_ids or id in guards or n.is_visited():
			continue
		if id in [r.magus_lamp_node,r.guardian_rack_node,r.clock_vent_node,r.hourglass_station_node]:
			continue
		if n.type in [&"rest",&"search"] and InvertedLibrary._ordinary(n):
			sites.append(id)
	if door not in sites or sites.size()<4 or exits.is_empty():
		return {}
	var pool := InvertedLibrary._materials(r)
	if pool.is_empty():
		return {}
	var start := r.travel.current_id
	var offset := rng.randi_range(0,sites.size()-1)
	for via in MapNavigator.available_moves(r.map,door):
		if via not in sites or not _edge(r,door,via):
			continue
		for back in MapNavigator.available_moves(r.map,via):
			if back == door or back not in sites or not _edge(r,via,back):
				continue
			for i in sites.size():
				var key: int = sites[(i+offset)%sites.size()]
				if key in [door,via,back]:
					continue
				var direct := _path(r,start,[key],[door,via,back])
				var leg := _path(r,key,[door],[via,back])
				var bypass := _path(r,start,[door],[key,via,back])
				if direct.is_empty() or leg.is_empty() or bypass.is_empty():
					continue
				direct.append_array(leg.slice(1))
				bypass.append_array([via,back])
				var skip := _escape(r,[start],exits,[door,key,via,back])
				var front := _escape(r,direct,exits,[])
				var rear := _escape(r,bypass,exits,[])
				if skip.is_empty() or front.is_empty() or rear.is_empty():
					continue
				var s := {"sites":[key,door,via,back],"item":pool[rng.randi_range(0,pool.size()-1)],
					"paths":[front,rear,skip],"key_id":_identity(r,key,door),"key_at":-1,"stage":0,
					"arrival":-1,"step":-1,"revealed":false,"opened":false,"method":"","uid":-1,"phase":"closed"}
				r.map.get_node(door).content.erase("caravan_until")
				_stamp(r,s)
				return s
	return {}


static func _edge(r: RunState, a: int, b: int) -> bool:
	var move := MapNavigator.resolve_step(r.map,a,b)
	return move != null and move.kind == MoveIntent.STEP and move.action_cost >= 0


static func _path(r: RunState, start: int, goals: Array, blocked: Array) -> Array:
	var queue := [[start]]
	var seen := {start:true}
	while not queue.is_empty():
		var path: Array = queue.pop_front()
		var a: int = path.back()
		if a in goals:
			return path
		for b in MapNavigator.available_moves(r.map,a):
			if seen.has(b) or b in blocked or not _edge(r,a,b):
				continue
			if b not in goals and r.map.get_node(b).type in [&"core",&"extract",&"elite"]:
				continue
			seen[b] = true
			queue.append(path+[b])
	return []


static func _escape(r: RunState, prefix: Array, exits: Array, blocked: Array) -> Array:
	var cd := CountdownModule.of(r)
	for id in exits:
		var leg := _path(r,prefix.back(),[id],blocked)
		if leg.is_empty():
			continue
		var path := prefix+leg.slice(1)
		var at := r.travel.clock.total
		var paid := r.travel.paid_steps
		var places := r.travel.new_places
		var cuts := 0
		var stars := 0
		var backs := 0
		var signs := {}
		var seen := {}
		for i in range(1,path.size()):
			var bill := r.travel.quote(MapNavigator.resolve_step(r.map,path[i-1],path[i]),paid,places,seen,at,cuts,stars,i-1,backs,signs)
			backs = int(bill.backs)
			if bill.get("sign", false):
				signs[path[i-1]] = true
			stars = int(bill.stars)
			cuts += int(bill.cut)
			at += int(bill.actions)
			# 为首次到访的普通遭遇预留一行动，不从玩家实际余额扣除。
			if i < path.size()-1 and path.find(path[i]) == i:
				at += 1
			paid = bill.paid
			places = bill.new_places
			seen[path[i]] = true
		if cd != null and cd.has_countdown() and cd.spent_at(at) >= cd.limit()-maxi(0,PaidExtracts.closes_at(r.map.get_node(id))):
			continue
		return path
	return []


static func _identity(r: RunState, key: int, door: int) -> String:
	return "%s/%s/%d/%d/%d" % [r.run_id,r.chapter.id,r.run_seed,key,door]


## 在仓门另记独立凭据。读档不从单个 opened 字段推断权利。
static func _stamp(r: RunState, s: Dictionary) -> void:
	r.map.get_node(s.sites[1]).content[MARK] = s.duplicate(true)


static func cancel(r: RunState, s: Dictionary) -> void:
	if s.is_empty() or s.opened:
		return
	s.stage = 0
	s.arrival = -1
	s.step = -1
	_stamp(r,s)


static func departing(r: RunState, s: Dictionary, dest: int, passing: bool) -> void:
	if s.is_empty() or s.opened:
		return
	var a := r.travel.current_id
	if passing or not _edge(r,a,dest):
		cancel(r,s)
		return
	if s.stage == 0 or a != s.sites[s.stage] or dest != s.sites[s.stage+1]:
		cancel(r,s)
	s.step = dest
	s.arrival = -1
	_stamp(r,s)


static func arrived(r: RunState, s: Dictionary, intent: MoveIntent) -> void:
	if s.is_empty() or s.opened:
		return
	if intent.kind != MoveIntent.STEP or s.step != intent.to_id or not intent.passes_through.is_empty():
		cancel(r,s)
		return
	s.arrival = intent.to_id
	s.step = -1
	_stamp(r,s)


static func settle(r: RunState, s: Dictionary) -> bool:
	if s.is_empty() or s.opened or r.phase != RunState.Phase.ON_MAP or r.has_held_after_hunter():
		return false
	var ev := r.events
	if ev.current_search != null or ev.current_shop != null or r.pending_loot != null or not ev.pending.is_empty() or not ev.pending_battle.is_empty() or not ev.pending_ransom.is_empty():
		return false
	var here := r.travel.current_id
	if s.arrival != here or not r.current_node().is_visited():
		return false
	var sites: Array = s.sites
	if here == sites[0] and s.key_at < 0:
		s.key_at = r.travel.history.size()-1
	elif here == sites[1]:
		if s.key_at >= 0:
			return _open(r,s,"key")
		s.revealed = true
		s.stage = 1
	elif here == sites[2] and s.stage == 1:
		s.stage = 2
	elif here == sites[3] and s.stage == 2:
		return _open(r,s,"back")
	s.arrival = -1
	_stamp(r,s)
	return false


static func _issued(r: RunState) -> Array:
	var ids := []
	for id in r.item_sources:
		var row: Variant = r.item_sources[id]
		if row is Dictionary and (row.get("source")==SOURCE or row.has(MARK)):
			ids.append(String(id))
	return ids


static func _open(r: RunState, s: Dictionary, method: String) -> bool:
	if s.opened or not _issued(r).is_empty() or not valid(r,s):
		return false
	var def := r.items.get_def(s.item)
	if def == null:
		return false
	var item := ItemInstance.create(def)
	var box := GridInventory.new(Vector2i(6,4),item.uid,false)
	if r.item_sources.has(str(item.uid)) or r.holder_of(item.uid)!=null or not box.try_add(item,true):
		return false
	s.opened = true
	s.uid = item.uid
	s.phase = "pending"
	s.method = method
	s.arrival = -1
	s.stage = 0
	r.record_source(item,SOURCE)
	r.item_sources[str(item.uid)][MARK] = s.key_id
	_stamp(r,s)
	r._offer_loot(box,false)
	return true


## 领取、放弃与消耗均为终态。留在原箱的件才可恢复为待拾。
static func snapshot(r: RunState, s: Dictionary) -> Dictionary:
	if s.is_empty():
		return {}
	if s.phase == "pending" and (r.pending_loot == null or not r.pending_loot.has_item(s.uid)):
		s.phase = "closed_out"
		_stamp(r,s)
	return s.duplicate(true)


static func read(r: RunState, d: Dictionary) -> Dictionary:
	var raw: Variant = MapGraph.normalize(d.get("locked_store"))
	if not raw is Dictionary or not valid(r,raw):
		return {}
	var s: Dictionary = raw.duplicate(true)
	for field in ["arrival","step","key_at","stage","uid"]:
		s[field] = int(s[field])
	for i in 4:
		s.sites[i] = int(s.sites[i])
	if s.opened:
		var count := 0
		for name in ["pending_loot","board","storage"]:
			var container: Variant = d.get(name)
			if container is Dictionary:
				for item in container.get("items",[]):
					if item is Dictionary and item.get("uid") == s.uid:
						count += 1
						if item.get("def") != s.item or (name=="pending_loot") != (s.phase=="pending"):
							return {}
		if count>1 or (s.phase=="pending" and count!=1):
			return {}
	return s


static func valid(r: RunState, s: Dictionary) -> bool:
	if not MagusLamp.is_chapter(r) or r.travel == null or r.map == null:
		return false
	if not s.get("sites") is Array or s.sites.size()!=4 or not s.get("paths") is Array or s.paths.size()!=3:
		return false
	var seen := {}
	for site in s.sites:
		if typeof(site) not in [TYPE_INT,TYPE_FLOAT] or site!=int(site) or not r.map.has_node(int(site)) or seen.has(int(site)):
			return false
		seen[int(site)] = true
	var door := int(s.sites[1])
	if r.travel.history.is_empty() or not _edge(r,door,s.sites[2]) or not _edge(r,s.sites[2],s.sites[3]):
		return false
	for path in s.paths:
		if not path is Array or path.is_empty() or not path[0] is int or path[0]!=r.travel.history.front():
			return false
		for i in range(1,path.size()):
			if not path[i] is int or not r.map.has_node(path[i]) or not _edge(r,path[i-1],path[i]):
				return false
	if r.map.get_node(door).content.get(MARK)!=s or s.get("key_id")!=_identity(r,s.sites[0],door):
		return false
	if not s.get("item") is String or s.item not in InvertedLibrary._materials(r):
		return false
	for field in ["arrival","step","key_at","stage","uid"]:
		if typeof(s.get(field)) not in [TYPE_INT,TYPE_FLOAT] or s[field]!=int(s[field]):
			return false
	if not s.get("opened") is bool or not s.get("revealed") is bool or not s.get("method") is String or not s.get("phase") is String:
		return false
	var h := r.travel.history
	if h.is_empty() or h.back()!=r.travel.current_id or s.stage<0 or s.stage>2:
		return false
	if s.key_at < -1 or s.key_at>=h.size() or (s.key_at>=0 and h[int(s.key_at)]!=s.sites[0]):
		return false
	if s.step!=-1 and (s.step!=h.back() or not r.travel.is_holding() or s.arrival!=-1):
		return false
	if s.step!=-1:
		var move := r.travel.held.get("intent") as MoveIntent
		if move==null or move.kind!=MoveIntent.STEP or move.to_id!=s.step or h.size()<2 or move.from_id!=h[-2]:
			return false
	if s.arrival!=-1 and (s.arrival!=h.back() or r.travel.is_holding()):
		return false
	if s.stage>0:
		var end := h.size()-1-int(s.step!=-1 or s.arrival!=-1)
		if not s.revealed or end<s.stage-1 or h[end]!=s.sites[int(s.stage)] or (s.stage==2 and h[end-1]!=door):
			return false
	var issued := _issued(r)
	if not s.opened:
		return issued.is_empty() and s.phase=="closed" and s.method=="" and s.uid==-1
	if s.uid<=0 or issued!=[str(int(s.uid))] or s.phase not in ["pending","closed_out"]:
		return false
	if s.method not in ["key","back"] or (s.method=="key")!=(s.key_at>=0):
		return false
	var row: Dictionary = r.item_sources[issued[0]]
	if row.get(MARK)!=s.key_id or row.get("def")!=s.item or row.get("source")!=SOURCE:
		return false
	var owners := 0
	var physical := r._owned_now()
	var stored := r.modules.get(NodeStorageModule.ID) as NodeStorageModule
	if stored != null:
		for contents in stored.nodes.values():
			physical.append_array(contents)
	for inst in physical:
		if inst.uid==s.uid:
			if inst.def==null or String(inst.def.id)!=s.item:
				return false
			owners += 1
	var pending := r.pending_loot!=null and r.pending_loot.has_item(int(s.uid))
	if s.phase=="pending":
		return pending and r.pending_loot.id==s.uid and owners==0 and r.pending_loot.item_count()==1 and String(r.pending_loot.get_item(int(s.uid)).def.id)==s.item
	return not pending and owners<=1
