# GtaSub v1.6.6

基线 v1.6.5。主程序版本号 1.6.6；插件引擎仍为 1.6.2 build 6（本版引擎无改动，不用重新下引擎包或引擎补丁）。

本版把社区 PR #9 合入主线，并首次放出 **GtaSub 原生精简版（预告）**：给 VODKA 用的原生插件形态，直接挂在游戏内部取字幕状态，不再走系统音频回环。

## 字幕 / 歌词渲染重做

- **新的矢量描边与字体渲染（默认开启）**：重做字幕和歌词的描边、字体测量与排版，修复描边吃字、边缘锯齿、行距过紧、英文原词描边误填成白块、歌词浮层纵向压扁等问题；长句折行和上下句间距更稳定。
- **老样式仍可切回**：原生版设置 →「字幕」页右侧新增 **「新字幕/歌词样式」** 勾选框（ini：`crisp_style=on/off`）。勾选使用新样式；取消勾选回到 1.6.5 的 DrawString / 遮罩描边与旧歌词排版，重启或重画立即生效。
- **渲染性能**：新样式对字体、文字路径和位图做了缓存。本机 `--perftest` 12 秒连续重画压测（整套字幕 + 歌词 HUD）：新样式约 **47.2 ms / 帧**，旧样式分支约 **66.9 ms / 帧**。这是整套 HUD 连续重绘的压测耗时，不是游戏帧时间。

## 原生精简版（预告）

- **形态**：`GtaSubNative.exe` + `GtaSub.asi`，整个 `GtaSub` 文件夹放进 `VODKA\mods\`，`GtaSub.asi` 放进 `VODKA\mods\` 并在 VODKA 模组页启用；进游戏由 ASI 自动拉起原生字幕，不需要另开外挂程序或手动启动。
- **采集方式**：通过 `AudioProbe` 直接读取游戏进程内的电台 / 语音 / 警情播放状态，不监听 Windows 默认音频设备、不做 WASAPI 回环，因此不会受手柄声道串音、切换默认输出设备影响，也不跟外部采音抢 CPU。
- **字幕库**：内置整理后的 `gtasub_subs.pack.sqlite`（含近期歌词翻译修正、警频代号修正）以及 `catalog.vsc` / `probe_map.sqlite` / `police-slim.pack`。
- **体验**：保留方位聚焦、路人字幕按离玩家最近的两组对话显示、警用卡片 / 副条、歌词双语同步；新增新旧样式切换、单实例唤醒（重复运行 `GtaSubNative.exe --settings` 会把已有设置窗置前）。
- **状态**：预告 / 抢先体验版。随包附 `先看这里-安装步骤.txt`；当前仅提供原生精简版压缩包，安装前请确认 VODKA 版本能正常加载 `GtaSub.asi`。
- **下载**：GitHub Release 附件 `GtaSub_native_slim_v1.6.6.zip`，或网盘中的 `GtaSub_原生精简版_v1.6.6.zip`。

## 其他

- 自动更新 / 更新窗口默认夸克网盘链接更新为 `https://pan.quark.cn/s/84172d334048`，提取码 `WKmx`。
- 原生版自动更新使用独立清单：`https://gallery.439999.asia/gtasub/native/latest.json`；外挂版继续使用 `https://gallery.439999.asia/gtasub/latest.json`。
- 感谢 PR #9 作者 KafuuChino657 提供的渲染改进。

## 升级说明

- 外挂版：直接覆盖 `GtaSub.exe` 即可，不要覆盖 `GtaSub.ini`；引擎和字幕库本版不用换。
- 原生精简版：解压 `GtaSub_native_slim_v1.6.6.zip`，按下文「先看这里-安装步骤.txt」放置；已有旧版原生安装可直接整包覆盖 `VODKA\mods\GtaSub\`，并同步 `GtaSub.asi`。