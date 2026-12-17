# QA-Entrust-Coverage · 试摆、委托到来与侦察开关

2026-12-17 · 对照 main `15468e449`，接[上轮](2026-12-17-qa-canteen-trial.md)与[侦察记录](2026-12-17-formation-star-scout.md)。四份开放候选仅在所列版本独立定向验证。#1846 已合回 #1825，合并树 `c1a17b51e` 与已测 `76f605209` 一致。#1838 尚待同步食堂。无新阶段最终候选。

| PR 与 fix/ 下的分支 | 代码 → 送测头 | 目标 | 通过断言与日志名 |
|---|---|---|---|
| [#1865](https://github.com/oZlUche/packsoudc/pull/1865) QA-Entrust-Coverage-MOD10-Trial-Block-r1 | ba7612629 → e49c16fe2 | #1838 a2cd95658 | trial 112、window 16、move 44 |
| [#1854](https://github.com/oZlUche/packsoudc/pull/1854) QA-Entrust-Coverage-mod05-arrive-r1 | c2e93318b → 45edcc34d | #1838 a2cd95658 | arrival 349、check1854 71、letter1854 5 |
| [#1862](https://github.com/oZlUche/packsoudc/pull/1862) QA-Entrust-Coverage-mod05-arrive-1797-r1 | c92de5752 → 4c2bba965 | #1797 5232721fd | origin05 249、check1862 71、letter1862 6 |
| [#1861](https://github.com/oZlUche/packsoudc/pull/1861) QA-Entrust-Coverage-MOD25-Bool-r1 | 2c2a661eb、3e52e4c3a → 0693154ca | #1852 b55478c49 | scout 336、mixed3 315 |

## 复现与判定

Linux Godot 4.7.1.stable.official.a13da4feb，中字号，各头独立副本、隔离 HOME 与测试档。[运行日志](evidence/2026-12-17-qa-trial-arrival-scout/results.txt)含失败轮次，导入只摘版本与退出码。上表各次退出 0，套件均报跳过 0、未覆盖 0。#1861、#1862 导入退出 0，另两版复用匹配缓存。

将[探针](evidence/2026-12-17-qa-trial-arrival-scout/)去掉 PR 前缀和 .txt 放入 tests/run，move 与[上轮 window](evidence/2026-12-17-qa-canteen-trial/) 放入 tests/ui，沿用上轮 trial。用 `godot --headless -s res://tests/run_tests.gd -- <过滤词>`。window、move 将 --headless 换成 `--rendering-method gl_compatibility --audio-driver Dummy`，Xvfb 1920×1200、Mesa llvmpipe。

### P2 试摆格挡

依次跑 `test_qa48trial test_qa_mod10_trial_block`、`test_qa48window`、`test_qa67move`。种子 5，孤王行囊仅放反击小盾 UID 901。独占与词缀效果双开、仅独占、仅效果、双关，编译、试摆、窗口均依次为 11、8、7、4，原窗口恒为 11 的三处偏差消失。移动、刷新、撤销、再次移动与取消后核原状态，确认路径也通过。

### 到来与可选委托

#1854 跑 `test_mod_05_camp test_mod_10_settle`，#1862 跑 `test_mod_05_camp`，各另跑 `test_qarestart`、`test_qa67letters`。用种子 41 至 43 对比关、关、开与始终开启。零步失败未到来，首次正式局失败后三方到来，万神殿初始声望 5，重开再结算无重复发放。重复吸收告警符合负例预期，委托簿、局数和档案内容不变。关闭时到来前后均不执行可选同步，重启同步后重复调用稳定。#1854 走实际模块开关，#1862 分测诊断表、宿主和营地同步，不推断跨版集成。

extra1854、extra1862 均退出 1，各失败 6/65。初版探针只清 _settled，已有 result 提前返回，未进入重复吸收。再清 result 并补非零声望夹具后得到表中 check 结果。

### 侦察开关

跑 `test_mod_25_scout`、`test_qa67scout`。保留八组合、缺服务与缺键检查。轮换三个键，其余两键一开一关，分别注入 null、0、1、字符串 true 和 false、数组、字典。初始与两轮读回均核资格、原因及实际效果，坏值按显式关闭处理，有效兄弟项不受影响。

mixed、mixed2 均退出 1，各失败 42/315，均在未知嵌套字段严格比较。JSON 往返将整数 42 读为浮点 42.0，字符串表示也变化。mixed3 按 JSON 数值与内容比较通过。仅确认坏值隔离和未知键值语义保留，未证明 Variant 类型或字节一致。

## 剩余范围

arrival、origin05 退出分别残留 26764、9129 个 ObjectDB 实例及 3811、3869 个资源。两次图形运行均有 VSync 不支持、20 个实例、1 个资源及纹理和 RID 残留。退出清理仍单列跟踪。合回后核差异，尤其 #1838 两份修复叠加及食堂同步。未做阶段全量、全语言字号、真人体验或实机验证，不作阶段放行。
