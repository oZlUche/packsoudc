# 12 月 18 日 · 地图与回放复测、战前退回和搜索供给

[检验原单](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-retreat-supply)。宿主 #1838 69aabfad4dec59f73cdb70ef3325287d7e78bab5。#2249 已回 #2175，#2250、#2270 已回 #1838。沿用 [#2280](2026-12-18-qa-gates-intel.md) 的独立证据，尚无整体验收。#2293 和 #2294 为认领，未重复旧版验证。

## 两项候选通过

用各候选相对 c986f411a 的代码和测试差异分别覆盖宿主隔离副本，二者未互叠。开发自测未计入以下结果。

- **MOD-295** [#2282](https://github.com/oZlUche/packsoudc/pull/2282) 0ea9dcd399871dadf70e3793cc792ca00ae8f598。[脚本与日志](evidence/2026-12-18-qa-retreat-supply/map.txt)。先在候选原基线运行，再在新宿主用同一脚本走生成、另存、全新场景载入。chapter01 71 点 74 边。竖排 A、V、B 两短边再连首尾，文本保留 V，长边进入 [links]，重读 3 点 3 边。中间指定出生再改回搜索时返回空串，明确提示 (1,0) 会变成 (0,0)。随后显式 P 再转成功，错误清空。缺危险层、合法长边混残行对照也保留图。六例源图均未被转换改变，六份 JSON 重开均一致。文本转换直接调 render 与 parse，无独立导出按钮。
- **MOD-244** [#2284](https://github.com/oZlUche/packsoudc/pull/2284) d674c1e58161f04a461d274a6ca0e94575a6193d。[脚本与日志](evidence/2026-12-18-qa-retreat-supply/hp.txt)。默认衰竭、小刀、种子 7、双方构造 1200 血。61 秒当前血 617，上限由 1195 降到 1190，resource_max 产生，61.01 秒面板 617/1190。回放样例跳转 2.1 → 3.1 → 4.1 → 5.1 → 3.1 秒及读回依序为 80/120、80/105、75/75、90/90、80/105。专项套件 41 项通过。

## 宿主独立核验

### MOD-306 · [战前退回](evidence/2026-12-18-qa-retreat-supply/retreat.txt)

free_mode 布鲁图斯，种子 7，3 → 2 遇原图战斗，退回 3 再进 2，时钟 1 → 2 → 3，体力 8，退回信号一次，再进挂起战斗指纹一致。替身闸门挂起时尚无战斗，拒退，放行后同样正常。另在猎手测试难度将猎手放到下一站，真实闸门先挂猎手事件，未同时出现普通节点战斗。未穷举自然追击。

强行在战前写入 travel.held 后 accepts 为假，退回理由仍为空，退回返回假却清空战斗并发信号，位置 2、时间 1 均未变。仅构造态。建议若支持这种状态，应在清战与发信号前核移动许可。

### MOD-329 · [侵蚀费用](evidence/2026-12-18-qa-retreat-supply/cost.txt)

free_mode 种子 1，探针难度第一行动起侵蚀。同点两笔各扣 30 金，余额 40，路径 [2] 与 [2,1] 均预览 60、实际共扣 40。体力两笔各 30，起始 5，预览 10，侵蚀信号扣 5，事件另加 1，最终净减 4。未在终局后继续等待。两类均在字典读回并恢复难度、安装模块后复现。首次探针只反序列化，场未安装，read 的零扣不作证据。

进阶 2 至 12 的侵蚀机制各只有一笔扣钱、一笔扣体力，未检出同类双扣。建议预览按每笔剩余量递减，区分事件回复与侵蚀费用。

### MOD-326 · [事件同族条件](evidence/2026-12-18-qa-retreat-supply/event.txt)

在 56 个加载事件中找到 tut_elite 四条同族条件，均未搭配按 ID 扣物。临时导入 HasItem(family=true,takeable=true) 加 LoseItem(原 ID) 再给 7 金，另有无条件退出。导入错误和警告均为零。free_mode 事件点地面仅放一件，原紫晶洞扣除且得 7，只有自然赐福版则得 7 且原 UID 仍在。锁定原件或赐福版都禁选，保留物品且余额不变。建议导入校验检查条件和实际扣物集合是否一致。未证实正式事件可免付。

### MOD-342 · [材料统计](evidence/2026-12-18-qa-retreat-supply/supply.txt)

宿主 tools/material_supply_survey.gd 为每次工具运行新建库，在各章与变体之间复用。未检出正式游戏入口共享这个统计库。种子 7，锁 beast_tusk_root 与 dense_basalt；hide 依次为空、后者与 iron_ore、仅 iron_ore。记录 set_locked 实际输入及三者抽样数量。抽样用 hide 替换原集合，三组数量分别为 2/5/3、1/0/0、1/6/0。传空章节使开局返回 null，三组均失败计数 1。六组结束原锁定均变空。

统计前新开同种子两件均为 0，统计后同库新开变为 2 和 5，完整序列与全新未锁库一致。同一局搜满后再次搜为空，是节点耗尽。建议恢复原集合，另明确抽样是替换还是叠加。未观察到玩家进度改变。

## 命令与边界

Godot 4.7.1.stable.official.a13da4feb。每次独立 HOME 与 XDG，证据按文件名分隔。把脚本放对应副本根目录，运行 `timeout 100 /tmp/Godot_v4.7.1-stable_linux.x86_64 --headless --path <副本> -s res://<脚本>`，套件在 tests/run_tests.gd 后追加 -- 和筛选词。

- #2282 原候选 check295.gd、新宿主 check295.gd 各退出 0。原候选筛选 test_qa_map_text_295 test_map_grid_text test_map_editor 退出 1，146 断言失败 0、跳过 0、未覆盖 1。隔离副本漏链接 test_map_grid_text.gd，补齐后仅补跑该词，96 项通过、跳过及未覆盖 0、退出 0。no/such/map.txt 为预期负例。
- #2284 新宿主 long244.gd、replay244.gd、筛选 test_qa_mod244_replay_max 均退出 0，套件失败、跳过、未覆盖均 0。
- 宿主 retqa.gd、hunterqa.gd、erqa.gd、erread.gd、vitqa.gd、condqa.gd、supplyqa.gd 均退出 0，探针按输出判定。部分进程退出有对象和资源未释放提示，日志保留，未归因为玩法错误。
- 未做完整阶段回归、双语多字号图形回归。真人体验、实机均未测。无候选合并或阶段放行。
