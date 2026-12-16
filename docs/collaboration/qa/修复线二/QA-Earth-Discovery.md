# QA-Earth-Discovery · 改信后的旧战报与偏好重放

认领：修复线二（fix-02）· 会话 86ad6abe · 2026-12-16T12:31Z · 基线 209fe910d · 处理中，从未解决区移入

## 追加 1F 账号接线 · 2026-12-15

[主线实测](../../../reports/testing/2026-12-15-earth-memory-and-layout.md) [#1502](https://github.com/oZlUche/packsoudc/pull/1502) `5a9e80cba`。战败后保留、开启、下一趟选用、关闭和撤离写失败重试通过。未覆盖两份真实档同名局互切、超出已结算窗口的旧局内档恢复及偏好开关自身写失败。请结合原单核对旧面板回调不会覆盖另一槽或更新选择，失败后读盘、按钮和下次出发一致。

[load_pref](https://github.com/oZlUche/packsoudc/blob/5a9e80cba/core/run/p07/earth_memory.gd) 的 prefer 有布尔转换，joined 有类型检查。补非布尔偏好、损坏窗口键和账号记录不一致的旧档，核对不凭空加入、不使旧邀请生效。静态观察，未确认实玩缺陷。

## 追加 1E 自然路线 · 2026-12-15

[主线实测](../../../reports/testing/2026-12-15-earth-trial-and-draw.md) `77cf03179` 已验证局内生效、跳过和存退。[路线](https://github.com/oZlUche/packsoudc/blob/77cf03179/tests/ui/test_p07_1e_share_route.gd)的 _battle 直接对未访问节点调用 fight_content，跳到结尾，_to_normal_pick 用测试经验升级，最后 force_extract。核心 44 与界面 38 合计 82。请补走正常移动、战前准备、结算升级与撤离，确认自然触发。对照未答直接选牌与明确跳过的事件、同批重选、下次机会、途中切换开关及过期回调。仅缺整段自然操作证据。

## 追加 1D 与 1B 接线边界

[#1476](https://github.com/oZlUche/packsoudc/pull/1476) `545b5f944` · [主线样例](../../../reports/testing/2026-12-15-earth-events.md)。正常即时重收不重复，同点再打一场产生新事件。[battle_of](https://github.com/oZlUche/packsoudc/blob/545b5f944/core/run/p07/earth_events.gd#L56-L85) 从接收当时的累计胜负读场次。请对照先交 A、再交 B、再重投 A 与跨槽旧回调，核对真实链是否会用更新后的场次或档号给旧结果生成新键。过期结果不得新增机会或覆盖别场。此为静态风险，未证实玩家可触发。连同原单检查读档键与身份不一致的拒绝路径，确认缺陷后交修复线程。

## 原 1B 记录

**待补验，未证实正常对局可触发。** [P07-1B #1423](https://github.com/oZlUche/packsoudc/pull/1423) 代码 `fd6887a64c6876e5cbd0a857660332379fb4fa2a`。正常流程见[定向报告](../../../reports/testing/2026-12-15-p07-discovery.md)。请排查 Codex 核对两组输入与真实接线可达性，确认需要修复后交独立修复线程，保留原测试。

1. 从尚未取得试用机会的状态开始，局内改信太阳，随后输入旧大地的普通传递。对照同档、同趟、有效大地、真实结算的首次传递。[事件处理](https://github.com/oZlUche/packsoudc/blob/fd6887a64/core/run/faith/p07_earth_discovery.gd#L142-L163) 读取事件里的信仰，未见同步比较当前信仰。若改信后的失效战报仍能新增试用机会，记录切回大地后下一窗口结果。切勿丢掉改信前已合法取得的机会。
2. 已发现、局外、同一存档，按事件键甲开启、乙关闭、重放甲。[局外分支](https://github.com/oZlUche/packsoudc/blob/fd6887a64/core/run/faith/p07_earth_discovery.gd#L135-L140) 未记该键。旧请求不能覆盖较新选择。对照新键再次主动开启、同一请求立即重复、读档及跨档。查清调用方有无版本检查，避免仅凭注入断言玩家存档损坏。

仅保留冲突事件和过期偏好写入的放行限制。1C、提示和其他正常开发继续。真实战斗与局外写入尚未接入的部分留到对应接线时核对。后续记录复现版本、前后快照、是否可达、修复与复测。
