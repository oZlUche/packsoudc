# MOD-158 证据：委托进度带回营地（free_mode 种子 23，接《两条回路》《无人署名的信》，在一处免费出口交信并查验）

命令：`godot --headless --path . --script res://tools/mod_158_commission_return.gd -- --out table.md`（退出码 0）

| 场景 | 正式局 | 预演 | 预演记账 / 返工 | 实际变动条目 | 一致 | 两条回路进度 | 信 | 正式撤离数 | 营地收到 |
|---|---|---|---|---|---|---|---|---|---|
| 正式撤离 | 是 | 汇入 | 2 / 0 | greylamp_unsigned_letter, legion_two_routes | 是 | 1 | ready | 1 | 是 |
| 战败 | 是 | 汇入 | 2 / 0 | greylamp_unsigned_letter, legion_two_routes | 是 | 1 | ready | 0 | 是 |
| 未走一步撤离 | 否 | 汇入 | 2 / 0 | greylamp_unsigned_letter, legion_two_routes | 是 | 1 | ready | 0 | 是 |
| 暂停后续玩 | 是 | 汇入 | 2 / 0 | greylamp_unsigned_letter, legion_two_routes | 是 | 1 | ready | 1 | 是 |
| 局终禁止汇入 | 是 | merge_off | 0 / 0 | — | 是 | 0 | taken | 1 | 否 |
| 缺汇入模块 | 是 | no_module | 0 / 0 | — | 是 | 0 | taken | 1 | 否 |
