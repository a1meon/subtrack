# SubTrack V2 极简高级风 UI 重设计与高帧率丝滑动效规范

版本 v2.1（Obsidian Dark Pro 默认版） · 2026-12-17 · 研发·UX/UI设计师  
适用范围：`subtrack` 主工程（Flutter iOS & macOS 双端；后续 Android / Windows 沿用同一套令牌与动效曲线）  
默认主题策略：**出厂默认深色专业模式（`ThemeMode.dark` · Obsidian Dark Pro，类 Linear / Raycast 桌面专业质感，不默认跟随系统）**；用户仍可在设置页手动切换「深色（默认）/ 浅色 / 跟随系统」。  
配套交互原型：[mockups-v2.html](mockups-v2.html)（打开即默认进入 Obsidian Dark Pro 深色专业界面，右上角可切浅色对比或开启 0.4× 慢放）

---

## 1. 现状诊断与 V2 视觉减法原则

针对第一版实测反馈（「页面看起来太花里胡哨、不够高级简约、动效基本没有；需要自然融入音乐/视频/AI工具/VPN节点四大分类」），下表明确每一处视觉减法与对应改造文件：

| V1 视觉干扰点 | 对应代码位置 | V2 极简改造策略 |
| --- | --- | --- |
| 汇总卡内 6 色占比彩条与多色圆点图例（`ShareBar`） | `lib/features/home/view/share_bar.dart`、`spend_summary_card.dart` | **彻底移除 `ShareBar`**。汇总卡回归「大留白 + 精致等宽数字 + 右上角极简月/年滑动切换 + 底部 1px 细线下一笔预告」 |
| 列表每行 40px 高饱和渐变品牌色块（彩虹墙效应） | `lib/shared/widgets/platform_avatar.dart` | 改为 **单色陶釉 / 黑曜石微边框圆角方块**（`bg.subtle` + `1px border.hairline` + 90% 主字色精简字母/图标），取消渐变与高饱和填充 |
| 行左侧 3px 红/黄粗竖条 + 彩色圆角胶囊 `DaysBadge` | `lib/features/home/view/subscription_row.dart`、`lib/shared/widgets/days_badge.dart` | **移除 3px 左侧告警粗条与底色胶囊**。安全期（>3 天）回归纯静默中性文字；仅 **≤3 天到期 / 已过期** 使用 `6px` 精致语义圆点 + 克制红字 |
| 全局高饱和靛蓝 `#4F46E5` 选中底色与按钮（`accentSoft`） | `lib/app/theme/design_tokens.dart`、`home_sidebar.dart` | 转向 **Obsidian Dark Pro 默认黑色专业软件主调**（类 Linear / Raycast）：默认深色主操作采用雪花石微渐变按钮（`#FFFFFF → #E4E4E8`，深黑字 `#09090B`），浅色备选主操作 `#18181B`；行/侧栏选中态改为克制微亮灰阶 `bg.selected` |
| 底部硬色块提示条（`NextPaymentStrip` / `LoginView._Strip`） | `next_payment_strip.dart`、`login_view.dart` | 统一升级为 `1px border.hairline` 静默分隔条或 **柔和毛玻璃浮条**（`BackdropFilter` + 细微描边与层次阴影） |
| 静态切换、零物理曲线（仅 120/220ms 淡入淡出） | `lib/app/theme/app_motion.dart`、`app_segmented.dart`、`home_groups.dart` | 建立 **60/120Hz 弹簧物理 + Expo-Out 曲线体系**，覆盖滑块、列表交错、金额滚轮、展开/弹层、悬停按压、左滑续费与自动填充条 |

**三条视觉铁律**：
1. **95% 中性灰阶 + 5% 语义耳语**：界面层次由留白、`0.5px–1px` 微边框、表面明度差和细腻阴影塑造，绝不靠大面积色块撑场。
2. **数字是主角**：所有金额、天数、计数、VPN 流量强制开启 `FontFeature.tabularFigures()`（CSS `font-variant-numeric: tabular-nums`），大号金额采用 `-0.03em` 紧凑字距与 `w600` 精致字重，货币符号小一号且轻一号。
3. **无多余胶囊**：除「分类切换滑轨」「月/年微切换」「主操作按钮」外，列表内禁止堆叠装饰性彩色标签。

---

## 2. V2 视觉基础令牌（Obsidian Dark Pro 默认 + Light 备选）

### 2.0 出厂默认深色（Dark-First）代码落地规范

为确保首次安装与冷启动即呈现纯正的黑色专业桌面/移动软件质感，彻底杜绝启动白屏闪烁：

1. **Flutter 默认外观状态（`lib/app/appearance.dart`）**：
   - `Appearance.build()` 在未读取到本机持久化配置（`json?['mode'] == null`）时，**直接返回 `ThemeMode.dark`**（取代 V1 的 `ThemeMode.system`）。
   - 设置页（`lib/features/settings/view/settings_page.dart`）外观分段项顺序调整为：`深色（默认）` · `浅色` · `跟随系统`。
2. **原生窗口冷启动零白闪（macOS & iOS）**：
   - macOS（`macos/Runner/MainFlutterWindow.swift` + `lib/app/window_appearance.dart`）：窗口初始化默认设为 `NSAppearance(named: .darkAqua)`，窗口底色预设为 `#0A0A0C`（`sRGB(10, 10, 12)`），首帧前与标题栏即处于深色专业态。
   - iOS（`LaunchScreen.storyboard` / `Info.plist`）：启动底色设为 `#0A0A0C`，状态栏首帧默认 ` SystemUiOverlayStyle.light`。

建议在 `lib/app/theme/app_colors.dart` 与 `design_tokens.dart` 中直接升级下列令牌（**以 Dark 列为主设计基准**）：

### 2.1 色彩令牌（5 级黑曜石明度阶梯）

| Token | **Dark（Obsidian Dark Pro · 默认主模式）** | Light（Porcelain · 手动可选） | 用途与深色专业质感说明 |
| --- | --- | --- | --- |
| `bg.canvas` | `#0A0A0C` | `#FAFAFA` | Tier 0 底层哑光黑曜石画布（拒绝发蓝发灰的脏暗色） |
| `bg.sidebar` | `#0E0E11` | `#F4F4F5` | Tier 1 macOS 侧栏冷黑平面，靠微明度与 1px 细线同画布分离 |
| `bg.surface` | `#131317` | `#FFFFFF` | Tier 2 汇总卡、列表容器表面（叠顶光微光泽 `surfaceSheen`） |
| `bg.subtle` | `#1A1A20` | `#F4F4F5` | Tier 3 内凹滑轨槽、单色平台图标方块、搜索与输入框底 |
| `bg.thumb` | `#24242C` | `#FFFFFF` | Tier 4 分类/周期激活滑块实体（带顶部 `0.12` 微高光斜角） |
| `bg.elevated` | `rgba(22, 22, 27, 0.84)` | `rgba(255, 255, 255, 0.84)` | 悬浮模态面板、密码自动填充条、撤销 Toast（配合 `blur(24)`） |
| `bg.hover` | `rgba(255, 255, 255, 0.045)` | `rgba(9, 9, 11, 0.035)` | macOS 悬停行/按钮柔光提亮 |
| `bg.selected` | `rgba(255, 255, 255, 0.08)` | `rgba(9, 9, 11, 0.06)` | 侧栏与列表选中态（干净利落，取代 V1 紫色 `accentSoft`） |
| `border.hairline` | `rgba(255, 255, 255, 0.075)` | `rgba(9, 9, 11, 0.06)` | 卡片外轮廓微边框、列表行间 `1px` 分隔线 |
| `border.specular` | `rgba(255, 255, 255, 0.07)` | `rgba(255, 255, 255, 0.80)` | **核心质感**：卡片与滑块顶部 `1px` 内侧微高光边（Top Specular Rim） |
| `border.default` | `rgba(255, 255, 255, 0.12)` | `rgba(9, 9, 11, 0.10)` | 输入框、毛玻璃浮层、次级按钮描边 |
| `border.strong` | `rgba(255, 255, 255, 0.22)` | `rgba(9, 9, 11, 0.18)` | 悬停强化描边、输入框激活边框 |
| `text.primary` | `#F4F4F6` | `#09090B` | 标题、主金额、平台名（柔和冷白，长时间盯屏不刺眼） |
| `text.secondary` | `#A1A1AA` | `#52525B` | 套餐说明、周期、次要币种、未选中 Tab |
| `text.tertiary` | `#63636E` | `#A1A1AA` | 静默剩余天数（>3 天）、弱辅助说明、分类计数 |
| `accent.primary` | `#F4F4F6`（顶至底 `#FFFFFF → #E4E4E8`） | `#18181B` | 主按钮（添加/保存/一键填充），深色下呈现精密金属/陶瓷按键感 |
| `accent.onPrimary` | `#09090B` | `#FFFFFF` | 主按钮文字色 |
| `focusRing` | `rgba(244, 244, 246, 0.26)` | `rgba(24, 24, 27, 0.22)` | 键盘焦点外环（2px，offset 2px） |
| `status.danger.dot` | `#FF6166` | `#E5484D` | **仅用于 ≤3 天到期 / 已过期** 的 `6px` 语义圆点（控制暗场辉光不溢色） |
| `status.danger.fg` | `#F87171` | `#DC2626` | 即将到期（≤3 天）/ 已过期文字 |
| `status.warning.fg` | `#F5A623` | `#B45309` | VPN 流量余量 10%–20% 细线与文字 |
| `status.ok.fg` | `#4ADE80` | `#16A34A` | 仅用于瞬时正向反馈（一键填充成功勾、同步在线点） |
| `vpn.track` | `rgba(255, 255, 255, 0.10)` | `rgba(9, 9, 11, 0.08)` | VPN 节点流量细线轨道 |
| `vpn.fill` | `#E4E4E7` | `#27272A` | VPN 流量正常余量（>20%）细线填充 |

### 2.2 深色专业层次、微高光边框与毛玻璃（升级 `app_elevation.dart`）

> **关键修正**：V1 的 `AppElevation.dark` 将卡片与浮层阴影全部设为空数组 `[]`，导致深色界面扁平如贴纸。V2 Obsidian Dark Pro 采用 Linear / Raycast 标志性的 **「1px 外微边框 + 顶部 1px 内高光（Specular Rim）+ 深黑环境沉降阴影」** 三重光学结构：

- **Dark 卡片光学结构（`AppElevation.dark.card` + 顶光微渐变）**：
  - 外描边：`1px` `border.hairline`（`rgba(255,255,255,0.075)`）；
  - 顶部微高光（Top Specular Rim）：容器内顶边 `1px` `border.specular`（`rgba(255,255,255,0.07)`，Flutter 可用 `foregroundDecoration` 顶部 `Border(top: BorderSide(...))` 或线性渐变描边实现）；
  - 表面微光泽：`LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x06FFFFFF), Color(0x00FFFFFF)])`；汇总主卡额外叠加顶部中心柔光 `RadialGradient`（`rgba(255,255,255,0.045) → transparent`），让核心金额数字自然凸显；
  - 环境沉降阴影：
    - `BoxShadow(color: Color(0x73000000), offset: Offset(0, 1), blurRadius: 2)`
    - `BoxShadow(color: Color(0x8C000000), offset: Offset(0, 10), blurRadius: 28, spreadRadius: -10)`
- **Light 卡片微阴影（`AppElevation.light.card`）**：
  - `BoxShadow(color: Color(0x0609090B), offset: Offset(0, 1), blurRadius: 2)`
  - `BoxShadow(color: Color(0x0809090B), offset: Offset(0, 8), blurRadius: 24, spreadRadius: -6)` + `1px border.hairline`。
- **毛玻璃浮层（`elevation.glass`）**：`BackdropFilter(filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24))` + `bg.elevated` + `1px border.default` + 顶部 `1px rgba(255,255,255,0.10)` 内高光 + 深邃浮层阴影（`offset: (0, 24), blur: 64, spread: -12, color: rgba(0,0,0,0.72)`）。用于添加面板、密码自动填充提示条、Undo 轻提示 Toast。
- **单色平台方块（Dark 精调）**：`#1A1A20` 底色 + `1px rgba(255,255,255,0.08)` 边框 + 顶部内高光 `rgba(255,255,255,0.06)`，内部字母/线条使用 `#F4F4F6`，呈现精密键帽质感。
- **圆角与留白**：
  - 汇总大卡：`20px`（内边距 Mobile `20px` / Desktop `24px`）
  - 列表分组卡：`16px`；单行高度 Mobile `>= 68px` / Desktop `>= 58px`；水平内边距 `16px–20px`
  - 分类滑轨槽：`12px`（内部滑块 `9px`，内边距 `3px`）
  - 平台单色方块：Desktop `32px` / Mobile `36px`，圆角 `size * 0.26`（约 `8.5px–9.5px`）

### 2.3 排版规范（Typography）

| 角色 | Mobile | Desktop | 字重 / 字距 | 特殊属性 |
| --- | --- | --- | --- | --- |
| 汇总主金额 `display` | `38 / 42` | `34 / 38` | `w600` / `-0.03em` | `tabular-nums`，货币符号 `20px` `w500` `text.secondary` |
| 次要币种 `secondaryAmount` | `18 / 24` | `16 / 22` | `w500` / `-0.02em` | `tabular-nums`，`text.secondary` |
| 页面大标题 `largeTitle` | `28 / 34` | `20 / 26` | `w600` / `-0.025em` | 告别过粗的 `34px w700` |
| 订阅行平台名 `rowTitle` | `15 / 20` | `13.5 / 18` | `w500` / `-0.01em` | 账号备注用 `· 备注` 紧跟，`w400` `text.tertiary` |
| 订阅行副标题 `rowSub` | `13 / 18` | `12 / 16` | `w400` | 套餐 · 周期 · 到期日，`text.secondary` |
| 行金额 `rowPrice` | `15 / 20` | `13.5 / 18` | `w500` | `tabular-nums`，`text.primary` |
| 剩余天数 / 流量 `meta` | `12 / 16` | `11.5 / 15` | `w500` | `tabular-nums`；≤3 天用 `status.danger.fg` + `6px` 圆点 |

---

## 3. 四大分类自然融入与 VPN 节点流量细线指示

### 3.1 数据模型对齐建议

当前 `lib/domain/entities/platform_category.dart` 为 `{ ai, video, music, storage, other }`。V2 建议扩展并映射为四大主分类（旧 `storage` / 自定义未归类平滑归入 `other` 或由用户选归四大类）：

| 枚举值 | 中文展示名 | 典型预置平台示例 |
| --- | --- | --- |
| `all`（视图聚合态） | `全部` | 展示所有有效订阅 |
| `PlatformCategory.ai` | `AI 工具` | ChatGPT、Claude、Cursor、RunningHub、Midjourney、Perplexity |
| `PlatformCategory.video` | `视频` | Netflix、YouTube Premium、Bilibili 大会员、Disney+、Apple TV+ |
| `PlatformCategory.music` | `音乐` | Spotify、Apple Music、网易云音乐、QQ 音乐 |
| `PlatformCategory.vpn` | `VPN 节点` | 机场节点（Clash / Shadowrocket 订阅）、Mullvad、ExpressVPN、Tailscale |

### 3.2 首页分类切换条设计

- **位置**：紧贴汇总卡下方（间距 `16px`），取代 V1 的「全部 / 即将到期 / 按平台」三段切换。
- **结构**：单行横向可滚（小屏自适应防折行）极简滑动胶囊轨道，包含 5 项：`全部` · `AI 工具` · `视频` · `音乐` · `VPN 节点`。
- **静默计数**：每个分类名右侧可附带极轻的等宽数字计数（如 `AI 工具 3`，`11px text.tertiary`），当前激活项计数提亮为 `text.secondary`；数量为 0 时隐藏数字，点击后展示优雅极简空态（含「添加该分类订阅」幽灵按钮）。
- **macOS 宽屏协同**：左侧边栏保持全局视图（`全部订阅`、`即将到期`、`已暂停`）与四大分类快速入口；中间列表顶部的滑动分类条与侧栏状态保持同步，鼠标点按即刻丝滑过滤，汇总卡金额**随当前分类动态滚轮更新**（例如切到 `VPN 节点` 时，上方汇总卡平滑滚动为仅统计 VPN 节点的月/年支出，信息高度自洽）。

### 3.3 添加流程分类融入（`PlatformPicker` & `SubscriptionForm`）

1. **Step 1 选平台**：顶部极简无边框圆角搜索框 → 下方复用同一套 `CategorySegmentedBar`（`全部 / AI 工具 / 视频 / 音乐 / VPN 节点`）→ 下方 2–3 列极简平台卡片（单色方块头像 + 平台名 + 静默小圆点/微文字标注 `自动读取` 或 `手动`）。
2. **自定义平台**：底部折叠式轻量入口「没找到？添加自定义平台」，展开后可输入名称并直接在 4 个分类中单选归属。
3. **Step 2 表单**：当平台属于 `VPN 节点` 时，表单底部优雅滑出可选区「流量余量追踪（可选）」——支持填写已用/总流量（如 `142 GB / 500 GB`）与流量重置日，也可留空不显示。

### 3.4 VPN 节点极简流量余量细线指示（可选组件）

仅在 `category == PlatformCategory.vpn` 且订阅包含有效流量数据（`trafficTotalGb != null && trafficTotalGb > 0`）时渲染，位于该行副标题正下方 `6px` 处：

```text
[单色图标]  Clash 专线节点 · 香港/日本        ¥ 28.00
           Pro 500G · 按月 · 12月19日       ● 2 天后
           ━━━━━━━━━━━━░░░░░░  余 358 GB / 500 GB
```

- **轨道尺寸**：高 `2px`，圆角 `999px`，Desktop 最大宽度 `136px`（Mobile 占信息列 `60%` 或最大 `160px`）。
- **语义规则**：
  - 余量 `> 20%`：`vpn.fill`（纯单色极简）+ `text.tertiary` 文字
  - 余量 `10%–20%`：`status.warning.fg` 细线 + 轻琥珀文字
  - 余量 `< 10%`：`status.danger.dot` 细线 + 轻红文字
- **入场动效**：列表交错进入时，进度填充宽度从 `0` 平滑展开到目标百分比（`420ms`，`Cubic(0.22, 1, 0.36, 1)`）。

---

## 4. 核心组件 V2 改造规格

### 4.1 汇总卡（`SpendSummaryCard` V2）
- **删除**：`ShareBar`、底部红边 `NextPaymentStrip` 独立色条。
- **结构**：
  - 顶栏左：静默标题 `本月预计支出` / `全年预计支出`（`12.5px text.secondary`，随切换交叉淡入位移）；
  - 顶栏右：紧凑型滑动微开关 `月度 | 年度`（高度 `26px`，内嵌弹簧滑块）；
  - 中部：大号 `RollingMoneyText` 主币种金额（点击金额区同样可触发月/年切换）+ 静默次要币种行（`+ $65.00`）+ 极轻标注 `按币种分别汇总 · 共 7 项有效`；
  - 底栏（`1px border.hairline` 分隔，内边距 `12px 0 0`）：单行静默下一笔预告——`下一笔扣款 · ChatGPT Plus · $20.00` + 右侧 `● 2 天后`（仅 ≤3 天带 `6px` 红点）。点击整行平滑定位并展开该订阅。

### 4.2 订阅行（`SubscriptionRow` V2）
- **左侧**：单色圆角方块 `PlatformAvatar`（取消高饱和背景与渐变，仅用 `bg.subtle` + `1px border.hairline` + 精致字母/极简线条图标）。
- **中部**：
  - 主行：`平台名`（`w500`）+ `· 账号标签`（`text.tertiary`，超 8 字省略）；
  - 副行：`套餐名 · 周期 · 下次扣款日`（`text.secondary`）+ 极小数据源微图标（`11px text.tertiary`）；
  - 可选第三行（仅 VPN 有流量数据时）：`2px` 流量余量细线 + `余 XX GB / XXX GB`。
- **右侧**：
  - 第一行：等宽金额（`¥ 28.00` 或 `$ 20.00`，无多余折算噪音；非月付可在展开态或悬停提示月均）；
  - 第二行：剩余天数状态——
    - `≤ 3 天` 或 `已过期`：`6px` `status.danger.dot` 圆点（若为今天/明天，允许极温和的 2.4s 呼吸光晕，减弱动效时关闭）+ `status.danger.fg` 文本（如 `2 天后`、`已过期 1 天`）；
    - `> 3 天`：无圆点、无背景，纯 `text.tertiary` 静默文本（如 `14 天后`、`28 天后`）；
    - `已暂停`：纯 `text.tertiary` 文本 `已暂停`，整行文字降透明度至 `0.55`。
- **交互态**：
  - **点击**：Mobile 端在卡片内部**丝滑手风琴展开**操作与详情区（显示续费日期详情、自动续费状态、登录凭证状态、VPN 重置日，以及 `续费一期`、`编辑`、`管理平台` 三个克制按钮）；macOS 三栏端同步选中并丝滑切入右侧详情面板，同时也支持行内快捷展开或右侧直接操作。

### 4.3 密码自动填充毛玻璃提示条（`LoginView` V2）
- 对应「登录后下次像 Chrome 一样自动输入账号密码」诉求，位于登录 WebView 底部悬浮（距离底部 `16px`，左右留白 `16px`，最大宽 `420px` 居中）：
- **外观**：`bg.elevated` + `blur(20px)` + `1px border.default` + `elevation.glass` 阴影，圆角 `14px`。
- **两种状态**：
  1. **自动填充态（检测到已保存凭证）**：左侧精致钥匙图标 + 两行极简信息（`使用已保存的账号` / `work@example.com · ••••••••`）+ 右侧黑曜石/雪花石主按钮 `一键填充` + 关闭 `✕`。点击后按钮瞬间形态过渡为绿色微勾 `已填充`，表单输入区泛起 300ms 柔和高光，随后提示条轻盈下沉淡出。
  2. **保存凭证态（首次手动登录成功）**：`保存账号密码到本机钥匙串？` / `下次打开该平台可一键自动填入，仅存本机加密存储` + `保存` / `暂不`。

---

## 5. 高帧率丝滑动效体系（Motion System & Flutter 映射）

### 5.1 全局动效令牌（升级 `lib/app/theme/app_motion.dart`）

原则：**优先使用物理弹簧（`SpringSimulation`）驱动位置与展开，使用 `Cubic(0.22, 1.0, 0.36, 1.0)`（Expo-Out）驱动透明度和数字滚动**，杜绝生硬的线性或默认的死板缓动。

```dart
/// V2 Motion Tokens — 60/120Hz ProMotion 友好
class AppMotionV2 {
  // 1. 标志性缓动曲线
  static const Curve decel = Cubic(0.22, 1.0, 0.36, 1.0);     // 丝滑减速（列表进入、滚轮、滑入）
  static const Curve standard = Cubic(0.25, 0.1, 0.25, 1.0);  // 悬停、颜色、透明度过渡
  static const Curve exit = Cubic(0.4, 0.0, 1.0, 1.0);        // 轻快退场

  // 2. 弹簧物理参数（质量恒为 1.0，无廉价抖动）
  /// 利落回弹（ζ ≈ 0.78）：分类滑块、月/年切换、按压回弹、左滑回弹
  static const SpringDescription springSnappy = SpringDescription(
    mass: 1.0,
    stiffness: 480.0,
    damping: 34.0,
  );

  /// 阻尼丝滑（ζ ≈ 0.84，近临界阻尼）：订阅行展开、添加面板浮起、详情切换
  static const SpringDescription springSmooth = SpringDescription(
    mass: 1.0,
    stiffness: 320.0,
    damping: 30.0,
  );

  /// 轻盈浮现（ζ ≈ 0.88）：密码自动填充条、Toast、毛玻璃遮罩
  static const SpringDescription springGentle = SpringDescription(
    mass: 1.0,
    stiffness: 220.0,
    damping: 26.0,
  );

  // 3. 标准时长
  static const Duration press = Duration(milliseconds: 90);
  static const Duration hover = Duration(milliseconds: 140);
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration base = Duration(milliseconds: 280);
  static const Duration smooth = Duration(milliseconds: 360);
  static const Duration roll = Duration(milliseconds: 420);
  static const Duration staggerStep = Duration(milliseconds: 35);
  static const int staggerCap = 8; // 最多错峰前 8 项，避免长列表拖沓
}
```

### 5.2 四大核心交互动效规格与 Flutter 实现映射

#### ① 分类切换滑块平滑滑动 + 列表交错淡入位移（Staggered Fade+Slide）

| 维度 | 规格参数 | Flutter 实现映射 |
| --- | --- | --- |
| **滑块位移与宽度** | 弹簧 `springSnappy`（`stiffness: 480, damping: 34`，等效 ~260ms），支持快速连点中途平滑重定向（保留速度） | 自定义 `SlidingCategoryBar`：用 `GlobalKey` 或 `RenderBox` 测量各 Tab 的 `left` 与 `width`，通过 `AnimationController.unbounded` + `SpringSimulation` 同时驱动 `Positioned` 滑块的 `left` 与 `width`（禁用 `AnimatedContainer` 硬切） |
| **Tab 文字色彩** | `160ms` `standard`，从 `text.secondary` 平滑过渡到 `text.primary` | `AnimatedDefaultTextStyle` |
| **列表退场** | 旧列表快速轻退：`90ms` `exit`，`opacity: 1 → 0`，`translateY: 0 → -4px` | 切换分类 key 时直接替换子树并启动新入场 |
| **列表交错入场** | 每条可见订阅：`320ms` `decel (Cubic(0.22, 1, 0.36, 1))`，`opacity: 0 → 1` + `translateY: +12px → 0px`；错峰间隔 `min(index, 7) * 35ms`（总延迟上限 `245ms`） | `StaggeredEntrance`（包裹 `RepaintBoundary` + `AnimatedBuilder` + `Transform.translate` + `Opacity`），分类切换时递增 `generationId` 重放；滚动复用时不重复播放 |

#### ② 月度 / 年度金额切换的数字平滑滚动过渡（Odometer Rolling Digits）

| 维度 | 规格参数 | Flutter 实现映射 |
| --- | --- | --- |
| **触发方式** | 点击右上角 `月度/年度` 滑块，或直接点击大号金额 | `ref.read(showYearlyProvider.notifier).toggle()` |
| **逐位滚轮逻辑** | 将格式化后金额拆为字符序列（如 `1`, `8`, `8`, `.`, `0`, `0`）；逗号 `,` 与小数点 `.` 保持静止，数字位 `0–9` 使用垂直裁剪轨道滚动；月→年（数值增大）向上滚动，年→月（数值减小）向下滚动 | 自定义 `RollingMoneyText`：对每个数字位构建 `ClipRect` + 垂直 `Transform.translate` 滚轮列（渲染旧数字与新数字或 0–9 序列），由 `AnimationController` 驱动 |
| **时长与错峰** | 单数字位 `420ms`，曲线 `Cubic(0.22, 1, 0.36, 1)`；从左到右（或低位到高位）错峰 `18ms/位`；位数增减时（如 3 位变 4 位）新增位以 `AnimatedSize` + `Opacity`（`260ms decel`）平滑展开 | 全程强制 `FontFeature.tabularFigures()`，确保每一位宽度严格相等，过渡过程绝无横向抖动 |
| **标题与副币种** | `本月预计支出` ↔ `全年预计支出` 随方向轻滑淡变（`200ms decel`，`±6px`）；次要币种同步滚动（`380ms`） | `AnimatedSwitcher` 自定义 `SlideTransition + FadeTransition` |

#### ③ 点击订阅行展开详情 & 弹出添加面板的阻尼弹性过渡

| 场景 | 规格参数 | Flutter 实现映射 |
| --- | --- | --- |
| **行内联展开（Compact / 列表手风琴）** | 高度展开采用 `springSmooth`（`stiffness: 320, damping: 30`，~340ms）；展开区内控件（详情字段 + 操作按钮）延迟 `50ms` 以 `220ms decel` 执行 `opacity: 0→1` + `translateY: +6px→0`；右侧微型指示箭头旋转 `0° → 180°`（`240ms decel`）；同时最多展开 1 行（点击另一行时前一行丝滑收起） | `ClipRect` + `SizeTransition`（由 `SpringSimulation` 驱动的 `AnimationController`）+ 内部 `FadeTransition` / `SlideTransition`；外层加 `RepaintBoundary` |
| **macOS 三栏右侧详情切换** | 点击左侧订阅行，行高亮背景 `160ms` 滑入；右侧 `PlatformDetailView` 执行轻柔共享轴进入：`280ms decel`，`opacity: 0 → 1` + `translateX: +14px → 0` | `AnimatedSwitcher` 配合 `ValueKey(detailPlatform + selectedId)` 与自定义 `transitionBuilder` |
| **弹出添加面板（Desktop 弹窗 / Mobile 底抽屉）** | **背景遮罩**：`280ms decel`，暗化 `0 → 28%` + 毛玻璃模糊 `0 → 12px`。<br>**Desktop 面板**：`springSmooth` 驱动 `scale: 0.96 → 1.0` + `translateY: +20px → 0` + `opacity: 0 → 1`；退场 `180ms exit`（`scale: 1 → 0.97` + `opacity: 1 → 0`）。<br>**Mobile 底抽屉**：`springSmooth` 从底部上滑，支持跟手拖拽下拉关闭（速度 > 700px/s 或位移 > 30% 自动回落关闭）。<br>**Step 1 → Step 2**：水平共享轴过渡（旧页 `translateX: 0 → -20px, opacity 1→0`；新页 `translateX: +24px → 0, opacity 0→1`，`260ms decel`） | 替换 V1 默认 `showDialog` 为 `showGeneralDialog`（`transitionDuration: 340ms`，内嵌 `BackdropFilter` + `ScaleTransition` + `SlideTransition`）；Mobile 使用定制弹簧 `ModalRoute` 或 `CupertinoSheetRoute` |

#### ④ 微交互动效矩阵

| 交互 | 触发条件 | 物理参数 / 曲线 / 时长 | 视觉细节与 Flutter 实现 |
| --- | --- | --- | --- |
| **macOS 悬停（Hover）** | 指针进入订阅行 / 侧栏项 / 平台卡片 | `140ms` `standard` | 背景轻柔浮现 `bg.hover`；订阅行右侧静默淡入微型快捷图标（续费 / 编辑，`opacity: 0→1`, `translateX: +4px→0`, `160ms decel`），平时完全隐藏以保持画面极净 |
| **按压缩放（Press `0.98x`）** | 按下按钮、平台卡片、汇总金额区、列表行 | 按下 `90ms Curves.easeOut` 缩至 `0.98`；抬起/取消使用 `springSnappy`（`stiffness: 520, damping: 32`）回弹至 `1.0` | 封装通用 `TactileScale` 组件（`Listener` + `Transform.scale`，禁止在内部做全量 rebuild） |
| **左滑续费（Swipe Renew）** | 移动端横向左滑订阅行 | 跟手 1:1 拖拽，超出 `84px` 后施加 `0.35` 阻尼阻力；跨过 `72px` 阈值触发 `HapticFeedback.mediumImpact()` 且右侧极简圆角胶囊 `续费 +1 期` 从 `scale 0.85 → 1.0` 轻弹高亮；松手后行体按 `springSnappy` 回弹归位，到期日数字向上轻滚更新，底部浮起毛玻璃撤销 Toast（`3.5s` 自动轻退） | 替换 V1 整块紫底 `Dismissible` 为自定义水平手势容器（支持跟手进度 `progress ∈ [0, 1]` 驱动背景胶囊缩放与透明度） |
| **密码自动填充提示条** | WebView 识别到登录表单（存在已保存凭证）或首次登录成功 | 入场：`springGentle`（`stiffness: 220, damping: 26`，~360ms），`translateY: +16px → 0`，`scale: 0.98 → 1.0`，`opacity: 0 → 1`。<br>点击「一键填充」：按钮文字丝滑切换为 `✓ 已填充`（`180ms`），随后 `220ms` 保持确认态，最后 `200ms exit` 轻沉淡出（`translateY: 0 → +10px`, `opacity: 1 → 0`） | 位于 `LoginView` 的 `Stack` 底层悬浮容器，`ClipRRect` + `BackdropFilter(20)` + `SlideTransition/ScaleTransition` |

### 5.3 性能与无障碍动效护栏

1. **120Hz 零掉帧红线**：
   - 所有位移动画仅操作 GPU 合成层属性（`Transform.translate` / `Transform.scale` / `Opacity`）；
   - **禁止**逐帧插值 `BoxShadow.blurRadius` 或大面积实时重绘无缓存的 `BackdropFilter`；毛玻璃浮层外层必须包裹 `RepaintBoundary`；
   - 列表滚动期间不触发交错入场，仅在分类/筛选主动切换或首屏加载时触发。
2. **减弱动态效果（Reduced Motion）**：
   - 统一检测 `MediaQuery.disableAnimationsOf(context)`（Web 对应 `prefers-reduced-motion: reduce`）；
   - 开启时：所有位移动画与弹簧回弹降级为 `120ms` 纯透明交叉淡入（`Opacity`），数字滚轮直接切换，取消红点呼吸光晕，保证功能与层级完全等价。
3. **色盲与读屏无障碍**：
   - 即将到期（≤3 天）虽去掉了粗竖条与大胶囊，但**保留 `6px` 实心圆点 + 明确文字（如 `2 天后` / `已过期 1 天`）+ 完整 `Semantics` 朗读**（如「即将到期，2 天后」），不单独依赖颜色传递信息。

---

## 6. 前端落地建议顺序（低风险渐进替换）

1. **默认深色与令牌动效基座**：将 `lib/app/appearance.dart` 默认返回值改为 `ThemeMode.dark`，同步原生窗口冷启动深色底（`#0A0A0C` / `.darkAqua`）；更新 `lib/app/theme/design_tokens.dart`、`app_elevation.dart`（补齐 Dark 顶光内边与沉降暗影）、`app_motion.dart`，新增 `TactileScale`、`SlidingCategoryBar`、`RollingMoneyText` 三个通用组件。
2. **首页视觉减法**：移除 `ShareBar`，重构 `SpendSummaryCard`、`PlatformAvatar`、`DaysBadge` 与 `SubscriptionRow`（含内联展开与 VPN 2px 流量细线）。
3. **四分类贯通**：扩展 `PlatformCategory` 增加 `vpn`，接入首页滑动分类条、macOS 侧栏分类入口与 `PlatformPicker` 分类筛选。
4. **弹层与登录微交互**：将 `openSubscriptionEditor` 升级为毛玻璃弹簧浮层；在 `LoginView` 接入底部悬浮毛玻璃密码自动填充提示条。

> 交互实测：请用浏览器直接打开同目录下的 [mockups-v2.html](mockups-v2.html)，可切换 **macOS 宽屏 / iOS 手机**、**浅色 / 深色**，并支持开启 **0.4× 慢放模式**逐帧检视每一条弹簧与滚轮曲线。
