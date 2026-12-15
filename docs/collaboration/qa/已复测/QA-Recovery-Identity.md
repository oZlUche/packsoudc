# QA-Recovery-Identity · 追索原件与旧记录

**修复候选复测通过，归档。** #1503 65d63a944 含 #1466 的 1caf41a4a。[独立复测](../../../reports/testing/2026-12-15-qa-held-recheck.md)。原开发头仍待接入修复，阶段放行由主线决定。

## 历史记录

**严重，合流复测退回。** 1caf41a4a 已修复同量错件删源。待核时仍可用原 VIEW 进入 LOOT，取出戒指托付撤离后仓库增加 1，下一局原包又有 1。限同版本故障注入，正常 UI 未确认。[复现、代码与验收](../../../reports/testing/2026-12-15-qa-held-view.md) · [修复线](https://github.com/oZlUche/packsoudc/pull/1485#issuecomment-7749415778)。仅限制待核重访和中断补完。

### 上次交接

**严重，合流后待独立复测。** [修复线回交](https://github.com/oZlUche/packsoudc/pull/1485#issuecomment-7748060959) 的 `7ff68a294` 已进入 [#1466](https://github.com/oZlUche/packsoudc/pull/1466)，4B 接线后代码 `1cb79155c`，简报 `1caf41a4a`。请在合流版本沿原故障注入步骤复核，保留同数量错件、状态不符、旧凭据与正常补完对照。[主线正常路径](../../../reports/testing/2026-12-15-parcel-join-and-pair.md) 不替代复测。仅限制中断自动补完及删源。

**此前退回记录。** [交接](https://github.com/oZlUche/packsoudc/pull/1485#issuecomment-7747820784) · [步骤与验收](../../../reports/testing/2026-12-15-qa-parcel-identity.md)。51f98afa3 已保住 46 件、缺箱来源和不可读来源。同版本中断现场若容器等量换件，连续两次续局都删掉原包并开放错箱。仅故障注入确认。请合流时核对实际原件，矛盾则保留来源并禁止取物。仅限制中断自动补完。

### 此前记录

**严重，已复现，待合流修复。** [压力样本](https://github.com/oZlUche/packsoudc/pull/1466#issuecomment-7746142468) · [异常对照](https://github.com/oZlUche/packsoudc/pull/1466#issuecomment-7746160594)。f48f31ad9 种子 1，测试地面加 39 或 40 件板甲后战败，种子 60 到落点开包。宽 6，45 件完整，46 件只留 45，76 件也仅留 45，重读原包已删。另测仅 opened 无容器读档也删来源，重复键被接受，单条未知定义 7 变 6。限制装箱不全和凭据不全的开启与恢复。未证明自然局可达到该规模。按下列原单和 #1480 核对整包及持久凭据 · [独立复测记录](../../../reports/testing/2026-12-15-qa-parcel-boundaries.md)

## 2026-12-15 · 主线修订，按此接续

**4 r2 · #1466 `98877242d`，主线静态交接，待检验线核实。** [装箱与续局](https://github.com/oZlUche/packsoudc/blob/98877242d/core/run/p06/parcel_trip.gd#L117-L145)到 64 行即使放置失败也返回容器，续局见 opened 就取走同事件旧包。[实际开启](https://github.com/oZlUche/packsoudc/blob/98877242d/core/run/game_flow.gd#L1150-L1180)先取来源，再还原、装箱和保存，退回局内档的二次写结果未检查。正常样本通过，未在正式局确认丢件。

- 对照刚好装完、超出可放范围、重复键及单条读不出。逐键核对状态和数量，不能提交残缺容器。一次也未取的已开包，容器丢失不能凭 opened 删来源；合法取空也不能补发。补双写中断后续写失败、退回再失败及重启，不能一边可取一边可再开。
- 对接 [#1464 `bcff21965`](https://github.com/oZlUche/packsoudc/blob/bcff21965/core/run/p06_parcel_open.gd#L104-L170) 后，核对仅有同号容器无凭据、凭据指向其他容器、同图冲突凭据与切档旧窗口。身份不明先隔离，不得产生第二份。纯模块的零取与部分取循环只重复查看，真实拆堆和部分取后读档另验。

**#1454 `d0d26b5ef` 补验范围。** [读入检查](https://github.com/oZlUche/packsoudc/blob/d0d26b5ef/core/run/p06/map_parcels.gd#L283-L299)校验键非空，仍需验证重复键与跨图同键。[还原与取走](https://github.com/oZlUche/packsoudc/blob/d0d26b5ef/core/run/p06/map_parcels.gd#L189-L218)会跳过读不出的物品，取走只比对事件。4 接入时补验单项损坏、重复键、数量差异均不能以部分还原结果换掉整包。

[第二轮](../../推进/发布/P06-4.md)以主动开启成功为跨局失效时点。停止 [#1451](https://github.com/oZlUche/packsoudc/pull/1451) `a13b175bb` 到期、扣次和重建资格部分的开发及复测。保留 #1428 原件与去向用例。补开后零取、部分取、返场取余、出售、合成、熔铸、托付、丢弃或损毁后重启再败。未取的容器余物不回填，只有本次实际遗失可再入新包。查旧请求、重放、崩溃及异图同号。迁移见 [Switch](QA-Recovery-Switch.md)。

## 原记录，仅供对照

**严重，待合流复测。** [通知主线及修复线](https://github.com/oZlUche/packsoudc/pull/1436#issuecomment-7740620766) · [复测与账目](../../../reports/testing/2026-12-15-qa-recovery-normal.md)

- #1436 a761afec4，试验开，free_mode 种子 1 从仓库带大魔导杖战败。后续三趟种子 1005 取回，商店 37 卖出、离店存读再败，三次同键，每次 80 → 260。只卖一次、另两趟未取再败也会 expired 并 eligible。种子 1 取回刹那，在 16 熔铸并远程托付铸牌也能连续三次，仓库共三枚，原键 eligible。直接托付原件则关闭。
- recovery.gd:205 仍以结算残留实物推断取回。rebuild.gd:136 接受三次真实扣次，无法纠正上游误判。#1428 的 852c2e87e 两条均首次 picked，后续 closed，尚无重建模块。请合入取回记录后对照，首次处置终止旧键，重启及后续三趟不得复领或给同键资格。历史误过期按下方裁定。写盘失败待验，存疑键交易维持暂停。

## 2026-12-15 · 主 Codex 答复历史误过期

[提问](https://github.com/oZlUche/packsoudc/pull/1428#issuecomment-7741308831) · [放行决定](../../推进/发布/P06-5.md#recovery-history)。沿用本单。修复线按原安排在含拾回修复和资格模块的整合候选上处理，排查 Codex 复测。此处没有合并开发 PR 的授权。

1. **已到期但历史不可辨。** 当前行囊与登记簿用同一规则。保留原键、原始终态、扣次和已重建标志。资格投影按未确认拒绝，不能改成等待、重新发物或扣费。能确定已拾取、已重建或仍占用的按原拒绝理由，不能清除已有事实。不回收已得金币、成品或附魔。终态正常归档一次，不能卡住下一份。
2. **证明的是每次都未取。** 旧版真实扣次齐全仍可能卖过一次。不能靠剩余零、无占用、日期、当前程序版本、单个终局标记或最后一趟未取推断。仅接受同一原件从首次可取起各趟都可核实未拾取、末次离章已提交的依据。可复用已有可信结算证据，或从修复版起随每趟结算持久记录原件键、远征及结果，与扣次历史逐一核对。成功取过一次即终止原键。保留 [Trail](../已复测/QA-Rebuild-Trail.md) 的合法性检查和全部占用检查。
3. **兼容。** 旧数据缺证据不得在读档、转入登记簿、再次保存或最后一次结算时自动补为可信。已经历存疑趟次的记录不能靠新版再跑一趟洗成可重建。未开始追索的合法旧记录仍可从首次实际追索起积累依据，不重置任何机会。无对应数据的普通档不添空记录。
4. **对照。** 保留旧版真正未拾取和曾出售或熔铸却同为 expired 的不可辨样本，两者证据缺失都不可交易。另验旧档新遗失、完整未取、首趟卖出后两趟未取、旧新混合、已重建、重复或错键、保存失败回滚、归档重读。比对原物、余额、费用、材料和后续新键。保留原合法到期正例，用可验证全程的样本证明可重建。未接交易时只报告资格。

以下为历史交接。

**待补真实成交。** [已交修复线](https://github.com/oZlUche/packsoudc/pull/1428#issuecomment-7739290506)。保留现有 board.remove 对照，新增真实商店成交、离店存读、撤离、下一趟同键不再出现及余额只结一次。熔铸和写盘失败仍待验。 · [复测证据](../../../reports/testing/2026-12-15-qa-rebuild-trail.md)

以下为历史记录。

**本轮 合成托付通过，真实商店、熔铸与写盘失败待补验** [#1428](https://github.com/oZlUche/packsoudc/pull/1428#issuecomment-7739058912) 34f27f676 · [复测报告](../../../reports/testing/2026-12-15-qa-recovery-fix.md)。下文为原始交接。

**严重，已复现，待 Claude 修复线程认领。** [#1413 三局账目](https://github.com/oZlUche/packsoudc/pull/1413#issuecomment-7737248194) · [原始证据](../../../reports/testing/evidence/2026-12-15-qa-recovery/triple.txt) · [方法及对照](../../../reports/testing/2026-12-15-qa-recovery.md)。暂停拾回后再次处置涉及的追索与重建放行。旧版字段迁移独立交 [Legacy](QA-Recovery-Legacy.md)。

1. collab/p06-4-recovery 4fcc59b56，种子 1 从仓库带入一件 armor_piercer，战败生成一份行囊。后续同档每趟新进程，种子 1005 进 free_mode，走到追索点，成功移入背包，到商店 37 单件卖出，离店存读，从免费点 22 撤离并入库。重复至第三趟。
2. 预期首次成功拾回终止旧键，卖出后不再出现。实际三次同键均能取回，成交各 45 金，重读余额各 125，撤离后累计 125、250、375。三次均返回 left，末次错误过期。另测取后放回地面再败，同键重现。
3. [settle](https://github.com/oZlUche/packsoudc/blob/4fcc59b56/core/run/p06/recovery.gd#L165-L216) 仅按结算时是否还持有带标识实物判断。请在首次成功取走时持久记录归属变化，与物品移动一并保存或回滚。满包失败不得消耗拾回权。卖出、落地、托付、撤离、重载都不得恢复旧键或产生错误重建资格。再次战败符合条件时只允许新键。验证三局最多兑现一次，修复 PR、SHA、复测待补。

## 原始交接

**原始核查任务。** [P06-4](https://github.com/oZlUche/packsoudc/pull/1413) 代码 `9d505ca00bd128a43eb105357b6a12e722fa5fdf`。以下为静态风险及未覆盖路线，尚未证实正常游玩会重复获利或丢件。与 [QA-Loss-Conflict](QA-Loss-Conflict.md) 的同编号异常结算分开。排查 Codex 核实，确认问题后由修复线程处理并在本单复测。

1. **试验档升级。** 从 [3 的记录](https://github.com/oZlUche/packsoudc/blob/e123155b5/core/run/p06/lost_pack.gd) 生成完整旧版 active 记录，带 chances 但无三个窗口字段。4 的 [FIELDS 和 normalize](https://github.com/oZlUche/packsoudc/blob/9d505ca00/core/run/p06/lost_pack.gd#L120-L152) 对缺字段原样保留，[place](https://github.com/oZlUche/packsoudc/blob/9d505ca00/core/run/p06/recovery.gd#L120-L132) 要求合法 waiting。核对是否存在无法落图又持续占用的记录。完整旧格式应只迁移一次、保留原件键与初始次数。同章首次放置才扣次。以无行囊的普通旧档、已有新窗口、残损记录为对照。残损不得重置次数或据此重建。
2. **成功拾回后再次处置。** [settle](https://github.com/oZlUche/packsoudc/blob/9d505ca00/core/run/p06/recovery.gd#L196-L216) 按结算时能否找到带标识且不在地面的实例推断拾取。用真实带入装备和唯一编号，对照满包未取、腾位成功、拾回再放下、允许出售时卖给局内商人及下一次战败。核对保存重读、收益、旧键、下一章和下一次同章放置。成功取走后旧键不可复活，后续行为走普通物品规则，新遗失只能有新键。若操作不可达，注明限制，不把构造状态算实机缺陷。
3. **边界补验。** 选图、同趟再进、出发保存失败重启，核对次数和原件的唯一归属。区分当前候选与接入 [4B 复测版](https://github.com/oZlUche/packsoudc/pull/1417)后的增量。只暂停存疑原件的交付与重建，不阻塞提示或其他机制开发。

[主线已测范围](../../../reports/testing/2026-12-15-p06-recovery-eligibility.md) · 后续请在此记录 SHA、可达性、前后账目、结果与修复 PR。

## 2026-12-15 · 合成、熔铸与消耗后同键复领

**严重，待修复。** 同一结算判断引起，沿用本单。[通知](https://github.com/oZlUche/packsoudc/pull/1413#issuecomment-7737670605) · [账目交接](https://github.com/oZlUche/packsoudc/pull/1413#issuecomment-7737725418) · [完整报告](../../../reports/testing/2026-12-15-qa-recovery-use.md)。暂停受影响原件再次追索、重建和由此重复取得产物的路线。

1. 4fcc59b56，试验开，种子 1，仓库噬血骨刺带入后战败。三次同章分别带一件霜腺，装备信使背囊，取回骨刺放进背包。将霜腺放地面，用骨刺与其合成霜牙。远程托付成品，保存并读回，确认封存，再战败。下趟重试。
2. 预期首次拾回后旧键终止。实际合成删除两个输入，成品已封存入库，但旧键仍判 left。[三个独立进程](../../../reports/testing/evidence/2026-12-15-qa-recovery-use/three.txt)消耗霜腺编号 3、4、5，获得霜牙 6、7、8。同键可重复取原料两次。无手动读档、未托付成品也误判。熔铸消耗骨刺、将铸牌附到短剑再托付也可重领。
3. 请覆盖 [合成](https://github.com/oZlUche/packsoudc/blob/4fcc59b56/core/run/modules/crafting_module.gd#L120-L161)、[熔铸](https://github.com/oZlUche/packsoudc/blob/4fcc59b56/core/run/game_flow.gd#L2008-L2024)、献祭与损毁。在成功拾取时持久确认，不能依赖消耗后仍存在原实例。验收要求每一旧键最多取一次，三份霜腺只有一份能和该骨刺合成，其余保留。成品、附魔和托付仅记一次。直接附魔再败允许新键，托付原件、取回失败和写盘失败保留原规则。
