# QA-Entrust-Session · 远程托付旧确认跨档生效

**已定向复测通过** · [#1411 · 2cd706e4e](https://github.com/oZlUche/packsoudc/pull/1411#issuecomment-7735552930)，[实测及限制](../../../reports/testing/2026-12-15-qa-entrust-fix.md)。仅限修复分支，以下为原单。

P06-1 [#1394](https://github.com/oZlUche/packsoudc/pull/1394) `78a9468ad`。沿用检验线[服务层复现](https://github.com/oZlUche/packsoudc/pull/1394#issuecomment-7733033812)及[同一 GameFlow 切档证据](https://github.com/oZlUche/packsoudc/pull/1394#issuecomment-7733086885)。A 预览 UID 3，B 未预览即凭 A 的 key 封存成功，可用次数 1→0，读盘可见。真实档位种子 1、2 切回也可复用。界面能否带出旧确认尚未证实。

**裁决**　只暂停旧预览确认。未确认的预览限当前档、远征与本次载入会话，切档再切回、重载或另开一局都要重选。确认时重验持久实物身份、数量、来源、落点和余次。已确认封存与已用次数仍按原档恢复。

请修复线程与排查 Codex 沿用本单。对照同局新预览成功、同 UID 不同实物、跨档、切回和重载。拒绝时两档位置、封存、余次与落盘内容不动，新预览仍可正常送一次。正常同档托付和 P06-2 继续开发。

## 检验线独立记录

高优先级，待 Claude 修复线程与一线协调。[已通知 #1394](https://github.com/oZlUche/packsoudc/pull/1394#issuecomment-7733033812)。仅暂停跨档旧托付确认。服务层已复现，真实界面自然保留旧请求未确认。[任务](../../推进/P06-parallel.md) · [报告](../../../reports/testing/2026-12-15-qa-batch4.md)。

**构建与复现**　collab/p06-1-entrust，基线 34fcd2120，新增 93cf22a93，实测 78a9468ad。打开 p06_entrust，同一 GameFlow 用 FlowSupport 依次在槽 1、2 以种子 1、2 标准出征，进入首节点并装备背囊，分别 save 和 save_meta，不手动重置编号。load_slot(1)，取 remote_entrust_plan 首个合格 UID 3 的 key。load_slot(2)，不在 B 报价，直接 remote_entrust(3,A.key)，用 RunSave.read 读磁盘，再切回 A 提交原请求。

**预期与实际**　应拒绝，实物、封存及次数均不变。[磁盘记录](../../../reports/testing/evidence/2026-12-15-qa-batch4/switch.txt)依次为棋盘、仓库、保险箱、封存、已用、剩余。B 从 true/false/false/false/0/1 变为 false/false/true/true/1/0。A 提交前未变，同一 key 仍能在 A 生效。[独立路径对照](../../../reports/testing/evidence/2026-12-15-qa-batch4/six.txt)重置夹具编号，三个种子均接受旧 key，次数用完重交拒绝，未证实重复扣金或复制。

**定位与验收**　core/run/modules/safe_module.gd:244–261 的 _plan_key 使用局内编号、定义、位置和次数等可重复值，core/run/game_flow.gd:1894–1915 提交。绑定本次读档会话、出征及实物身份，跨档、切回、重读后旧请求拒绝且内存磁盘零变化。B 新预览仅成功一次，重交不再耗次。[P06 规则](../../推进/P06.md)。修复 PR、SHA、独立复测待填。
