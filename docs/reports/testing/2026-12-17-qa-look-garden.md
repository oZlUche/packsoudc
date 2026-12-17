# 预查回看复测与采集跨版存读

2026-12-17 · main `06a9a7b5e` · [QA-Entrust-Coverage](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-1889) · [日志](evidence/2026-12-17-qa-look-garden/results.txt) · [探针](evidence/2026-12-17-qa-look-garden/)

Linux Godot 4.7.1.stable.official.a13da4feb，独立副本、隔离 HOME 和 XDG、演练档。指令为 `godot --headless --path <副本> -s res://tests/run_tests.gd -- <过滤词>`。有效运行均跳过 0，套件自报未覆盖 0。

## MOD-35 通过，尚未合回

[#1880](https://github.com/oZlUche/packsoudc/pull/1880) `a030be76a` 对 #1864 `cdad97d32`，只替换该版变动的风险脚本和测试，复用原导入缓存。将[原探针](evidence/2026-12-17-qa-scout-look/test_qa75look.gd.txt)放回 tests/run/test_qa75look.gd，过滤 `test_qa75look test_mod_35 test_layering`。40、67、12 项全部通过，退出 0。原 12 处失败均消失。

两轮读回后，开关风险修正分别核同槽、另一槽、同名异件与换章。关闭资格时已有行只读、成本 0，确认返回 check_off，记录、动作、余次与风险不变。修复套件还核对鉴定随机流与无尝试组一致、只关风险仍能预查。未再出现百分号格式错误。

## MOD-45 未通过，限演练适配器

[#1884](https://github.com/oZlUche/packsoudc/pull/1884) `bc4a49179`（代码 `878c727ea`）为缺席版。配套版按[主线报告](2026-12-17-garden-fallback.md)另载 #1868 `cf6611a32` 的 mod_36、汤脚本及 UID 和对应测试。两份 --import 退出 0。以下均使用新探针，不重复主线已有套件。

1. 将 test_qa89.gd.txt 去掉 .txt 放到两版 tests/run，先只放此探针，过滤 `test_qa89`。持 06S1、06P2、06P4，n4 搜索。配套版分别开关熬汤，普通战斗同号重发、UID 6 梨生吃与重试、尝鲜开关、拒绝回滚共 15 项通过，退出 0。尝鲜开给 3 经验，关给 0，均消耗一次。关汤带汤拒绝及开汤重复 UID 拒绝均符合预期。
2. 将配套版 user://prior.json 复制到缺席版 res://prior.json，运行同一探针。失败 5/12，退出 1。普通开战被拒、同号不能回放、尝鲜开关两种生吃均被拒，旧成交也不回放。均报 mod45:mod36_absent。两轮读回旧梨籽仍在，带汤拒绝无写入。首次生吃失败，不能据重试无写入推断已耗 UID 保护通过。
3. 另放 test_qa89restore.gd，过滤 `test_qa89restore`。配套版起始无 handover.json，关尝鲜、熬汤、留籽，普通战斗确认号 sent 成交，2 项通过，退出 0。将 user://out.json 传到缺席版 res://handover.json，两轮读回后同号不回放，失败 1/3，退出 1。再将缺席版输出同法传回配套版，两轮读回后失败 3/6，退出 1。原确认号恢复回放，未重复战斗，尝鲜仍关，但 soup.new 和 seed.new 均变开，预览应报 soup_off 却成功。Mod45Config.from_dict 在服务缺席时未保留 mod36 快照，to_dict 写出空表。修复应保留原设置及历史，禁止读回补记。

工具问题单列。初版探针常量 M 未显式 preload，脚本加载失败，退出 1、0 项执行、2 项未覆盖。已更正，保留 parse 日志。上述游戏失败均发生在加载成功后。未验证修后版本、正式宿主存档、窗口、真人或实机，未运行阶段全量回归。
