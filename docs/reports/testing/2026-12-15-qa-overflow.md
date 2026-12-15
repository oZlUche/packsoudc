# 2026-12-15 · 托付容量与遗失筛选增量复测

基线 main 64f17a239，沿用[上轮记录](2026-12-15-qa-batch4.md)。Godot 4.7.1 stable，独立 HOME 的 user:// 测试档，使用 `godot --headless --path <候选目录> -s <临时探针>`。下列有效进程均退出 0。业务判定按实物和落盘结果。未改仓库代码、脚本或断言。

## #1394 · 成功撤离时托付物被丢弃

[严重问题和验收要求](../../collaboration/qa/未解决区/QA-Entrust-Overflow.md)。78a9468ad 到 cdf7e8a84 的 core、data、ui 无差异。按 test_p06_entrust._start、FlowSupport 默认测试生命 10000、种子 1005、首入口，用真实托付接口和免费点 22。直接设置满仓与棋盘容量边界，未验证自然收集耗时。存档后重建 GameFlow，读档后再次核对封存，随后成功撤离。disk 字段依次为场景、轮次、账本。账本依次为同定义在待收棋盘及仓库的编号列表、资金、仓库件数。

| 实测组 | 结果清单 | 入账与再读 |
|---|---|---|
| [普通托付](evidence/2026-12-15-qa-overflow/ordinary2.txt)，试验关 | 1 件已托付 | 双满三次均 0 件，仓空三次均仓库编号 21 |
| [远程托付](evidence/2026-12-15-qa-overflow/bag2.txt)，试验开 | 1 件已托付 | 双满三次均 0 件，仓空三次均仓库编号 24 |
| [远程战败](evidence/2026-12-15-qa-overflow/restart.txt)，仓满 | 1 件已托付 | 待收编号 81，腾位后入仓一次，两次重新启动仍仅 81 |

双满两条路径均有 MetaState.absorb 第 471 行丢弃警告，属于实际游戏问题。普通组金 23→183，远程组 0→160，差额仅来自腾位所卖 80 块燧石。战败对照通过 run.fail 和 resume 进入结算，finish_result 后尝试入库，退出进程。后续三个独立进程依次重读，第一次卖燧石，每次 store_all，分别移动 1、0、0 件，资金 160 保持。未据此推定所有战败均安全。

## 旧整箱锁定档与扩容

[两组旧档](evidence/2026-12-15-qa-overflow/old.txt)分别预置 safe_bonus 为 (0,0)、(1,1)。相同种子，将 3 转入保险箱，保存字典置 locked=true，移除 sealed 和 remote_used，经 JSON 往返、RunState.from_dict 和 GameFlow._adopt 加载。旧件自动封存，余次 1。远程再送 4，封存两件，余次 0。两次从磁盘 continue_run 仍为 3×3、4×4，两件各一，均返回 no_uses。只测迁移与容量，未测科技购买。同一远征跨章未找到可执行入口，next_chapter 要求已成功撤离，未用新开局替代。[覆盖单](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md)保留跨章、来源清单及最终合流全量。

## #1402 · 空白身份修复

[QA-Selector-Blank](../../collaboration/qa/已复测/QA-Selector-Blank.md) 在 f263125d3 [原探针对照](evidence/2026-12-15-qa-overflow/list2.txt)覆盖仅行、仅名单及两侧为空格、制表符或空串。无行囊均 invalid 且实物键为空，已有行囊对照 pending，符合裁决。上轮 9,216 个排列重放结果及输入字节零差异。[过滤套件](evidence/2026-12-15-qa-overflow/blank.json) 使用 `-s res://tests/run_tests.gd -- /test_p06_loss_selector`，236 项无失败、跳过和缺口。仅修复分支通过。

工具异常单列。首次复制临时导入缓存耗尽空间，两个进程无法建立 HOME，退出 134，结果弃用。清理本轮失败副本并复用已有导入缓存后复跑成功。托付探针退出有引擎资源清理提示。旧确认和配发变现未见修复增量，#1403 仅认领。未执行真人实机或阶段放行。
