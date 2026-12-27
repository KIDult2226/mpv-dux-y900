> [!IMPORTANT]
> **Y900 / 8E (SM8750) fork modifications** — maintained by [KIDult2226](https://github.com/KIDult2226) · part of the [Y900 / TB522FU Linux porting hub](https://github.com/KIDult2226/y900-porting).
>
> **通用 / Universal**
> - Dux/Material 3 mpv touch OSD, long-press fast-forward, damped adaptive horizontal seek, edge-tap ±10 s, touch gesture scripts (brightness/volume), audio/subtitle/more menus, info panel and native stats overlay.
>
> **Y900 / 8E (SM8750) 专用 / specific**
> - Y900 (TB522FU) panel-specific NT36536E LUT/HDR profiles (`tb522fu.lua`, `lut/*.cube`), Y900 brightness/volume gestures and Dux integration; verified on Y900 with uinput touch injection.
>
> **Branch**: `main` (`893aa56e`) · **Release**: [`y900-20261218`](https://github.com/KIDult2226/mpv-dux-y900/releases/tag/y900-20261218) · Configuration/script repository; release asset is the installable archive (no compiled binary).

---

## 总览 / Overview

![Y900 mpv Dux 触屏 OSD](docs/assets/y900/overview.png)

实机：Lenovo Y900 13"（TB522FU / SM8750）· Arch Linux ARM64 · mpv 0.42.0 · niri + Dux Shell 2.0 · 3840×2560 @120Hz 3× HiDPI。

### 一眼看懂有什么改变 / At a glance

| 方面 | 上游原版 | Y900 / 本 fork |
| --- | --- | --- |
| OSD / 控制 | 默认 mpv OSC | Dux/Material 3 触屏 OSD：标题+窗口按钮、进度/音量/音轨/字幕/长按倍速/全屏/更多设置；窄窗口自动收起 ±10s 按钮 |
| 触屏手势 | 无 | 左侧上下滑亮度（Dux OSD）、右侧上下滑音量、中间竖滑全屏（带预览）、长按 2.0× 快进 HUD、横向阻尼自适应 seek、左右边缘点击 ±10s、单击隐藏/显示控制条、双击播放/暂停 HUD |
| 菜单 / 信息 | 原生菜单 | 音轨/字幕/更多菜单；Info 面板（硬解/软解徽标、编码/色彩/hwdec/刷新率/丢帧）与 mpv 原生统计 |
| Y900 面板/解码 | 无 | SM8750 VPU VA-API 硬解、`tb522fu.lua` + NT36536E LUT/HDR profiles、matugen 换色、Dux 亮度/音量联动 |

### GIF 演示 / Demos

| 功能 | 演示 |
| --- | --- |
| 长按 2.0× 快进 HUD | ![Long press fast-forward](docs/assets/y900/demo-longpress.gif) |
| 亮度/音量手势 + Dux OSD | ![Touch gestures and Dux OSD](docs/assets/y900/demo-osd-gestures.gif) |
| 音轨/字幕/更多菜单与播放信息（Info） | ![Menus and info panel](docs/assets/y900/demo-menus-info.gif) |

---

# mpv-dux-y900

为 **联想 Y900 13" 平板（Lenovo TB522FU / ARM64 Arch Linux）** 定制的 mpv 配置：在 **niri + Dux Shell 2.0** 上提供 Material 3 / Dux 风格的触屏 OSD、触屏手势、播放信息面板（含硬解/软解与 mpv 原生统计）、matugen 实时换色，以及 SM8750 VPU 硬解、HDR tone-mapping 和逐机面板 LUT 色彩管线。

> 实测环境：Arch Linux ARM64 · mpv `0.42.0` · niri (`niri-dux-touch`) · Dux Shell 2.0 (`dms`) · 3840×2560 `DSI-1` (BOE NT36536E) · `Noto Sans CJK SC` + `Material Symbols Rounded`。

## 截图

### 窗口模式（进度条 + 顶栏 + 右上角窗口按钮）

![窗口模式](screenshots/window.png)

窄窗口（半屏 634px）下自动隐藏 ±10 秒按钮，保留播放、时间、音量滑条、音轨、字幕、长按快进倍速、全屏、更多设置。顶部左侧是标题胶囊，右侧是最小化 / 最大化 / 关闭；**最大化图标为方格 `□`**。

![窗口按钮近景](screenshots/window-controls.png)

### 全屏（显示控制条）

![全屏控制条](screenshots/fullscreen-controls.png)

全屏时单击画面隐藏控制条及顶部标题/窗口按钮；再次单击恢复。

### 音轨菜单

![音轨菜单](screenshots/audio-menu.png)

### 字幕菜单

![字幕菜单](screenshots/subtitle-menu.png)

### 更多设置

![更多设置](screenshots/more-menu.png)

### 播放信息（Info 面板）

![播放信息](screenshots/info-panel.png)

Dux 风格详情面板：右上角徽标直接显示 **硬解 / 软解**；内容包含文件、视频编码/分辨率/帧率/像素格式/输入输出色彩/HDR 元数据、解码方式与 `hwdec-current`、视频输出与显示设备、刷新率、丢帧、音画同步、当前音轨/音频格式/输出设备、当前字幕等。面板打开期间约每 0.5 秒刷新数值。

底部 **mpv 原生统计** 按钮可打开 mpv 自带的完整 stats overlay（文件/Display/Video/Audio 详情，含 `HW:` 行）；点击画面任意处即可关闭并恢复 Dux 控制条：

![mpv 原生统计](screenshots/info-native-stats.png)

### 长按倍速快进 HUD（默认 2.0×）

![长按快进](screenshots/longpress-fast-forward.png)

### 左侧上下滑动调亮度（Dux OSD）

![亮度手势](screenshots/brightness-gesture.png)

### 右侧上下滑动调音量

![音量手势](screenshots/volume-gesture.png)

### 单击隐藏控制条

![隐藏控制条](screenshots/controls-hidden.png)

---

## 改动列表

### 1. `scripts/dux_ui.lua`（新增，自写）

Dux / Material 3 风格的 mpv OSD + 菜单 + 手势分发中心：

- **底部进度条卡片**
  - 播放/暂停、时间显示、可拖动进度条、音量滑条、音量按钮。
  - 宽窗口（进度条宽度 ≥ 760px）显示 `-10s` / `+10s`；窄窗口自动隐藏，但在“更多设置”里始终可用。
  - **音轨**按钮（耳机图标）、**字幕**按钮（字幕图标，有选中字幕时高亮）、**全屏**按钮、**更多设置**按钮（`⋮`）。
  - **长按快进倍速胶囊** `⏩ 2.0×`：点按循环 `1.5× → 2.0× → 2.5× → 3.0×`，默认 `2.0×`，持久化到 `~/.config/mpv/dux-ui-state.txt`（不纳入 git）。
  - 播放时约 3 秒自动隐藏；暂停时保持显示；单击画面手动显隐。
- **右上角窗口按钮胶囊**：最小化（`−`）、最大化（方格 `□`，基于 `window-maximized` 切换）、关闭（`×`）。窗口模式下常显；全屏下随控制条显示/隐藏。
- **音轨菜单**：列出全部音轨，显示当前选中项（对勾 + primary 高亮），无音轨时显示提示。
- **字幕菜单**：首项“关闭字幕”，随后列出全部字幕轨，高亮当前项。
- **更多设置菜单**：播放/暂停、后退 10 秒、前进 10 秒、全屏、**播放信息**、静音、长按快进倍速（显示当前值）、音轨、字幕。
- **播放信息面板（Info）**：
  - 从“更多设置 → 播放信息”打开，Dux 卡片样式，单列分区展示：
    - 文件：文件名/标题、大小与封装格式、时长、平均码率；
    - 视频：编码（含 profile）、分辨率/宽高比、帧率、像素格式（硬解时取 `hw-pixelformat`）、视频码率、输入色彩（primaries / transfer / matrix / levels）、HDR 元数据（sig-peak / max-luma / max-cll / max-fall，若存在）、输出尺寸/输出色彩；
    - 解码 / 输出：**硬解或软解**（右上角徽标 + 行内详情，依据 mpv `hwdec-current` 与 `hwdec` 配置判断）、视频输出（`current-vo` / GPU context / 显示设备名）、刷新率、解码/输出丢帧数、音画同步；
    - 音频：当前音轨与编码、声道数、采样率、输出 format、音频码率、音频输出（AO / 设备）；
    - 字幕：当前字幕轨及 codec / 隐藏 / 关闭状态。
  - 打开期间每 0.5 秒刷新一次（丢帧、音画同步等实时变化）。
  - 底部 **关闭** 按钮或点击卡片外区域关闭。
  - 底部 **mpv 原生统计** 按钮：关闭 Dux 面板并把遮罩让给 mpv 内置 `stats` overlay（`script-binding stats/display-page-1-toggle`，即 `i` 键的默认统计页，显示 `HW: vaapi` 等完整信息）；此时单击/双击/长按/拖动都会先关闭内置统计并恢复 Dux 控制条。
- **HUD**：音量、快进、seek、边缘 ±10s、播放/暂停、全屏等临时提示卡片；亮度 HUD 由 Dux 自己的 OSD 提供（`dms brightness`）。
  - 双击播放/暂停：显示 0.8 秒“播放状态 · 播放中 / 已暂停”HUD。
  - 中间区域竖滑：越过阈值时实时预览“全屏 / 窗口”HUD，松手才真正切换；回退到阈值内或目标与当前一致时清除预览。
- **主题热重载**：每 0.5 秒检查 `~/.config/mpv/dux-theme.lua`；文件变化后自动重读并重绘，无需重启 mpv。文件缺失、语法错误或颜色格式非法时保留上一套有效配色（初始内置深色 fallback）。

### 2. `scripts/pointer-event.lua`（基于 upstream 1.2.1 修改）

来源：[christoph-heinrich/mpv-pointer-event](https://github.com/christoph-heinrich/mpv-pointer-event)（GPL-2.0）。

新增 `*_long_end` 回调（`left_long_end` / `right_long_end` / `mid_long_end`）：

- 长按触发 `long` 后，若后续松手时曾真正触发过长按，则发送 `long_end`；用于“按住倍速快进，松手恢复原速”。
- 非长按情况（单击、拖动、在控制区上按下）不会误发 `long_end`。
- 保留 upstream 的单/双击、长按、拖动识别与区域裁剪逻辑。

新增左键边缘点击回调（对齐 Video Touch Enhancer · Dux）：

- `left_edge_left_zone` / `left_edge_right_zone` 指定左右边缘热区占画面宽度的比例（`pointer-event.conf` 设为 `0.25`，即左右各 1/4）。
- `left_edge_left` / `left_edge_right` 在松手时**立即**触发（不等 300ms 双击判定），连续点击可叠加，不进入 `single` / `double` 分发。
- 边缘热区内按下若形成拖动或长按，则仍走普通拖动/长按；`dux_ui` 收到边缘消息后会先检查 Dux 控件命中，点中进度条/按钮时保持原有 UI 行为。

### 3. `scripts/touch-gestures.lua`（基于 upstream 1.1.0 修改）

来源：[christoph-heinrich/mpv-touch-gestures](https://github.com/christoph-heinrich/mpv-touch-gestures)（GPL-2.0）。

Y900 本地改动：

- **左侧 1/3 上下滑动 → 内屏亮度**：通过 Dux `dms brightness get <device>` 读取、`dms ipc call brightness set <N> <device>` 设置；串行化请求 + 50ms 合并节流 + 校验 Dux 成功输出；失败时中止本次手势；不触碰键盘背光。设备默认 `backlight:ktz8866-backlight`。若设备/`dms` 不可用，该区域回退为纵向调播放速度。
- **中间 1/3 上下滑动 → 全屏切换**：下滑把 `fullscreen` 设为 true，上滑设为 false；阈值 `fullscreen_drag_distance`（默认 60 逻辑像素）。仅在目标状态与当前状态不同时应用；拖动越过阈值时通过 `fullscreen_preview` 实时预览目标状态，松手才提交。
- **右侧 1/3 上下滑动 → 音量**：按屏幕高度百分比调整 `volume`，上限遵循 mpv `volume-max`。
- **横向拖动 → 阻尼自适应 seek**（从浏览器版 `Video Touch Enhancer · Dux` 移植）：
  - 默认 `horizontal_drag=seek`、`seek_mode=adaptive`：整屏跨度与总时长解耦（`seek_full_span=90` 秒），归一化位移按 `seek_damping=1.5` 的幂曲线映射，并受超长片下限 `seek_span_floor_frac=0.03`（至少 15s）和短片上限 `seek_span_ceil_frac=0.5` 约束；小位移可做秒级微调，长距离仍可快速跨片。
  - 拖动中每 50ms 最多发一次关键帧预览 seek（`absolute+keyframes`），松手时执行一次精确 seek（`absolute+exact`），与浏览器版一致。
  - 需要旧版线性/按比例映射时可设 `seek_mode=proportional`，继续使用 `proportional_seek` / `seek_scale`；也可在配置里改为 `horizontal_drag=playlist` 切上一首/下一首。
  - 触控起点计入总位移：`pointer-event` 在越过拖动阈值时会把从按下点累计的位移一次性交给本脚本，不会丢失阈值前的 10px。
- **HUD 委托给 `dux_ui.lua`**：手势反馈不再使用 mpv 默认 OSD；亮度交给 Dux 原生 OSD，音量/快进/seek 走 Dux 风格 HUD。
- **旧行为调整**：双击不再在此脚本处理（双击播放/暂停统一由 `dux_ui.lua` 分发）；长按也不在此脚本绑定菜单，而是由 `dux_ui.lua` 处理为倍速快进。

### 4. `mpv.conf`

在 Y900 原有 HDR/面板色彩配置基础上追加 Dux UI 开关：

```ini
vo=gpu-next
hwdec=vaapi

# Dux touch UI
osc=no
window-dragging=no
osd-level=1
osd-font=Noto Sans CJK SC

# HDR / 面板色彩 profiles（见下节）
```

- `vo=gpu-next`：Wayland / `wp_color_manager_v1` HDR 输出与 `target-lut` 需要。
- `hwdec=vaapi`：SM8750 Iris VPU 硬解（`/usr/lib/dri/qcom_drv_video.so`）；不支持的码流由 mpv 回落软解。
- `osc=no`：关闭 mpv 内置 OSC，完全交给 `dux_ui.lua`。
- `window-dragging=no`：关闭 mpv 内置窗口拖动，避免与触屏手势冲突；在 niri 平铺布局下窗口由合成器管理。如改回 `yes`，需自行处理拖动手势冲突。

### 5. `scripts/tb522fu.lua` + `lut/*.cube`（HDR 与逐机面板曲线）

#### Profile 选择逻辑

`scripts/tb522fu.lua` 监听 `video-params` 和 `display-names`，任何时刻只应用一个 profile（`profile-restore=copy`），避免多个自动 profile 叠加：

| Profile | 触发条件 | 主要设置 |
|---|---|---|
| `tb522fu-pq` | 内屏 `DSI-1` + PQ 视频 | `target-colorspace-hint=yes`、`target-colorspace-hint-mode=source`：把 PQ/BT.2020 交给 niri/合成器，切到 10bpc HDR 扫描输出；不叠加 SDR 面板 LUT |
| `tb522fu-p3` | 内屏 + HLG / BT.2020 / Display P3 源（非 PQ） | `target-colorspace-hint=no`、`target-prim=display-p3`、`target-trc=srgb`、`tone-mapping=bt.2390`、`gamut-mapping-mode=perceptual`、`target-lut=~~/lut/nt36536e-unit-p3-to-panel.cube` |
| `tb522fu-srgb` | 内屏 + SDR BT.709/sRGB 源 | `target-prim=bt.709`、`target-trc=srgb`、`target-lut=~~/lut/nt36536e-unit-srgb-to-panel.cube` |
| `tb522fu-hdr-to-sdr` | 非内屏输出 + HDR 源 | `target-colorspace-hint=no`、`target-prim=bt.709`、`target-trc=srgb`、`tone-mapping=bt.2390`、`gamut-mapping-mode=perceptual` |

- 默认输出名 `DSI-1`，可用 `~/.config/mpv/script-opts/tb522fu.conf` 覆盖：
  ```ini
  output=DSI-1
  ```
- `Ctrl+Alt+c` 临时绕过（bypass）面板校准 profile，OSD 显示当前状态（`Y900: tb522fu-pq` 等）；再次按下恢复。

#### 逐机面板 LUT（SDR 校准曲线）

两个 `.cube` 是从这台 Y900 的 `/persist/display/` 逐机 C3D 校准表转换出的 **code→code 3D LUT**（17³ = 4913 格点）：

| 文件 | 对应输入空间 | 源数据 sha256 |
|---|---|---|
| `lut/nt36536e-unit-srgb-to-panel.cube` | sRGB (IEC 61966-2-1) 编码信号 0..1 → 面板驱动码 0..1 | `ce0c2933fd7ff9b6cdf4602c03985434a1e317046e1bb7f7fcc352cc31590e52` |
| `lut/nt36536e-unit-p3-to-panel.cube` | Display P3 编码信号 0..1 → 面板驱动码 0..1 | `ad9bfb17adb93d66f4d2f52d8c85577855255cff4aaf855c25110b46af78d743` |

要点（文件头也写明）：

- **不要在线性化输入之后再喂 LUT**；它是目标色彩空间编码码值到面板驱动码值的映射。
- 这是**逐机**数据（来自本机 BOE NT36536E 面板的 `persist/display` 逐机校准表），白点做过暖白修正（255 白输入 → 输出约 255/249/233）；不是通用 sRGB→P3 矩阵，也不应直接套到别的面板。
- **不要叠加** 厂商 QDCM 的 `PostBlendGamut` 或 PCC 矩阵（会造成双重校正）。
- 只作用于 mpv；不改系统 ICC/QDCM。HDR/PQ 输出时不加载 SDR LUT。

验证范围说明：Y900 的 CP34/CP39 记录显示内屏全屏 PQ 时 DSI-1 切到 10bpc、Colorspace 9、EOTF 2，退出回到 SDR cs0；这是**信号链和回退行为**验证，不是面板测光、实屏高光或色准结论。本仓库中的 HDR/色彩配置按当前安装版本原样保存。

---

## 触屏交互速查

| 操作位置 | 手势 | 行为 |
|---|---|---|
| 视频画面 | 单击 | 显示/隐藏控制条（全屏时同时隐藏顶部标题和窗口按钮；窗口模式右上按钮常显） |
| 画面左右边缘 1/4 | 单击 | 左边缘快退 10 秒 / 右边缘快进 10 秒；立即生效、连续点击叠加，不触发单击/双击判定（点中 Dux 控件时保持控件行为） |
| 视频画面 | 双击 | 播放 / 暂停并显示 0.8 秒“播放状态”HUD（点在进度条/音量条上不触发） |
| 视频画面 | 长按 | 按住时以当前 `fast_speed` 倍速快进（默认 **2.0×**），松手恢复原速并保存原播放速度 |
| 左侧 1/3 | 上下滑动 | 内屏亮度（Dux `dms` OSD；0–100%，下限 5%，拖满约 3 个屏幕高度覆盖全程；默认设备 `backlight:ktz8866-backlight`） |
| 中间 1/3 | 下滑 / 上滑 | 下滑进入全屏 / 上滑退出全屏（阈值 60 逻辑像素；越界实时预览 HUD，松手提交） |
| 右侧 1/3 | 上下滑动 | mpv 音量（0..`volume-max`） |
| 画面任意处 | 左右滑动 | 阻尼自适应 seek：整屏约 90s（受 3% 下限 / 50% 上限约束），`norm^1.5`，拖动中 50ms 关键帧预览、松手精确跳转（`touch-gestures.conf` 可调；也可改 `horizontal_drag=playlist`） |
| 进度条 | 点按/拖动轨道 | 精确 seek |
| 进度条音量滑条 | 点按/拖动 | 设置音量 |
| 进度条 `⏩ 2.0×` 胶囊 | 单击 | 循环调整长按快进倍速 `1.5 / 2.0 / 2.5 / 3.0`，持久化 |
| 进度条耳机图标 | 单击 | 打开音轨菜单 |
| 进度条字幕图标 | 单击 | 打开字幕菜单（含“关闭字幕”） |
| 进度条全屏图标 | 单击 | 切换全屏 |
| 进度条 `⋮` | 单击 | 打开更多设置菜单（含“播放信息”） |
| 更多设置 → 播放信息 | 单击 | 打开播放信息面板（硬解/软解、编码、色彩、音频等详情） |
| 播放信息 → `mpv 原生统计` | 单击 | 切换 mpv 内置 stats overlay（点画面任意处关闭） |
| 播放信息 → `关闭` / 卡片外 | 单击 | 关闭信息面板，返回控制条 |
| 右上角胶囊 | `−` / `□` / `×` | 最小化 / 最大化切换 / 关闭 mpv |

> 菜单打开时背景压暗、控制条隐藏；点击卡片外区域或选择一个条目后关闭菜单。
> 进度条自动布局：窗口宽度较窄时隐藏 `±10s`，保留核心控件；所有功能均可在“更多设置”中找到。

---

## 文件结构

```
.
├── mpv.conf                         # vo=gpu-next, hwdec=vaapi, HDR profiles, Dux OSC 开关
├── dux-theme.lua                    # matugen 生成样例（首次可直接用，之后由 matugen 覆盖）
├── scripts/
│   ├── dux_ui.lua                   # Dux/Material 3 OSD、菜单、播放信息面板、手势分发、边缘 ±10s、播放/全屏 HUD、主题热重载
│   ├── pointer-event.lua            # upstream 1.2.1 + *_long_end 回调 + 左键左右边缘点击回调
│   ├── touch-gestures.lua           # upstream 1.1.0 + Y900 亮度/全屏/三区手势 + 阻尼自适应 seek 补丁
│   └── tb522fu.lua                  # HDR/面板 LUT 单 profile 选择器（带 Ctrl+Alt+c bypass）
├── script-opts/
│   ├── dux_ui.conf                  # 边缘点击 seek 开关/步长（默认 10s）
│   ├── pointer-event.conf           # 所有事件转发给 dux_ui；左右边缘热区 25% + edge_left/edge_right
│   └── touch-gestures.conf          # 亮度设备、量程、节流、全屏阈值、阻尼自适应 seek 参数
├── matugen/
│   ├── config-snippet.toml          # 追加到 ~/.config/matugen/config.toml 的模板条目
│   └── templates/
│       └── mpv-dux-theme.lua        # matugen 模板 → ~/.config/mpv/dux-theme.lua
├── lut/
│   ├── nt36536e-unit-srgb-to-panel.cube
│   └── nt36536e-unit-p3-to-panel.cube
├── tools/
│   └── hdr30/                       # 可选 HDR30 信号链检查脚本 + 4 个小型 PQ 测试片
│       ├── mpv_hdr30_check.sh
│       ├── mpv_hdr30_probe.py
│       ├── SHA256SUMS
│       └── *.mkv
├── screenshots/
└── LICENSE                          # GPL-2.0（来自 pointer-event / touch-gestures 上游）
```

---

## 安装

### 依赖

- `mpv`（实测 `0.42.0`，需要 `--vo=gpu-next` 与内置 `mp.assdraw` / `mp.options` / `mp.utils`）
- `niri`（窗口最大/最小化属性与全屏 HDR hint 实测环境为 `niri-dux-touch`）
- Dux Shell 2.0：`dms`（`/usr/bin/dms`；亮度手势与亮度 OSD）
- 字体：
  - `Noto Sans CJK SC`（`noto-fonts-cjk`；由 `mpv.conf` 的 `osd-font` 与 `dux_ui.lua` 的 `FONT_TEXT` 指定）
  - `Material Symbols Rounded`（`ttf-material-symbols-variable`；图标字体，`dux_ui.lua` 的 `FONT_ICON` 指定）
- matugen（由 DMS 调用；用于自动生成配色，可选——没有 matugen 时可保留仓库内的 `dux-theme.lua` 样例）
- `python3` + `evdev`：仅触屏测试脚本/自行做手势自动化时需要，mpv 本身不需要

### 复制配置

```bash
git clone https://github.com/KIDult2226/mpv-dux-y900.git
cd mpv-dux-y900

# 备份现有配置
[ -d ~/.config/mpv ] && cp -a ~/.config/mpv ~/.config/mpv.bak-$(date +%Y%m%d-%H%M%S)

mkdir -p ~/.config/mpv ~/.config/matugen/templates
cp -a mpv.conf scripts script-opts lut dux-theme.lua ~/.config/mpv/
cp matugen/templates/mpv-dux-theme.lua ~/.config/matugen/templates/
```

把 `matugen/config-snippet.toml` 内容合并进 `~/.config/matugen/config.toml`（只需一次）：

```toml
[templates.mpv_dux]
input_path = '~/.config/matugen/templates/mpv-dux-theme.lua'
output_path = '~/.config/mpv/dux-theme.lua'
```

DMS 换壁纸/重跑 matugen 时会生成 `~/.config/mpv/dux-theme.lua`；运行中的 mpv 每 0.5 秒检测变化并热更新配色。不运行 matugen 时，仓库自带的 `dux-theme.lua` 可直接使用。

> 复制后重新打开 mpv 窗口生效（`mpv.conf` 与脚本只在启动时加载）；主题变色不需要重启。

### 在其他设备上调整

- **亮度设备**：修改 `script-opts/touch-gestures.conf` 的 `brightness_device`（先运行 `dms brightness get` 查看设备命名格式）；若该设备或 `dms` 不存在，左侧纵向滑动会回退成播放速度调节。
- **全屏滑动阈值**：`fullscreen_drag_distance`（逻辑像素，默认 60）。
- **横向手势模式**：`horizontal_drag=seek`（默认）或 `playlist`。`seek_mode=adaptive` 时用 `seek_full_span`（整屏秒数，默认 90）、`seek_damping`（幂指数，默认 1.5）、`seek_span_floor_frac`（默认 0.03）、`seek_span_ceil_frac`（默认 0.5）调节曲线；需要旧行为时设 `seek_mode=proportional` 并调 `proportional_seek`、`seek_scale`。
- **边缘点击快进/快退**：`script-opts/dux_ui.conf` 的 `edge_seek_enabled`、`edge_seek_step`（默认 10 秒）；热区大小在 `script-opts/pointer-event.conf` 的 `left_edge_left_zone` / `left_edge_right_zone`（默认 `0.25`，设为 `0` 可关闭对应热区）。
- **HDR 输出名**：`scripts/tb522fu.lua` 默认 `DSI-1`；在其他设备上用 `~/.config/mpv/script-opts/tb522fu.conf` 的 `output=...` 覆盖，或直接删除 `scripts/tb522fu.lua` 与 `lut/`。
- **字体**：若没有上述字体，修改 `mpv.conf` 的 `osd-font` 与 `scripts/dux_ui.lua` 顶部的 `FONT_TEXT` / `FONT_ICON`。
- **窗口控制**：右上角按钮使用 mpv 的 `window-minimized` / `window-maximized` 属性；若合成器不支持，可只使用关闭按钮或隐藏顶栏按钮。

### 可选：HDR30 检查工具

`tools/hdr30/` 保留了在 Y900 上检查 mpv/Wayland HDR 信号链的脚本和 4 个小合成片（H.264 PQ，带/不带 MDCV）：

```bash
tools/hdr30/mpv_hdr30_check.sh --clip all --mode auto --auto-exit 12
tools/hdr30/mpv_hdr30_check.sh --help
```

它使用 `--no-config` 启动独立 mpv 测试 HDR30 输出（不修改任何系统设置），并把 JSON IPC、Wayland 能力与 niri 输出快照写入 `~/.cache/y900-daily/hdr30/mpv/evidence/`。脚本中有一项 Y900 专用的 `/sys/fs/ext4/sda16` 错误计数 preflight，非 Y900 设备可按需删除。

---

## 实测记录（2026-12-18，Y900 实机）

在 Y900 平板上通过 uinput 触控注入 + `mpv --input-ipc-server` 对最终安装版本进行验证：

- 窗口按钮：最大化切换 `window-maximized true→false` 且窗口宽度变化；最小化后 `niri msg action restore-window` 可恢复；关闭按钮使 mpv 退出。
- 单击画面切换进度条显隐（像素对比确认）；双击切换 `pause`。
- 长按：按住期间 `speed=2.5`（将倍速胶囊调到 2.5× 后测试），松手恢复 `1.0`；胶囊点按循环倍速并写入 `dux-ui-state.txt`，默认 `2.00`。
- 中间下滑进入全屏、上滑退出全屏（`fullscreen` 状态与窗口尺寸变化确认）。
- 左侧上下滑亮度：Dux 背光 29% → 35%，`actual_brightness` 同步变化；测试后已还原；键盘背光未变化。
- 右侧上下滑音量：80 → 66；随后已还原。
- 音轨菜单选择第 2 轨：`aid=2`；字幕菜单选择 English（字幕切换为 English）并选择“关闭字幕”（字幕隐藏，字幕按钮取消高亮）。
- 播放信息面板：在 Y900 上用 `sample.mp4`（H.264 1920×1080 30fps，mpv 报告 `hwdec-current=vaapi`）实测显示“硬解 · vaapi”、编码/分辨率/像素格式 `nv12`/输入色彩/`gpu-next · waylandvk · DSI-1`/`120 Hz`/`输出 0 · 解码 0`/音轨与音频输出等；窗口与全屏均正常布局；mock 校验 `hwdec-current=no` 时显示“软解（hwdec=vaapi 未生效）”。
- 点击“mpv 原生统计”实测打开 mpv 内置 stats overlay（可见 `HW: vaapi` 等完整字段）；单击画面关闭后 Dux 控制条恢复。
- matugen 热重载：运行中临时修改主题 `primary` 后重绘生效，还原后恢复视觉一致；语法损坏的主题文件不会覆盖上一套颜色（mock 校验）。
- 最终 headless 加载检查：`mpv --vo=null --ao=null` 无 error/warn。

HDR/面板 LUT 方面：沿用 Y900 既有验证记录（CP34/CP39）——内屏全屏 PQ 输出切换到 DSI-1 10bpc、Colorspace 9、EOTF 2，退出恢复 SDR cs0；**没有做面板测光、实屏高光或色准测量结论**。

### 实测记录（2026-12-27，x86_64 Xvfb + mpv 0.42.0 + xdotool 回归）

针对从浏览器版移植的触屏逻辑，在隔离的 Xvfb 显示上用真实 mpv（800×450 窗口、600s 测试片、IPC 查询属性）验证：

- 边缘点击：左边缘 300→290、右边缘 300→300→320（连续两次 `+10s` 叠加且未触发双击暂停）；点击进度条最左端跳到 `3.3s` 而非 `290s`，点击底部控制条空白处不触发边缘 seek（Dux 控件优先）。
- 阻尼自适应 seek：800px 宽画面拖动 200px（`norm=0.25`，`0.25^1.5 × 90 = 11.25s`）300→311.3s，反向拖动回到 288.8s；10fps 测试片精确落在帧边界；拖动中日志可见关键帧预览（约 270s）后松手精确跳转。
- 长按：按住 500ms 后 `speed=2.0`，松手恢复 `1.0`。
- 中间竖滑：下滑进入全屏、上滑退出；音量：右侧上滑 90px 从 50→70（一屏高度=100%）。
- 双击画面切换 `pause`；双击进度条不触发播放/暂停；Lua 语法检查全部通过，mpv 日志无脚本报错。

---

## 许可与致谢

- `scripts/pointer-event.lua`：基于 [christoph-heinrich/mpv-pointer-event](https://github.com/christoph-heinrich/mpv-pointer-event) 1.2.1（GPL-2.0），按本仓库需要增加了 `*_long_end` 回调与左右边缘点击回调。
- `scripts/touch-gestures.lua`：基于 [christoph-heinrich/mpv-touch-gestures](https://github.com/christoph-heinrich/mpv-touch-gestures) 1.1.0（GPL-2.0），增加了 Y900/Dux 的亮度、全屏（带预览）、三区手势、阻尼自适应横向 seek 与 HUD 委托改动。
- 阻尼自适应 seek、边缘点击 ±10s、播放/全屏预览 HUD 等触屏语义移植自姊妹项目 [video-touch-enhancer-dux](https://github.com/KIDult2226/video-touch-enhancer-dux)（`main.user.js` v0.2.x）。
- `scripts/dux_ui.lua`、`scripts/tb522fu.lua`、`mpv.conf`、matugen 模板与 LUT 为本机 Y900 定制内容。
- 整个仓库按 **GPL-2.0** 分发（见 `LICENSE`）。
