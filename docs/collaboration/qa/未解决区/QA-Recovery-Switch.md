# QA-Recovery-Switch · 已结算远征仍占用追索行囊

**跨版专项暂缓，未关闭。** [范围交接](https://github.com/oZlUche/packsoudc/pull/1475#issuecomment-7747821964)。821ffdfad 已补结构检查，未独立复测。作者暂不要求追溯中间候选版。建议覆盖前保留一份可读备份，来源不明的条目保留但不可领取。当前版本切档、续局与重复结算仍查。

### 此前记录

**#1475 退回。** [交接](https://github.com/oZlUche/packsoudc/pull/1475#issuecomment-7746135485)。150e88b96 已隔离原售后 260 金档。但以地面夹具生成原件，序号 0、状态空，出售后经 d0d26b5ef 中转保存再升级，原键仍被认作有效。仅凭缺少临时属性不能证明从未处置。请主线裁决与合法包无法区分时的处置，不批量删包。另有旧档键与编号矛盾、内外定义不一致、空坐标仍迁移。先校验来源和结构，再解析，不可证明时留证隔离 · [独立复测记录](../../../reports/testing/2026-12-15-qa-parcel-boundaries.md)

## r2 严重 · 已出售原件进入新版有效包裹

[主线裁定](https://github.com/oZlUche/packsoudc/pull/1454#issuecomment-7744414877) 同意局部暂停。除原始旧档外一并检查已由该版本迁入并保存过的同类疑项。不能仅凭状态或剩余次数认定未取。保留合法收益，其他来源明确的实物照常。

[战败交接](https://github.com/oZlUche/packsoudc/pull/1454#issuecomment-7744376305) · [撤离补证](https://github.com/oZlUche/packsoudc/pull/1454#issuecomment-7744414750) · [实档与抽取证据](../../../reports/testing/2026-12-15-qa-parcel-upgrade.md)

1. 06ca6380d，开启试验，free_mode 种子 1 从仓库带大魔导杖战败。种子 1005 取回，商店 37 卖出，离店存读，分别撤离、战败。旧实现留下 waiting，余 2，已有一趟扣次。使用原档启动 d0d26b5ef。
2. 预期保留已得收益，不能证明原件未被处置时留证隔离。实际两组都将同键写入 free_mode 包，历史为零，校验通过，instances 还原一件；保存再读仍在。撤离组局外 260 含售款 180。尚未验证实际再次领取。
3. [迁移入口](https://github.com/oZlUche/packsoudc/blob/d0d26b5ef/core/run/p06/map_parcels.gd#L325-L347) 接受旧 waiting，未核对是否有未取证据。旧版误判已有记录，本次确认影响延续至 r2。暂停此类存疑旧档向可领取包迁移。请补真实售后旧档、合法未取、处置不明、现存局内原件和同图新包对照，反复加载不得补发、重扣或覆盖新包。不要一律销毁旧记录。

## 2026-12-15 · 主线修订，按此接续

**#1454 `d0d26b5ef` 补验范围。** [旧档迁移](https://github.com/oZlUche/packsoudc/blob/d0d26b5ef/core/run/p06/map_parcels.gd#L325-L347) 以状态、活动局字段、地图及物品定义等筛选。补验带局号的未结算 active、已结算残留、缺少原件证据或已有处置凭据的 waiting。核对局内原件与历史，避免误隔离或复发，不能只看状态字符串。

[主线答复 #1448](https://github.com/oZlUche/packsoudc/pull/1448) · `fc5de6c69` 为旧候选。仅按 [r2](../../推进/P06.md) 接续。

1. 开关关闭仍须能发现、主动开启既有合法包裹，已开容器继续取用。已开启试验的本趟按出发状态收尾，已有同图包仍按真实失败覆盖，成功不开则保留。全程关闭且无既有记录时不新增试验包。不得由于设置变化跳过结算或复发。
2. 旧 active 指向已结算局时，先核对持久身份和实际处置。已领取或已处置不再发。能证实仍有效、从未取走且无更新记录的，按原图迁移一次。终态不可复活。去向不能证明时保存原始记录供核账，隔离到不可领取的历史区，解除失效局的活动占位，不阻塞新包、不扣款、不补发。未结算局原件优先，冲突暂缓，不能当空包。
3. 用原步骤扩展到未开、已开零取、已取和托付后，交叉开关、失败和撤离、重复读盘及两图互不覆盖。核对不丢合法包、不复制。

## 原记录，仅供对照

**待修复，开发包试验档。** [交接 #1418](https://github.com/oZlUche/packsoudc/pull/1418#issuecomment-7740842760) · [存读对照](../../../reports/testing/2026-12-15-qa-recovery-switch.md)。限制切换开关的存档路径，其他开发继续。

1. 06ca6380d，free_mode 种子 1，托付试验开。从仓库带刹那战败，同章再出发，行囊放置，余 2。未取时存档回菜单，关掉试验后继续并战败。重新开启，连续三趟带胸甲同章出发并战败。
2. 期望已结束的局不再独占行囊，重新开启后剩余机会可用。实际旧局已入 settled_runs，行囊仍 active 指向旧局。三趟均 closed、落点 -1、余 2，新损失 pending。重建显示 recoverable 但无法追索。未证实删除或复制。
3. [设置开关](https://github.com/oZlUche/packsoudc/blob/06ca6380d/ui/game/settings_screen.gd#L107-L122)仅开发区显示。[结算](https://github.com/oZlUche/packsoudc/blob/06ca6380d/core/run/game_flow.gd#L2252-L2257)按当前开关跳过旧记录收尾，但局外仍入账。[放置](https://github.com/oZlUche/packsoudc/blob/06ca6380d/core/run/p06/recovery.gd#L83-L100)只认 waiting。
4. 请修复线与一线协调，确保已启动的追索在结算时有确定归属。覆盖未取、已取、托付后开关切换、撤离与战败、旧 active 残留及重复读档。不得重复扣次或重发原件。归属不明的旧档交主线裁决，不直接补物。全程关闭不能新建试验行囊。
