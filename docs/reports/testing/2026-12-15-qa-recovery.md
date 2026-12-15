# 2026-12-15 · P06-4 追索原件跨局实账

main d21ae5776。沿用[主线已验范围](2026-12-15-p06-recovery-eligibility.md)。实测 #1413 的 4fcc59b56 原候选，未替换为独立 4B。Godot 4.7.1，隔离 HOME，运行 `godot --headless --path <候选> -s <临时探针> -- <场景>`。原始记录中状态数组依次为状态与余次、行囊占用、原键、扣次远征、结算局数、有无局内档。缺失余次打印 -1。

## [拾回后处置](../../collaboration/qa/未解决区/QA-Recovery-Identity.md)

按 test_p06_recovery 的内容表、FlowSupport 默认测试生命 10000，打开试验开关。空仓通过 allocate_uid 和 try_add 预置一件装备，save_meta 后从仓库编号 1 实际带入 free_mode，种子 1，首入口，仓库原件移除，局内编号 7。用 run.fail、resume 触发首次战败。各组独立，未手改追索记录或补发物品。

[连续三趟独立进程](evidence/2026-12-15-qa-recovery/triple.txt)沿用同一份 armor_piercer 档，原键始终为 run-1a279f8f135-93f6ea33#000007。每趟种子 1005，按 _reach、_take 到点取回，实物 basis 150。走到商店 37，拒绝原因空，transfer_auto 上桌、sync、deal、leave。保存再用新 GameFlow 继续，免费点 22 成功撤离，读局外账，finish_result、store_all 后退出。

| 趟 | 成交前→成交后→读盘 | 局外累计金 | 同键结算 |
|---|---|---|---|
| 1 | 80→125→125 | 125 | left，waiting 2 |
| 2 | 80→125→125 | 250 | left，waiting 1 |
| 3 | 80→125→125 | 375 | left，expired 0 |

每笔只有编号 31，商人取得所有权。按原键判定跨局同件，局内编号不作为跨局依据。扣除三次成交前已有 240 金，出售共 135 金，比单次多 90 金。此为有限次重复变现，未证明无限循环或无风险。

[处置对照](evidence/2026-12-15-qa-recovery/disposal.txt)另从相同首次战败档走单件成交后再败，旧键仍等待，局外 0 金。plate_cuirass 组种子 1 成功取回再放地上，保存、重读、战败，旧键重现。另组胸甲未能放入交易桌，未成交，留在背包再败判 picked，下一份有新键，符合预期。

## [升级占用](../../collaboration/qa/未解决区/QA-Recovery-Legacy.md)与边界

[旧版实档](evidence/2026-12-15-qa-recovery/legacy.txt)由 e123155b5 同样带入胸甲生成，active 带 chances 3，无 remaining、active_run、charged_runs。新版两次同章出发均 closed，中途战败 pending，原键一直占用。

[边界对照](evidence/2026-12-15-qa-recovery/limits.txt)空记录 no_record，故意删 item 的残损档 closed 且占用。新版合法记录在节点 2 放置，棋盘填入 12 块燧石后取回失败，原件留在地面。两次读盘落点、已扣远征与余次 2 不变，战败 left。另将局内存档路径设为不存在的子目录，出发返回空，虽 last_recovery 显示 placed，内存与重建 GameFlow 后均 waiting 3、无扣次、无局内档。

[退出码](evidence/2026-12-15-qa-recovery/exits.txt)中 exit、second、third、fail 及旧档、落地、边界正式探针均为 0。早期商店探针在种子 1005、5、2 及初次小件出售后退出 134，未计为通过。后续显式离店并刷新战斗日志后独立重跑，未确定早期退出原因。引擎资源清理提示另计。未验证选图交互、同一远征切章、正式 4B 合流、实际重建或真人实机。未将未提交部分认定为缺陷。
