| 场景 | 计件 | 下一档 | 激活 | 本次给套装 | 走空追踪器 | 首件伤害 | 原编译 | 指纹一致 | 资格戳 |
|---|---|---|---|---|---|---|---|---|---|
| 差一件 | 1 | 2 | false | true | false | 10.0 | 正常 | true | `on=true;mod08_set:1:` |
| 刚凑齐 | 2 | -1 | true | true | false | 15.0 | 正常 | true | `on=true;mod08_set:2:2` |
| 刚凑齐 · 本次关 | 2 | -1 | true | false | true | 10.0 | 正常 | true | `on=true;mod08_set:2:2` |
| 同名两件 | 1 | 2 | false | true | false | 10.0 | 正常 | true | `on=true;mod08_set:1:` |
| 本趟关 | 2 | -1 | true | false | true | 10.0 | null（空数组分支） | true | `on=false;mod08_set:2:2` |
| 本趟关 · 本次开 | 2 | -1 | true | true | false | 15.0 | null（空数组分支） | true | `on=false;mod08_set:2:2` |
| 词条效果关 | 2 | -1 | true | true | false | 15.0 | 正常 | true | `on=true;mod08_set:2:2` |
| 无追踪器 | — | — | — | false | true | 10.0 | null（空数组分支） | true | `on=true` |
