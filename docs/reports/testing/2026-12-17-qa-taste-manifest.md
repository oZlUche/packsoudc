# 12 月 17 日检验线定向复测

从 main `c58f71863` 核到 `ead2d562c`。#1811 已回原目标，#1812、#1816 已入主线，已验范围无新增代码差异。未重跑同版整套。以下按各 PR 的实际提交分列，不代表合流或阶段放行。

Linux，Godot `4.7.1.stable.official.a13da4feb`，隔离项目与各命令独立 HOME，large。图形用 Xvfb、llvmpipe、Compatibility 和 Dummy 音频。图形驱动不支持调整 V-Sync。普通套件用 `--headless -s res://tests/run_tests.gd -- <筛选词>`，图形套件去掉 headless。所列进程均退出 0，套件跳过及自报未覆盖均为 0，日志异常另列。[分进程日志摘录](evidence/2026-12-17-qa-taste-manifest/results.txt)和同目录探针只供隔离副本复现（去掉 .txt）。初建 A2 副本磁盘不足，清理临时副本后以 A1 副本替换全部变动的 core/tests 文件完成运行。

## 园丁

[#1823](https://github.com/oZlUche/packsoudc/pull/1823) fix-06，目标 `81592b7c5`，代码 `e6175f7d1`，头 `538297f20`。对照[原失败报告](2026-12-17-qa-exit-garden.md)。用 `--headless -s <pool.gd>`，未持移栽与已有两种再嫁接普通 honeydew 均已入囊，吃前后经验从原误加 3 改为加 0。合格移栽和自然收种跨章各加 3，赠品及购买各 0。第五种拒绝不扣料，递补才消耗。固定普通点仍无该生吃样本。

`extra.gd` 四组均先往返读档。购买借土、旧章普通件嫁接均 0，自然收种 3，先吃同名赠梨 UID 3 得 0，再吃亲采梨 UID 6 得 3。筛选 `test_qa_gardener_taste test_p07_gardener_seed` 2105 项、图形 `ui/test_p07_gardener_seed` 1842 项通过。图形脚本 `res://tools/p07/p07_gardener_seed.gd -- --replay --lang=en --size=1280x1000` 36 步零偏差。06P4 本项通过。#1809、#1814、#1822 取样的同一规则文件仍为旧 blob `5c9f70beb`，合流时核对保留修复 `5752fdd3d` 或等价逻辑。

## MOD-04

[#1804](https://github.com/oZlUche/packsoudc/pull/1804) A1 `b6a97f94b`。在隔离副本上用 repeat.py 和 obs.py 生成临时脚本，CLEAN=0/1 分进程各跑三轮，每轮等五帧。比较断言结束后清理 RunState 的影响。

- `loop1804.gd -- test_qa_manifest test_mod_04_panel` 每轮 35 项，两组各 105 项。每轮清理前 17/17 引用仍活。原组对象 15438 → 23648 → 31856，退出残留资源 4828。逐个 dispose 后 2633 → 2635 → 2637，无退出报错，仍有小幅增长。
- `tool.gd -- '{"belt":"false","hunters":false,"newkey":true}'` 两组表格逐行相同，bad、off、unknown 符合预期。对象 11969 → 17227 → 22485，退出残留资源 4827。每次输出后释放 f.run，三轮均 2115，退出干净。

A2 `db4fbba21`，头 `8c55ae941`。筛选 `test_mod_04_pause` 125 项通过，含持久写失败回滚、暂停、旧档及撤离。退出仍报 14525 实例、3793 资源。复制套件逐个保留一个 run_ 方法，其余方法改为 _skip_ 前缀。旁路 45、混合存读 45、视图 7 项退出干净。续玩 18、全关撤离 10 项分别残留 3785、3778 资源。在 S.cleanup 前释放 s，续玩另在最后断言后释放 g.run，两组原断言数不变，退出干净。建议测试与工具补生命周期清理，未据此推断正式实局泄漏。

pair.py 生成 `test_qa_pair`，混合存读扩展共 53 项通过，退出干净。两次暂停存读均拒绝清除 safe 与空键，清除 future_mod 后再清失败，再经两次存读另一未知键的嵌套数组仍在，原短剑 UID 仍封存且估算去向 entrusted。未验证未来版本不匹配拒绝。显式清除的入口范围及回放版本处理待主线裁定。

## T36

[#1809](https://github.com/oZlUche/packsoudc/pull/1809) `952cf0e62`（运行树同 `257228956`）与基线 `81592b7c5` 分别筛选 `ui/test_p07_`，2771 / 2463 项通过，各有 5 次独占子窗冲突和退出资源、RID 残留。两侧均落在 test_p07_earth_trial_ui.gd:99 的 frame_trial_fit。六组语言字号循环中，排队释放尚未生效就开下一窗。基线复制该套件为 test_qa_earth_close，在第 116 行 w.queue_free() 前加 w.hide()，单跑原 128 项全过、独占冲突 0，退出残留仍在。T36 图形 `ui/test_p07_trial_soup` 308 项通过。建议共用地神测试先关闭再排队释放，勿屏蔽错误。未重跑开发方整轮快速层，不能据此判绿。

本轮未跑最终候选全量、正式实局长时测试、真人体验或实机。未改仓库玩法、套件或候选分支。
