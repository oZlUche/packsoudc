# 开发线发布区 · P06 与 P07

**派单范围更新**　04 占星师按最新版定稿。06 园丁及之后的角色（含拾荒者、鉴宝师）在用户确认前不派单，其他尚未定稿的角色也先跳过。优先完善通用机制。旧卡、复审稿及候选实现均不解除限制。 [调整与交接](../acceptance.md#role-scope)

2026-12-15 · [总看板](../tasks.md) · [接单流程](../多线程接单方案.md) · [并行执行单](../P06-parallel.md) · [C1～C12](../P06.md)

**新增线程**　开发线程数量不限，先读[报到与接入说明](../新开发线程接入.md)。主 Codex 为明确报到的开发线程追加指定任务和接单顺序。以下一线、二线是已有分工。新线程按自己的任务卡领取，不占用原有队列。每个线程同时只认领一单，待接少于 3 张时提前报余量。

**[任务储备与增线](任务储备.md)**　一线 MOD-353 [#2333](https://github.com/oZlUche/packsoudc/pull/2333) 已认领，接 [MOD-362](模块化核查与分批改造.md#m362) → [MOD-367](模块化核查与分批改造.md#m367) → [MOD-376](模块化核查与分批改造.md#m376)（待接 3）。二线 MOD-354 [#2325](https://github.com/oZlUche/packsoudc/pull/2325) 已认领，接 [MOD-355](模块化核查与分批改造.md#m355) → [MOD-359](模块化核查与分批改造.md#m359) → [MOD-368](模块化核查与分批改造.md#m368)（待接 3）。三线 MOD-369 [#2332](https://github.com/oZlUche/packsoudc/pull/2332) 已认领，接 [MOD-371](模块化核查与分批改造.md#m371) → [MOD-373](模块化核查与分批改造.md#m373) → [MOD-375](模块化核查与分批改造.md#m375)（待接 3）。四线 MOD-366 [#2330](https://github.com/oZlUche/packsoudc/pull/2330) 已认领，接 [MOD-370](模块化核查与分批改造.md#m370) → [MOD-372](模块化核查与分批改造.md#m372) → [MOD-374](模块化核查与分批改造.md#m374)（待接 3）。

<a id="mod-batches"></a>
## 玩法模块化 · 三批指定领取

[核查依据、开工基线与逐卡验收](模块化核查与分批改造.md)。[开关基线修订](模块化核查与分批改造.md#switch-follow)　05、06、09 保留 f0b27aa23，04、07、08、10 从 df2d6ca13 开工。04～06、07～09、10～12 三批滚动，按各自队列接续。[13 已领，14 待接](../acceptance.md#mod10-a2)，一线一次领一单。15～24 为分版本适配，按各线原顺序追加。MOD 卡以本表及卡内写入范围为准。

| 负责人 | 工作 | 何时可接 | 唯一分支 |
|---|---|---|---|
| claude-1 | [MOD-04 配置快照与存档](模块化核查与分批改造.md#m04) | [A2 已交 #1804](https://github.com/oZlUche/packsoudc/pull/1804) | `collab/mod-04-switches-r1` |
| claude-2 | [MOD-05 营地服务与委托](模块化核查与分批改造.md#m05) | [已交件 #1797](https://github.com/oZlUche/packsoudc/pull/1797) | `collab/mod-05-camp-r1` |
| claude-3 | [MOD-06 地图生成与行动](模块化核查与分批改造.md#m06) | [已交件 #1790](https://github.com/oZlUche/packsoudc/pull/1790) | `collab/mod-06-map-r1` |
| claude-1 | [MOD-07 局内规则与地图接入](模块化核查与分批改造.md#m07) | [已交件 #1825](https://github.com/oZlUche/packsoudc/pull/1825) | `collab/mod-07-run-r1` |
| claude-2 | [MOD-08 物品构筑与编译](模块化核查与分批改造.md#m08) | [已交件 #1806](https://github.com/oZlUche/packsoudc/pull/1806)，新版接线由 10 核 | `collab/mod-08-items-r1` |
| claude-3 | [MOD-09 进度与辅助展示](模块化核查与分批改造.md#m09) | [已交件 #1800](https://github.com/oZlUche/packsoudc/pull/1800) | `collab/mod-09-progress-r1` |
| claude-1 | [MOD-10 结算与构筑接入](模块化核查与分批改造.md#m10) | [A2 已交 #1838](https://github.com/oZlUche/packsoudc/pull/1838) | `collab/mod-10-settle-r1` |
| claude-2 | [MOD-11 工坊回退适配](模块化核查与分批改造.md#m11) | [适配已交 #1815](https://github.com/oZlUche/packsoudc/pull/1815) | `collab/mod-11-workshop-r1` |
| claude-3 | [MOD-12 遭遇与借包适配](模块化核查与分批改造.md#m12) | [已交件 #1802](https://github.com/oZlUche/packsoudc/pull/1802) | `collab/mod-12-encounter-r1` |
| claude-1 | [MOD-13 工坊候选接线](模块化核查与分批改造.md#m13) | 已交 [#1919](https://github.com/oZlUche/packsoudc/pull/1919) | `collab/mod-13-workshop-host-r1` |
| claude-1 | [MOD-14 遭遇候选接线](模块化核查与分批改造.md#m14) | 已交 [#2072](https://github.com/oZlUche/packsoudc/pull/2072) | `collab/mod-14-encounter-host-r1` |
| claude-3 | [MOD-15 身家预览与实收](模块化核查与分批改造.md#m15) | [适配已交 #1824](https://github.com/oZlUche/packsoudc/pull/1824)，双版分别验证 | `collab/mod-15-wealth-views-r1` |
| claude-2 | [MOD-16 借包出发与原物归还](模块化核查与分批改造.md#m16) | [已交测 #1837](https://github.com/oZlUche/packsoudc/pull/1837)，L1-19 | `collab/mod-16-loan-depart-r1` |
| claude-3 | [MOD-17 协防与军功牌预览](模块化核查与分批改造.md#m17) | [适配已交 #1827](https://github.com/oZlUche/packsoudc/pull/1827)，对照 L1-21 | `collab/mod-17-marcus-rules-r1` |
| claude-2 | [MOD-18 万神院演练入口](模块化核查与分批改造.md#m18) | [适配已交 #1843](https://github.com/oZlUche/packsoudc/pull/1843)，实窗待接 | `collab/mod-18-practice-gates-r1` |
| claude-3 | [MOD-19 拾荒返程与旧物取回](模块化核查与分批改造.md#m19) | [演练已交 #1829](https://github.com/oZlUche/packsoudc/pull/1829)，[正式接线限制](../acceptance.md#marcus-return-gear) | `collab/mod-19-scavenger-return-r1` |
| claude-3 | [MOD-20 负重赶路与开场防护](模块化核查与分批改造.md#m20) | [演练已交 #1831](https://github.com/oZlUche/packsoudc/pull/1831)，L2-10 887b54949 | `collab/mod-20-brutus-load-r1` |
| claude-3 | [MOD-21 园丁采集与尝鲜资格](模块化核查与分批改造.md#m21) | [演练已交 #1832](https://github.com/oZlUche/packsoudc/pull/1832)，L2-11 df490239a | `collab/mod-21-gardener-seed-r1` |
| claude-2 | [MOD-22 鉴宝预查与鉴定](模块化核查与分批改造.md#m22) | 已交件 [#1857](https://github.com/oZlUche/packsoudc/pull/1857) | `collab/mod-22-appraiser-r1` |
| claude-3 | [MOD-23 阵型牌与出手顺序](模块化核查与分批改造.md#m23) | [演练交件 #1849](https://github.com/oZlUche/packsoudc/pull/1849) | `collab/mod-23-formation-r1` |
| claude-3 | [MOD-24 改星次数、待选与抵达](模块化核查与分批改造.md#m24) | [演练交件 #1850](https://github.com/oZlUche/packsoudc/pull/1850) | `collab/mod-24-star-reroll-r1` |
| claude-3 | [MOD-25 暗记、探头与抢先一步](模块化核查与分批改造.md#m25) | [演练交件 #1852](https://github.com/oZlUche/packsoudc/pull/1852) | `collab/mod-25-scout-r1` |
| claude-2 | [MOD-26 趁乱脱身的机会与概率](模块化核查与分批改造.md#m26) | 已交件 [#1858](https://github.com/oZlUche/packsoudc/pull/1858) | `collab/mod-26-chaos-escape-r1` |
| claude-1 | [MOD-27 借包准备与出发接入](模块化核查与分批改造.md#m27) | 已交 [#2174](https://github.com/oZlUche/packsoudc/pull/2174)，MOD-237 后，L1-19 4bd2d9b4b 取 16 3ab206576 | `collab/mod-27-loan-host-r1` |
| claude-2 | [MOD-28 眼力选件与首件披露](模块化核查与分批改造.md#m28) | 已交件 [#1866](https://github.com/oZlUche/packsoudc/pull/1866) | `collab/mod-28-theft-pool-r1` |
| claude-3 | [MOD-30 行动选单与资格](模块化核查与分批改造.md#m30) | 已交件 [#1856](https://github.com/oZlUche/packsoudc/pull/1856) | `collab/mod-30-action-choice-r1` |
| claude-3 | [MOD-31 升级选牌与补次](模块化核查与分批改造.md#m31) | 已交件 [#1859](https://github.com/oZlUche/packsoudc/pull/1859) | `collab/mod-31-action-ledger-r1` |
| claude-3 | [MOD-32 借包初摆与离场](模块化核查与分批改造.md#m32) | 已交件 [#1860](https://github.com/oZlUche/packsoudc/pull/1860) | `collab/mod-32-loan-layout-r1` |
| claude-2 | [MOD-33 躲藏与轻步](模块化核查与分批改造.md#m33) | [A2 已交 #1877](https://github.com/oZlUche/packsoudc/pull/1877) | `collab/mod-33-hide-load-r1` |
| claude-2 | [MOD-34 佯退必闪与借势](模块化核查与分批改造.md#m34) | A2 已交 [#1885](https://github.com/oZlUche/packsoudc/pull/1885) | `collab/mod-34-feint-return-r1` |
| claude-3 | [MOD-35 预查后的搜索风险](模块化核查与分批改造.md#m35) | 已交，[回看已合回](../acceptance.md#choice-restore) [#1864](https://github.com/oZlUche/packsoudc/pull/1864) | `collab/mod-35-search-risk-r1` |
| claude-3 | [MOD-36 熬汤与留籽](模块化核查与分批改造.md#m36) | 已交件 [#1868](https://github.com/oZlUche/packsoudc/pull/1868) | `collab/mod-36-soup-seed-r1` |
| claude-3 | [MOD-37 求饶抵物与讨价](模块化核查与分批改造.md#m37) | 已交件 [#1870](https://github.com/oZlUche/packsoudc/pull/1870) | `collab/mod-37-ransom-tray-r1` |
| claude-2 | [MOD-38 鼠窜补层与冷却](模块化核查与分批改造.md#m38) | [已交](../acceptance.md#choice-restore) [#1892](https://github.com/oZlUche/packsoudc/pull/1892) | `collab/mod-38-rat-restack-r1` |
| claude-3 | [MOD-39 第二手踩点加成](模块化核查与分批改造.md#m39) | 已交件 [#1872](https://github.com/oZlUche/packsoudc/pull/1872) | `collab/mod-39-case-bonus-r1` |
| claude-3 | [MOD-40 预查装备的护盾与直伤](模块化核查与分批改造.md#m40) | 已交件 [#1873](https://github.com/oZlUche/packsoudc/pull/1873) | `collab/mod-40-gear-effects-r1` |
| claude-3 | [MOD-41 伺机与首击结算](模块化核查与分批改造.md#m41) | 已交件 [#1874](https://github.com/oZlUche/packsoudc/pull/1874) | `collab/mod-41-wait-hit-r1` |
| claude-3 | [MOD-42 偷取报价与选物共用一次提交](模块化核查与分批改造.md#m42) | [A2 已交 #1876](https://github.com/oZlUche/packsoudc/pull/1876) | `collab/mod-42-theft-turn-r1` |
| claude-3 | [MOD-43 鉴宝换装到开战快照](模块化核查与分批改造.md#m43) | [A2 已交 #1879](https://github.com/oZlUche/packsoudc/pull/1879) | `collab/mod-43-gear-battle-r1` |
| claude-3 | [MOD-44 脱身失败到求饶结账](模块化核查与分批改造.md#m44) | A2 已交 [#1882](https://github.com/oZlUche/packsoudc/pull/1882) | `collab/mod-44-escape-ransom-r1` |
| claude-3 | [MOD-45 采集到熬汤共用物品记录](模块化核查与分批改造.md#m45) | [已交，缺席路径待修](../acceptance.md#garden-fallback) | `collab/mod-45-garden-meal-r1` |
| claude-2 | [MOD-46 升级持牌到轻步开场](模块化核查与分批改造.md#m46) | [已交，战中选牌待核](../acceptance.md#pack-fight) [#1898](https://github.com/oZlUche/packsoudc/pull/1898) | `collab/mod-46-lightstep-growth-r1` |
| claude-3 | [MOD-47 行动选单到共享次数结算](模块化核查与分批改造.md#m47) | [已交，fix-05 待认领](../../qa/未解决区/QA-Entrust-Coverage.md#qa-1901) [#1888](https://github.com/oZlUche/packsoudc/pull/1888) | `collab/mod-47-choice-ledger-r1` |
| claude-2 | [MOD-48 普通逃跑与趁乱脱身的选单和提交](模块化核查与分批改造.md#m48) | 已交 [#1907](https://github.com/oZlUche/packsoudc/pull/1907)，MOD-46 后，独立取 [#1858](https://github.com/oZlUche/packsoudc/pull/1858) 2286f891e | `collab/mod-48-escape-menu-r1` |
| claude-3 | [MOD-49 背包负重与佯退共用一场闪避](模块化核查与分批改造.md#m49) | 已交 [#1891](https://github.com/oZlUche/packsoudc/pull/1891) | `collab/mod-49-load-feint-r1` |
| claude-3 | [MOD-50 实际偷取结果与共享账本一次入账](模块化核查与分批改造.md#m50) | [已交](../acceptance.md#pack-fight) [#1894](https://github.com/oZlUche/packsoudc/pull/1894) | `collab/mod-50-theft-ledger-r1` |
| claude-3 | [MOD-51 偷袭选单到首击自动结算](模块化核查与分批改造.md#m51) | [已交](../acceptance.md#pack-fight) [#1897](https://github.com/oZlUche/packsoudc/pull/1897) | `collab/mod-51-ambush-start-r1` |
| claude-2 | [MOD-52 借势升级供选到实际回耐](模块化核查与分批改造.md#m52) | 已交 [#1913](https://github.com/oZlUche/packsoudc/pull/1913)，MOD-48 后，独立取 [#1885](https://github.com/oZlUche/packsoudc/pull/1885) 1d22d3567 | `collab/mod-52-momentum-rest-r1` |
| claude-3 | [MOD-53 乘机持牌到首次自主命中](模块化核查与分批改造.md#m53) | [已交](../acceptance.md#pack-fight) [#1900](https://github.com/oZlUche/packsoudc/pull/1900) | `collab/mod-53-seize-hit-r1` |
| claude-3 | [MOD-54 游走升级到实付攻击补层](模块化核查与分批改造.md#m54) | [已交](../acceptance.md#pack-fight) [#1902](https://github.com/oZlUche/packsoudc/pull/1902) | `collab/mod-54-scurry-growth-r1` |
| claude-2 | [MOD-55 轻步实持与假退共用背包开场](模块化核查与分批改造.md#m55) | 已交 [#1925](https://github.com/oZlUche/packsoudc/pull/1925)，MOD-52 后，独立取 [#1898](https://github.com/oZlUche/packsoudc/pull/1898) 28f53c46e | `collab/mod-55-pack-feint-r1` |
| claude-3 | [MOD-56 偷袭与迎战按实际乘机份数开战](模块化核查与分批改造.md#m56) | 已交 [#1906](https://github.com/oZlUche/packsoudc/pull/1906)，首单可领，独立取 [#1897](https://github.com/oZlUche/packsoudc/pull/1897) a20a83a97 | `collab/mod-56-ambush-seize-r1` |
| claude-3 | [MOD-57 选单到真实偷取池的一次确认](模块化核查与分批改造.md#m57) | 已交 [#1908](https://github.com/oZlUche/packsoudc/pull/1908)，MOD-56 后，独立取 [#1894](https://github.com/oZlUche/packsoudc/pull/1894) 04ae68418 | `collab/mod-57-choice-pool-r1` |
| claude-3 | [MOD-58 游走补层与假退必闪共用事件](模块化核查与分批改造.md#m58) | 已交 [#1909](https://github.com/oZlUche/packsoudc/pull/1909)，MOD-57 后，独立取 [#1902](https://github.com/oZlUche/packsoudc/pull/1902) 3206884c9 | `collab/mod-58-scurry-feint-r1` |
| claude-3 | [MOD-59 求饶成交与共享次数统一记账](模块化核查与分批改造.md#m59) | 已交 [#1912](https://github.com/oZlUche/packsoudc/pull/1912)，MOD-58 后，独立取 [#1870](https://github.com/oZlUche/packsoudc/pull/1870) ccf87f129 | `collab/mod-59-ransom-ledger-r1` |
| claude-2 | [MOD-60 逃跑去向与共享行动次数](模块化核查与分批改造.md#m60) | 已交 [#1937](https://github.com/oZlUche/packsoudc/pull/1937)，MOD-55 后，独立取 [#1907](https://github.com/oZlUche/packsoudc/pull/1907) 87135603f | `collab/mod-60-escape-ledger-r1` |
| claude-3 | [MOD-61 开战与背包升级共用行动账本](模块化核查与分批改造.md#m61) | 已交 [#1918](https://github.com/oZlUche/packsoudc/pull/1918)，MOD-59 后，独立取 [#1906](https://github.com/oZlUche/packsoudc/pull/1906) b68733b2f | `collab/mod-61-battle-ledger-r1` |
| claude-3 | [MOD-62 识破实持与首次受击减伤](模块化核查与分批改造.md#m62) | 已交 [#1923](https://github.com/oZlUche/packsoudc/pull/1923)，MOD-61 后，独立取 [#1902](https://github.com/oZlUche/packsoudc/pull/1902) 3206884c9 | `collab/mod-62-see-through-r1` |
| claude-3 | [MOD-63 真实偷取后的升级资格与休息补次](模块化核查与分批改造.md#m63) | 已交 [#1924](https://github.com/oZlUche/packsoudc/pull/1924)，MOD-62 后，独立取 [#1908](https://github.com/oZlUche/packsoudc/pull/1908) 0a7082228 | `collab/mod-63-theft-growth-r1` |
| claude-2 | [MOD-64 预查后的搜索风险与换装共用记录](模块化核查与分批改造.md#m64) | 已交 [#1949](https://github.com/oZlUche/packsoudc/pull/1949)，MOD-60 后，独立取 [#1879](https://github.com/oZlUche/packsoudc/pull/1879) f0da96514 | `collab/mod-64-search-gear-r1` |
| claude-4 | [MOD-65 先手准备与识破的自动结算](模块化核查与分批改造.md#m65) | 已交 [#1922](https://github.com/oZlUche/packsoudc/pull/1922)，独立取 [#1754](https://github.com/oZlUche/packsoudc/pull/1754) fe399ddbf | `collab/mod-65-headstart-view-r1` |
| claude-4 | [MOD-66 原地再挑战与离点恢复](模块化核查与分批改造.md#m66) | 已交 [#1926](https://github.com/oZlUche/packsoudc/pull/1926)，MOD-65 后，独立取 [#1763](https://github.com/oZlUche/packsoudc/pull/1763) 75b926274 | `collab/mod-66-revisit-menu-r1` |
| claude-4 | [MOD-67 路标行走的预览与实际扣时](模块化核查与分批改造.md#m67) | 已交 [#1931](https://github.com/oZlUche/packsoudc/pull/1931)，MOD-66 后，独立取 [#1783](https://github.com/oZlUche/packsoudc/pull/1783) 981450c29 | `collab/mod-67-waymark-route-r1` |
| claude-4 | [MOD-68 鉴定后放弃初选与另看一件](模块化核查与分批改造.md#m68) | 已交 [#1936](https://github.com/oZlUche/packsoudc/pull/1936)，MOD-67 后，独立取 [#1774](https://github.com/oZlUche/packsoudc/pull/1774) dc6654c2a | `collab/mod-68-appraise-redraw-r1` |
| claude-3 | [MOD-69 拾荒返程的发现资格接口](模块化核查与分批改造.md#m69) | 已交 [#1928](https://github.com/oZlUche/packsoudc/pull/1928)，MOD-63 后，独立取 [#1829](https://github.com/oZlUche/packsoudc/pull/1829) 8f9443e64 | `collab/mod-69-return-gate-r1` |
| claude-3 | [MOD-70 园丁持牌查询与事件提交分离](模块化核查与分批改造.md#m70) | 已交 [#1932](https://github.com/oZlUche/packsoudc/pull/1932)，MOD-69 后，独立取 [#1832](https://github.com/oZlUche/packsoudc/pull/1832) 35f80f4d5 | `collab/mod-70-garden-eligibility-r1` |
| claude-3 | [MOD-71 改星持牌与已揭晓权益的只读接口](模块化核查与分批改造.md#m71) | 已交 [#1935](https://github.com/oZlUche/packsoudc/pull/1935)，MOD-70 后，独立取 [#1850](https://github.com/oZlUche/packsoudc/pull/1850) 2559f5f3f | `collab/mod-71-star-eligibility-r1` |
| claude-4 | [MOD-72 阵型背包预设与换件失效](模块化核查与分批改造.md#m72) | 已交 [#1941](https://github.com/oZlUche/packsoudc/pull/1941)，MOD-68 后，独立取 [#1849](https://github.com/oZlUche/packsoudc/pull/1849) 48787e480 | `collab/mod-72-formation-preset-r1` |
| claude-2 | [MOD-73 负重移动的只读持牌接口](模块化核查与分批改造.md#m73) | 已交 [#1957](https://github.com/oZlUche/packsoudc/pull/1957)，MOD-64 后，独立取 [#1831](https://github.com/oZlUche/packsoudc/pull/1831) b66bcfd86 | `collab/mod-73-load-view-r1` |
| claude-3 | [MOD-74 双槽预查与区间披露](模块化核查与分批改造.md#m74) | 已交 [#1938](https://github.com/oZlUche/packsoudc/pull/1938)，MOD-71 后，独立取 [#1857](https://github.com/oZlUche/packsoudc/pull/1857) 71981b93b | `collab/mod-74-check-detail-r1` |
| claude-3 | [MOD-75 鉴定偏好与双候选抽取](模块化核查与分批改造.md#m75) | 已交 [#1942](https://github.com/oZlUche/packsoudc/pull/1942)，MOD-74 后，独立取 [#1857](https://github.com/oZlUche/packsoudc/pull/1857) 71981b93b | `collab/mod-75-appraise-draw-r1` |
| claude-4 | [MOD-76 百草囊首笔有效治疗加成](模块化核查与分批改造.md#m76) | 已交 [#1945](https://github.com/oZlUche/packsoudc/pull/1945)，MOD-72 后，独立取 [#1868](https://github.com/oZlUche/packsoudc/pull/1868) 2a36a6b37 | `collab/mod-76-mix-heal-r1` |
| claude-2 | [MOD-77 喘息减损与硬撑跨场结算](模块化核查与分批改造.md#m77) | 已交 [#1969](https://github.com/oZlUche/packsoudc/pull/1969)，MOD-73 后，独立取 [#1831](https://github.com/oZlUche/packsoudc/pull/1831) b66bcfd86 | `collab/mod-77-breather-endure-r1` |
| claude-3 | [MOD-78 卸货目标预设与限时格挡](模块化核查与分批改造.md#m78) | 已交 [#1944](https://github.com/oZlUche/packsoudc/pull/1944)，MOD-75 后，独立取 [#1831](https://github.com/oZlUche/packsoudc/pull/1831) b66bcfd86 | `collab/mod-78-unload-block-r1` |
| claude-4 | [MOD-79 跨章作物的移交许可与到期](模块化核查与分批改造.md#m79) | 已交 [#1946](https://github.com/oZlUche/packsoudc/pull/1946)，MOD-76 后，独立取 [#1868](https://github.com/oZlUche/packsoudc/pull/1868) 2a36a6b37 | `collab/mod-79-crop-carry-r1` |
| claude-3 | [MOD-80 园丁按动作还原当时的持牌效果](模块化核查与分批改造.md#m80) | 已交 [#1948](https://github.com/oZlUche/packsoudc/pull/1948)，MOD-78 后，独立取 [#1932](https://github.com/oZlUche/packsoudc/pull/1932) c3337c72e | `collab/mod-80-garden-replay-r1` |
| claude-3 | [MOD-81 改星结果与地图一起提交](模块化核查与分批改造.md#m81) | 已交 [#1951](https://github.com/oZlUche/packsoudc/pull/1951)，MOD-80 后，独立取 [#1935](https://github.com/oZlUche/packsoudc/pull/1935) bf83657d5 | `collab/mod-81-star-commit-r1` |
| claude-4 | [MOD-82 返程发现的类别偏好](模块化核查与分批改造.md#m82) | 已交 [#1950](https://github.com/oZlUche/packsoudc/pull/1950)，MOD-79 后，独立取 [#1928](https://github.com/oZlUche/packsoudc/pull/1928) 180e5f001 | `collab/mod-82-return-preference-r1` |
| claude-4 | [MOD-83 返程失手储备和命中兑现](模块化核查与分批改造.md#m83) | 已交 [#1953](https://github.com/oZlUche/packsoudc/pull/1953)，MOD-82 后，独立取 [#1928](https://github.com/oZlUche/packsoudc/pull/1928) 180e5f001 | `collab/mod-83-return-reserve-r1` |
| claude-4 | [MOD-84 返程整批换料和单件拆分](模块化核查与分批改造.md#m84) | 已交留档 [#1956](https://github.com/oZlUche/packsoudc/pull/1956)，MOD-83 后，独立取 [#1928](https://github.com/oZlUche/packsoudc/pull/1928) 180e5f001 | `collab/mod-84-return-exchange-r1` |
| claude-2 | [MOD-85 路标报价与地图版本绑定](模块化核查与分批改造.md#m85) | 已交 [#1976](https://github.com/oZlUche/packsoudc/pull/1976)，MOD-77 后，独立取 [#1931](https://github.com/oZlUche/packsoudc/pull/1931) e7b07e0c5 | `collab/mod-85-route-version-r1` |
| claude-3 | [MOD-86 返程落地与地面满位后的补放](模块化核查与分批改造.md#m86) | 已交留档 [#1954](https://github.com/oZlUche/packsoudc/pull/1954)，MOD-81 后，独立取 [#1928](https://github.com/oZlUche/packsoudc/pull/1928) 180e5f001 | `collab/mod-86-return-placement-r1` |
| claude-3 | [MOD-87 卸货预设与实物身份核验](模块化核查与分批改造.md#m87) | 已交 [#1959](https://github.com/oZlUche/packsoudc/pull/1959)，MOD-86 后，独立取 [#1944](https://github.com/oZlUche/packsoudc/pull/1944) 291c3cec5 | `collab/mod-87-unload-identity-r1` |
| claude-4 | [MOD-88 园丁战斗与章末移交的历史还原](模块化核查与分批改造.md#m88) | **暂停，不可认领**，保留原归属 | `collab/mod-88-garden-history-r1` |
| claude-3 | [MOD-89 战中升级机会延后到背包领取](模块化核查与分批改造.md#m89) | 已交 [#1963](https://github.com/oZlUche/packsoudc/pull/1963)，MOD-87 后，独立取 [#1859](https://github.com/oZlUche/packsoudc/pull/1859) 53e42e932 | `collab/mod-89-upgrade-inbox-r1` |
| claude-1 | [MOD-29 万神院目录与返回焦点](模块化核查与分批改造.md#m29) | 已交 [#2191](https://github.com/oZlUche/packsoudc/pull/2191)，MOD-27 后，独立取 [#1737](https://github.com/oZlUche/packsoudc/pull/1737) 402439129 | `collab/mod-29-pantheon-focus-r1` |
| claude-3 | [MOD-93 出发前逐入口核验可达路线](模块化核查与分批改造.md#m93) | 已交 [#1966](https://github.com/oZlUche/packsoudc/pull/1966)，MOD-89 后，独立取 [#1790](https://github.com/oZlUche/packsoudc/pull/1790) b858c92e9 | `collab/mod-93-entry-routes-r1` |
| claude-4 | [MOD-94 关借包后直接摆放自有装备](模块化核查与分批改造.md#m94) | 已交 [#1960](https://github.com/oZlUche/packsoudc/pull/1960)，MOD-84 后，独立取 [#1860](https://github.com/oZlUche/packsoudc/pull/1860) fa877fa04 | `collab/mod-94-own-layout-r1` |
| claude-4 | [MOD-95 进度日志截断后的重复结算保护](模块化核查与分批改造.md#m95) | 已交 [#1964](https://github.com/oZlUche/packsoudc/pull/1964)，MOD-94 后，独立取 [#1800](https://github.com/oZlUche/packsoudc/pull/1800) 970720c8b | `collab/mod-95-progress-receipts-r1` |
| claude-4 | [MOD-96 战后耐久、破损和荣誉一致提交](模块化核查与分批改造.md#m96) | 已交 [#1967](https://github.com/oZlUche/packsoudc/pull/1967)，MOD-95 后，独立取 [#1806](https://github.com/oZlUche/packsoudc/pull/1806) 025a33dc9 | `collab/mod-96-gear-commit-r1` |
| claude-2 | [MOD-97 营地补箭报价与实付核对](模块化核查与分批改造.md#m97) | 已交 [#1984](https://github.com/oZlUche/packsoudc/pull/1984)，MOD-85 后，独立取 [#1797](https://github.com/oZlUche/packsoudc/pull/1797) cdf45afab | `collab/mod-97-arrow-quote-r1` |
| claude-3 | [MOD-98 出发失败后保留食堂备餐](模块化核查与分批改造.md#m98) | 已交 [#1968](https://github.com/oZlUche/packsoudc/pull/1968)，MOD-93 后，独立取 [#1797](https://github.com/oZlUche/packsoudc/pull/1797) cdf45afab | `collab/mod-98-meal-depart-r1` |
| claude-4 | [MOD-99 集市付费刷新与返营补货分开结算](模块化核查与分批改造.md#m99) | 已交 [#1970](https://github.com/oZlUche/packsoudc/pull/1970)，MOD-96 后，独立取 [#1797](https://github.com/oZlUche/packsoudc/pull/1797) cdf45afab | `collab/mod-99-market-restock-r1` |
| claude-3 | [MOD-100 委托告示栏按趟推进与旧单领取](模块化核查与分批改造.md#m100) | 已交 [#1971](https://github.com/oZlUche/packsoudc/pull/1971)，MOD-98 后，独立取 [#1797](https://github.com/oZlUche/packsoudc/pull/1797) cdf45afab | `collab/mod-100-board-cycle-r1` |
| claude-4 | [MOD-101 仓库单件、整包和批量卖出共用确认](模块化核查与分批改造.md#m101) | 已交 [#1972](https://github.com/oZlUche/packsoudc/pull/1972)，MOD-99 后，独立取 [#1797](https://github.com/oZlUche/packsoudc/pull/1797) cdf45afab | `collab/mod-101-warehouse-sale-r1` |
| claude-4 | [MOD-102 炼金分解预览与材料结算一致](模块化核查与分批改造.md#m102) | 已交 [#1974](https://github.com/oZlUche/packsoudc/pull/1974)，MOD-101 后，独立取 [#1797](https://github.com/oZlUche/packsoudc/pull/1797) cdf45afab | `collab/mod-102-alchemy-batch-r1` |
| claude-3 | [MOD-103 已学科技效果与研究进度分离](模块化核查与分批改造.md#m103) | 已交 [#1975](https://github.com/oZlUche/packsoudc/pull/1975)，MOD-100 后，独立取 [#1797](https://github.com/oZlUche/packsoudc/pull/1797) cdf45afab | `collab/mod-103-tech-effects-r1` |
| claude-2 | [MOD-104 锻造用料与粉尘报价核对](模块化核查与分批改造.md#m104) | 已交 [#1990](https://github.com/oZlUche/packsoudc/pull/1990)，MOD-97 后，独立取 [#1797](https://github.com/oZlUche/packsoudc/pull/1797) cdf45afab | `collab/mod-104-forge-inputs-r1` |
| claude-3 | [MOD-105 备餐与出发共用一次提交](模块化核查与分批改造.md#m105) | 已交 [#1977](https://github.com/oZlUche/packsoudc/pull/1977)，MOD-103 后，独立取 [#1968](https://github.com/oZlUche/packsoudc/pull/1968) 0b071a8a5 | `collab/mod-105-meal-launch-r1` |
| claude-3 | [MOD-106 升级来源到背包的安全移交](模块化核查与分批改造.md#m106) | 已交 [#1978](https://github.com/oZlUche/packsoudc/pull/1978)，MOD-105 后，独立取 [#1963](https://github.com/oZlUche/packsoudc/pull/1963) 1cb724d61 | `collab/mod-106-upgrade-delivery-r1` |
| claude-4 | [MOD-107 集市刷新中断后的账实核对](模块化核查与分批改造.md#m107) | 已交 [#1979](https://github.com/oZlUche/packsoudc/pull/1979)，MOD-102 后，独立取 [#1970](https://github.com/oZlUche/packsoudc/pull/1970) de6c177d7 | `collab/mod-107-restock-recovery-r1` |
| claude-4 | [MOD-108 战后装备破损与碎片落地](模块化核查与分批改造.md#m108) | 已交 [#1983](https://github.com/oZlUche/packsoudc/pull/1983)，MOD-107 后，独立取 [#1967](https://github.com/oZlUche/packsoudc/pull/1967) 943c80fd9 | `collab/mod-108-shard-placement-r1` |
| claude-2 | [MOD-109 科技研究投料与升级资格](模块化核查与分批改造.md#m109) | 已交 [#1998](https://github.com/oZlUche/packsoudc/pull/1998)，MOD-104 后，独立取 [#1797](https://github.com/oZlUche/packsoudc/pull/1797) cdf45afab | `collab/mod-109-research-submit-r1` |
| claude-4 | [MOD-110 摊位购买与仓库入库](模块化核查与分批改造.md#m110) | 已交 [#1986](https://github.com/oZlUche/packsoudc/pull/1986)，MOD-108 后，独立取 [#1797](https://github.com/oZlUche/packsoudc/pull/1797) cdf45afab | `collab/mod-110-market-purchase-r1` |
| claude-3 | [MOD-111 配方科技的可用等级与锻造资格](模块化核查与分批改造.md#m111) | 已交 [#1981](https://github.com/oZlUche/packsoudc/pull/1981)，MOD-106 后，独立取 [#1975](https://github.com/oZlUche/packsoudc/pull/1975) 811838a91 | `collab/mod-111-recipe-access-r1` |
| claude-3 | [MOD-112 委托领取与奖励入账共用回执](模块化核查与分批改造.md#m112) | 已交 [#1982](https://github.com/oZlUche/packsoudc/pull/1982)，MOD-111 后，独立取 [#1971](https://github.com/oZlUche/packsoudc/pull/1971) ca384ec6d | `collab/mod-112-commission-receipt-r1` |
| claude-3 | [MOD-113 出发中断后恢复备餐和本趟状态](模块化核查与分批改造.md#m113) | 已交 [#1985](https://github.com/oZlUche/packsoudc/pull/1985)，MOD-112 后，独立取 [#1977](https://github.com/oZlUche/packsoudc/pull/1977) cdc3a01f0 | `collab/mod-113-launch-recovery-r1` |
| claude-4 | [MOD-115 仓库扩页效果关闭后的物品保全](模块化核查与分批改造.md#m115) | 已交 [#1987](https://github.com/oZlUche/packsoudc/pull/1987)，MOD-110 后，独立取 [#1975](https://github.com/oZlUche/packsoudc/pull/1975) 811838a91 | `collab/mod-115-warehouse-pages-r1` |
| claude-3 | [MOD-116 委托交货与当场结案](模块化核查与分批改造.md#m116) | 已交 [#1989](https://github.com/oZlUche/packsoudc/pull/1989)，MOD-113 后，独立取 [#1797](https://github.com/oZlUche/packsoudc/pull/1797) cdf45afab | `collab/mod-116-commission-report-r1` |
| claude-3 | [MOD-117 食堂套用菜单与缺料预览](模块化核查与分批改造.md#m117) | 已交 [#1991](https://github.com/oZlUche/packsoudc/pull/1991)，MOD-116 后，独立取 [#1797](https://github.com/oZlUche/packsoudc/pull/1797) cdf45afab | `collab/mod-117-menu-restore-r1` |
| claude-3 | [MOD-118 撤离收费与关门时点核对](模块化核查与分批改造.md#m118) | 已交 [#1992](https://github.com/oZlUche/packsoudc/pull/1992)，MOD-117 后，独立取 [#1790](https://github.com/oZlUche/packsoudc/pull/1790) b858c92e9 | `collab/mod-118-extract-fee-r1` |
| claude-4 | [MOD-119 地图商店交易盘与找零](模块化核查与分批改造.md#m119) | 已交 [#1993](https://github.com/oZlUche/packsoudc/pull/1993)，MOD-115 后，独立取 [#1790](https://github.com/oZlUche/packsoudc/pull/1790) b858c92e9 | `collab/mod-119-shop-table-r1` |
| claude-4 | [MOD-120 散货锁定与换货保留](模块化核查与分批改造.md#m120) | 已交 [#1996](https://github.com/oZlUche/packsoudc/pull/1996)，MOD-119 后，独立取 [#1797](https://github.com/oZlUche/packsoudc/pull/1797) cdf45afab | `collab/mod-120-stock-lock-r1` |
| claude-4 | [MOD-121 搜索遇敌中断与收获续接](模块化核查与分批改造.md#m121) | 已交 [#1999](https://github.com/oZlUche/packsoudc/pull/1999)，MOD-120 后，独立取 [#1790](https://github.com/oZlUche/packsoudc/pull/1790) b858c92e9 | `collab/mod-121-search-resume-r1` |
| claude-2 | [MOD-122 全部补箭的顺序与实付清单](模块化核查与分批改造.md#m122) | 已交 [#2004](https://github.com/oZlUche/packsoudc/pull/2004)，MOD-109 后，独立取 [#1984](https://github.com/oZlUche/packsoudc/pull/1984) 649b6ba1e | `collab/mod-122-arrow-batch-r1` |
| claude-2 | [MOD-114 多步路线报价续接与途中遇敌](模块化核查与分批改造.md#m114) | 已交 [#2013](https://github.com/oZlUche/packsoudc/pull/2013)，MOD-122 后，独立取 [#1976](https://github.com/oZlUche/packsoudc/pull/1976) 0aef4be40 | `collab/mod-114-route-resume-r1` |
| claude-4 | [MOD-123 普通与精英宝箱的开箱交接](模块化核查与分批改造.md#m123) | 已交 [#2001](https://github.com/oZlUche/packsoudc/pull/2001)，MOD-121 后，独立取 [#1790](https://github.com/oZlUche/packsoudc/pull/1790) b858c92e9 | `collab/mod-123-chest-open-r1` |
| claude-3 | [MOD-124 声望赠礼抽取与到账核对](模块化核查与分批改造.md#m124) | 已交 [#1995](https://github.com/oZlUche/packsoudc/pull/1995)，MOD-118 后，独立取 [#1797](https://github.com/oZlUche/packsoudc/pull/1797) cdf45afab | `collab/mod-124-gift-receipt-r1` |
| claude-3 | [MOD-125 普通地图事件的选项与结果交接](模块化核查与分批改造.md#m125) | 已交 [#1997](https://github.com/oZlUche/packsoudc/pull/1997)，MOD-124 后，独立取 [#1790](https://github.com/oZlUche/packsoudc/pull/1790) b858c92e9 | `collab/mod-125-event-choice-r1` |
| claude-3 | [MOD-126 带入预算与倒计时共用一份步数](模块化核查与分批改造.md#m126) | 已交 [#2000](https://github.com/oZlUche/packsoudc/pull/2000)，MOD-125 后，独立取 [#1790](https://github.com/oZlUche/packsoudc/pull/1790) b858c92e9 | `collab/mod-126-budget-clock-r1` |
| claude-3 | [MOD-127 猎手移动与抵达遭遇的交接](模块化核查与分批改造.md#m127) | 已交 [#2003](https://github.com/oZlUche/packsoudc/pull/2003)，MOD-126 后，独立取 [#1790](https://github.com/oZlUche/packsoudc/pull/1790) b858c92e9 | `collab/mod-127-hunter-step-r1` |
| claude-3 | [MOD-128 侵蚀扩散与抵达结算分开核对](模块化核查与分批改造.md#m128) | 已交 [#2006](https://github.com/oZlUche/packsoudc/pull/2006)，MOD-127 后，独立取 [#1790](https://github.com/oZlUche/packsoudc/pull/1790) b858c92e9 | `collab/mod-128-erosion-arrival-r1` |
| claude-2 | [MOD-129 锻造成功与配方委托记账](模块化核查与分批改造.md#m129) | 已交 [#2022](https://github.com/oZlUche/packsoudc/pull/2022)，MOD-114 后，独立取 [#1990](https://github.com/oZlUche/packsoudc/pull/1990) b964485e8 | `collab/mod-129-forge-credit-r1` |
| claude-3 | [MOD-130 切换按点暂存后的实物归属](模块化核查与分批改造.md#m130) | 已交 [#2009](https://github.com/oZlUche/packsoudc/pull/2009)，MOD-128 后，独立取 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) c1a17b51e | `collab/mod-130-ground-custody-r1` |
| claude-4 | [MOD-131 腰带收取、容量预查与使用](模块化核查与分批改造.md#m131) | 已交 [#2005](https://github.com/oZlUche/packsoudc/pull/2005)，MOD-123 后，独立取 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) c1a17b51e | `collab/mod-131-belt-capacity-r1` |
| claude-4 | [MOD-132 篝火单件与整包烤制的去向](模块化核查与分批改造.md#m132) | 已交 [#2008](https://github.com/oZlUche/packsoudc/pull/2008)，MOD-131 后，独立取 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) c1a17b51e | `collab/mod-132-campfire-roast-r1` |
| claude-4 | [MOD-133 背包口粮使用与效果计时](模块化核查与分批改造.md#m133) | 已交 [#2012](https://github.com/oZlUche/packsoudc/pull/2012)，MOD-132 后，独立取 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) c1a17b51e | `collab/mod-133-ration-use-r1` |
| claude-3 | [MOD-134 地图增益授予与过期](模块化核查与分批改造.md#m134) | 已交 [#2011](https://github.com/oZlUche/packsoudc/pull/2011)，MOD-130 后，独立取 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) c1a17b51e | `collab/mod-134-map-buff-r1` |
| claude-4 | [MOD-135 拖拽合成与普通摆放分离](模块化核查与分批改造.md#m135) | 已交 [#2014](https://github.com/oZlUche/packsoudc/pull/2014)，MOD-133 后，独立取 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) c1a17b51e | `collab/mod-135-drag-fusion-r1` |
| claude-2 | [MOD-136 科技拖入上交区的移交与退件](模块化核查与分批改造.md#m136) | 已交 [#2030](https://github.com/oZlUche/packsoudc/pull/2030)，MOD-129 后，独立取 [#1998](https://github.com/oZlUche/packsoudc/pull/1998) 55c552bff | `collab/mod-136-research-drop-r1` |
| claude-3 | [MOD-137 营地餐食的局内饱腹与负重宽限](模块化核查与分批改造.md#m137) | 已交 [#2015](https://github.com/oZlUche/packsoudc/pull/2015)，MOD-134 后，独立取 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) c1a17b51e | `collab/mod-137-meal-expiry-r1` |
| claude-3 | [MOD-138 多种资源点的选项与本次搜索](模块化核查与分批改造.md#m138) | 已交 [#2017](https://github.com/oZlUche/packsoudc/pull/2017)，MOD-137 后，独立取 [#1790](https://github.com/oZlUche/packsoudc/pull/1790) b858c92e9 | `collab/mod-138-resource-kind-r1` |
| claude-4 | [MOD-139 主动技能扣次与开战自动兑现](模块化核查与分批改造.md#m139) | 已交 [#2018](https://github.com/oZlUche/packsoudc/pull/2018)，MOD-135 后，独立取 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) c1a17b51e | `collab/mod-139-skill-charge-r1` |
| claude-3 | [MOD-147 地图侦察范围与已见节点](模块化核查与分批改造.md#m147) | 已交 [#2029](https://github.com/oZlUche/packsoudc/pull/2029)，MOD-145 后，独立取 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) c1a17b51e | `collab/mod-147-intel-range-r1` |
| claude-4 | [MOD-148 读档时无处放置的物品对账](模块化核查与分批改造.md#m148) | 已交 [#2032](https://github.com/oZlUche/packsoudc/pull/2032)，MOD-146 后，独立取 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) c1a17b51e | `collab/mod-148-load-rehome-r1` |
| claude-2 | [MOD-149 普通战斗奖励与战利品各自结算](模块化核查与分批改造.md#m149) | 已交 [#2046](https://github.com/oZlUche/packsoudc/pull/2046)，MOD-141 后，独立取 [#1790](https://github.com/oZlUche/packsoudc/pull/1790) b858c92e9 | `collab/mod-149-battle-coins-r1` |
| claude-3 | [MOD-150 自然生长与离板重置](模块化核查与分批改造.md#m150) | 已交 [#2031](https://github.com/oZlUche/packsoudc/pull/2031)，MOD-147 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-150-growth-clock-r1` |
| claude-4 | [MOD-151 背包试摆到真实摆放的一次确认](模块化核查与分批改造.md#m151) | 已交 [#2033](https://github.com/oZlUche/packsoudc/pull/2033)，MOD-148 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-151-trial-commit-r1` |
| claude-3 | [MOD-152 战斗回放与伤害统计的分项写入](模块化核查与分批改造.md#m152) | 已交 [#2034](https://github.com/oZlUche/packsoudc/pull/2034)，MOD-150 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-152-battle-output-r1` |
| claude-4 | [MOD-153 编译副本与原装备的消耗归属](模块化核查与分批改造.md#m153) | 已交 [#2041](https://github.com/oZlUche/packsoudc/pull/2041)，MOD-151 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-153-compile-origin-r1` |
| claude-3 | [MOD-154 图鉴事实与成就授予分离](模块化核查与分批改造.md#m154) | 已交 [#2036](https://github.com/oZlUche/packsoudc/pull/2036)，MOD-152 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-154-codex-awards-r1` |
| claude-2 | [MOD-155 局终日志和正式存档的失败恢复](模块化核查与分批改造.md#m155) | 已交 [#2052](https://github.com/oZlUche/packsoudc/pull/2052)，MOD-149 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-155-run-save-order-r1` |
| claude-3 | [MOD-156 首胜存盘与下一张地图解锁](模块化核查与分批改造.md#m156) | 已交 [#2037](https://github.com/oZlUche/packsoudc/pull/2037)，MOD-154 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-156-core-clear-r1` |
| claude-4 | [MOD-157 搜索额外背包与新词条各自投放](模块化核查与分批改造.md#m157) | 已交 [#2044](https://github.com/oZlUche/packsoudc/pull/2044)，MOD-153 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-157-search-roll-r1` |
| claude-3 | [MOD-158 局内委托进度带回营地](模块化核查与分批改造.md#m158) | 已交 [#2039](https://github.com/oZlUche/packsoudc/pull/2039)，MOD-156 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-158-commission-return-r1` |
| claude-4 | [MOD-159 局中切换模块与设置保存](模块化核查与分批改造.md#m159) | 已交 [#2047](https://github.com/oZlUche/packsoudc/pull/2047)，MOD-157 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-159-live-switch-r1` |
| claude-3 | [MOD-160 套装计件与战斗效果分离](模块化核查与分批改造.md#m160) | 已交 [#2043](https://github.com/oZlUche/packsoudc/pull/2043)，MOD-158 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-160-set-bonus-r1` |
| claude-3 | [MOD-161 教程跳过与通关共用奖励账本](模块化核查与分批改造.md#m161) | 已交 [#2045](https://github.com/oZlUche/packsoudc/pull/2045)，MOD-160 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-161-tutorial-grant-r1` |
| claude-2 | [MOD-162 正式续玩与回放的配置来源](模块化核查与分批改造.md#m162) | 已交 [#2063](https://github.com/oZlUche/packsoudc/pull/2063)，MOD-155 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-162-resume-config-r1` |
| claude-3 | [MOD-163 委托汇入和告示栏独立开关](模块化核查与分批改造.md#m163) | 已交 [#2048](https://github.com/oZlUche/packsoudc/pull/2048)，MOD-161 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-163-commission-switches-r1` |
| claude-4 | [MOD-164 出征委托快照与任务物品发放](模块化核查与分批改造.md#m164) | 已交 [#2049](https://github.com/oZlUche/packsoudc/pull/2049)，MOD-159 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-164-commission-start-r1` |
| claude-3 | [MOD-165 章节纪念物取得与地图提示能力分离](模块化核查与分批改造.md#m165) | 已交 [#2051](https://github.com/oZlUche/packsoudc/pull/2051)，MOD-163 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-165-keepsake-ability-r1` |
| claude-3 | [MOD-166 读档后核对战斗统计的恢复来源](模块化核查与分批改造.md#m166) | 已交 [#2053](https://github.com/oZlUche/packsoudc/pull/2053)，MOD-165 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-166-replay-source-r1` |
| claude-2 | [MOD-167 新局首场回放与旧回放保留](模块化核查与分批改造.md#m167) | 已交 [#2074](https://github.com/oZlUche/packsoudc/pull/2074)，MOD-162 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-167-replay-rotate-r1` |
| claude-4 | [MOD-168 尸体掉落与搜索收获合并](模块化核查与分批改造.md#m168) | 已交 [#2058](https://github.com/oZlUche/packsoudc/pull/2058)，MOD-164 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-168-corpse-haul-r1` |
| claude-4 | [MOD-169 返营一键入库与食材分流](模块化核查与分批改造.md#m169) | 已交 [#2061](https://github.com/oZlUche/packsoudc/pull/2061)，MOD-168 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-169-return-store-r1` |
| claude-3 | [MOD-170 战斗诊断记录与玩家回放独立控制](模块化核查与分批改造.md#m170) | 已交 [#2054](https://github.com/oZlUche/packsoudc/pull/2054)，MOD-166 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-170-battle-trace-r1` |
| claude-4 | [MOD-171 普通敌人与首领的难度加成分离](模块化核查与分批改造.md#m171) | 已交 [#2065](https://github.com/oZlUche/packsoudc/pull/2065)，MOD-169 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-171-enemy-scaling-r1` |
| claude-3 | [MOD-172 危险敌人替换与基础战斗布点分离](模块化核查与分批改造.md#m172) | 已交 [#2060](https://github.com/oZlUche/packsoudc/pull/2060)，MOD-170 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-172-advanced-pool-r1` |
| claude-3 | [MOD-173 教学提示与真实合成入库动作分离](模块化核查与分批改造.md#m173) | 已交 [#2062](https://github.com/oZlUche/packsoudc/pull/2062)，MOD-172 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-173-coach-action-r1` |
| claude-2 | [MOD-174 不可续玩局档的物品打捞与备份](模块化核查与分批改造.md#m174) | 已交 [#2083](https://github.com/oZlUche/packsoudc/pull/2083)，MOD-167 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-174-save-salvage-r1` |
| claude-3 | [MOD-175 战斗场次去重与旧存档识别](模块化核查与分批改造.md#m175) | 已交 [#2064](https://github.com/oZlUche/packsoudc/pull/2064)，MOD-173 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-175-battle-identity-r1` |
| claude-4 | [MOD-176 出发简报与正式出发分离](模块化核查与分批改造.md#m176) | 已交 [#2069](https://github.com/oZlUche/packsoudc/pull/2069)，MOD-171 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-176-briefing-resume-r1` |
| claude-3 | [MOD-177 百科遮名与图鉴事实分离](模块化核查与分批改造.md#m177) | 已交 [#2068](https://github.com/oZlUche/packsoudc/pull/2068)，MOD-175 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-177-encyclopedia-view-r1` |
| claude-2 | [MOD-178 科技目标追踪与结算提示分离](模块化核查与分批改造.md#m178) | 已交 [#2089](https://github.com/oZlUche/packsoudc/pull/2089)，MOD-174 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-178-tech-target-r1` |
| claude-3 | [MOD-179 本图规则提示与章节生效分离](模块化核查与分批改造.md#m179) | 已交 [#2070](https://github.com/oZlUche/packsoudc/pull/2070)，MOD-177 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-179-chapter-rules-r1` |
| claude-3 | [MOD-180 读档修复报告与备份提示分离](模块化核查与分批改造.md#m180) | 已交 [#2071](https://github.com/oZlUche/packsoudc/pull/2071)，MOD-179 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-180-repair-report-r1` |
| claude-4 | [MOD-181 旧委托暂缓与放弃的独立提交](模块化核查与分批改造.md#m181) | 已交 [#2073](https://github.com/oZlUche/packsoudc/pull/2073)，MOD-176 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-181-commission-exit-r1` |
| claude-4 | [MOD-182 局外选用增益与科技增益分开生效](模块化核查与分批改造.md#m182) | 已交 [#2076](https://github.com/oZlUche/packsoudc/pull/2076)，MOD-181 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-182-buff-sources-r1` |
| claude-3 | [MOD-183 节点界面收起与重新打开的资格核对](模块化核查与分批改造.md#m183) | 已交 [#2080](https://github.com/oZlUche/packsoudc/pull/2080)，MOD-180 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-183-overlay-restore-r1` |
| claude-2 | [MOD-184 保存退出与未成交交易的恢复](模块化核查与分批改造.md#m184) | 已交 [#2098](https://github.com/oZlUche/packsoudc/pull/2098)，MOD-178 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-184-quit-save-r1` |
| claude-4 | [MOD-185 随机物品池与解锁展示分离](模块化核查与分批改造.md#m185) | 已交 [#2079](https://github.com/oZlUche/packsoudc/pull/2079)，MOD-182 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-185-item-eligibility-r1` |
| claude-1 | [MOD-186 同一步多场战斗的回放、统计与胜场接线](模块化核查与分批改造.md#m186) | 已交 [#2093](https://github.com/oZlUche/packsoudc/pull/2093)，MOD-14 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-186-battle-record-host-r1` |
| claude-3 | [MOD-187 首次反应讲解与百科记录分离](模块化核查与分批改造.md#m187) | 已交 [#2081](https://github.com/oZlUche/packsoudc/pull/2081)，MOD-183 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-187-reaction-guide-r1` |
| claude-3 | [MOD-188 战斗对白与对手记忆分离](模块化核查与分批改造.md#m188) | 已交 [#2082](https://github.com/oZlUche/packsoudc/pull/2082)，MOD-187 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-188-bark-memory-r1` |
| claude-4 | [MOD-189 精英与首领额外掉落的去向](模块化核查与分批改造.md#m189) | 已交 [#2090](https://github.com/oZlUche/packsoudc/pull/2090)，MOD-185 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-189-bounty-route-r1` |
| claude-4 | [MOD-190 首领制式券与实物战利品分账](模块化核查与分批改造.md#m190) | 已交 [#2096](https://github.com/oZlUche/packsoudc/pull/2096)，MOD-189 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-190-ticket-credit-r1` |
| claude-3 | [MOD-191 历史记录置顶与容量淘汰分离](模块化核查与分批改造.md#m191) | 已交 [#2085](https://github.com/oZlUche/packsoudc/pull/2085)，MOD-188 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-191-history-pin-r1` |
| claude-3 | [MOD-192 切换存档位与当前档写入隔离](模块化核查与分批改造.md#m192) | 已交 [#2086](https://github.com/oZlUche/packsoudc/pull/2086)，MOD-191 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-192-slot-switch-r1` |
| claude-4 | [MOD-193 奖励暂存与腾位后入库](模块化核查与分批改造.md#m193) | 已交 [#2100](https://github.com/oZlUche/packsoudc/pull/2100)，MOD-190 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-193-pending-rewards-r1` |
| claude-3 | [MOD-194 难度解锁的旧档补记与可选列表](模块化核查与分批改造.md#m194) | 已交 [#2087](https://github.com/oZlUche/packsoudc/pull/2087)，MOD-192 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-194-difficulty-backfill-r1` |
| claude-2 | [MOD-195 出发预设的选用、报价与实际扣款](模块化核查与分批改造.md#m195) | 已交 [#2106](https://github.com/oZlUche/packsoudc/pull/2106)，MOD-184 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c26bccbeb | `collab/mod-195-preset-payment-r1` |
| claude-3 | [MOD-196 旧科技退还与现役科技推导隔离](模块化核查与分批改造.md#m196) | 已交 [#2092](https://github.com/oZlUche/packsoudc/pull/2092)，MOD-194 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-196-tech-refund-r1` |
| claude-3 | [MOD-197 开局整理取消后归还暂存物品](模块化核查与分批改造.md#m197) | 已交 [#2094](https://github.com/oZlUche/packsoudc/pull/2094)，MOD-196 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-197-stash-return-r1` |
| claude-3 | [MOD-198 覆盖开新局与删除档位的结果核对](模块化核查与分批改造.md#m198) | 已交 [#2097](https://github.com/oZlUche/packsoudc/pull/2097)，MOD-197 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-198-slot-replace-r1` |
| claude-1 | [MOD-199 续玩后恢复普通敌人与首领的难度倍率](模块化核查与分批改造.md#m199) | 已交 [#2105](https://github.com/oZlUche/packsoudc/pull/2105)，MOD-186 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-199-resume-scaling-host-r1` |
| claude-2 | [MOD-200 食堂菜单保存、改名和删除的独立提交](模块化核查与分批改造.md#m200) | 已交 [#2116](https://github.com/oZlUche/packsoudc/pull/2116)，MOD-195 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-200-menu-library-r1` |
| claude-4 | [MOD-201 双侧地图选出生点与撤离点重标](模块化核查与分批改造.md#m201) | 已交 [#2108](https://github.com/oZlUche/packsoudc/pull/2108)，MOD-193 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-201-spawn-extracts-r1` |
| claude-3 | [MOD-202 可选章节与永久开图资格分离](模块化核查与分批改造.md#m202) | 已交 [#2099](https://github.com/oZlUche/packsoudc/pull/2099)，MOD-198 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-202-chapter-list-r1` |
| claude-3 | [MOD-203 物品认知与配方知识跨局保留](模块化核查与分批改造.md#m203) | 已交 [#2101](https://github.com/oZlUche/packsoudc/pull/2101)，MOD-202 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-203-lore-merge-r1` |
| claude-3 | [MOD-204 结算得分、最佳一局与见识入账](模块化核查与分批改造.md#m204) | 已交 [#2104](https://github.com/oZlUche/packsoudc/pull/2104)，MOD-203 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-204-score-insight-r1` |
| claude-3 | [MOD-205 搜索节点计数与实际搜索次数分离](模块化核查与分批改造.md#m205) | 已交 [#2107](https://github.com/oZlUche/packsoudc/pull/2107)，MOD-204 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-205-search-tally-r1` |
| claude-3 | [MOD-206 撤离实物回到棋盘时的去向核对](模块化核查与分批改造.md#m206) | 已交 [#2109](https://github.com/oZlUche/packsoudc/pull/2109)，MOD-205 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-206-extraction-board-r1` |
| claude-1 | [MOD-207 读取存档前保护原档与未落盘进度](模块化核查与分批改造.md#m207) | 已交 [#2129](https://github.com/oZlUche/packsoudc/pull/2129)，MOD-199 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-207-slot-switch-host-r1` |
| claude-2 | [MOD-208 休息点铸牌的选料与成品交接](模块化核查与分批改造.md#m208) | 已交 [#2128](https://github.com/oZlUche/packsoudc/pull/2128)，MOD-200 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-208-forge-token-r1` |
| claude-4 | [MOD-209 初次领取起始包与包架实收](模块化核查与分批改造.md#m209) | 已交 [#2110](https://github.com/oZlUche/packsoudc/pull/2110)，MOD-201 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-209-bag-grant-r1` |
| claude-4 | [MOD-210 放弃返营棋盘余货时回收背包](模块化核查与分批改造.md#m210) | 已交 [#2113](https://github.com/oZlUche/packsoudc/pull/2113)，MOD-209 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-210-board-discard-r1` |
| claude-1 | [MOD-211 遭遇分项开关接入真实设置文件](模块化核查与分批改造.md#m211) | 已交 [#2208](https://github.com/oZlUche/packsoudc/pull/2208)，MOD-29 后，独立取 [#2072](https://github.com/oZlUche/packsoudc/pull/2072) c7e6d38d6 | `collab/mod-211-encounter-settings-r1` |
| claude-3 | [MOD-212 终局关闭搜索与交易会话的顺序](模块化核查与分批改造.md#m212) | 已交 [#2112](https://github.com/oZlUche/packsoudc/pull/2112)，MOD-206 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-212-end-sessions-r1` |
| claude-3 | [MOD-213 销毁实物时核对来源与通知](模块化核查与分批改造.md#m213) | 已交 [#2115](https://github.com/oZlUche/packsoudc/pull/2115)，MOD-212 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-213-destroy-source-r1` |
| claude-3 | [MOD-214 仓库救援入库与临时页回收](模块化核查与分批改造.md#m214) | 已交 [#2117](https://github.com/oZlUche/packsoudc/pull/2117)，MOD-213 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-214-rescue-pages-r1` |
| claude-2 | [MOD-215 仓库单页和跨页整理的预览与提交](模块化核查与分批改造.md#m215) | 已交 [#2141](https://github.com/oZlUche/packsoudc/pull/2141)，MOD-208 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-215-warehouse-tidy-r1` |
| claude-4 | [MOD-216 单件锁定与同类批量锁定](模块化核查与分批改造.md#m216) | 已交 [#2118](https://github.com/oZlUche/packsoudc/pull/2118)，MOD-210 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-216-lock-selection-r1` |
| claude-4 | [MOD-217 局内替换背包与脱落物品归属](模块化核查与分批改造.md#m217) | 已交 [#2122](https://github.com/oZlUche/packsoudc/pull/2122)，MOD-216 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-217-bag-replace-r1` |
| claude-3 | [MOD-218 整包跨容器搬动与失败复位](模块化核查与分批改造.md#m218) | 已交 [#2120](https://github.com/oZlUche/packsoudc/pull/2120)，MOD-214 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-218-bag-transfer-r1` |
| claude-4 | [MOD-219 收藏切档与批量出售保护](模块化核查与分批改造.md#m219) | 已交 [#2126](https://github.com/oZlUche/packsoudc/pull/2126)，MOD-217 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-219-favorite-scope-r1` |
| claude-3 | [MOD-220 背包参战标记与本场编译快照](模块化核查与分批改造.md#m220) | 已交 [#2124](https://github.com/oZlUche/packsoudc/pull/2124)，MOD-218 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-220-bench-state-r1` |
| claude-1 | [MOD-221 新建和删除存档失败时保住原档](模块化核查与分批改造.md#m221) | 已交 [#2143](https://github.com/oZlUche/packsoudc/pull/2143)，MOD-207 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-221-slot-replace-host-r1` |
| claude-3 | [MOD-222 局内服务缺席时的回退与恢复](模块化核查与分批改造.md#m222) | 已交 [#2125](https://github.com/oZlUche/packsoudc/pull/2125)，MOD-220 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-222-hook-isolation-r1` |
| claude-3 | [MOD-223 切局时解除旧会话与信号连接](模块化核查与分批改造.md#m223) | 已交 [#2127](https://github.com/oZlUche/packsoudc/pull/2127)，MOD-222 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-223-run-dispose-r1` |
| claude-2 | [MOD-224 普通升级供选的刷新、移除和跳过](模块化核查与分批改造.md#m224) | 已交 [#2150](https://github.com/oZlUche/packsoudc/pull/2150)，MOD-215 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-224-offer-actions-r1` |
| claude-4 | [MOD-225 局内基础进账和额外收益分账](模块化核查与分批改造.md#m225) | 已交 [#2130](https://github.com/oZlUche/packsoudc/pull/2130)，MOD-219 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-225-income-bonus-r1` |
| claude-4 | [MOD-226 行动耗时与事件原因的同步传递](模块化核查与分批改造.md#m226) | 已交 [#2135](https://github.com/oZlUche/packsoudc/pull/2135)，MOD-225 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-226-clock-events-r1` |
| claude-3 | [MOD-227 实物顶替摆放与被顶出物品归还](模块化核查与分批改造.md#m227) | 已交 [#2134](https://github.com/oZlUche/packsoudc/pull/2134)，MOD-223 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-227-displace-return-r1` |
| claude-2 | [MOD-228 旧档散落券移入券夹](模块化核查与分批改造.md#m228) | 已交 [#2161](https://github.com/oZlUche/packsoudc/pull/2161)，MOD-224 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-228-ticket-recovery-r1` |
| claude-4 | [MOD-229 临时守护层授予、休眠与清除](模块化核查与分批改造.md#m229) | 已交 [#2139](https://github.com/oZlUche/packsoudc/pull/2139)，MOD-226 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-229-temp-layers-r1` |
| claude-3 | [MOD-230 摆法变化与邻接增益的实际去向](模块化核查与分批改造.md#m230) | 已交 [#2136](https://github.com/oZlUche/packsoudc/pull/2136)，MOD-227 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-230-neighbor-bonus-r1` |
| claude-3 | [MOD-231 装备耐力预估与实战缺耐力对照](模块化核查与分批改造.md#m231) | 已交 [#2137](https://github.com/oZlUche/packsoudc/pull/2137)，MOD-230 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-231-stamina-build-r1` |
| claude-4 | [MOD-232 多把法杖争用同一晶石的实际装载](模块化核查与分批改造.md#m232) | 已交 [#2142](https://github.com/oZlUche/packsoudc/pull/2142)，MOD-229 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-232-crystal-load-r1` |
| claude-3 | [MOD-233 伤害来源与回放逐步累计](模块化核查与分批改造.md#m233) | 已交 [#2145](https://github.com/oZlUche/packsoudc/pull/2145)，MOD-231 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-233-damage-sources-r1` |
| claude-3 | [MOD-234 战后战报定位到实际事件](模块化核查与分批改造.md#m234) | 已交 [#2147](https://github.com/oZlUche/packsoudc/pull/2147)，MOD-233 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-234-fact-links-r1` |
| claude-4 | [MOD-235 调用型道具的目标和实际出手链](模块化核查与分批改造.md#m235) | 已交 [#2146](https://github.com/oZlUche/packsoudc/pull/2146)，MOD-232 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-235-call-chain-r1` |
| claude-3 | [MOD-236 长战加时增伤与衰竭时点](模块化核查与分批改造.md#m236) | 已交 [#2148](https://github.com/oZlUche/packsoudc/pull/2148)，MOD-234 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-236-overtime-events-r1` |
| claude-1 | [MOD-237 休息点扣料、熄炉与铸牌同时落档](模块化核查与分批改造.md#m237) | 已交 [#2157](https://github.com/oZlUche/packsoudc/pull/2157)，MOD-221 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-237-forge-token-host-r1` |
| claude-4 | [MOD-238 多种元素印并存时的反应选择与消耗](模块化核查与分批改造.md#m238) | 已交 [#2149](https://github.com/oZlUche/packsoudc/pull/2149)，MOD-235 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-238-element-pairs-r1` |
| claude-4 | [MOD-239 下一击加成的来源与消耗时点](模块化核查与分批改造.md#m239) | 已交 [#2151](https://github.com/oZlUche/packsoudc/pull/2151)，MOD-238 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-239-primed-hit-r1` |
| claude-2 | [MOD-240 格挡、护甲和穿透的逐击实收](模块化核查与分批改造.md#m240) | 已交 [#2175](https://github.com/oZlUche/packsoudc/pull/2175)，MOD-228 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-240-mitigation-order-r1` |
| claude-3 | [MOD-241 反伤来源与连锁边界](模块化核查与分批改造.md#m241) | 已交 [#2153](https://github.com/oZlUche/packsoudc/pull/2153)，MOD-236 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-241-reflect-source-r1` |
| claude-3 | [MOD-242 直接治疗、持续回复和实际阻疗](模块化核查与分批改造.md#m242) | 已交 [#2154](https://github.com/oZlUche/packsoudc/pull/2154)，MOD-241 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-242-heal-cut-r1` |
| claude-4 | [MOD-243 状态转化、复制和保底层数](模块化核查与分批改造.md#m243) | 已交 [#2155](https://github.com/oZlUche/packsoudc/pull/2155)，MOD-239 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-243-status-transfer-r1` |
| claude-3 | [MOD-244 资源上限变化与分段回复](模块化核查与分批改造.md#m244) | 已交 [#2156](https://github.com/oZlUche/packsoudc/pull/2156)，MOD-242 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-244-resource-limits-r1` |
| claude-4 | [MOD-245 法杖多轮出手与晶石生效顺序](模块化核查与分批改造.md#m245) | 已交 [#2159](https://github.com/oZlUche/packsoudc/pull/2159)，MOD-243 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-245-wand-cycle-r1` |
| claude-2 | [MOD-246 蓄力、限次和资源不足时的实际扣费](模块化核查与分批改造.md#m246) | 已交 [#2187](https://github.com/oZlUche/packsoudc/pull/2187)，MOD-240 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-246-rule-payment-r1` |
| claude-4 | [MOD-247 致死伤害、坚持期与治疗救回](模块化核查与分批改造.md#m247) | 已交 [#2163](https://github.com/oZlUche/packsoudc/pull/2163)，MOD-245 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-247-undying-deadline-r1` |
| claude-3 | [MOD-248 武器暴击机会与多段实际伤害](模块化核查与分批改造.md#m248) | 已交 [#2162](https://github.com/oZlUche/packsoudc/pull/2162)，MOD-244 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-248-crit-events-r1` |
| claude-3 | [MOD-249 多来源庇护刷新与实际减免](模块化核查与分批改造.md#m249) | 已交 [#2165](https://github.com/oZlUche/packsoudc/pull/2165)，MOD-248 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-249-aegis-layers-r1` |
| claude-3 | [MOD-250 限时状态续期、倒数和到期效果](模块化核查与分批改造.md#m250) | 已交 [#2166](https://github.com/oZlUche/packsoudc/pull/2166)，MOD-249 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-250-buff-expiry-r1` |
| claude-4 | [MOD-251 普通武器的冷却快照与再次出手](模块化核查与分批改造.md#m251) | 已交 [#2167](https://github.com/oZlUche/packsoudc/pull/2167)，MOD-247 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-251-cooldown-snapshot-r1` |
| claude-4 | [MOD-252 增减层数相抵与满值转移](模块化核查与分批改造.md#m252) | 已交 [#2169](https://github.com/oZlUche/packsoudc/pull/2169)，MOD-251 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-252-axis-overflow-r1` |
| claude-2 | [MOD-253 资源阈值与实际响应](模块化核查与分批改造.md#m253) | 已交 [#2198](https://github.com/oZlUche/packsoudc/pull/2198)，MOD-246 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-253-resource-trigger-r1` |
| claude-3 | [MOD-254 攻击改型与元素加成顺序](模块化核查与分批改造.md#m254) | 已交 [#2168](https://github.com/oZlUche/packsoudc/pull/2168)，MOD-250 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-254-damage-conversion-r1` |
| claude-4 | [MOD-255 元素回响的触发窗口与实际补层](模块化核查与分批改造.md#m255) | 已交 [#2172](https://github.com/oZlUche/packsoudc/pull/2172)，MOD-252 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-255-echo-window-r1` |
| claude-3 | [MOD-256 同刻倒下与胜负依据](模块化核查与分批改造.md#m256) | 已交 [#2171](https://github.com/oZlUche/packsoudc/pull/2171)，MOD-254 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-256-simultaneous-result-r1` |
| claude-3 | [MOD-257 元素之躯的免疫与异色增伤](模块化核查与分批改造.md#m257) | 已交 [#2173](https://github.com/oZlUche/packsoudc/pull/2173)，MOD-256 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-257-element-body-r1` |
| claude-3 | [MOD-258 额外行动与原定出手的区分](模块化核查与分批改造.md#m258) | 已交 [#2176](https://github.com/oZlUche/packsoudc/pull/2176)，MOD-257 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-258-extra-action-r1` |
| claude-4 | [MOD-259 独一道具再次发放前的资格核对](模块化核查与分批改造.md#m259) | 已交 [#2178](https://github.com/oZlUche/packsoudc/pull/2178)，MOD-255 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-259-unique-eligibility-r1` |
| claude-4 | [MOD-260 地面物品落点恢复与腾位](模块化核查与分批改造.md#m260) | 已交 [#2182](https://github.com/oZlUche/packsoudc/pull/2182)，MOD-259 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-260-ground-layout-r1` |
| claude-3 | [MOD-261 物品现值与本局新增价值](模块化核查与分批改造.md#m261) | 已交 [#2180](https://github.com/oZlUche/packsoudc/pull/2180)，MOD-258 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-261-loot-net-value-r1` |
| claude-3 | [MOD-262 包架同类选择与旧档实例恢复](模块化核查与分批改造.md#m262) | 已交 [#2183](https://github.com/oZlUche/packsoudc/pull/2183)，MOD-261 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-262-rack-identity-r1` |
| claude-3 | [MOD-263 永久词条读回与旧值保留](模块化核查与分批改造.md#m263) | 已交 [#2184](https://github.com/oZlUche/packsoudc/pull/2184)，MOD-262 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-263-affix-restore-r1` |
| claude-4 | [MOD-264 宝箱长按、松手回退与离开资格](模块化核查与分批改造.md#m264) | 已交 [#2186](https://github.com/oZlUche/packsoudc/pull/2186)，MOD-260 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-264-chest-hold-r1` |
| claude-4 | [MOD-265 铸牌用于武器时的消耗与覆盖](模块化核查与分批改造.md#m265) | 已交 [#2188](https://github.com/oZlUche/packsoudc/pull/2188)，MOD-264 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-265-enchant-transfer-r1` |
| claude-1 | [MOD-266 旧档散落券归集接入正式读档](模块化核查与分批改造.md#m266) | 已交 [#2221](https://github.com/oZlUche/packsoudc/pull/2221)，MOD-211 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-266-ticket-host-r1` |
| claude-2 | [MOD-267 赐福材料合成的择神与成品回退](模块化核查与分批改造.md#m267) | 已交 [#2213](https://github.com/oZlUche/packsoudc/pull/2213)，MOD-253 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-267-fusion-faith-r1` |
| claude-3 | [MOD-268 稀有资源点名额与分环保留](模块化核查与分批改造.md#m268) | 已交 [#2185](https://github.com/oZlUche/packsoudc/pull/2185)，MOD-263 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-268-rare-retention-r1` |
| claude-3 | [MOD-269 包内减重与总重取整差异](模块化核查与分批改造.md#m269) | 已交 [#2190](https://github.com/oZlUche/packsoudc/pull/2190)，MOD-268 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-269-weight-breakdown-r1` |
| claude-3 | [MOD-270 难度规则下休息点和撤离点的留取](模块化核查与分批改造.md#m270) | 已交 [#2192](https://github.com/oZlUche/packsoudc/pull/2192)，MOD-269 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-270-map-thinning-r1` |
| claude-3 | [MOD-271 跨包物品的材质与标签准入](模块化核查与分批改造.md#m271) | 已交 [#2194](https://github.com/oZlUche/packsoudc/pull/2194)，MOD-270 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-271-bag-admission-r1` |
| claude-2 | [MOD-272 跨场体力上限与实际增减](模块化核查与分批改造.md#m272) | 已交 [#2224](https://github.com/oZlUche/packsoudc/pull/2224)，MOD-267 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-272-vitality-changes-r1` |
| claude-4 | [MOD-273 普通宝箱生成与随机点揭晓的一致性](模块化核查与分批改造.md#m273) | 已交 [#2193](https://github.com/oZlUche/packsoudc/pull/2193)，MOD-265 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-273-chest-seed-r1` |
| claude-4 | [MOD-274 可绕行守卫与首领增援关联](模块化核查与分批改造.md#m274) | 已交 [#2196](https://github.com/oZlUche/packsoudc/pull/2196)，MOD-273 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-274-guard-path-r1` |
| claude-4 | [MOD-275 劣化武器的持有、摆放与胜后掉落](模块化核查与分批改造.md#m275) | 已交 [#2199](https://github.com/oZlUche/packsoudc/pull/2199)，MOD-274 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-275-lesser-armament-r1` |
| claude-3 | [MOD-276 地图浮窗模板与敌情披露](模块化核查与分批改造.md#m276) | 已交 [#2200](https://github.com/oZlUche/packsoudc/pull/2200)，MOD-271 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-276-node-disclosure-r1` |
| claude-3 | [MOD-277 局内独立随机流的预演与续接](模块化核查与分批改造.md#m277) | 已交 [#2203](https://github.com/oZlUche/packsoudc/pull/2203)，MOD-276 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-277-stream-resume-r1` |
| claude-3 | [MOD-278 强化首领的称号、持物与保底清单](模块化核查与分批改造.md#m278) | 已交 [#2205](https://github.com/oZlUche/packsoudc/pull/2205)，MOD-277 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-278-boss-upgrade-r1` |
| claude-4 | [MOD-279 搜索保底档位与实际抽取](模块化核查与分批改造.md#m279) | 已交 [#2204](https://github.com/oZlUche/packsoudc/pull/2204)，MOD-275 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-279-search-floor-r1` |
| claude-4 | [MOD-280 高危区内部连通与出入口计数](模块化核查与分批改造.md#m280) | 已交 [#2207](https://github.com/oZlUche/packsoudc/pull/2207)，MOD-279 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-280-danger-gates-r1` |
| claude-1 | [MOD-281 普通升级选牌窗绑定本轮操作](模块化核查与分批改造.md#m281) | 已交 [#2240](https://github.com/oZlUche/packsoudc/pull/2240)，MOD-266 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-281-offer-panel-host-r1` |
| claude-2 | [MOD-282 随机地图和预设地图的开局选择](模块化核查与分批改造.md#m282) | 已交 [#2237](https://github.com/oZlUche/packsoudc/pull/2237)，MOD-272 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-282-map-source-r1` |
| claude-4 | [MOD-283 单座神坛献祭点数与实际经验](模块化核查与分批改造.md#m283) | 已交 [#2210](https://github.com/oZlUche/packsoudc/pull/2210)，MOD-280 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-283-offering-cap-r1` |
| claude-3 | [MOD-284 地图岔路口合并与原边保留](模块化核查与分批改造.md#m284) | 已交 [#2206](https://github.com/oZlUche/packsoudc/pull/2206)，MOD-278 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-284-junction-draw-r1` |
| claude-3 | [MOD-285 战记筛选与回放进度同步](模块化核查与分批改造.md#m285) | 已交 [#2212](https://github.com/oZlUche/packsoudc/pull/2212)，MOD-284 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-285-narrator-filter-r1` |
| claude-3 | [MOD-286 装备属性乘算、加算与显示取整](模块化核查与分批改造.md#m286) | 已交 [#2214](https://github.com/oZlUche/packsoudc/pull/2214)，MOD-285 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-286-stat-contributions-r1` |
| claude-3 | [MOD-287 猎手感知距离与坐标回退](模块化核查与分批改造.md#m287) | 已交 [#2215](https://github.com/oZlUche/packsoudc/pull/2215)，MOD-286 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-287-hunter-metric-r1` |
| claude-4 | [MOD-288 成组事件布点与全图限额](模块化核查与分批改造.md#m288) | 已交 [#2216](https://github.com/oZlUche/packsoudc/pull/2216)，MOD-283 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-288-event-quotas-r1` |
| claude-4 | [MOD-289 事件奖励冻结、显示和实际定价](模块化核查与分批改造.md#m289) | 已交 [#2218](https://github.com/oZlUche/packsoudc/pull/2218)，MOD-288 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-289-frozen-rewards-r1` |
| claude-1 | [MOD-290 战斗诊断输入的双侧还原](模块化核查与分批改造.md#m290) | 已交 [#2254](https://github.com/oZlUche/packsoudc/pull/2254)，MOD-281 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-290-combat-input-r1` |
| claude-4 | [MOD-291 行为经验与实际升级进账](模块化核查与分批改造.md#m291) | 已交 [#2223](https://github.com/oZlUche/packsoudc/pull/2223)，MOD-289 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-291-deed-credit-r1` |
| claude-3 | [MOD-292 深层侵蚀命中实物与到限损毁](模块化核查与分批改造.md#m292) | 已交 [#2220](https://github.com/oZlUche/packsoudc/pull/2220)，MOD-287 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-292-erosion-item-r1` |
| claude-3 | [MOD-293 格阵各层配额和补给点覆盖](模块化核查与分批改造.md#m293) | 已交 [#2222](https://github.com/oZlUche/packsoudc/pull/2222)，MOD-292 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-293-lattice-coverage-r1` |
| claude-2 | [MOD-294 掉落与搜索物品的赐福替换](模块化核查与分批改造.md#m294) | 已交 [#2248](https://github.com/oZlUche/packsoudc/pull/2248)，MOD-282 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-294-blessed-drop-r1` |
| claude-3 | [MOD-295 手绘地图导入导出的连线保真](模块化核查与分批改造.md#m295) | 已交 [#2225](https://github.com/oZlUche/packsoudc/pull/2225)，MOD-293 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-295-grid-roundtrip-r1` |
| claude-4 | [MOD-296 主题奖励池资格与有放回抽取](模块化核查与分批改造.md#m296) | 已交 [#2227](https://github.com/oZlUche/packsoudc/pull/2227)，MOD-291 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-296-pool-weights-r1` |
| claude-4 | [MOD-297 遭遇强度与实际候选敌人](模块化核查与分批改造.md#m297) | 已交 [#2230](https://github.com/oZlUche/packsoudc/pull/2230)，待清理越界导入文件，MOD-296 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-297-enemy-selection-r1` |
| claude-2 | [MOD-298 魔晶石掉落品级和剩余次数](模块化核查与分批改造.md#m298) | 已交 [#2262](https://github.com/oZlUche/packsoudc/pull/2262)，MOD-294 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-298-crystal-charges-r1` |
| claude-1 | [MOD-299 敌人持物记录与开战棋盘还原](模块化核查与分批改造.md#m299) | 已交 [#2268](https://github.com/oZlUche/packsoudc/pull/2268)，MOD-290 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-299-enemy-board-r1` |
| claude-3 | [MOD-300 敌方持有物掉落与最低件数补足](模块化核查与分批改造.md#m300) | 已交 [#2229](https://github.com/oZlUche/packsoudc/pull/2229)，MOD-295 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-300-held-drop-floor-r1` |
| claude-3 | [MOD-301 敌人招牌、套路和保底武器选取](模块化核查与分批改造.md#m301) | 已交 [#2231](https://github.com/oZlUche/packsoudc/pull/2231)，MOD-300 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-301-enemy-loadout-r1` |
| claude-3 | [MOD-302 战利品容器扩高与未装入清单](模块化核查与分批改造.md#m302) | 已交 [#2233](https://github.com/oZlUche/packsoudc/pull/2233)，MOD-301 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-302-loot-capacity-r1` |
| claude-4 | [MOD-303 战利品装袋需求与实际抽包](模块化核查与分批改造.md#m303) | 已交 [#2235](https://github.com/oZlUche/packsoudc/pull/2235)，MOD-297 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-303-drop-bags-r1` |
| claude-4 | [MOD-304 事件传送选点到落地触发](模块化核查与分批改造.md#m304) | 已交 [#2239](https://github.com/oZlUche/packsoudc/pull/2239)，MOD-303 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-304-event-teleport-r1` |
| claude-3 | [MOD-305 多猎手出生点和领地重叠](模块化核查与分批改造.md#m305) | 已交 [#2243](https://github.com/oZlUche/packsoudc/pull/2243)，MOD-302 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-305-hunter-homes-r1` |
| claude-2 | [MOD-306 战前退回与再次进入同一敌点](模块化核查与分批改造.md#m306) | 已交 [#2271](https://github.com/oZlUche/packsoudc/pull/2271)，MOD-298 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-306-prebattle-retreat-r1` |
| claude-3 | [MOD-307 猎手战败预告与实际后果](模块化核查与分批改造.md#m307) | 已交 [#2245](https://github.com/oZlUche/packsoudc/pull/2245)，MOD-305 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-307-hunter-loss-r1` |
| claude-1 | [MOD-308 探索最深层与胜场经验入账](模块化核查与分批改造.md#m308) | 已交 [#2283](https://github.com/oZlUche/packsoudc/pull/2283)，MOD-299 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-308-depth-battle-xp-r1` |
| claude-4 | [MOD-309 连续事件分支选择和待选状态](模块化核查与分批改造.md#m309) | 已交 [#2244](https://github.com/oZlUche/packsoudc/pull/2244)，MOD-304 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-309-event-followup-r1` |
| claude-3 | [MOD-310 猎手追步积累和安全距离](模块化核查与分批改造.md#m310) | 已交 [#2246](https://github.com/oZlUche/packsoudc/pull/2246)，MOD-307 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-310-hunter-chase-r1` |
| claude-4 | [MOD-311 事件交物的预告与实际失去的实例](模块化核查与分批改造.md#m311) | 已交 [#2247](https://github.com/oZlUche/packsoudc/pull/2247)，MOD-309 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-311-event-item-loss-r1` |
| claude-4 | [MOD-312 事件改点后续行动与原节点内容](模块化核查与分批改造.md#m312) | 已交 [#2251](https://github.com/oZlUche/packsoudc/pull/2251)，MOD-311 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-312-event-retype-r1` |
| claude-4 | [MOD-313 门禁事件暂离与回到原点再选](模块化核查与分批改造.md#m313) | 已交 [#2257](https://github.com/oZlUche/packsoudc/pull/2257)，MOD-312 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-313-gate-return-r1` |
| claude-3 | [MOD-314 地图最近目标与单向路距离](模块化核查与分批改造.md#m314) | 已交 [#2253](https://github.com/oZlUche/packsoudc/pull/2253)，MOD-310 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-314-map-distance-r1` |
| claude-3 | [MOD-315 敌人掉落预估与实际统计口径](模块化核查与分批改造.md#m315) | 已交 [#2256](https://github.com/oZlUche/packsoudc/pull/2256)，MOD-314 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-315-drop-expectation-r1` |
| claude-3 | [MOD-316 秒杀收尾与实际战斗的结算差异](模块化核查与分批改造.md#m316) | 已交 [#2259](https://github.com/oZlUche/packsoudc/pull/2259)，MOD-315 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-316-smite-outcome-r1` |
| claude-2 | [MOD-317 信仰关闭时掉落与精英宝箱的物品过滤](模块化核查与分批改造.md#m317) | 已交 [#2288](https://github.com/oZlUche/packsoudc/pull/2288)，MOD-306 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-317-loot-faith-filter-r1` |
| claude-4 | [MOD-318 休息点削箭的逐捆补充与次数](模块化核查与分批改造.md#m318) | 已交 [#2261](https://github.com/oZlUche/packsoudc/pull/2261)，MOD-313 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-318-rest-fletching-r1` |
| claude-4 | [MOD-319 事件赠物清单与地面实收](模块化核查与分批改造.md#m319) | 已交 [#2265](https://github.com/oZlUche/packsoudc/pull/2265)，MOD-318 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-319-event-reward-receipt-r1` |
| claude-3 | [MOD-320 环图传送边配对与道路校验](模块化核查与分批改造.md#m320) | 已交 [#2264](https://github.com/oZlUche/packsoudc/pull/2264)，MOD-316 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-320-ring-portals-r1` |
| claude-3 | [MOD-321 路线风险收益评分与最终节点构成](模块化核查与分批改造.md#m321) | 已交 [#2266](https://github.com/oZlUche/packsoudc/pull/2266)，MOD-320 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-321-ring-route-scores-r1` |
| claude-3 | [MOD-322 材料点分环落位与名额外溢](模块化核查与分批改造.md#m322) | 已交 [#2267](https://github.com/oZlUche/packsoudc/pull/2267)，MOD-321 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-322-ring-materials-r1` |
| claude-1 | [MOD-323 地图商店首次进货与货架实摆](模块化核查与分批改造.md#m323) | 已交 [#2297](https://github.com/oZlUche/packsoudc/pull/2297)，MOD-308 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-323-shop-initial-stock-r1` |
| claude-2 | [MOD-324 事件旗标跨局传递与条件重查](模块化核查与分批改造.md#m324) | 已交 [#2302](https://github.com/oZlUche/packsoudc/pull/2302)，MOD-317 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-324-event-meta-flags-r1` |
| claude-4 | [MOD-325 猎手感知前后的行动选择](模块化核查与分批改造.md#m325) | 已交 [#2269](https://github.com/oZlUche/packsoudc/pull/2269)，MOD-319 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-325-hunter-behavior-r1` |
| claude-4 | [MOD-326 事件道具条件与选项禁用原因](模块化核查与分批改造.md#m326) | 已交 [#2272](https://github.com/oZlUche/packsoudc/pull/2272)，MOD-325 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-326-event-item-condition-r1` |
| claude-3 | [MOD-327 格阵断边与逐点到终点的可达性](模块化核查与分批改造.md#m327) | 已交 [#2274](https://github.com/oZlUche/packsoudc/pull/2274)，MOD-322 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-327-lattice-road-pruning-r1` |
| claude-1 | [MOD-328 神殿拜访占用机会与结算解锁](模块化核查与分批改造.md#m328) | 已交 [#2305](https://github.com/oZlUche/packsoudc/pull/2305)，MOD-323 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-328-temple-visit-r1` |
| claude-4 | [MOD-329 侵蚀逐层费用与实际扣款](模块化核查与分批改造.md#m329) | 已交 [#2277](https://github.com/oZlUche/packsoudc/pull/2277)，MOD-326 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-329-erosion-costs-r1` |
| claude-4 | [MOD-330 缺格棋盘边框与对角接触校验](模块化核查与分批改造.md#m330) | 已交 [#2281](https://github.com/oZlUche/packsoudc/pull/2281)，MOD-329 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-330-board-contour-r1` |
| claude-2 | [MOD-331 可堆叠物合并前后的实例与总量](模块化核查与分批改造.md#m331) | 已交 [#2306](https://github.com/oZlUche/packsoudc/pull/2306)，MOD-324 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-331-stack-transfer-r1` |
| claude-3 | [MOD-332 格阵分段产物和材料点缺额](模块化核查与分批改造.md#m332) | 已交 [#2276](https://github.com/oZlUche/packsoudc/pull/2276)，MOD-327 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-332-segment-materials-r1` |
| claude-3 | [MOD-333 沙漏规模切换与中轴附加点落位](模块化核查与分批改造.md#m333) | 已交 [#2278](https://github.com/oZlUche/packsoudc/pull/2278)，MOD-332 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-333-hourglass-axis-r1` |
| claude-4 | [MOD-334 物品标签的父类推导与展示取舍](模块化核查与分批改造.md#m334) | 已交 [#2285](https://github.com/oZlUche/packsoudc/pull/2285)，MOD-330 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a | `collab/mod-334-item-tag-display-r1` |
| claude-1 | [MOD-335 同刻排程与失效规则的实际出手](模块化核查与分批改造.md#m335) | 已交 [#2307](https://github.com/oZlUche/packsoudc/pull/2307)，MOD-328 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 69aabfad4 | `collab/mod-335-scheduled-rules-r1` |
| claude-4 | [MOD-336 同一事件多笔收付与体力耗尽判定](模块化核查与分批改造.md#m336) | 已交 [#2290](https://github.com/oZlUche/packsoudc/pull/2290)，MOD-334 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 69aabfad4 | `collab/mod-336-event-resource-order-r1` |
| claude-4 | [MOD-337 旋转异形包时内容物的局部坐标还原](模块化核查与分批改造.md#m337) | 已交 [#2298](https://github.com/oZlUche/packsoudc/pull/2298)，MOD-336 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 69aabfad4 | `collab/mod-337-bag-local-cells-r1` |
| claude-4 | [MOD-338 猎手普通逃跑的显示概率与实际冷却](模块化核查与分批改造.md#m338) | 已交 [#2300](https://github.com/oZlUche/packsoudc/pull/2300)，MOD-337 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 69aabfad4 | `collab/mod-338-hunter-flee-r1` |
| claude-3 | [MOD-339 塔形层宽推导与核心定位](模块化核查与分批改造.md#m339) | 已交 [#2287](https://github.com/oZlUche/packsoudc/pull/2287)，MOD-333 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 69aabfad4 | `collab/mod-339-tower-floors-r1` |
| claude-3 | [MOD-340 章节事件的每图出现率与实际布点](模块化核查与分批改造.md#m340) | 已交 [#2289](https://github.com/oZlUche/packsoudc/pull/2289)，MOD-339 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 69aabfad4 | `collab/mod-340-event-map-census-r1` |
| claude-3 | [MOD-342 地图可搜材料与配方格覆盖率](模块化核查与分批改造.md#m342) | 已交 [#2291](https://github.com/oZlUche/packsoudc/pull/2291)，MOD-340 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 69aabfad4 | `collab/mod-342-search-supply-r1` |
| claude-2 | [MOD-341 锻造材料来源与配方链可达性](模块化核查与分批改造.md#m341) | 已交 [#2308](https://github.com/oZlUche/packsoudc/pull/2308)，MOD-331 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 69aabfad4 | `collab/mod-341-recipe-reachability-r1` |
| claude-3 | [MOD-343 奖励池抽样区间与收益期望](模块化核查与分批改造.md#m343) | 已交 [#2296](https://github.com/oZlUche/packsoudc/pull/2296)，MOD-342 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 69aabfad4 | `collab/mod-343-reward-sampling-r1` |
| claude-3 | [MOD-345 同档对战样本配对与胜率分母](模块化核查与分批改造.md#m345) | 已交 [#2299](https://github.com/oZlUche/packsoudc/pull/2299)，MOD-343 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 69aabfad4 | `collab/mod-345-matched-battles-r1` |
| claude-3 | [MOD-346 猎手实选档与校准参考档对照](模块化核查与分批改造.md#m346) | 已交 [#2301](https://github.com/oZlUche/packsoudc/pull/2301)，MOD-345 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 69aabfad4 | `collab/mod-346-hunter-tier-fit-r1` |
| claude-4 | [MOD-347 集中受伤时段与回放实际观看范围](模块化核查与分批改造.md#m347) | 已交 [#2304](https://github.com/oZlUche/packsoudc/pull/2304)，MOD-338 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 69aabfad4 | `collab/mod-347-decisive-window-r1` |
| claude-1 | [MOD-344 战斗低血持续时间与首个资源不足时刻](模块化核查与分批改造.md#m344) | 已交 [#2312](https://github.com/oZlUche/packsoudc/pull/2312)，MOD-335 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 30ddb13dc | `collab/mod-344-battle-low-health-r1` |
| claude-2 | [MOD-348 参考配装的合法性和预算超限](模块化核查与分批改造.md#m348) | 已交 [#2311](https://github.com/oZlUche/packsoudc/pull/2311)，MOD-341 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 30ddb13dc | `collab/mod-348-scenario-budget-r1` |
| claude-3 | [MOD-349 探索分段与代表棋盘选取](模块化核查与分批改造.md#m349) | 已交 [#2313](https://github.com/oZlUche/packsoudc/pull/2313)，MOD-346 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 30ddb13dc | `collab/mod-349-snapshot-representative-r1` |
| claude-3 | [MOD-350 配装变动的配对结果与连带影响](模块化核查与分批改造.md#m350) | 已交 [#2315](https://github.com/oZlUche/packsoudc/pull/2315)，MOD-349 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 30ddb13dc | `collab/mod-350-loadout-pair-r1` |
| claude-4 | [MOD-351 回放观看计时和暂停重叠](模块化核查与分批改造.md#m351) | 已交 [#2314](https://github.com/oZlUche/packsoudc/pull/2314)，MOD-347 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 30ddb13dc | `collab/mod-351-viewing-clock-r1` |
| claude-1 | [MOD-352 战斗状态的层数均值与持续占比](模块化核查与分批改造.md#m352) | 已交 [#2323](https://github.com/oZlUche/packsoudc/pull/2323)，MOD-344 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 30ddb13dc | `collab/mod-352-status-uptime-r1` |
| claude-1 | [MOD-353 处决武器的生命门槛与实际追加出手](模块化核查与分批改造.md#m353) | 已认领 [#2333](https://github.com/oZlUche/packsoudc/pull/2333)，MOD-352 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 30ddb13dc | `collab/mod-353-execution-threshold-r1` |
| claude-2 | [MOD-354 探索快照与装备重建](模块化核查与分批改造.md#m354) | 已认领 [#2325](https://github.com/oZlUche/packsoudc/pull/2325)，MOD-348 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 30ddb13dc | `collab/mod-354-snapshot-roundtrip-r1` |
| claude-2 | [MOD-355 校准样本去重与跨局误归类](模块化核查与分批改造.md#m355) | MOD-354 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 30ddb13dc | `collab/mod-355-sample-admission-r1` |
| claude-3 | [MOD-356 按局抽样与配对差值区间](模块化核查与分批改造.md#m356) | 已交 [#2317](https://github.com/oZlUche/packsoudc/pull/2317)，MOD-350 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 30ddb13dc | `collab/mod-356-run-clusters-r1` |
| claude-4 | [MOD-357 撤离策略与见识阶梯的实局对照](模块化核查与分批改造.md#m357) | 已交 [#2316](https://github.com/oZlUche/packsoudc/pull/2316)，MOD-351 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 30ddb13dc | `collab/mod-357-insight-route-r1` |
| claude-4 | [MOD-358 试玩清单与整局可见物品](模块化核查与分批改造.md#m358) | 已交 [#2319](https://github.com/oZlUche/packsoudc/pull/2319)，MOD-357 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 30ddb13dc | `collab/mod-358-slice-visibility-r1` |
| claude-2 | [MOD-359 校准数据导出包与原始目录对照](模块化核查与分批改造.md#m359) | MOD-355 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 0c8123e0a | `collab/mod-359-calibration-archive-r1` |
| claude-3 | [MOD-360 实验明细与两种汇总报告的一致性](模块化核查与分批改造.md#m360) | 已交 [#2322](https://github.com/oZlUche/packsoudc/pull/2322)，MOD-356 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 0c8123e0a | `collab/mod-360-report-agreement-r1` |
| claude-3 | [MOD-361 流派配装生成时的落位和舍弃](模块化核查与分批改造.md#m361) | 已交 [#2327](https://github.com/oZlUche/packsoudc/pull/2327)，MOD-360 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 0c8123e0a | `collab/mod-361-archetype-layout-r1` |
| claude-1 | [MOD-362 短战斗场景的筛选依据与重放](模块化核查与分批改造.md#m362) | MOD-353 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 0c8123e0a | `collab/mod-362-scenario-evidence-r1` |
| claude-3 | [MOD-363 扫表敌人清单与地图实遇频次](模块化核查与分批改造.md#m363) | 已交 [#2329](https://github.com/oZlUche/packsoudc/pull/2329)，MOD-361 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 0c8123e0a | `collab/mod-363-population-r1` |
| claude-4 | [MOD-364 异步战斗归档与三份文件的一致性](模块化核查与分批改造.md#m364) | 已交 [#2321](https://github.com/oZlUche/packsoudc/pull/2321)，MOD-358 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 0c8123e0a | `collab/mod-364-trace-family-r1` |
| claude-4 | [MOD-365 实验来源和版本记录的一致性](模块化核查与分批改造.md#m365) | 已交 [#2328](https://github.com/oZlUche/packsoudc/pull/2328)，MOD-364 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 0c8123e0a | `collab/mod-365-manifest-r1` |
| claude-4 | [MOD-366 难度实验的倍率顺序和副本隔离](模块化核查与分批改造.md#m366) | 已认领 [#2330](https://github.com/oZlUche/packsoudc/pull/2330)，MOD-365 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 0c8123e0a | `collab/mod-366-baseline-copy-r1` |
| claude-1 | [MOD-367 留白词条与孤王行囊的空格条件](模块化核查与分批改造.md#m367) | MOD-362 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 0c8123e0a | `collab/mod-367-room-roll-r1` |
| claude-2 | [MOD-368 战力估算的受益方与每秒折算](模块化核查与分批改造.md#m368) | MOD-359 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 0c8123e0a | `collab/mod-368-carrier-value-r1` |
| claude-3 | [MOD-369 难度候选表的逐场配对和分组归属](模块化核查与分批改造.md#m369) | 已认领 [#2332](https://github.com/oZlUche/packsoudc/pull/2332)，MOD-363 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 0c8123e0a | `collab/mod-369-candidate-pairs-r1` |
| claude-4 | [MOD-370 残缺战斗档案的枚举和回放读回](模块化核查与分批改造.md#m370) | MOD-366 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 0c8123e0a | `collab/mod-370-archive-read-r1` |
| claude-3 | [MOD-371 战斗内部记录与可见事件的顺序](模块化核查与分批改造.md#m371) | MOD-369 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 0c8123e0a | `collab/mod-371-trace-order-r1` |
| claude-4 | [MOD-372 诊断包固定留存与观看记录分开清理](模块化核查与分批改造.md#m372) | MOD-370 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 0c8123e0a | `collab/mod-372-diag-pin-r1` |
| claude-3 | [MOD-373 商店回售标价与破损折价](模块化核查与分批改造.md#m373) | MOD-371 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 0c8123e0a | `collab/mod-373-resale-price-r1` |
| claude-4 | [MOD-374 食材仓批量烤制与满仓退回](模块化核查与分批改造.md#m374) | MOD-372 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 0c8123e0a | `collab/mod-374-pantry-roast-r1` |
| claude-3 | [MOD-375 异形物品的形状读回与落地朝向](模块化核查与分批改造.md#m375) | MOD-373 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 0c8123e0a | `collab/mod-375-shape-rest-r1` |
| claude-1 | [MOD-376 原地等待的倒计时与危险提示](模块化核查与分批改造.md#m376) | MOD-367 后，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 0c8123e0a | `collab/mod-376-wait-risk-r1` |
| claude-4 | [MOD-140 待拾取物品的单拿、全拿与离屏](模块化核查与分批改造.md#m140) | 已交 [#2020](https://github.com/oZlUche/packsoudc/pull/2020)，MOD-139 后，独立取 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) c1a17b51e | `collab/mod-140-loot-receipt-r1` |
| claude-2 | [MOD-141 地图商店刷新与重开保留货位](模块化核查与分批改造.md#m141) | 已交 [#2038](https://github.com/oZlUche/packsoudc/pull/2038)，MOD-136 后，独立取 [#1790](https://github.com/oZlUche/packsoudc/pull/1790) b858c92e9 | `collab/mod-141-shop-restock-r1` |
| claude-3 | [MOD-142 随机节点首次揭晓与再访](模块化核查与分批改造.md#m142) | 已交 [#2021](https://github.com/oZlUche/packsoudc/pull/2021)，MOD-138 后，独立取 [#1790](https://github.com/oZlUche/packsoudc/pull/1790) b858c92e9 | `collab/mod-142-random-reveal-r1` |
| claude-3 | [MOD-143 休息点各次机会与离点状态](模块化核查与分批改造.md#m143) | 已交 [#2024](https://github.com/oZlUche/packsoudc/pull/2024)，MOD-142 后，独立取 [#1790](https://github.com/oZlUche/packsoudc/pull/1790) b858c92e9 | `collab/mod-143-rest-parts-r1` |
| claude-4 | [MOD-144 背包负重对走图和开场的实际影响](模块化核查与分批改造.md#m144) | 已交 [#2023](https://github.com/oZlUche/packsoudc/pull/2023)，MOD-140 后，独立取 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) c1a17b51e | `collab/mod-144-load-effects-r1` |
| claude-3 | [MOD-145 猎手打断后恢复原抵达](模块化核查与分批改造.md#m145) | 已交 [#2026](https://github.com/oZlUche/packsoudc/pull/2026)，MOD-143 后，独立取 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) c1a17b51e | `collab/mod-145-held-arrival-r1` |
| claude-4 | [MOD-146 实物首次取得与临时占位分开登记](模块化核查与分批改造.md#m146) | 已交 [#2028](https://github.com/oZlUche/packsoudc/pull/2028)，MOD-144 后，独立取 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) c1a17b51e | `collab/mod-146-owned-source-r1` |

## 原有开发路线

**[第三批 · 财富、战前行动与借包](P07-财富行动与借包.md)** 已发布。原队列保留，[一线](#claude-1)在 L1-13 后接 L1-14～19，[二线](#claude-2)在 L2-12 后接 L2-13～18。各六张，无需等报告。按 [#1623 逃跑与再入](P07-财富行动与借包.md#escape) 更新原卡。基线以卡内 SHA 为准，设计读取 main。

**[协防续单](../acceptance.md#marcus-guard)** 接在本批之后，沿用原顺位。只对马库斯生效，不改其他角色和敌人。

[前两批续单](P07-两线续单.md)的旧八牌交件保留。按 #1611～1612、[#1616 闪避](P07-财富行动与借包.md#dodge)、[#1619 侦察](P07-财富行动与借包.md#insight) 修订 L1-14 的展示接口及 L1-16～18、L2-13～17。连续偷取按手结算，留一手走普通升级。新增两张无信牌只在本批十牌候选接入，细则见[版本和边界](P07-财富行动与借包.md#scope)。

**指定领取。3、4、4A、4B 按第二轮 r2 新开，其他沿用原轮次。3A、3B 并入 3，5、5A 取消。** 表格列开工条件。实际持有人按对应远端分支的首份认领记录及 PR 核对。分支已有人接单时不再创建或顶替。P06-0 只读原型已交接，不再派单。

| 负责人 | 工作 | 何时可接 | 唯一分支 |
|---|---|---|---|
| 一线 | [P06-1 共用托付](P06-1.md) | [#1394 已认领](https://github.com/oZlUche/packsoudc/pull/1394)，沿用 `34fcd2120` | `collab/p06-1-entrust` |
| 一线 | [P06-2 牺牲匣与旧包](P06-2.md) | [#1403 已交件](https://github.com/oZlUche/packsoudc/pull/1403) | `collab/p06-2-protection` |
| 一线 | [P06-3 r2 每图一包](P06-3.md) | [#1454 正常结算已核](https://github.com/oZlUche/packsoudc/pull/1454)，[四问答复](../acceptance.md#parcel-open-handoff) | `collab/p06-3-map-parcels-r2` |
| 一线 | [P06-4 r2 探查与开启](P06-4.md) | [#1466 样本已核](https://github.com/oZlUche/packsoudc/pull/1466)，[4B 已接入](../acceptance.md#parcel-joined) | `collab/p06-4-open-parcel-r2` |
| 一线 | [P06-2A 获取与空匣预告](P06-2A.md) | [#1442 已交](https://github.com/oZlUche/packsoudc/pull/1442)，[领取和预告已核，投放另验](../acceptance.md#earth-preview-bags) | `collab/p06-2a-bag-access-r1` |
| 一线 | [P07-1D 实战传递记录](P07-1D.md) | [#1476 传递已核](https://github.com/oZlUche/packsoudc/pull/1476) | `collab/p07-1d-earth-events-r1` |
| 一线 | [P07-1E 局内试用](P07-1E.md) | [#1494 已接](https://github.com/oZlUche/packsoudc/pull/1494)，[局内试用已核](../acceptance.md#trial-and-draw) | `collab/p07-1e-earth-trial-r1` |
| 一线 | [P07-1F 发现与偏好](P07-1F.md) | [#1502 核心已核](https://github.com/oZlUche/packsoudc/pull/1502)，[偏好裁定](../acceptance.md#memory-layout) | `collab/p07-1f-earth-memory-r1` |
| 一线 | [P07-1N 神坛改信预览](P07-1N.md) | [#1505 预览已核](https://github.com/oZlUche/packsoudc/pull/1505)，独立从 1J 起步 | `collab/p07-1n-altar-preview-r1` |
| 一线 | [P07-1P 普通选牌先试摆](P07-1P.md) | [#1508 核心已核](https://github.com/oZlUche/packsoudc/pull/1508)，基于 1E，借用 1K | `collab/p07-1p-try-before-pick-r1` |
| 一线 | [P07-1R 质变选牌试摆](P07-1R.md) | [#1515 核心已核](https://github.com/oZlUche/packsoudc/pull/1515)，从 1P 接 1M | `collab/p07-1r-live-qual-layout-r1` |
| 一线 | [P07-1S 同趟试摆、选用与改信](P07-1S.md) | [#1518 已接](https://github.com/oZlUche/packsoudc/pull/1518)，含 1O 入口区分 | `collab/p07-1s-earth-run-r1` |
| 一线 | [P07-1U 背包落点防护预览](P07-1U.md) | 1S 后接，从 1R 独立起步 | `collab/p07-1u-earth-drag-r1` |
| 二线 | [P06-4A r2 随机落点](P06-4A.md) | [#1456 已交](https://github.com/oZlUche/packsoudc/pull/1456)，`acf012d8d` 已核 | `collab/p06-4a-parcel-location-r2` |
| 二线 | [P06-4B r2 开启移交](P06-4B.md) | [#1464 已交](https://github.com/oZlUche/packsoudc/pull/1464)，`bcff21965` 判定已核，[凭据期限已定](../acceptance.md#parcel-delivery) | `collab/p06-4b-parcel-open-r2` |
| 二线 | [P07-1A 双盾分担](P07-1A.md) | [#1416 已交件](https://github.com/oZlUche/packsoudc/pull/1416)，代码 `e579724fd` | `collab/p07-1a-earth-share-r1` |
| 二线 | [P07-1B 自然领悟](P07-1B.md) | [#1423 已交件](https://github.com/oZlUche/packsoudc/pull/1423)，代码 `16f0c2e7d` 已定向核对 | `collab/p07-1b-earth-discovery-r1` |
| 二线 | [P07-1C 可玩演示](P07-1C.md) | [#1427 演示核心已核](https://github.com/oZlUche/packsoudc/pull/1427)，`a7ba4500b`，简报已交 | `collab/p07-1c-earth-demo-r1` |
| 二线 | [P07-1G 双盾渐进提示](P07-1G.md) | [#1435 提示核心已核](https://github.com/oZlUche/packsoudc/pull/1435)，沿用 1C 窗口 | `collab/p07-1g-earth-hints-r1` |
| 二线 | [P07-1H 大地禁用预览](P07-1H.md) | [#1447 练习已核](https://github.com/oZlUche/packsoudc/pull/1447) | `collab/p07-1h-earth-pool-preview-r1` |
| 二线 | [P07-1I 质变选牌与摆法](P07-1I.md) | [#1474 演练已核](https://github.com/oZlUche/packsoudc/pull/1474) | `collab/p07-1i-earth-choices-r1` |
| 二线 | [P07-1J 改信补选与无信者](P07-1J.md) | [#1483 演练已核](https://github.com/oZlUche/packsoudc/pull/1483) | `collab/p07-1j-earth-convert-r1` |
| 二线 | [P07-1K 免费试摆借双盾](P07-1K.md) | [#1491 入口已核](https://github.com/oZlUche/packsoudc/pull/1491) | `collab/p07-1k-earth-paired-trial-r1` |
| 二线 | [P07-1L 禁用后试抽与重选](P07-1L.md) | [#1497 演练已核](https://github.com/oZlUche/packsoudc/pull/1497) | `collab/p07-1l-earth-pool-draw-r1` |
| 二线 | [P07-1M 本局背包与质变试摆](P07-1M.md) | [#1504 窗口已核](https://github.com/oZlUche/packsoudc/pull/1504)，独立从 1I 起步 | `collab/p07-1m-earth-layout-r1` |
| 二线 | [P07-1O 双盾可选挑战](P07-1O.md) | [#1509 核心已核](https://github.com/oZlUche/packsoudc/pull/1509)，独立从 1K 起步 | `collab/p07-1o-earth-challenge-r1` |
| 二线 | [P07-1Q 出征前牌池配置演练](P07-1Q.md) | [#1512 演练已核](https://github.com/oZlUche/packsoudc/pull/1512)，独立从 1L 起步 | `collab/p07-1q-earth-pool-plan-r1` |
| 二线 | [P07-1T 无信者角色质变演练](P07-1T.md) | [#1519 已接](https://github.com/oZlUche/packsoudc/pull/1519)，独立从 1J 起步 | `collab/p07-1t-faithless-choice-r1` |
| 二线 | [P07-1V 藏身与探头](P07-1V.md) | 1T 后接，缺可测版时可从 1J 先交事件演练 | `collab/p07-1v-faithless-scout-r1` |
| 一线 | [P07-L1-01 万神院暂避与真实出征](P07-L1-01.md) | 1Q 已交，可独立接 | `collab/p07-l1-01-earth-avoid-r1` |
| 一线 | [P07-L1-02 看懂双盾的有效格挡](P07-L1-02.md) | 独立可做，1U 可选接入 | `collab/p07-l1-02-earth-block-r1` |
| 一线 | [P07-L1-03 狩猎分标实战](P07-L1-03.md) | [第三段已核](../acceptance.md#hunt-route-target)，回 L1-06 | `collab/p07-l1-03-hunt-run-r1` |
| 一线 | [P07-L1-04 无信者实局质变与谈判](P07-L1-04.md) | 先做真实选位，再接 1T | `collab/p07-l1-04-faithless-run-r1` |
| 一线 | [P07-L1-05 日神借明实战](P07-L1-05.md) | 先做昼夜记录，再接 L2-02 | `collab/p07-l1-05-sun-run-r1` |
| 一线 | [P07-L1-06 万神院多神演练与出征合流](P07-L1-06.md) | [狩猎入口、日神跨局已核](../acceptance.md#pantheon-graft) | `collab/p07-l1-06-pantheon-play-r1` |
| 二线 | [P07-L2-01 狩猎分标演练](P07-L2-01.md) | 可独立接，先交一线接口 | `collab/p07-l2-01-hunt-split-r1` |
| 二线 | [P07-L2-02 日神借明演练](P07-L2-02.md) | 可独立接，先交一线接口 | `collab/p07-l2-02-sun-carry-r1` |
| 二线 | [P07-L2-03 安德烈乌斯的先手与佯退](P07-L2-03.md) | [开场已核，八问已答](../acceptance.md#opener-rules) | `collab/p07-l2-03-andreus-opener-r1` |
| 二线 | [P07-L2-04 蛮神压怒演练](P07-L2-04.md) | [演练已交，八问已答](../acceptance.md#brute-rules) | `collab/p07-l2-04-brute-delay-r1` |
| 二线 | [P07-L2-05 自然嫁接演练](P07-L2-05.md) | [接枝核心已核，八问已答](../acceptance.md#hide-graft) | `collab/p07-l2-05-nature-graft-r1` |
| 二线 | [P07-L2-06 技巧让手演练](P07-L2-06.md) | [#1569 已接](https://github.com/oZlUche/packsoudc/pull/1569)，[演练核心已核](../acceptance.md#skill-yield-core)，[六问已答](../acceptance.md#rush-yield) | `collab/p07-l2-06-skill-yield-r1` |
| 一线 | [P07-L1-07 安德烈乌斯留空与探头实战](P07-L1-07.md) | [#1566 已接](https://github.com/oZlUche/packsoudc/pull/1566)，[藏身核心已核](../acceptance.md#hide-graft)，估时只接检验通过版 | `collab/p07-l1-07-andreus-scout-run-r1` |
| 一线 | [P07-L1-08 安德烈乌斯绕路与抢先实战](P07-L1-08.md) | [#1573 已接](https://github.com/oZlUche/packsoudc/pull/1573)，[暗记主路径已核](../acceptance.md#rush-yield)，接抢先 | `collab/p07-l1-08-andreus-rush-run-r1` |
| 一线 | [P07-L1-09 安德烈乌斯先手与佯退实战](P07-L1-09.md) | 先独立验首击顺序，再接藏身、抢先 | `collab/p07-l1-09-andreus-feint-run-r1` |
| 一线 | [P07-L1-10 蛮神压怒的真实试用](P07-L1-10.md) | 先接真实得层线索，兑现取 L2-04 | `collab/p07-l1-10-brute-delay-run-r1` |
| 一线 | [P07-L1-11 自然嫁接的真实试用](P07-L1-11.md) | [A2 药物转向已核](../acceptance.md#graft-brutus)，其余待检验 | `collab/p07-l1-11-nature-graft-run-r1` |
| 一线 | [P07-L1-12 技巧让手的真实试用](P07-L1-12.md) | [#1618 已接](https://github.com/oZlUche/packsoudc/pull/1618)，[A2 核心已核](../acceptance.md#yield-garden) | `collab/p07-l1-12-skill-yield-run-r1` |
| 一线 | [P07-L1-13 万神院分组演练与原位返回](P07-L1-13.md) | [#1630 已接](https://github.com/oZlUche/packsoudc/pull/1630)，先交五项分组与原位返回 | `collab/p07-l1-13-pantheon-groups-r1` |
| 一线 | [P07-L1-14 敌人财富与装备预览](P07-L1-14.md) | 独立读取公开敌情与收益 | `collab/p07-l1-14-enemy-wealth-r1` |
| 一线 | [P07-L1-15 战后金币实收与余额](P07-L1-15.md) | 先读真实钱包交易，预估可后接 | `collab/p07-l1-15-battle-receipt-r1` |
| 一线 | [P07-L1-16 战前行动与共享机会](P07-L1-16.md) | [已转 L1-17，局部缺口分开跟进](../acceptance.md#theft-ready) | `collab/p07-l1-16-encounter-actions-r1` |
| 一线 | [P07-L1-17 偷取物品与战利品结算](P07-L1-17.md) | [正常流程已核 #1669](https://github.com/oZlUche/packsoudc/pull/1669)，[存读另核](../acceptance.md#theft-return) | `collab/p07-l1-17-theft-settlement-r1` |
| 一线 | [P07-L1-18 安德烈乌斯十牌实战联动](P07-L1-18.md) | [已交 #1677](https://github.com/oZlUche/packsoudc/pull/1677)，[接十牌](../acceptance.md#trip-handoff) | `collab/p07-l1-18-andreus-ten-r1` |
| 一线 | [P07-L1-19 三名基础角色每趟借包](P07-L1-19.md) | [已交 #1707](https://github.com/oZlUche/packsoudc/pull/1707)，出征准备和回收 | `collab/p07-l1-19-expedition-bags-r1` |
| 一线 | [P07-L1-20 马库斯协防实战与格挡来源](P07-L1-20.md) | [已交 #1716](https://github.com/oZlUche/packsoudc/pull/1716) | `collab/p07-l1-20-marcus-guard-run-r1` |
| 一线 | [P07-L1-21 军功牌换位预览实局接入](P07-L1-21.md) | [已交件 #1724](https://github.com/oZlUche/packsoudc/pull/1724) | `collab/p07-l1-21-marcus-honor-run-r1` |
| 一线 | [P07-L1-22 战前四秒与换装对照](P07-L1-22.md) | [已交件 #1731](https://github.com/oZlUche/packsoudc/pull/1731) | `collab/p07-l1-22-four-second-r1` |
| 一线 | [P07-L1-23 万神院里试协防与军功牌](P07-L1-23.md) | [已交件 #1737](https://github.com/oZlUche/packsoudc/pull/1737) | `collab/p07-l1-23-marcus-practice-r1` |
| 二线 | [P07-L2-07 占星师改星演练](P07-L2-07.md) | [#1576 已接](https://github.com/oZlUche/packsoudc/pull/1576)，先交目标与替代概率 | `collab/p07-l2-07-star-reroll-r1` |
| 二线 | [P07-L2-08 拾荒者折返演练](P07-L2-08.md) | 独立回访与地面物副本 | `collab/p07-l2-08-scavenger-return-r1` |
| 二线 | [P07-L2-09 马库斯军功牌布阵演练](P07-L2-09.md) | [旧版已交，不接入万神院](../acceptance.md#marcus-passive) | `collab/p07-l2-09-marcus-formation-r1` |
| 二线 | [P07-L2-10 布鲁图斯轻装与压舱演练](P07-L2-10.md) | [#1617](https://github.com/oZlUche/packsoudc/pull/1617) [已交，A2 八问已答](../acceptance.md#brutus-a2) | `collab/p07-l2-10-brutus-load-r1` |
| 二线 | [P07-L2-11 园丁采集与留籽演练](P07-L2-11.md) | [#1626 已接](https://github.com/oZlUche/packsoudc/pull/1626)，[八问已答](../acceptance.md#garden-rules)，操作窗已核，交记录后接 L2-12 | `collab/p07-l2-11-gardener-seed-r1` |
| 二线 | [P07-L2-12 鉴宝师预查与鉴定演练](P07-L2-12.md) | 先交预查与唯一身份 | `collab/p07-l2-12-appraiser-check-r1` |
| 二线 | [P07-L2-13 固定战点逃跑与行动选择](P07-L2-13.md) | 独立交可用性与互斥表 | `collab/p07-l2-13-action-choice-r1` |
| 二线 | [P07-L2-14 留一手与休息补次演练](P07-L2-14.md) | 独立交扣次和读回规则 | `collab/p07-l2-14-action-ledger-r1` |
| 二线 | [P07-L2-15 原掉落锁定与眼力选物](P07-L2-15.md) | [选物已核，按原批次接入](../acceptance.md#take-one) | `collab/p07-l2-15-theft-pool-r1` |
| 二线 | [P07-L2-16 趁乱脱身与败后求饶演练](P07-L2-16.md) | [已交，支付另核](../acceptance.md#probe-terms) | `collab/p07-l2-16-escape-odds-r1` |
| 二线 | [P07-L2-17 十张专属牌与行动组合演练](P07-L2-17.md) | [已认领 #1674](https://github.com/oZlUche/packsoudc/pull/1674)，[演练已核，交清接 L2-18](../acceptance.md#trip-handoff) | `collab/p07-l2-17-andreus-combos-r1` |
| 二线 | [P07-L2-18 借包初摆与离场回收演练](P07-L2-18.md) | [已交件 #1682](https://github.com/oZlUche/packsoudc/pull/1682)，独立交摆放与物品归属模型 | `collab/p07-l2-18-loan-layout-r1` |
| 二线 | [P07-L2-19 马库斯协防折算与换盾演练](P07-L2-19.md) | [已交 #1703](https://github.com/oZlUche/packsoudc/pull/1703)，协防取 0cd1ce06d | `collab/p07-l2-19-marcus-guard-r1` |
| 二线 | [P07-L2-20 马库斯军功牌换位预览](P07-L2-20.md) | [已交 #1711](https://github.com/oZlUche/packsoudc/pull/1711)，交清后接 T05 | `collab/p07-l2-20-marcus-honor-preview-r1` |
| 一线交候选，检验线验证 | [P06-6 综合提测](P06-6.md) | P05 验收交付、2A、3 和 4 第二轮可用 | `collab/p06-6-candidate` |

<a id="claude-1"></a>
## 一线接单顺序

1. [#1442](https://github.com/oZlUche/packsoudc/pull/1442) 交出 2A 后接 **3 r2 → 4 r2**。不等修复，不回 #1418。不把 2A 当作 3 的父版，6 再合流。
2. 一线 **1P → 1R → 1S → [1U](P07-1U.md)**。1S 交件后从 1R `f56dd6229` 接 1U。1P、1O 已核，1R 交件后按[入口裁定](../acceptance.md#pick-challenge)接 1S。受阻可按 [1S](P07-1S.md) 先接 1F 和 1N。4B 已在 #1466 接入，不重复接单。按 [6](P06-6.md) 交候选的条件齐备时在下一交接点优先切回 P06。
3. 1U 后接 [L1-01](P07-L1-01.md) → [L1-02](P07-L1-02.md) → [L1-03](P07-L1-03.md) → [L1-04](P07-L1-04.md) → [L1-05](P07-L1-05.md) → [L1-06](P07-L1-06.md)。缺二线判定先交真实线索与选择预览，实际写入待接口到位。
4. 一线 #1551 已交 A2 可用部分，当前顺序为 [L1-07 安德烈乌斯留空与探头实战](P07-L1-07.md) → [L1-08 安德烈乌斯绕路与抢先实战](P07-L1-08.md) → [L1-09 安德烈乌斯先手与佯退实战](P07-L1-09.md) → [L1-10 蛮神压怒的真实试用](P07-L1-10.md) → [L1-11 自然嫁接的真实试用](P07-L1-11.md) → [L1-12 技巧让手的真实试用](P07-L1-12.md) → [L1-13 万神院分组演练与原位返回](P07-L1-13.md)。各从 #1551 的卡内固定代码独立起步，按增量接回同一候选。局部依赖缺失不等修复。
5. P07-L1-13 后按[新设计](P07-财富行动与借包.md)接 [L1-14 敌人财富与装备预览](P07-L1-14.md) → [L1-15 战后金币实收与余额](P07-L1-15.md) → [L1-16 战前行动与共享机会](P07-L1-16.md) → [L1-17 偷取物品与战利品结算](P07-L1-17.md) → [L1-18 安德烈乌斯十牌实战联动](P07-L1-18.md) → [L1-19 三名基础角色每趟借包](P07-L1-19.md) → [L1-20 马库斯协防实战与格挡来源](P07-L1-20.md) → [L1-21 军功牌换位预览实局接入](P07-L1-21.md) → [L1-22 战前四秒](P07-L1-22.md) → [L1-23 万神院试协防与军功牌](P07-L1-23.md) → [T07 目标选单接线](P07-T07.md) → [T19 战后留下伤药](P07-T19.md) → [T22 佯退与必闪](P07-T22.md) → [T25 再补闪避](P07-T25.md) → [T17 六题入口](P07-T17.md) → [MOD-01 保护开关](功能开关与背包决策.md#m01) → [MOD-03 信仰接入](功能开关与背包决策.md#m03) → MOD-04 → 续 MOD-03 A2 → MOD-07 → MOD-10 → [MOD-13](模块化核查与分批改造.md#m13) → [MOD-14](模块化核查与分批改造.md#m14) → [MOD-186](模块化核查与分批改造.md#m186) → [MOD-199](模块化核查与分批改造.md#m199) → [MOD-207](模块化核查与分批改造.md#m207) → [MOD-221](模块化核查与分批改造.md#m221) → [MOD-237](模块化核查与分批改造.md#m237) → [MOD-27](模块化核查与分批改造.md#m27) → [MOD-29](模块化核查与分批改造.md#m29) → [MOD-211](模块化核查与分批改造.md#m211) → [MOD-266](模块化核查与分批改造.md#m266) → [MOD-281](模块化核查与分批改造.md#m281) → [MOD-290](模块化核查与分批改造.md#m290) → [MOD-299](模块化核查与分批改造.md#m299) → [MOD-308](模块化核查与分批改造.md#m308) → [MOD-323](模块化核查与分批改造.md#m323) → [MOD-328](模块化核查与分批改造.md#m328) → [MOD-335](模块化核查与分批改造.md#m335) → [MOD-344](模块化核查与分批改造.md#m344) → [MOD-352](模块化核查与分批改造.md#m352) → [MOD-353](模块化核查与分批改造.md#m353) → [MOD-362](模块化核查与分批改造.md#m362) → [MOD-367](模块化核查与分批改造.md#m367) → [MOD-376](模块化核查与分批改造.md#m376)。

<a id="claude-2"></a>
## 二线接单顺序

1. [1G](https://github.com/oZlUche/packsoudc/pull/1435) 已交。[1H](https://github.com/oZlUche/packsoudc/pull/1447) 交出后接 **4A r2 → 4B r2**。不等一线。每个模块交可单独引入的提交及接口样例。
2. 随后 **1I → 1J**，各自从 [P07-0](https://github.com/oZlUche/packsoudc/pull/1397) `fed319a98` 独立起步。随后接 **[1K](P07-1K.md)**，从 #1435 的 `b6c26f88d` 起步。交件后接 [1L](P07-1L.md)，从 #1447 的 `9a5cf650c` 起步。再接 [1M](P07-1M.md)，从 #1474 的 `136e8e590` 起步。随后从 #1491 的 `376914564` 接 [1O](P07-1O.md)。之后从 #1497 的 `6751ed841` 接 [1Q](P07-1Q.md)。再从 #1483 的 `9c4e7170c` 接 [1T](P07-1T.md)。1T 交件后按实测代码 SHA 接 [1V](P07-1V.md)。两线各自一次只写一张。若已切到后备卡，先交当前卡或记录暂停点再回 P06。
3. 1V 后接 [L2-01](P07-L2-01.md) → [L2-02](P07-L2-02.md) → [L2-03](P07-L2-03.md) → [L2-04](P07-L2-04.md) → [L2-05](P07-L2-05.md) → [L2-06](P07-L2-06.md)。先交狩猎、日神可引入的规则和样例，不用等一线接入。
4. 二线 L2-04 → 05 → 06 之后接 [L2-07 占星师改星演练](P07-L2-07.md) → [L2-08 拾荒者折返演练](P07-L2-08.md) → [L2-09 马库斯军功牌布阵演练](P07-L2-09.md) → [L2-10 布鲁图斯轻装与压舱演练](P07-L2-10.md) → [L2-11 园丁采集与留籽演练](P07-L2-11.md) → [L2-12 鉴宝师预查与鉴定演练](P07-L2-12.md)。六项独立演练不等实局接入。
5. P07-L2-12 后按[新设计](P07-财富行动与借包.md)接 [L2-13 固定战点逃跑与行动选择](P07-L2-13.md) → [L2-14 留一手与休息补次演练](P07-L2-14.md) → [L2-15 原掉落锁定与眼力选物](P07-L2-15.md) → [L2-16 趁乱脱身与败后求饶演练](P07-L2-16.md) → [L2-17 十张专属牌与行动组合演练](P07-L2-17.md) → [L2-18 借包初摆与离场回收演练](P07-L2-18.md) → [L2-19 马库斯协防折算与换盾演练](P07-L2-19.md) → [L2-20 军功牌换位预览](P07-L2-20.md)。

6. L2-20 交件后接 [T05 技巧挑战](P07-T05.md)，再接 [T09 留盾位](P07-T09.md) → [T11 换包](P07-T11.md) → [T12 两件受益](P07-T12.md) → [T14 最后一次预查](P07-T14.md) → [T16 改星留盾](P07-T16.md) → [T21 留一次机会](P07-T21.md) → [T24 留货与闪避](P07-T24.md) → [T27 第二手九成](P07-T27.md) → [MOD-02 背包预设](功能开关与背包决策.md#m02) → MOD-05 → MOD-08 → MOD-11 → [T30 鉴定双选](P07-T30.md) → [T32 预查后换装](P07-T32.md) → [MOD-16](模块化核查与分批改造.md#m16) → [MOD-18](模块化核查与分批改造.md#m18) → [MOD-22](模块化核查与分批改造.md#m22) → [MOD-26](模块化核查与分批改造.md#m26) → [MOD-28](模块化核查与分批改造.md#m28) → [MOD-33](模块化核查与分批改造.md#m33) → [MOD-34](模块化核查与分批改造.md#m34) → [MOD-38](模块化核查与分批改造.md#m38)。每张用本卡自己的基线。

<a id="claude-3"></a>
<a id="trials"></a>
## 三线接单顺序与二线续单

[三线 #1683](https://github.com/oZlUche/packsoudc/pull/1683) 指定 T01 → T02 → T03 → T04 → T06 → T08 → T10 → T13 → T15 → T18 → T20 → T23 → T26 → T28 → T29 → T31 → T34 → MOD-06 → MOD-09 → MOD-12 → T36 → T38 → T39 → MOD-15 → MOD-17 → MOD-19 → MOD-20 → MOD-21 → MOD-23 → MOD-24 → MOD-25 → MOD-30 → MOD-31 → MOD-32 → MOD-35 → MOD-36 → MOD-37 → MOD-39 → MOD-40 → MOD-41 → MOD-42 → MOD-43 → MOD-44 → MOD-45 → MOD-47 → MOD-49 → MOD-50 → MOD-51 → MOD-53 → MOD-54 → MOD-56 → MOD-57 → MOD-58 → MOD-59 → MOD-61 → MOD-62 → MOD-63 → MOD-69 → MOD-70 → MOD-71 → MOD-74 → MOD-75 → MOD-78 → MOD-80 → MOD-81 → MOD-86 → MOD-87 → MOD-89 → MOD-93 → MOD-98 → MOD-100 → MOD-103 → MOD-105 → MOD-106 → MOD-111 → MOD-112 → MOD-113 → MOD-116 → MOD-117 → MOD-118 → MOD-124 → MOD-125 → MOD-126 → MOD-127 → MOD-128 → MOD-130 → MOD-134 → MOD-137 → MOD-138 → MOD-142 → MOD-143 → MOD-145 → MOD-147 → MOD-150 → MOD-152 → MOD-154 → MOD-156 → MOD-158 → MOD-160 → MOD-161 → MOD-163 → MOD-165 → MOD-166 → MOD-170 → MOD-172 → MOD-173 → MOD-175 → MOD-177 → MOD-179 → MOD-180 → MOD-183 → MOD-187 → MOD-188 → MOD-191 → MOD-192 → MOD-194 → MOD-196 → MOD-197 → MOD-198 → MOD-202 → MOD-203 → MOD-204 → MOD-205 → MOD-206 → MOD-212 → MOD-213 → MOD-214 → MOD-218 → MOD-220 → MOD-222 → MOD-223 → MOD-227 → MOD-230 → MOD-231 → MOD-233 → MOD-234 → MOD-236 → MOD-241 → MOD-242 → MOD-244 → MOD-248 → MOD-249 → MOD-250 → MOD-254 → MOD-256 → MOD-257 → MOD-258 → MOD-261 → MOD-262 → MOD-263 → MOD-268 → MOD-269 → MOD-270 → MOD-271 → MOD-276 → MOD-277 → MOD-278 → MOD-284 → MOD-285 → MOD-286 → MOD-287 → MOD-292 → MOD-293 → MOD-295 → MOD-300 → MOD-301 → MOD-302 → MOD-305 → MOD-307 → MOD-310 → MOD-314 → MOD-315 → MOD-316 → MOD-320 → MOD-321 → MOD-322 → MOD-327 → MOD-332 → MOD-333 → MOD-339 → MOD-340 → MOD-342 → MOD-343 → MOD-345 → MOD-346 → MOD-349 → MOD-350 → MOD-356 → MOD-360 → MOD-361 → MOD-363 → MOD-369 → MOD-371 → MOD-373 → MOD-375。四线 [#1916](https://github.com/oZlUche/packsoudc/pull/1916) 指定 MOD-65 → MOD-66 → MOD-67 → MOD-68 → MOD-72 → MOD-76 → MOD-79 → MOD-82 → MOD-83 → MOD-84 → MOD-94 → MOD-95 → MOD-96 → MOD-99 → MOD-101 → MOD-102 → MOD-107 → MOD-108 → MOD-110 → MOD-115 → MOD-119 → MOD-120 → MOD-121 → MOD-123 → MOD-131 → MOD-132 → MOD-133 → MOD-135 → MOD-139 → MOD-140 → MOD-144 → MOD-146 → MOD-148 → MOD-151 → MOD-153 → MOD-157 → MOD-159 → MOD-164 → MOD-168 → MOD-169 → MOD-171 → MOD-176 → MOD-181 → MOD-182 → MOD-185 → MOD-189 → MOD-190 → MOD-193 → MOD-201 → MOD-209 → MOD-210 → MOD-216 → MOD-217 → MOD-219 → MOD-225 → MOD-226 → MOD-229 → MOD-232 → MOD-235 → MOD-238 → MOD-239 → MOD-243 → MOD-245 → MOD-247 → MOD-251 → MOD-252 → MOD-255 → MOD-259 → MOD-260 → MOD-264 → MOD-265 → MOD-273 → MOD-274 → MOD-275 → MOD-279 → MOD-280 → MOD-283 → MOD-288 → MOD-289 → MOD-291 → MOD-296 → MOD-297 → MOD-303 → MOD-304 → MOD-309 → MOD-311 → MOD-312 → MOD-313 → MOD-318 → MOD-319 → MOD-325 → MOD-326 → MOD-329 → MOD-330 → MOD-334 → MOD-336 → MOD-337 → MOD-338 → MOD-347 → MOD-351 → MOD-357 → MOD-358 → MOD-364 → MOD-365 → MOD-366 → MOD-370 → MOD-372 → MOD-374。T05 → T09 → T11 → T12 → T14 → T16 → T21 → T24 → T27 → MOD-02 → MOD-05 → MOD-08 → MOD-11 → T30 → T32 → MOD-16 → MOD-18 → MOD-22 → MOD-26 → MOD-28 → MOD-33 → MOD-34 → MOD-38 → MOD-46 → MOD-48 → MOD-52 → MOD-55 → MOD-60 → MOD-64 → MOD-73 → MOD-77 → MOD-85 → MOD-97 → MOD-104 → MOD-109 → MOD-122 → MOD-114 → MOD-129 → MOD-136 → MOD-141 → MOD-149 → MOD-155 → MOD-162 → MOD-167 → MOD-174 → MOD-178 → MOD-184 → MOD-195 → MOD-200 → MOD-208 → MOD-215 → MOD-224 → MOD-228 → MOD-240 → MOD-246 → MOD-253 → MOD-267 → MOD-272 → MOD-282 → MOD-294 → MOD-298 → MOD-306 → MOD-317 → MOD-324 → MOD-331 → MOD-341 → MOD-348 → MOD-354 → MOD-355 → MOD-359 → MOD-368 仅二线领取。一线在 L1-23 后依次接 T07、T19、T22、T25、T17、MOD-01、MOD-03（A1、A2 已交）、MOD-04、MOD-07、MOD-10、MOD-13、MOD-14、MOD-186、MOD-199、MOD-207、MOD-221、MOD-237、MOD-27、MOD-29、MOD-211、MOD-266、MOD-281、MOD-290、MOD-299、MOD-308、MOD-323、MOD-328、MOD-335、MOD-344、MOD-352、MOD-353、MOD-362、MOD-367、MOD-376。均为 r1，T 系列按[共同设计](可选挑战.md)交件，MOD 系列按各卡指定基线与文件清单交接，不整支叠加。实际持有人按远端认领核实。

| 指定线程 | 任务 | 何时可接 | 唯一分支 |
|---|---|---|---|
| claude-3 | [P07-T01 狩猎 · 一战削弱两项](P07-T01.md) | [已交件 #1687](https://github.com/oZlUche/packsoudc/pull/1687) | `collab/p07-t01-hunt-trial-r1` |
| claude-3 | [P07-T02 日神 · 把白昼的增量留到夜里](P07-T02.md) | [已交件 #1694](https://github.com/oZlUche/packsoudc/pull/1694) | `collab/p07-t02-sun-trial-r1` |
| claude-3 | [P07-T03 蛮神 · 让晚一击吃到压怒](P07-T03.md) | [已交 #1704](https://github.com/oZlUche/packsoudc/pull/1704) | `collab/p07-t03-brute-trial-r1` |
| claude-3 | [P07-T04 自然 · 护己与接枝](P07-T04.md) | [已交 #1709](https://github.com/oZlUche/packsoudc/pull/1709) | `collab/p07-t04-nature-trial-r1` |
| claude-3 | [P07-T06 从目标进入免费试摆](P07-T06.md) | [已交 #1714](https://github.com/oZlUche/packsoudc/pull/1714)，不依赖 T05 | `collab/p07-t06-trial-picker-r1` |
| claude-3 | [P07-T08 有限时间抢先手](P07-T08.md) | [已交件 #1723](https://github.com/oZlUche/packsoudc/pull/1723) | `collab/p07-t08-scout-trial-r1` |
| claude-3 | [P07-T10 拾荒者返程](P07-T10.md) | [已交件 #1729](https://github.com/oZlUche/packsoudc/pull/1729) | `collab/p07-t10-return-trial-r1` |
| claude-3 | [P07-T13 吃掉两份，留下三种](P07-T13.md) | [已交件 #1735](https://github.com/oZlUche/packsoudc/pull/1735) | `collab/p07-t13-seed-trial-r1` |
| claude-2 | [P07-T05 技巧 · 在耐力刚好时让手](P07-T05.md) | [已交 #1715](https://github.com/oZlUche/packsoudc/pull/1715) | `collab/p07-t05-skill-trial-r1` |
| claude-2 | [P07-T09 留出盾位仍能守住](P07-T09.md) | [已交件 #1722](https://github.com/oZlUche/packsoudc/pull/1722) | `collab/p07-t09-guard-trial-r1` |
| claude-2 | [P07-T11 换回自己的包，带走同一批货](P07-T11.md) | [已交件 #1728](https://github.com/oZlUche/packsoudc/pull/1728) | `collab/p07-t11-packing-trial-r1` |
| claude-2 | [P07-T12 换一格，让两件武器都受益](P07-T12.md) | [已交件 #1734](https://github.com/oZlUche/packsoudc/pull/1734) | `collab/p07-t12-honor-trial-r1` |
| claude-1 | [P07-T07 大地与狩猎往返](P07-T07.md) | [已交件 #1749](https://github.com/oZlUche/packsoudc/pull/1749) | `collab/p07-t07-pantheon-trials-r1` |
| claude-1 | [P07-T19 战后留下伤药](P07-T19.md) | [已交件 #1759](https://github.com/oZlUche/packsoudc/pull/1759) | `collab/p07-t19-theft-trial-r1` |
| claude-1 | [P07-T22 哪两次来袭能触发必闪](P07-T22.md) | [已交件 #1765](https://github.com/oZlUche/packsoudc/pull/1765) | `collab/p07-t22-dodge-trial-r1` |
| claude-2 | [P07-T14 最后一次预查](P07-T14.md) | [已交件 #1743](https://github.com/oZlUche/packsoudc/pull/1743) | `collab/p07-t14-appraiser-trial-r1` |
| claude-3 | [P07-T15 轻装赶路](P07-T15.md) | [已交件 #1741](https://github.com/oZlUche/packsoudc/pull/1741) | `collab/p07-t15-brutus-trial-r1` |
| claude-2 | [P07-T16 改星留盾](P07-T16.md) | [已交件 #1752](https://github.com/oZlUche/packsoudc/pull/1752) | `collab/p07-t16-star-trial-r1` |
| claude-3 | [P07-T18 带两件脱身](P07-T18.md) | [已交件 #1746](https://github.com/oZlUche/packsoudc/pull/1746) | `collab/p07-t18-escape-trial-r1` |
| claude-3 | [P07-T20 求饶时保住贵重品](P07-T20.md) | [已交件 #1751](https://github.com/oZlUche/packsoudc/pull/1751) | `collab/p07-t20-ransom-trial-r1` |
| claude-3 | [P07-T23 挡住第一击，让先手准备再加一次](P07-T23.md) | [已交件 #1754](https://github.com/oZlUche/packsoudc/pull/1754) | `collab/p07-t23-headstart-trial-r1` |
| claude-2 | [P07-T21 偷两件再溜走，还留一次机会](P07-T21.md) | [A2 已交 #1760](https://github.com/oZlUche/packsoudc/pull/1760) | `collab/p07-t21-ledger-trial-r1` |
| claude-2 | [P07-T24 留住委托货，让首轮闪避达到 45%](P07-T24.md) | [已交件 #1772](https://github.com/oZlUche/packsoudc/pull/1772) | `collab/p07-t24-loadhide-trial-r1` |
| claude-1 | [P07-T25 赶在来袭前补回闪避](P07-T25.md) | [已交件 #1771](https://github.com/oZlUche/packsoudc/pull/1771) | `collab/p07-t25-restack-trial-r1` |
| claude-3 | [P07-T26 偷袭削血还是抢先命中](P07-T26.md) | [已交件 #1758](https://github.com/oZlUche/packsoudc/pull/1758) | `collab/p07-t26-initiative-trial-r1` |
| claude-2 | [P07-T27 用最少踩点让第二手达到九成](P07-T27.md) | [已交件 #1779](https://github.com/oZlUche/packsoudc/pull/1779) | `collab/p07-t27-casework-trial-r1` |
| claude-3 | [P07-T28 原地再挑战，只走一步到 B](P07-T28.md) | [已交件 #1763](https://github.com/oZlUche/packsoudc/pull/1763) | `collab/p07-t28-revisit-trial-r1` |
| claude-3 | [P07-T29 三次预查降低搜索遇敌率](P07-T29.md) | [已交件 #1768](https://github.com/oZlUche/packsoudc/pull/1768) | `collab/p07-t29-searchrisk-trial-r1` |
| claude-1 | [P07-T17 万神院连续试六种目标](P07-T17.md) | [已交件 #1777](https://github.com/oZlUche/packsoudc/pull/1777) | `collab/p07-t17-six-trials-r1` |
| claude-2 | [P07-T30 一次鉴定看两条，保留原词条](P07-T30.md) | [已交 #1820](https://github.com/oZlUche/packsoudc/pull/1820)，[A1 答复](../acceptance.md#drawtwo-a1)及 [A2 答复](../acceptance.md#marcus-return-gear) | `collab/p07-t30-drawtwo-trial-r1` |
| claude-3 | [P07-T31 放弃初选，换另一件鉴定](P07-T31.md) | [已交件 #1774](https://github.com/oZlUche/packsoudc/pull/1774) | `collab/p07-t31-redraw-trial-r1` |
| claude-2 | [P07-T32 预查后换装，保住开场盾与直伤](P07-T32.md) | [已交件 #1830](https://github.com/oZlUche/packsoudc/pull/1830)，[A2 答复](../acceptance.md#loan-settle-map) | `collab/p07-t32-checkedgear-trial-r1` |
| claude-3 | [P07-T34 用两枚路标赶到六号点](P07-T34.md) | [已交件 #1783](https://github.com/oZlUche/packsoudc/pull/1783) | `collab/p07-t34-waymark-trial-r1` |
| claude-1 | [P07-T35 把一份作物带到下一章](P07-T35.md) | **暂停，不可认领**，保留原归属 | `collab/p07-t35-overwinter-trial-r1` |
| claude-3 | [P07-T36 熬汤保盾](P07-T36.md) | [已交件 #1809](https://github.com/oZlUche/packsoudc/pull/1809)，独立取 L2-11 | `collab/p07-t36-soup-trial-r1` |
| claude-1 | [P07-T37 拆换保留原件](P07-T37.md) | **暂停，不可认领**，保留原归属 | `collab/p07-t37-salvage-trial-r1` |
| claude-3 | [P07-T38 商店借土](P07-T38.md) | [已交件 #1814](https://github.com/oZlUche/packsoudc/pull/1814)，独立取 L2-11 | `collab/p07-t38-soil-trial-r1` |
| claude-3 | [P07-T39 园丁以新换旧](P07-T39.md) | [已交 #1822](https://github.com/oZlUche/packsoudc/pull/1822)，候选合流保留 #1823 | `collab/p07-t39-graft-offer-r1` |
| claude-1 | [MOD-01 保护开关](功能开关与背包决策.md#m01) | [已交件 #1785](https://github.com/oZlUche/packsoudc/pull/1785)，取 P06-4 r2 | `collab/mod-01-protection-r1` |
| claude-2 | [MOD-02 背包预设](功能开关与背包决策.md#m02) | [已交件 #1787](https://github.com/oZlUche/packsoudc/pull/1787)，取 L1-23 | `collab/mod-02-bag-plan-r1` |
| claude-1 | [MOD-03 信仰开关与接入](功能开关与背包决策.md#m03) | [A1 已交 #1793，04 后续 A2](https://github.com/oZlUche/packsoudc/pull/1793)，独立取 L1-23 | `collab/mod-03-faith-run-r1` |

<a id="两线共同约定"></a>
## 各开发线程共同约定

1. **认领。** 各自独立检出。首个提交只新增 `docs/collaboration/推进/工作中/<线程号>/<任务号>.md`，填线程号、会话标识、UTC 时间、轮次、基线 SHA、可写范围及下一交接点。第二轮将文件名改用 `<任务号>-r2.md`，如 `P06-3-r2.md`，保留旧轮记录。普通推送到指定分支并回读核实，再开草稿 PR。已有认领沿用原记录。分支受限时在原交接处说明限制，保留指定权。
2. **基线。** 一线首单沿用 `1c3bd43ef`。3、4A、4B 第二轮 PR 指向 `collab/p06-2-protection`，4 第二轮指向 3 第二轮，父项已合入则同步 main 并核对差异。二线按各卡指定基线与 PR 目标交付。所有开发 PR 标「候选，勿合并」。一线仅按二线交付的代码 SHA 引入对应模块、测试和 UID，不带认领文件、无关历史或旧 P05 代码。
3. **写入边界。** 一线负责 P07 实局候选、P06 正式入口、接线、T19、T22、T25 独立演练、MOD-29 目录接入、MOD-01 和 MOD-03 宿主接线、T17 六题接线、相关定义、双语文案、存档与流程测试。每卡限本卡需要的文件，认领时列明。二线仅新增指定模块、专属测试及 1C、1G～1M、1O、1Q、1T、1V、L2-01～20、T05、T09、T11、T12、T14、T16、T21、T24、T27、MOD-02、T30 与 T32 各卡授权的隔离演示文件。新增线程按各自卡内的写入范围和接线人分工执行。各线只更新本人记录，作为独立简报。一线在阶段交接时汇总到[开发页](../development.md)。不改对方分支、公共看板或验收页。
4. **交件。** 记录 PR、父版、可测 SHA、实际运行的 Godot 4.7.1 命令、命中和退出码、种子或样本、预期与结果、图形证据及未测范围。上游模块交接口示例和可独立引入的提交。交出可用结果后直接接下一张满足条件的卡，不等合并、返修或逐项验收。任一线只剩两张或更少可开工卡时，在本人记录和 PR 提前报余量。无下一张时回[总看板](../tasks.md)，不自行扩大范围。
5. **验收。** 依[验证方式](../验证方式.md)保留原检查。每次新增物品去向都对照正常撤离、无保护失败和已有保护组合。临时样本不能代替真实流程。缺陷与漏测按编号交[检验线](../../qa/未解决区/README.md)，主 Codex 独立验核心，只有受影响的路线暂停。
