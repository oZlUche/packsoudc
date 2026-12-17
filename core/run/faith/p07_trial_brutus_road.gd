## P07-T15: the constructed roads of the trial "get there light, carry enough" (practice only; never a real map).
##
## A [P07BrutusLoadPractice] on a sample road instead of the L2-10 sample map: the move bill, the 03P2 count, store
## and cash, the 03S2 fee and the opening shield are the L2-10 ones, unchanged ([P07BrutusLoad]). Only three things
## come from the sample: the map (a straight road start → A → B → C → D, D the end), the weight Brutus carries on his
## body (a fixed number, no items) and the goods lying at C and D (a named weight each, no item is made). The goods
## and the free places are labelled samples: they do not change a real run's pickups, capacity or hard cap.
class_name P07TrialBrutusRoad
extends P07BrutusLoadPractice

const START := 0
const END := 4
const CHAPTER := 1

## Samples: [constant SAMPLES][key] = {body, gold, cards, goods {node: [[key, weight]]}, types {node: type},
## origins {node: origin}, roads [[a, b, base, kind]], limit}. Missing fields take [constant BASE]'s.
const BASE := {
	"body": 31, "gold": 0, "cards": ["03P1", "03P2"], "limit": 3,
	"goods": {3: [["c_crate", 21]], 4: [["d_crate", 21]]},
	"types": {0: "spawn", 1: "search", 2: "search", 3: "search", 4: "event"},
	"origins": {0: "start", 1: "pool", 2: "pool", 3: "pool", 4: "special"},
	"roads": [[0, 1, 1, ""], [1, 2, 1, ""], [2, 3, 1, ""], [3, 4, 1, ""]],
}
const S_ROAD := "road"          # A1: goods of 21 at C and D
const S_D20 := "d20"            # the D goods weigh 20 (51 of 64 shows 80% but is below)
const S_D22 := "d22"            # the D goods weigh 22
const S_SHORT := "short"        # B is a shop: only two normal first arrivals
const S_HALF := "half"          # 32 on the body: exactly half load, nothing counts
const S_PORTAL := "portal"      # A → B is a portal road: B is reached, not walked to
const S_FREE := "free"          # C → D costs 0: a stored cut stays
const S_DASH := "dash"          # 03S2 held, 3 gold, C → D a constructed long road of base 2
const S_DASH1 := "dash1"        # the same, C → D base 1: nothing to gain
const S_POOR := "poor"          # the same as dash with 2 gold
const SAMPLES := {
	S_ROAD: {},
	S_D20: {"goods": {3: [["c_crate", 21]], 4: [["d_crate", 20]]}},
	S_D22: {"goods": {3: [["c_crate", 21]], 4: [["d_crate", 22]]}},
	S_SHORT: {"types": {0: "spawn", 1: "search", 2: "shop", 3: "search", 4: "event"},
		"origins": {0: "start", 1: "pool", 2: "special", 3: "pool", 4: "special"}},
	S_HALF: {"body": 32},
	S_PORTAL: {"roads": [[0, 1, 1, ""], [1, 2, 1, "portal"], [2, 3, 1, ""], [3, 4, 1, ""]]},
	S_FREE: {"roads": [[0, 1, 1, ""], [1, 2, 1, ""], [2, 3, 1, ""], [3, 4, 0, ""]]},
	S_DASH: {"cards": ["03P1", "03P2", "03S2"], "gold": 3, "limit": 4,
		"roads": [[0, 1, 1, ""], [1, 2, 1, ""], [2, 3, 1, ""], [3, 4, 2, ""]]},
	S_DASH1: {"cards": ["03P1", "03P2", "03S2"], "gold": 3},
	S_POOR: {"cards": ["03P1", "03P2", "03S2"], "gold": 2, "limit": 4,
		"roads": [[0, 1, 1, ""], [1, 2, 1, ""], [2, 3, 1, ""], [3, 4, 2, ""]]},
}
const SAMPLE_KEYS: Array[String] = [S_ROAD, S_D20, S_D22, S_SHORT, S_HALF, S_PORTAL, S_FREE, S_DASH, S_DASH1, S_POOR]
const A1_KEYS: Array[String] = [S_ROAD, S_D20, S_D22]

var sample := S_ROAD
var spec: Dictionary = {}


static func spec_of(key: String) -> Dictionary:
	var out := BASE.duplicate(true)
	out.merge((SAMPLES.get(key, {}) as Dictionary).duplicate(true), true)
	return out


static func graph_for(s: Dictionary) -> MapGraph:
	var g := MapGraph.new()
	var types: Dictionary = s["types"]
	for id in [0, 1, 2, 3, 4]:
		var n := MapNode.new()
		n.id = id
		n.type = StringName(String(types[id]))
		n.tier = 1
		n.content_seed = 730_000 + id
		n.layout = {"col": id, "row": 0}
		g.add_node(n)
	for e in s["roads"]:
		g.connect_nodes(int(e[0]), int(e[1]), StringName(String(e[3])), int(e[2]))
	return g


## A fresh road of [param key] ([constant S_ROAD] when unknown)
static func make(key: String) -> P07TrialBrutusRoad:
	var p := P07TrialBrutusRoad.new()
	p.sample = key if SAMPLES.has(key) else S_ROAD
	p.spec = spec_of(p.sample)
	p.cap_key = P07BrutusLoadMaps.CAP_BRUTUS
	p.faithless = true
	var g := graph_for(p.spec)
	var trv := MapTravel.new(g, ActionClock.new())
	trv.start_at(START)
	p.world = {"graph": g, "travel": trv, "origins": (p.spec["origins"] as Dictionary).duplicate()}
	p.record = new_record(int(p.spec["gold"]), [])
	var grounds := {}
	for node in p.spec["goods"]:
		var keys: Array = []
		for gd in p.spec["goods"][node]:
			keys.append(String(gd[0]))
		grounds[str(int(node))] = keys
	p.record["grounds"] = grounds
	for c in p.spec["cards"]:
		P07BrutusLoadCards.take(p.picks, String(c), true)
	p._log({"act": "open", "cap": p.cap(), "weight": p.weight(), "held": p.held()})
	return p


func origin_of(id: int) -> String:
	return String((world["origins"] as Dictionary).get(id, "special"))


## The weight a good of the sample weighs (0 when unknown)
func good_weight(key: String) -> int:
	for node in spec["goods"]:
		for gd in spec["goods"][node]:
			if String(gd[0]) == key:
				return int(gd[1])
	return 0


## Where a good lies at the start (-1 when unknown)
func good_home(key: String) -> int:
	for node in spec["goods"]:
		for gd in spec["goods"][node]:
			if String(gd[0]) == key:
				return int(node)
	return -1


func body() -> int:
	return int(spec["body"])


func limit() -> int:
	return int(spec["limit"])


## The raw weight: the body plus the goods carried (never a shown percentage)
func weight() -> int:
	var sum := body()
	for k in carried():
		sum += good_weight(String(k))
	return sum


## Brutus's real capacity (data/characters/brutus.tres, no tech)
func cap() -> int:
	return P07BrutusLoadMaps.brutus_cap()
