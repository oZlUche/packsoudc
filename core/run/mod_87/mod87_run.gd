## MOD-87：演练 + 卸货开关（MOD-78）+ 样例背包实例与实例绑定（"mod87" 一键）一起存读。
## 旧档没有 "mod87"：按携带新建背包（新 uid），没有实例绑定 = 没选；不拿 MOD-78 的货键绑定去猜配。
class_name Mod87Run
extends RefCounted

const KEY := "mod87"

const HOST_POINTS := [
	{"at": "the bag view (instance uid and cells of a good)", "use": "Mod87Bag.query(p, key)"},
	{"at": "moving, dropping, picking a good in the bag", "use": "Mod87Bag.move / drop / pick"},
	{"at": "pre-fight pick of the instance to unload (03S4)", "use": "Mod87Unload.choose(p, cfg, bag, st, uid)"},
	{"at": "a fight's start (frozen) and the fight", "use": "Mod87Unload.start / fight(p, cfg, bag, st, ...)"},
	{"at": "save / restore", "use": "Mod87Run.save(p, cfg, bag, st) / Mod87Run.restore(d)"},
]


static func save(p: P07BrutusLoadPractice, cfg: Mod78Config, bag: Mod87Bag, st: Dictionary) -> Dictionary:
	var d := Mod78Run.save(p, cfg, Mod78Unload.new_state())
	d[KEY] = {"bag": bag.to_dict(), "bind": (st.get("bind", {}) as Dictionary).duplicate(true)}
	return d


## [practice, config, bag, state]
static func restore(d: Dictionary) -> Array:
	var three := Mod78Run.restore(d)
	var p: P07BrutusLoadPractice = three[0]
	var raw: Variant = d.get(KEY, null)
	var st := Mod87Unload.new_state()
	var bag: Mod87Bag
	if raw is Dictionary and (raw as Dictionary).get("bag") is Dictionary:
		bag = Mod87Bag.from_dict((raw as Dictionary)["bag"])
		var b: Variant = (raw as Dictionary).get("bind", {})
		if b is Dictionary and not (b as Dictionary).is_empty():
			st["bind"] = {"trip": String(b["trip"]), "chapter": int(b["chapter"]), "uid": int(b["uid"]), "key": String(b["key"]), "id": String(b["id"])}
	else:
		bag = Mod87Bag.open(p)
	return [p, three[1], bag, st]


static func round_trip(p: P07BrutusLoadPractice, cfg: Mod78Config, bag: Mod87Bag, st: Dictionary) -> Array:
	return restore(JSON.parse_string(JSON.stringify(save(p, cfg, bag, st))))
