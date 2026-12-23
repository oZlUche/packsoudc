# 行动设置与轻步战斗锁独立复测

2026-12-18 · main `d83f5cc7a` · [原单](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-1959) · [日志](evidence/2026-12-18-qa-choice-light/results.txt) · [追加探针](evidence/2026-12-18-qa-choice-light/)

**两份修复定向通过，均未合回。** Linux Godot 4.7.1.stable.official.a13da4feb，各进程使用隔离 HOME、XDG 和测试档。以原复现副本为基准，核对每个修复头的运行文件差异，只替换对应模块及专属测试各一份脚本，复用匹配的资源和脚本缓存。三个套件运行均跳过 0、未覆盖 0。11 次进程退出均为 0，无脚本或工具错误。

## MOD-47 · 行动设置与已付选物

[#1929](https://github.com/oZlUche/packsoudc/pull/1929) `f4fe16b42d5ea672c05a9ee2614726225aff82a2` 对 #1888 `21f979390`。沿用[原取件及执行顺序](2026-12-17-qa-choice-ledger.md)，缺席版与加 #1856 `a7f159cd4` 的配套版各执行 `godot --headless -s res://tests/run_tests.gd -- test_mod_47`，分别通过 112 和 159 项。

原 probe.gd 按配套 start、缺席 relay、配套 restore 运行，分别通过 36、108、122 项。四个键的关闭、坏值、缺键在两种起档下均与直接构造相同。恢复时原 16 处配置、16 处选单、2 处显式提交失败全部消失。关闭偷取后新请求不再将余次从 2 扣到 1。缺席时拒绝新操作符合预期，原账本和休息号保留，未补发。

将 paid.gd.txt 去掉 .txt 放在两个同级副本，依次在配套、缺席、配套执行 `godot --headless -s res://paid.gd -- <步骤>`，步骤为 pay、pause、resume，父目录传递 paid.json。偷中扣一次后停在选物页，关闭偷取。缺席和恢复各两轮存读，账本文本未变。已有选物可取走并整理，回页仅有溜走和迎战。再提交偷取被拒，剩余 2 次，已偷 1 件。

## MOD-46 · 战斗锁

[#1939](https://github.com/oZlUche/packsoudc/pull/1939) `461ab6c36359659bfcddc15dac08d5fb887b75a0` 对 #1898 `c6b6751fc`。沿用[原复现](2026-12-17-qa-lock-lean.md)的 #1859 `53e42e932` 账本与 MOD-31。过滤 test_mod_46 通过 90 项。执行原 p46.gd，战前有无待选两组，两轮状态往返后新开、选牌、跳过均拒绝，状态未变。原成交同号重发只读。

另运行 `godot --headless -s res://extra46.gd`。种子 1959，三份轻步、已待选，连续五轮尝试新开、改选借势、跳过。15 次拒绝均符合预期，下一随机数与无请求对照一致。本场仍为 40%，战后成功领取第四份并重发，下场 45%。

本轮未执行正式宿主存档、阶段全量、图形、真人或实机验证。修复方的全量及静态检查记录不计入本轮结果。
