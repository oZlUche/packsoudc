## MOD-222：[RunHooks] 的按名称校验的独立接入层（不改公共登记表 [constant RunHooks.NAMES]，不写开关存档）。
## 原版 [method RunHooks.has] 把「没人接」「接的模块暂停了」「接的对象已经没了」一律当没人接、回默认值，调用方分不清，
## 也分不清回来的空值是默认值还是服务合法地给了空（比如腰带用成功回空串）。原版 [method RunHooks.register] 同名后来的直接顶掉先来的。
## 这里：
## - [method state]：`unknown_name` / `absent` / `stale`（登记着，但回调失效）/ `paused` / `ready`
## - [method call_hook]：只调原版那个带类型的方法一次（回默认值也是原版的默认值），并标明状态与是不是合法空值
## - [method bind] / [method unbind]：未知名拒；已有活的提供者拒（不顶替）；失效的可接替；只撤本次绑定，别人的不碰；
##   换了一局（另一张表）的旧凭据一律退回
class_name Mod222Port
extends RefCounted

var hooks: RunHooks
var _n := 0
var report: Array = []


static func of(p_hooks: RunHooks) -> Mod222Port:
	var p := Mod222Port.new()
	p.hooks = p_hooks
	return p


## 这一条现在什么状态
static func state(h: RunHooks, name: StringName) -> String:
	if not RunHooks.NAMES.has(name):
		return "unknown_name"
	if h == null or not h._fns.has(name):
		return "absent"
	var fn: Callable = h._fns[name]
	if not fn.is_valid():
		return "stale"
	return "ready" if h.has(name) else "paused"


static func _empty(v: Variant) -> bool:
	if v == null:
		return true
	match typeof(v):
		TYPE_BOOL:
			return v == false
		TYPE_INT, TYPE_FLOAT:
			return v == 0
		TYPE_STRING, TYPE_STRING_NAME:
			return String(v) == ""
		TYPE_ARRAY:
			return (v as Array).is_empty()
	return false


## 调一条：{state, value, by_default, legal_empty, why}。名字不认得或参数个数不对就不调
func call_hook(name: StringName, args: Array = [], cfg: Variant = null) -> Dictionary:
	var st := state(hooks, name)
	var out := {"state": st, "value": null, "by_default": true, "legal_empty": false, "why": ""}
	if st == "unknown_name":
		out["why"] = "unknown_name"
		return _log(out, name, cfg)
	if hooks.get_method_argument_count(name) != args.size():
		out["why"] = "bad_args"
		return _log(out, name, cfg)
	out["value"] = hooks.callv(name, args)     # 原版那个带类型的方法：没接 / 暂停 / 失效都回它自己的默认值
	out["by_default"] = st != "ready"
	out["legal_empty"] = st == "ready" and _empty(out["value"])
	return _log(out, name, cfg)


func _log(out: Dictionary, name: StringName, cfg: Variant) -> Dictionary:
	if bool(Mod222Keys.resolve(cfg)["on"]):
		report.append({"name": String(name), "state": out["state"], "by_default": out["by_default"]})
	return out


## 接一条：{ok, why, token}
func bind(name: StringName, fn: Callable) -> Dictionary:
	if not RunHooks.NAMES.has(name):
		return {"ok": false, "why": "unknown_name", "token": {}}
	if not fn.is_valid():
		return {"ok": false, "why": "invalid_fn", "token": {}}
	var st := state(hooks, name)
	if st == "ready" or st == "paused":
		var cur: Callable = hooks._fns[name]
		return {"ok": cur == fn, "why": "same" if cur == fn else "taken", "token": {}}
	hooks.register(name, fn)
	_n += 1
	return {"ok": true, "why": "replaced_stale" if st == "stale" else "bound",
		"token": {"hooks": hooks.get_instance_id(), "name": name, "fn": fn, "n": _n}}


## 只撤本次绑定：{ok, why}
func unbind(token: Dictionary) -> Dictionary:
	if token.is_empty():
		return {"ok": false, "why": "no_token"}
	if int(token.get("hooks", 0)) != hooks.get_instance_id():
		return {"ok": false, "why": "other_hooks"}
	var name: StringName = token["name"]
	if not hooks._fns.has(name) or (hooks._fns[name] as Callable) != (token["fn"] as Callable):
		return {"ok": false, "why": "not_ours"}
	hooks.register(name, Callable())     # 原版：给失效回调 = 撤这一条
	return {"ok": true, "why": "unbound"}
