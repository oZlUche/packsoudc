# MOD-46、58、56 独立复现与游走预览核对

2026-12-17 · main `45fa59517` · [原单与排队](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-1914) · [探针](evidence/2026-12-17-qa-lock-lean/) · [日志](evidence/2026-12-17-qa-lock-lean/results.txt)

Linux Godot 4.7.1.stable.official.a13da4feb，五个隔离副本，分进程 HOME 与 XDG，复用同版资源缓存。各取对应头的项目文件。31 指 #1859 `53e42e932` 的 core/run/mod_31 和 p07_action_ledger 系列脚本，30 指 #1856 `a7f159cd4` 的 core/run/mod_30 和 p07_action_choice、p07_action_choice_practice，34 指 #1885 `c160adfb2` 的 core/run/mod_34 和 p07_trial_dodge，均含 UID。

每版执行 `godot --headless --path <副本> --import`，导入退出 0。原套执行 `godot --headless --path <副本> -s res://tests/run_tests.gd -- test_mod_<编号>`。独立探针去掉 .txt 放入副本根目录，执行 `godot --headless --path <副本> -s res://<探针>.gd`。原套均跳过 0，除 56 外自报未覆盖 0。探针独立返回退出码。

## P2 轻步持牌锁

[#1898](https://github.com/oZlUche/packsoudc/pull/1898) `c6b6751fc9ae5b087c00f0385ba761392336ccd5` 加 31。原套 49 项通过，退出 0。run_snapshot 把战中增至四份当成成功。

p46 从三份轻步换轻装开始，分别在战前有、无待选升级时确认开战，锁定 40%。用 var_to_str 和 str_to_var 往返演练状态两轮。依次从独立状态测试新开、选择、跳过，预期全部拒绝且状态不变。两组均三项成功写入，选牌变四份，本场命中仍按 40%，合计 6 处失败，退出 1。已成交选牌重发不改状态。另从未违规的锁定态结束战斗，合法领取并重发后仅四份，下场 45%。建议先识别已成交重放，再拦截锁定期新写入。未逐字段验证随机流和待领权益，未证实正式界面有同一路径。

## P2 缺假退模块时借势关闭失效

[#1909](https://github.com/oZlUche/packsoudc/pull/1909) `8a4f5dc031fc32fd029ea12f923e47d710f5abf1`。原套无 31、34 时 9 项通过，仅有 31 时失败 2/9，齐件时 21 项通过，退出依次为 0、1、0。中间组 run_absent 错把缺 34 当作缺账本，普通开战本应保留。拒绝假退属于预期负例。

将仅有 31 和齐件副本置于同一临时父目录，依次执行 check.gd，经 transfer.json 交接。普通升级持借势一份，两轮 Mod58Run 存读，普通开战耐力 4/10、轻步一份，敌方掷 0，重发同号攻击。缺键、显式关、坏值、开发关、配置关加开发开五组应分别为 7、4、4、4、4。缺 34 全为 7，四组失败，退出 1。补 34 读取同档后五组符合，退出 0。各组持牌仍为一份，重发没有新抽取，战斗核心状态及 58 记录不变。54 内层回执行数 1 → 2，不能宣称整份状态逐字一致。

初版 p58、pall 两次退出 1，分别将整份状态相等和开发开可覆盖配置关作为判据。核对 Mod54Growth.send 追加回执及 Mod34FeintKeys.resolve 只允许开发关后，按上述判据补验。建议缺件路径独立解析借势设置，票据和普通方案均使用有效值。

## MOD-56 测试夹具

[#1906](https://github.com/oZlUche/packsoudc/pull/1906) `b68733b2f88b466af9deb3adc820d4abafbaa3d3` 只补 30。首次扫描配件未齐，suite56 另有 P07ActionChoicePractice 编译错误，失败 1/2、未覆盖 6、退出 1。补全脚本并重新导入后 clean56 仍失败 10/24、未覆盖 2、退出 1。_absent 第 47 行只给 fights，go 第 135 行读取 s51 报错，后续断言不可靠。此类脚本错误不作为预期负例。

p56 用正常 open 起档，供选拒绝且状态不变，迎战与偷袭均成功，实持 0，分别余 3、2 次。两轮读回同号重放状态不变，退出 0。仅确认夹具缺陷。缺 30 与齐件待修后保留原套验证。

## MOD-54 封顶预览

[#1902](https://github.com/oZlUche/packsoudc/pull/1902) `3206884c9` 的 54、38 与本轮 58 所带版本文件一致。check.gd 三份后供选不含游走，底层用上限减当前份数再减一，得到 -1。直接调用 preview_text，中英文均生成负数，见日志。未确认正式窗口会展示此不可选项，建议接入时只渲染可选项。未运行全量阶段回归、图形、真人或实机。
