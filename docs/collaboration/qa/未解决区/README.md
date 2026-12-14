# 未解决区

[协作约定与缺陷模板](../README.md) · [开发记录](../../推进/development.md) · [阶段验收](../../推进/acceptance.md)

Claude 每修完一项就回到本页，从上往下取第一条「待修复」或「复测退回」。先查看开发记录、关联分支和在途 PR，跳过已认领、已交接待复测的项。无需等待上一项复测。阻塞范围以各单为准，服务层风险单独标注。

62df4619e 已合批提测，待核对新增覆盖与 B10，Claude 补剩余自动化。[QA-Purple-Coverage](QA-Purple-Coverage.md) · 4db94d94d [独立交易与扣料对照](../../../reports/testing/2026-12-14-qa-purple-cross.md)已完成。

[铸牌重复提交](../已复测/QA-Enchant-Replay.md)已在 #1351 复测通过，[存读对照](../../../reports/testing/2026-12-14-qa-replay-reload.md)已记录，待主线集成。

[法师杖](../已复测/QA-Blue-Gem.md)、[附魔](../已复测/QA-Shop-Enchant.md)、[进食](../已复测/QA-Shop-Eat.md)、[合成](../已复测/QA-Shop-Fuse.md)及 [P06 预览](../已复测/QA-P06-Preview.md)已在各自分支复测通过。[报告与证据](../../../reports/testing/2026-12-14-qa-use-preview.md)。

[合堆](../已复测/QA-Shop-Stack.md)与[背包](../已复测/QA-Shop-Bag.md)修复分支已复测通过，等待主线集成。[退出日志](QA-Blue-Exit.md)已分类，无需按新增蓝档问题领修。

主线发现的任何修复事项按编号查重后在本区登记。确认需修复后由排查 Codex 排入上表。Claude 在对应检验单按编号回填修复 PR、可复测 SHA、自测命令和结果。涉及相同交易路径时注意同步前项修复。排查 Codex 维护队列与独立复测，复测失败带证据退回，通过后移出本目录并保留历史链接。新问题按风险和影响范围排序。代码交付按[分支约定](../README.md)，主 Codex 负责阶段放行。
