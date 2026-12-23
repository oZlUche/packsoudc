| 来源 | 附魔 | 次数 | 碎件 | 第一遍 def/rot/状态键 | 第一遍报告 | 第二遍变化 | 原路径 vs 副本 |
|---|---|---|---|---|---|---|---|
| exact | none | missing | yes | ice_crystal/1/- | - | - | 一致 |
| exact | none | missing | no | ice_crystal/1/- | - | - | 一致 |
| exact | none | 0 | yes | crystal_shards/0/- | replace | - | 一致 |
| exact | none | 0 | no | ice_crystal/1/charges | - | - | 一致 |
| exact | none | 3 | yes | ice_crystal/1/charges | - | - | 一致 |
| exact | none | 3 | no | ice_crystal/1/charges | - | - | 一致 |
| exact | ok | missing | yes | ice_crystal/1/enchant | - | - | 一致 |
| exact | ok | missing | no | ice_crystal/1/enchant | - | - | 一致 |
| exact | ok | 0 | yes | crystal_shards/0/- | replace | - | 一致 |
| exact | ok | 0 | no | ice_crystal/1/charges,enchant | - | - | 一致 |
| exact | ok | 3 | yes | ice_crystal/1/charges,enchant | - | - | 一致 |
| exact | ok | 3 | no | ice_crystal/1/charges,enchant | - | - | 一致 |
| exact | bad | missing | yes | ice_crystal/1/- | unenchant | - | 一致 |
| exact | bad | missing | no | ice_crystal/1/- | unenchant | - | 一致 |
| exact | bad | 0 | yes | crystal_shards/0/- | unenchant,replace | - | 一致 |
| exact | bad | 0 | no | ice_crystal/1/charges | unenchant | - | 一致 |
| exact | bad | 3 | yes | ice_crystal/1/charges | unenchant | - | 一致 |
| exact | bad | 3 | no | ice_crystal/1/charges | unenchant | - | 一致 |
| alias | none | missing | yes | ice_crystal/1/- | - | - | 【注入】round 1 def:  vs ice |
| alias | none | missing | no | ice_crystal/1/- | - | - | 【注入】round 1 def:  vs ice |
| alias | none | 0 | yes | ice_crystal/1/charges | - | def ice_crystal→crystal_shards; rot 1→0; state { "charges": 0 }→{  }; report [["replace", "ice_crystal", "crystal_shards"]] | 【注入】round 1 def:  vs ice |
| alias | none | 0 | no | ice_crystal/1/charges | - | - | 【注入】round 1 def:  vs ice |
| alias | none | 3 | yes | ice_crystal/1/charges | - | - | 【注入】round 1 def:  vs ice |
| alias | none | 3 | no | ice_crystal/1/charges | - | - | 【注入】round 1 def:  vs ice |
| alias | ok | missing | yes | ice_crystal/1/enchant | - | - | 【注入】round 1 def:  vs ice |
| alias | ok | missing | no | ice_crystal/1/enchant | - | - | 【注入】round 1 def:  vs ice |
| alias | ok | 0 | yes | ice_crystal/1/charges,enchant | - | def ice_crystal→crystal_shards; rot 1→0; state { "enchant": { "trigger": "metal", "effect": "bone", "magnitude": 1 }, "charges": 0 }→{  }; report [["replace", "ice_crystal", "crystal_shards"]] | 【注入】round 1 def:  vs ice |
| alias | ok | 0 | no | ice_crystal/1/charges,enchant | - | - | 【注入】round 1 def:  vs ice |
| alias | ok | 3 | yes | ice_crystal/1/charges,enchant | - | - | 【注入】round 1 def:  vs ice |
| alias | ok | 3 | no | ice_crystal/1/charges,enchant | - | - | 【注入】round 1 def:  vs ice |
| alias | bad | missing | yes | ice_crystal/1/- | unenchant | - | 【注入】round 1 def:  vs ice |
| alias | bad | missing | no | ice_crystal/1/- | unenchant | - | 【注入】round 1 def:  vs ice |
| alias | bad | 0 | yes | ice_crystal/1/charges | unenchant | def ice_crystal→crystal_shards; rot 1→0; state { "charges": 0 }→{  }; report [["replace", "ice_crystal", "crystal_shards"]] | 【注入】round 1 def:  vs ice |
| alias | bad | 0 | no | ice_crystal/1/charges | unenchant | - | 【注入】round 1 def:  vs ice |
| alias | bad | 3 | yes | ice_crystal/1/charges | unenchant | - | 【注入】round 1 def:  vs ice |
| alias | bad | 3 | no | ice_crystal/1/charges | unenchant | - | 【注入】round 1 def:  vs ice |
| retired | none | missing | yes | ice_crystal/1/- | replace | - | 一致 |
| retired | none | missing | no | ice_crystal/1/- | replace | - | 一致 |
| retired | none | 0 | yes | ice_crystal/1/charges | replace | def ice_crystal→crystal_shards; rot 1→0; state { "charges": 0 }→{  }; report [["replace", "ice_crystal", "crystal_shards"]] | 一致 |
| retired | none | 0 | no | ice_crystal/1/charges | replace | - | 一致 |
| retired | none | 3 | yes | ice_crystal/1/charges | replace | - | 一致 |
| retired | none | 3 | no | ice_crystal/1/charges | replace | - | 一致 |
| retired | ok | missing | yes | ice_crystal/1/enchant | replace | - | 一致 |
| retired | ok | missing | no | ice_crystal/1/enchant | replace | - | 一致 |
| retired | ok | 0 | yes | ice_crystal/1/charges,enchant | replace | def ice_crystal→crystal_shards; rot 1→0; state { "enchant": { "trigger": "metal", "effect": "bone", "magnitude": 1 }, "charges": 0 }→{  }; report [["replace", "ice_crystal", "crystal_shards"]] | 一致 |
| retired | ok | 0 | no | ice_crystal/1/charges,enchant | replace | - | 一致 |
| retired | ok | 3 | yes | ice_crystal/1/charges,enchant | replace | - | 一致 |
| retired | ok | 3 | no | ice_crystal/1/charges,enchant | replace | - | 一致 |
| retired | bad | missing | yes | ice_crystal/1/enchant | replace | state { "enchant": { "trigger": "gone", "effect": "bone" } }→{  }; report [["unenchant", "ice_crystal", "时机表里没有「gone」"]] | 一致 |
| retired | bad | missing | no | ice_crystal/1/enchant | replace | state { "enchant": { "trigger": "gone", "effect": "bone" } }→{  }; report [["unenchant", "ice_crystal", "时机表里没有「gone」"]] | 一致 |
| retired | bad | 0 | yes | ice_crystal/1/charges,enchant | replace | def ice_crystal→crystal_shards; rot 1→0; state { "enchant": { "trigger": "gone", "effect": "bone" }, "charges": 0 }→{  }; report [["unenchant", "ice_crystal", "时机表里没有「gone」"], ["replace", "ice_crystal", "crystal_shards"]] | 一致 |
| retired | bad | 0 | no | ice_crystal/1/charges,enchant | replace | state { "enchant": { "trigger": "gone", "effect": "bone" }, "charges": 0 }→{ "charges": 0 }; report [["unenchant", "ice_crystal", "时机表里没有「gone」"]] | 一致 |
| retired | bad | 3 | yes | ice_crystal/1/charges,enchant | replace | state { "enchant": { "trigger": "gone", "effect": "bone" }, "charges": 3 }→{ "charges": 3 }; report [["unenchant", "ice_crystal", "时机表里没有「gone」"]] | 一致 |
| retired | bad | 3 | no | ice_crystal/1/charges,enchant | replace | state { "enchant": { "trigger": "gone", "effect": "bone" }, "charges": 3 }→{ "charges": 3 }; report [["unenchant", "ice_crystal", "时机表里没有「gone」"]] | 一致 |

reach: {"aliases":0,"broken_into":[],"replace_into_wear":["quartz_cluster_nature→quartz_cluster","raw_amber_nature→raw_amber"],"wear_count":17}