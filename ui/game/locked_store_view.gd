class_name LockedStoreView
extends RefCounted


static func labels(r: RunState) -> Dictionary:
	if r == null or r.locked_store.is_empty():
		return {}
	var s := r.locked_store
	var nodes: Array = s.sites
	var out := {}
	var item := Names.of(r.items.get_def(s.item))
	if s.opened:
		out[nodes[1]] = UiText.pick({"zh":"已开仓 · ","en":"Opened · "})+item
		return out
	if s.key_at < 0:
		out[nodes[0]] = UiText.pick({"zh":"仓门钥匙","en":"Store key"})
		out[nodes[1]] = UiText.pick({"zh":"锁门仓 · 无钥可绕行两步 · ","en":"Store · key or two-step detour · "})+item
		if s.revealed:
			out[nodes[2]] = UiText.pick({"zh":"① 绕行","en":"① Detour"})
			out[nodes[3]] = UiText.pick({"zh":"② 后门","en":"② Back door"})
	else:
		out[nodes[1]] = UiText.pick({"zh":"已持钥 · 到仓领取 ","en":"Key held · collect "})+item
	return out
