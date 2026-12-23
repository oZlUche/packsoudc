## MOD-645 的对照例。底子是真实沙漏章节（大档）的形状：颈部三层都是只许直上的线段（列 1、5），
## 中轴那层挂着原配置的核心与钟房。另造的附加点放在中轴前一层（同是线段层，空格确定、不随铺点填充率变），
## 只换 extras，层、列、断边概率、类型规则都不动
class_name Mod645Cases
extends RefCounted

const SCALE := &"large"


## 真实章节配置的一份副本（按大档），原资源不改
static func real_config() -> HourglassMapConfig:
	var ch: ChapterDef = load("res://data/chapters/clockwork_hourglass.tres")
	var cfg := (ch.map_source.generator_config as HourglassMapConfig).duplicate(true) as HourglassMapConfig
	cfg.apply_scale(SCALE)
	return cfg


## 形状的一份深抄，extras 换成 [param extras]（null = 照抄）
static func copy_shape(s: LatticeShape, extras: Variant = null) -> LatticeShape:
	var out := LatticeShape.new()
	for p in s.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var v: Variant = s.get(p["name"])
		if v is Array or v is Dictionary:
			v = v.duplicate(true)
		out.set(p["name"], v)
	if extras != null:
		var xs: Array[Dictionary] = []
		for x in extras:
			xs.append((x as Dictionary).duplicate(true))
		out.extras = xs
	return out


## 全部对照例：{id, name, extras（原配置两点在前）, study: 参与交换的下标}
static func all(base: LatticeShape, cfg: HourglassMapConfig) -> Array:
	var real: Array = base.extras.duplicate(true)
	var r := cfg.axis_row() - 1
	var out: Array = []
	out.append({"id": "real", "name": "现配置（核心、钟房只连线段格）", "extras": real.duplicate(true), "study": [0, 1]})
	var add := func(id: String, name: String, xs: Array) -> void:
		var all_x: Array = real.duplicate(true)
		var study: Array = []
		for x in xs:
			var d: Dictionary = (x as Dictionary).duplicate(true)
			d["row"] = r
			study.append(all_x.size())
			all_x.append(d)
		out.append({"id": id, "name": name, "extras": all_x, "study": study})
	add.call("plain", "普通格对照（两点各连线段格）", [
		{"col": 2, "type": "event", "links": [1]}, {"col": 4, "type": "event", "links": [5]}])
	add.call("one_way", "单向声明（后者声明连前者）", [
		{"col": 2, "type": "event", "links": [1]}, {"col": 3, "type": "event", "links": [2]}])
	add.call("two_way", "双向声明（两点互相声明）", [
		{"col": 2, "type": "event", "links": [1, 3]}, {"col": 3, "type": "event", "links": [2]}])
	add.call("dup_link", "重复列（同一列写两次）", [
		{"col": 2, "type": "event", "links": [1, 1]}, {"col": 4, "type": "event", "links": [5, 5]}])
	add.call("dup_cell", "重复格（两点落同一格）", [
		{"col": 2, "type": "event", "links": [1], "event": String(HourglassMapConfig.CLOCK_ROOM_EVENT)},
		{"col": 2, "type": "event", "links": [3]}])
	add.call("self", "自指（连自己那一列）", [
		{"col": 2, "type": "event", "links": [1, 2]}, {"col": 3, "type": "event", "links": [3, 2]}])
	add.call("missing", "缺失列（空列、越界列）", [
		{"col": 2, "type": "event", "links": [1, 3]}, {"col": 4, "type": "event", "links": [5, 9]}])
	add.call("occupied", "占格（落在线段格上）", [
		{"col": 1, "type": "event", "links": [0, 2]}, {"col": 2, "type": "event", "links": [1]}])
	add.call("chain", "三点链（各连前一点）", [
		{"col": 2, "type": "event", "links": [1]}, {"col": 3, "type": "event", "links": [2]},
		{"col": 4, "type": "event", "links": [3, 5]}])
	return out


## 交换参与对照的点：两点对调，三点及以上整段倒序
static func swapped(extras: Array, study: Array) -> Array:
	var out: Array = extras.duplicate(true)
	var picks: Array = []
	for i in study:
		picks.append(extras[int(i)])
	picks.reverse()
	for k in study.size():
		out[int(study[k])] = (picks[k] as Dictionary).duplicate(true)
	return out
