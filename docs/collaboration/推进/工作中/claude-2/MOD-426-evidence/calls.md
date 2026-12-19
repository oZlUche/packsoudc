# MOD-426 调用链（只读）

| 环节 | 位置 | 做什么 |
|---|---|---|
| 导入 | `ContentImporter.import_item`（按字段反射填 `applies`） | 查不到的状态报错；空位丢掉；不写状态、非正层数原样留下、不提醒 |
| 拼规则 | `ElementApply.rule_of` | 跳过空项与无状态项；每项一个 `ApplyStatus`（对手，层数 `maxi(1, stacks)`）；同一个 `on_damage`（造成、只认自己、只认打中）+ `Always`；一项都没有返回 null |
| 挂上 | `BattleCompiler.compile` 第 6 步 → `_attach(item, rule, &"applies")` | 深拷贝一份挂在这件后面，`attached` 记来源 `applies`；每次编译从定义重新拼，不改定义 |
| 打中判定 | `DamageTrigger.matches` | `own_only` 比伤害事件 `uid`；`landed_only` 只看 `cancelled`，被护甲整个吸收不算没打中 |
| 施加 | `ApplyStatus.apply` / `give` | 层数再做一次 `maxi(1, stacks)`；发 `status_stacked`（父事件链经这件的 `item_fired` 回到那次 `damage`） |
| 本卡 | `core/run/mod_426/` `Mod426AppliesCheck` | 同一武器写简写 / 手写两份，各走 `compile_board` 两次、同一对手开战，按父事件链逐条记施加再比 |
