# QA-Gardener-Eligibility · 园丁实物资格

2026-12-16 · [未解决队列](README.md) · [P07-L2-11 A2 六问](../../推进/acceptance.md#garden-a2) · [#1626](https://github.com/oZlUche/packsoudc/pull/1626) · 代码 `e00fab63ebc3d6996a8fdc016871807473bd775c`，交件记录 `81592b7c5`。

**待检验线核对，非已复现实局故障。** 影响隔离演练的尝鲜经验、熬汤可选材料和后续接入，不挡新角色、P05 和无关路线。先核已有负例和实测差集，再决定是否需修复。

- **06P4**。[进食](https://github.com/oZlUche/packsoudc/blob/e00fab63ebc3d6996a8fdc016871807473bd775c/core/run/faith/p07_gardener_seed_practice.gd#L247-L260)在离手前取入囊状态，[尝鲜](https://github.com/oZlUche/packsoudc/blob/e00fab63ebc3d6996a8fdc016871807473bd775c/core/run/faith/p07_gardener_seed.gd#L300-L315)检查亲采来源和计入结果。[移栽与嫁接](https://github.com/oZlUche/packsoudc/blob/e00fab63ebc3d6996a8fdc016871807473bd775c/core/run/faith/p07_gardener_seed.gd#L186-L209)可分别让普通点实物计入。请对照普通点亲搜可生吃的第三种或无移栽的实物，单靠嫁接入囊时应得 0，持移栽且符合前两种才按首次实吃得 3。普通池没有可食样本时标明构造。自然点亲采经收种到下一章仍入囊可得 3，换成借土购买件、嫁接赠品或同名替身不得。限当章持牌、首次、四种内。
- **06S1**。交件称不限，[入囊](https://github.com/oZlUche/packsoudc/blob/e00fab63ebc3d6996a8fdc016871807473bd775c/core/run/faith/p07_gardener_seed.gd#L146-L171)、[实例判断](https://github.com/oZlUche/packsoudc/blob/e00fab63ebc3d6996a8fdc016871807473bd775c/core/run/faith/p07_gardener_seed.gd#L223-L227)和[熬汤](https://github.com/oZlUche/packsoudc/blob/e00fab63ebc3d6996a8fdc016871807473bd775c/core/run/faith/p07_gardener_seed.gd#L318-L333)静态看已限前四种。对照第五种配第一种不可提交且无扣料、前四种中两件异种可用，前项确实离囊后递补者才可用。单有留籽记录不作实物。核窗口和实际扣料一致，已有证据可直接引用，不放宽规则。

由检验线记录可达条件、同版用例与结论。若确认偏差，只交对应修复线程。若已覆盖，附实测证据关闭相应项。

### T36 交件补充 · 06P2 历史与生效

[#1809](https://github.com/oZlUche/packsoudc/pull/1809) 代码 8e812ae49 的[主线对照](../../../reports/testing/2026-12-17-soup-soil-workshop.md)中，未持牌熬汤只剩 3 盾，持牌留两种得 9 盾。[note_kept](https://github.com/oZlUche/packsoudc/blob/81592b7c5f312d270cc5343ca666d39bada8afbe/core/run/faith/p07_gardener_seed.gd#L273-L283) 记录历史时未读持牌，计入另判。沿本单核读回、重开及换章时不会把未持牌的历史当成可用名额或实物。无收益偏差则仅记历史字段语义。T38 亲采同种优先时不重复计，购买目标仍有效。以上不替代原四种上限验证。

<a id="taste-1817"></a>
### 12 月 17 日 · 06P4 普通点仅靠嫁接多得 3 经验 · P2 待修

[报告与复现副本](../../../reports/testing/2026-12-17-qa-exit-garden.md) · [主线裁定第六条](../../推进/acceptance.md#garden-a2)。[T36 #1809](https://github.com/oZlUche/packsoudc/pull/1809) 代码 8e812ae49、头 257228956，相关规则和演练与 e00fab63e 相同。沿原单交修复线，负责人、分支、PR 和复测待补，先核承载分支，不接管 T36。

- 第一章持 06P4、06S4，构造普通点亲搜 honeydew，未持移栽。或再持 06P3，先搜 o2 占满两种，再构造第三种 honeydew。搜 n2，以新获黑豆嫁接给它，确认已入囊后生吃。两组预期 0，实得 3。固定普通点没有生吃样本，标准普通池有该物品。仅确认构造演练的规则偏差，未证实固定路线或正式实局可触发。
- 建议吃前同时检查实物、当章移栽牌与前两种记录。只靠嫁接不能给普通点亲采资格。保留合格移栽和自然收种跨章各 3、赠品和购买件各 0 等对照，补同名替身、借土购买和旧章普通件。勿删原来源历史。
- 06S1 四种上限本次通过。图形按钮允许选第五种，预览与提交均拒绝、无扣料，递补后才扣两件。06P2 未持牌历史读回仍在，不恢复实物；换章和重开无名额。完整 T36 接入另验。

<a id="qa-1821"></a>

## 12 月 17 日 · 06P4 #1823 独立复测通过

fix-06 [#1823](https://github.com/oZlUche/packsoudc/pull/1823) `538297f20`，两条误加经验已归零，同名赠梨、借土购买、旧章普通件和自然收种读回通过。保留原认领，不重复派单。合回 L2-11 后核对 T36、T38、T39 是否保留亲采检查，T36 历史另跟。[复现与对照](../../../reports/testing/2026-12-17-qa-taste-manifest.md)。

<a id="merged-1823"></a>
## 12 月 17 日 · 06P4 已合回 L2-11

[检验线 #1826](https://github.com/oZlUche/packsoudc/pull/1826) · [原单与复测](#qa-1821) · [定向报告](../../../reports/testing/2026-12-17-qa-taste-manifest.md)。[修复 #1823](https://github.com/oZlUche/packsoudc/pull/1823) 代码 e6175f7d1，后续至 `538297f205caea77d9197dedbbb512facf1ab734` 仅补交接和证据。主线按该头合回 `collab/p07-l2-11-gardener-seed-r1`，原基线 `81592b7c5f312d270cc5343ca666d39bada8afbe`。回读 merged，合并提交 [df490239a8fdb89fd851a5d1cecc76946a49ce81](https://github.com/oZlUche/packsoudc/commit/df490239a8fdb89fd851a5d1cecc76946a49ce81) 与验收头无文件差异。仅结清 06P4 本项。T36、T38、T39 仍在各自旧版，合流时保留亲采校验与测试，不另开同一修复。

## 12 月 17 日 · MOD-21 适配层

[#1832](https://github.com/oZlUche/packsoudc/pull/1832) `c4e32c076` 继承 #1823。两次读回后交叉 06P3、06P4 与普通首种、第三种，八组预览和实得一致。[定向报告](../../../reports/testing/2026-12-17-qa-roast-wealth.md)。仅覆盖适配层，不替代 T36、T38、T39 合流核验。
