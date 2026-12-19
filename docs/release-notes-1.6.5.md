# GtaSub v1.6.5

基线 v1.6.4 修订 5。主程序版本号 1.6.5；插件引擎仍为 1.6.2 build 6（本版附带可选引擎补丁，见文末）。

## 手柄喇叭第二路（PS5 DualSense）

- **默认改为自动检测**：`dualsense_mode` 默认 `auto`，启动时枚举活动输出端点，匹配到 `DualSense / Wireless Controller` 就自动把主路与手柄喇叭各压成单声道、交错进同一个 worker；没插手柄或没匹配到端点时**不创建第二路**，行为和之前完全一样。
- **设置页新增入口**：设置 →「系统」→「手柄喇叭」三态按钮（自动 / 强制开 / 关），不用再手改 ini；老 ini 里的 `dualsense=off`（旧版自动写出的默认值）迁移为 `auto`，手动写过的 `dualsense=on` 保留为 `on`。
- **默认输出本身就是手柄时不再重复采集**：按端点 ID 跳过主路正在用的同一个端点，避免两路采同一份音频。
- **修 `[系统]` / `[手柄]` 标记一直不出现**：引擎把声道视图放在 channels 每条对象里，插件之前只读顶层 view；现在从通道对象里取，`source_tag=on` 时日志会正常带标记。

## 修复

- **警用卡片收起后数据残留**：卡片收起（静默 90 秒 / 撤退指令显示 8 秒）时同步清掉本地警察档案（位置、支援、事件、外观等），下一案新快照不会再把上一案的旧字段串进来；引擎侧同时加入 90 秒静默重置，并修 `heat → visual_lost → pursuit` 过程中 `deployments` 没有清掉的问题。
- **歌词面板被游戏抢置顶后一直不显示**：歌词面板纳入 900ms 置顶巡检和设置窗降级名单，被游戏压到下面后会自动顶回最上层。

## 性能（需另装引擎补丁）

- **警察库大索引改为按需读取**：`unified.postings.packed.npy`（727 MB）与 `unified.track-postings.packed.npy`（1.2 GB）不再整块 mmap 进 worker 进程，改为按偏移读文件，只把 offsets/counts 小表留在内存。
- 本机 9800X3D 实测（四库全开、约 3 小时）：引擎进程合计内存约 **2000 MB → 665 MB（约 −67%）**，主进程工作集中位 1152 → 491 MB；扫描与识别速度 A/B 持平（7.2 vs 7.5 ms），真机警情出字中位 0.69 秒。
- 引擎补丁包：`GameSub_引擎补丁_1.6.5_性能与警情修复.zip`，覆盖 `GameSub\app\gamesub\` 下 6 个 py（`postings_read.py` 新增，`compact_postings.py`、`native_compat.py`、`target_fingerprint.py`、`compat_group.py`、`police_metadata.py` 更新）。不装补丁时主程序其余功能正常，只是没有上述内存优化和引擎侧警情重置。