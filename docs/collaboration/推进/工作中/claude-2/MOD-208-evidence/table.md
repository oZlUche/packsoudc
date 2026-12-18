# MOD-208 对照表

命令：`godot --headless --path . --script res://tools/mod_208_forge_token.gd -- --table`（退出 0）

| 情形 | 走法 | 回答 | 内存（牌 · 料 · 炉） | 盘上局档 |
|---|---|---|---|---|
| 真实可铸 · 同号重放 · 换号再铸 | MOD-208 | 成 / 成（重放） / mod208:used | 牌 1 · 料 0 · 熄 | 牌 1 · 料 0 · 熄 |
| 真实可铸 | 原入口 | 交回一枚 | 牌 0 · 料 0 · 熄 | 牌 0 · 料 0 · 熄 |
| 错槽（原容器里没这件） | MOD-208 | mod208:not_in | 牌 0 · 料 3 · 未熄 | 牌 0 · 料 3 · 未熄 |
| 错槽（原容器里没这件） | 原入口 | 交回一枚 | 牌 0 · 料 3 · 熄 | 牌 0 · 料 3 · 熄 |
| 重复编号（一件当三件） | MOD-208 | mod208:same_uid | 牌 0 · 料 3 · 未熄 | 牌 0 · 料 3 · 未熄 |
| 重复编号（一件当三件） | 原入口 | 交回一枚 | 牌 0 · 料 2 · 熄 | 牌 0 · 料 2 · 熄 |
| 同名替换（报价后换成同名另一件） | MOD-208 | mod208:not_in | 牌 0 · 料 2 · 未熄 | 牌 0 · 料 3 · 未熄 |
| 移走一件（报价后） | MOD-208 | mod208:not_in | 牌 0 · 料 2 · 未熄 | 牌 0 · 料 3 · 未熄 |
| 产物未能接收（地上满） | MOD-208 | mod208:no_room | 牌 0 · 料 3 · 未熄 | 牌 0 · 料 3 · 未熄 |
| 存档失败 · 拿掉阻碍重试 | MOD-208 | mod208:write_failed / 成 | 牌 1 · 料 0 · 熄 | 牌 1 · 料 0 · 熄 |
| 存档失败 | 原入口 | 交回一枚 | 牌 0 · 料 0 · 熄 | 牌 0 · 料 3 · 未熄 |
| 停铸牌（run.forge_token = false） | MOD-208 | mod208:off | 牌 0 · 料 3 · 未熄 | 牌 0 · 料 3 · 未熄 |
| 项 | 值 |
|---|---|
| 来源 · timing | knife（storage，basis -1） |
| 来源 · effect | antler（storage，basis -1） |
| 来源 · value | cleaver（storage，basis -1） |
| 成品 | forge_token · 价值 3 · basis -1 · 落点 storage |
| 附魔 | {"direction":"weapon","effect":"bone","element":"","from":["knife","antler","cleaver"],"magnitude":5,"rate":0,"target":"default","tier":1,"trigger":"metal"} |
| 节点标记 | used_forge = true · 点灰 = false |
| 保存时点 | 牌落进地上、熄炉之后写一次；盘上：牌 1 · 料 0 · 熄 |
隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变
