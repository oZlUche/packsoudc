extends RefCounted

# Atlas positions correspond to the use of the item, independent of tier.
const TONES := ["302725","222c35","412b24","283328","2c3023","292438",
	"402d24","322e28","352a26","23323b","39252a","342b25","332936"]

static func category(def: ItemDef) -> int:
	var tags := def.tags
	var id := def.blessed_of if def.blessed_of != &"" else def.id
	if def.is_bag: return 8
	if &"weapon" in tags: return 0
	if &"shield" in tags or &"armor" in tags: return 1
	if &"ammo" in tags: return 2
	if &"ingredient" in tags or &"food" in tags: return 6
	if &"seed" in tags: return 4
	if &"remedy" in tags or &"reagent" in tags: return 3
	if &"clockwork" in tags or id == &"brass_gear": return 9
	if &"crystal" in tags or &"magic" in tags: return 5
	if def.is_signature() or def.is_ticket() or def.is_keepsake() or def.is_token() or def.is_commission(): return 10
	if id in [&"poxiao_token", &"beast_king_pact", &"beast_king_pact_spent", &"rally_horn", &"rally_horn_spent"]: return 10
	if &"trinket" in tags: return 12
	if &"valuable" in tags: return 11
	return 7
