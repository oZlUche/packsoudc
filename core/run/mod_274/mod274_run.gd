## MOD-274 宿主接点。存开关与定下的图（"mod274" = {cfg, book}）；守卫与增援标记仍在节点 content 里（原样）。
class_name Mod274Run
extends RefCounted

const KEY := "mod274"

const HOST_POINTS := [
	{"at": "core/run/difficulty_map.gd place_guard / bypassable / link_of / reinforce_of / element_of", "use": "只读照用：挑守卫那一步本身一行不改"},
	{"at": "core/run/run_state.gd 开局 DifficultyMap.place_guard(s.map, difficulty, s.pool, enemies, items, seed)", "use": "接线时换成 Mod274Guard.place（同样参数）；已定的图读回不再选人"},
	{"at": "核对失败 / 关掉", "use": "Mod274Guard.place 失败整组撤回；关掉后要清图用 Mod274Guard.strip（不留半组）"},
	{"at": "save / load", "use": "Mod274Run.save / restore（开关 + 定下的图）"},
]


static func save(g: Mod274Guard) -> Dictionary:
	return {KEY: {"cfg": g.cfg.to_dict(), "book": g.book.duplicate(true)}}


static func restore(d: Dictionary) -> Mod274Guard:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod274Guard.new(Mod274Config.from({}))
	var g := Mod274Guard.new(Mod274Config.from(m["cfg"]))
	var b: Variant = (m as Dictionary).get("book")
	if b is Dictionary:
		for k in b:
			var row: Variant = b[k]
			if row is Dictionary:
				var cores: Array = []
				for c in (row.get("cores", []) as Array if row.get("cores", []) is Array else []):
					cores.append(int(c))
				g.book[String(k)] = {"seed": int(row.get("seed", 0)), "guard": int(row.get("guard", -1)), "link": String(row.get("link", "")),
					"buff": String(row.get("buff", "")), "cores": cores}
	return g
