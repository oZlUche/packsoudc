# 12 月 17 日 · 候选开关定向复跑

[推进答复](../../collaboration/推进/acceptance.md#action-appraiser-ledger) · [报告索引](README.md)

五份独立副本合计通过 377 项断言。每行各跑两个套件，导入和测试均退出 0，跳过 0。分层套件在不同基线各执行一次，共 60 项，另有功能断言 317 项。

| 候选与被测提交 | 过滤词 | 功能 | 分层 | 核对范围 |
|---|---|---:|---:|---|
| [#1857](https://github.com/oZlUche/packsoudc/pull/1857) [71981b93b](https://github.com/oZlUche/packsoudc/commit/71981b93b908f9577a2b95fba72d9ba5dac30e40) | test_mod_22 | 84 | 12 | 预查、鉴定关闭与已揭晓收尾 |
| [#1856](https://github.com/oZlUche/packsoudc/pull/1856) [8ab4dcfd3](https://github.com/oZlUche/packsoudc/commit/8ab4dcfd3098229b0ca2ced28f64807334c921a1) | test_mod_30 | 57 | 12 | 选单过滤与旧意图复核 |
| [#1859](https://github.com/oZlUche/packsoudc/pull/1859) [52fd69c50](https://github.com/oZlUche/packsoudc/commit/52fd69c502a7a925bb45a0d90dfc5eda3edbba10) | test_mod_31 | 66 | 12 | 供选与已完成休息去重 |
| [#1860](https://github.com/oZlUche/packsoudc/pull/1860) [bfa205183](https://github.com/oZlUche/packsoudc/commit/bfa205183bcf709837bc809fb084dd5efe027b30) | test_mod_32 | 60 | 12 | 借包、新借关闭后自有包进位及离场 |
| [#1843](https://github.com/oZlUche/packsoudc/pull/1843) [15f16d09c](https://github.com/oZlUche/packsoudc/commit/15f16d09c49bf79d2559f7c7c9eaf304beda7da8) | test_mod_18 | 50 | 12 | 警告修订后目录入口与返回路由 |

## 重现与限制

逐行取提交，导出 assets、core、data、project.godot、tools、tests、ui 到独立目录。各设独立 HOME 和 XDG 数据、配置、缓存目录，复制已有导入缓存后运行 Godot 4.7.1 stable a13da4feb。将下列 test_mod_22 逐行换成表中对应过滤词。

```sh
godot --path . --headless --import
godot --path . --headless --script res://tests/run_tests.gd -- test_mod_22 test_layering
```

首次复制导入缓存时临时空间不足，尚未启动测试。改用空闲的隔离临时目录完成以上五次运行。完成的运行未见新增游戏失败或异常负向日志。禁用、拒绝旧请求和重复结算属于预期对照。未独立复跑全库快速层、图形操作、正式接入、真人与实机。分支间未混合，不能据此确认真实存档事务、阶段放行或修复合并。
