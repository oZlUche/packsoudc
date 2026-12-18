# MOD-282 调用

```
var o := Mod282MapChoice.options(chapter.map_source)
# o = {mode: "random" / "preset", generator_id, scales: [照 MapSource.scale_options]}

var p := Mod282MapChoice.plan(chapter.map_source, run_seed, scale_id)   # scale_id 空 = 配置里现成的
if p["ok"]:
	run.map = p["graph"]
else:
	# p["code"]: no_source / no_generator / generate_failed / preset_missing / preset_invalid
	# p["error"]: 原入口的原文原因
```

方案字段：ok, code, error, mode, generator_id, preset_path, scale_requested, scale_used, scale_known（请求的规模认不认得）,
rings（环 / 层：图上 tier 最大值 + 1）, nodes, edges, seeds（generated / reroll / fixed）, topology（去掉内容种子的地形指纹）,
content（整张图指纹）, graph, run_seed。

每次在来源资源的浅副本上调 `MapSource.resolve`（只调一次）：章节资产和它的 `last_error` 都不动。
接线：`RunState.start` 与开局屏 `setup_screen` 的取图改调 `plan`（一线）；不做 MOD-93 的入口路线检查。
