# MarquisAppleKit

`MarquisAppleKit` 是用于多个 Apple 平台 App 的私有 Swift Package，集中维护稳定、可复用的基础能力、设计令牌和 SwiftUI 基础组件。

> 这个仓库只承载跨 App 的通用能力。业务模型、业务流程、持久化策略和仅服务于单个 App 的组件应保留在对应 App 仓库中。

## 模块

### AppCore

与 UI 无关的基础能力：

- 通用错误模型 `AppError`
- 日期、数字和百分比格式化
- 统一日志封装 `AppLogger`
- Collection 安全下标
- 跨平台安全的 Haptic 封装

### AppDesignTokens

统一设计语言的基础令牌：

- 间距 `AppSpacing`
- 圆角 `AppRadius`
- 动效 `AppMotion`
- App 语义字体角色 `AppTypographyRole`
- Widget 与 Live Activity 字体角色 `AppWidgetTypographyRole`
- 字体别名 `AppTypography`
- 可注入的语义主题 `AppTheme`

### AppCompanion

独立的表情系统，提供 36 种表情和 3 档动效强度。只需链接 `AppCompanion` 即可在 SwiftUI 或 Core Graphics 中绘制透明的五官和表情特效。角色造型和性格由使用方定义。

```swift
import AppCompanion
import SwiftUI

struct ExpressionExample: View {
    let motionEnabled: Bool

    var body: some View {
        HStack {
            CompanionPlayer(expression: .happy, playback: .reaction, intensity: .natural)
                .frame(width: 80, height: 80)
            CompanionArtwork(frame: CompanionSticker(.wink))
                .frame(width: 44, height: 44)
        }
        .environment(\.companionMotionEnabled, motionEnabled)
    }
}
```

- `CompanionPlayer` 支持静态姿势 `.still`、单次反馈后回到待机的 `.reaction` 和持续播放的 `.live`。开启减弱动态效果、场景非活跃或宿主关闭动效时显示静态姿势。iOS 18、macOS 15、watchOS 11 起滚出可视区域也会暂停。
- `CompanionSticker` 可以按秒采样动画帧。不传 `elapsed` 时使用专门设计的静态姿势。Widget 和导出图片可调用 `draw(in:size:dark:)`，绘制坐标原点在左上角。
- 叠加在现有视图上时，可以直接用 `.overlay { CompanionPlayer(expression: .happy) }`。需要让外形和五官一起动时，实现 `CompanionRenderer` 并传入 `renderer:`。绘制原点位于正中，短边按 272 个单位计算，小于 64 点时按 238 个单位计算。调用一次 `applyMotion()` 后绘制外形，再调用 `drawFace`。可通过 `pose` 和 `time` 同步其他动画。
- `InteractiveCompanion` 处理点击、连击、按住和拖动跟随。由 `poses` 指定反馈表情和可选的后续表情。宿主提供本地化的辅助功能文案，也可以传入 `onInteraction` 和带标题的 `longPress` 操作。

```swift
struct BadgeRenderer: CompanionRenderer {
    func draw(in drawing: CompanionDrawing) {
        drawing.applyMotion()
        drawing.context.setFillColor(CompanionDrawing.rgb(0xBFE5FF))
        drawing.dot(0, 0, 98, 98)
        drawing.drawFace(y: -4, scale: 0.5, cheek: 50)
    }
}

@MainActor
func badge(name: String, describe: @escaping (CompanionExpression) -> Text) -> some View {
    InteractiveCompanion(
        renderer: BadgeRenderer(), expression: .curious, size: 120,
        poses: { input in
            switch input {
            case .tap: (.wink, nil)
            case .caught: (.surprised, .happy)
            case .tease: (.tongueOut, .smirk)
            case .laugh: (.giggling, .loving)
            }
        },
        labels: .init(
            name: Text(verbatim: name), hint: Text("轻点、按住或拖动"),
            caught: Text("轻点两次"), tease: Text("轻点三次"), laugh: Text("挠痒痒"),
            expression: describe
        )
    )
}
```

### AppDesignComponents

由设计令牌组成的无业务 SwiftUI 组件：

- `PrimaryButton`
- `CardContainer`
- `LoadingStateView`
- `EmptyStateView`
- `SettingsRow`
- `MetricOverviewRow`
- `MilestoneProgress` 带移动图标的单段或多段进度轨迹
- `AppSegmentedPicker` 分段单选，支持文字或图标加文字
- `ArcWheelPicker` 可折叠弧形滚轮
- `ArcMenu` 在触发按钮旁展开的弧形操作菜单
- `.islandPresentation(isPresented:)` 从页面顶部展开自定义面板
- Coach Mark 聚光灯引导
- Action Prompt 统一确认框

依赖方向固定为：

```text
AppDesignComponents
        ├── AppDesignTokens
        └── AppCore
```

具体 App 可以只引入需要的 Product。

## 系统要求

- Swift 6.0+
- iOS 17+
- macOS 14+
- Xcode 16+

最低系统版本应该以所有接入 App 的共同需求为准。仅支持较新系统的能力应放入独立 Target，而不是直接提高整个 Package 的最低版本。

## iOS 组件 Demo

在 Xcode 中打开 [MarquisAppleKitDemo.xcodeproj](Demo/MarquisAppleKitDemo.xcodeproj)，选择 `MarquisAppleKitDemo` Scheme。真机运行时，在 Signing & Capabilities 中选择自己的 Team。

Demo 支持 iOS 17+，直接引用本仓库的 `AppDesignComponents` Product。Components 首页按类别展示组件预览卡片，点按卡片可体验完整示例。`Interactions` 分组自动演示 `SwapStack` 和 `ConfettiButton`，进入详情可交换语言或点按 Add 和 Reset 重播彩纸。Altitude 卡片会直接播放海拔读数和刻度尺的联动动效。

`Motion & Data` 分组展示 13 个示例：

1. 可选柱状图、分段进度条、区间强度仪表。
2. 方位与距离指示器、实时字幕、语音活动指示器。
3. 弧形轨迹进度、横向日程时间轴、多节点进度轨迹。
4. 滑动收件箱、计时与进度、连续记录热力格、进度清单。

### 按场景配置组件

- 紧凑卡片或工具区可设置 `CardContainer` 和 `PrimaryButton` 的 `expandsHorizontally: false`。`SettingsRow` 可用 `axis: .vertical` 将控件排到说明文字下方。
- 列表内可用 `LoadingStateView(progress:)` 显示确定进度，用 `NotificationPanel(maximumContentHeight:)` 限制列表高度，并通过 `ProgressChecklist(allowsEditing: false)` 展示只读清单。
- 对比多组数据时可给 `SelectableBarChart` 设定一致的 `maximumValue`，并以 `unselectedTint` 和 `minimumBarHeight` 自定义未选中柱体颜色与非零值最小显示高度。使用 `hasData` 区分未记录与真实零值，将选择初始化为 `nil` 以隐藏标签，设置 `barAnimation: .whenVisible` 在滚动出现时播放增长动画（独立图表使用 `.onAppear`）。`ActivityHeatmap` 支持 `leadingEmptyCells` 对齐首行日期、`cellStyle: .roundedRectangle` 展示日期格，以及自定义日期文字、颜色与无障碍描述。日程时间轴可调整 `hourWidth`、初始滚动位置和时间标签。
- `AppDatePicker` 可指定 `initialMonth` 或关闭滑动翻月。时间选择器可通过 `inputStyle` 选用表盘或系统控件，默认在 VoiceOver 或无障碍字号下使用系统控件。
- 狭窄容器可使用 `BodyMapConfiguration(layout: .vertical)`。分享预览图和导出图可一起隐藏品牌区，分享面板可独立隐藏保存按钮。

## 安装

在 Xcode 中选择：

```text
File → Add Package Dependencies
```

输入仓库地址：

```text
https://github.com/AlphaDog97/MarquisAppleKit
```

然后选择需要的 Product：

```swift
import AppCore
import AppDesignTokens
import AppDesignComponents
```

生产项目应依赖语义化版本标签，不建议长期依赖 `main` 或其他可变分支。

## 快速使用

### 注入 App 主题和字体作用域

每个 App 保留自己的品牌主题，并在场景根节点应用一次字体作用域：

```swift
import AppDesignTokens
import SwiftUI

private let myAppTheme = AppTheme(
    primary: .blue,
    onPrimary: .white,
    background: Color(uiColor: .systemBackground),
    surface: Color(uiColor: .secondarySystemBackground),
    textPrimary: .primary,
    textSecondary: .secondary,
    border: Color.primary.opacity(0.12),
    success: .green,
    warning: .orange,
    destructive: .red
)

@main
struct ExampleApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .appTheme(myAppTheme)
                .appTypographyScope()
        }
    }
}
```

`appTypographyScope()` 为尚未迁移的旧视图提供统一圆体基线。新代码仍应显式选择语义角色。

### 自定义组件图标

在应用根视图或单个页面设置 `appIconProvider`。闭包接收系统符号名称和建议边长（点），返回 SwiftUI `Image`。未设置时沿用系统符号，内层视图可以单独覆盖。主题切换不会清除图标配置，分享导出会沿用预览的配置。

```swift
import AppDesignComponents
import SwiftUI

struct CustomIconExample: View {
    var body: some View {
        SettingsRow(systemImage: "calendar", title: "Date")
            .appIconProvider { name, _ in
                Image(systemName: name == "calendar" ? "calendar.circle.fill" : name)
                    .renderingMode(.original)
            }
    }
}
```

位图请按建议边长预先等比缩放。全彩图片可使用 `.renderingMode(.original)` 保留原色。调用方直接传入的 `Image`（例如里程碑的移动图标）由调用方决定外观。

### 使用语义字体

```swift
VStack(alignment: .leading, spacing: AppSpacing.small) {
    Text("Weekly Progress")
        .appTextStyle(.eyebrow)

    Text("Keep moving forward")
        .appTextStyle(.heroTitle)

    Text("You completed 18 of 24 planned tasks.")
        .appTextStyle(.body)

    Text("75%")
        .appTextStyle(.metricLarge)
}
```

当某个 API 只接受 `Font` 时，使用字体别名：

```swift
Text("18 days")
    .font(AppTypography.metricCompact)
```

优先使用 `appTextStyle(_:)`，因为它会同时应用字体、字距和行距。

### 使用公共组件

```swift
import AppDesignComponents
import SwiftUI

struct ExampleView: View {
    var body: some View {
        VStack(spacing: AppSpacing.large) {
            CardContainer {
                MetricOverviewRow(
                    title: "Recovery",
                    value: "82%",
                    subtitle: "Up 6% from yesterday"
                )
            }

            PrimaryButton("Continue") {
                // Handle action in the App layer.
            }
        }
        .padding(AppSpacing.large)
    }
}
```

### 多节点进度轨迹

`MilestoneProgress` 用实线显示已完成的部分，虚线显示剩余部分。传入 `0...1` 的进度即可在两个端点间移动图标。可在 `start` 与 `end` 之间传入 `intermediate` 数组来增加等距节点。

```swift
MilestoneProgress(
    progress: 0.61,
    start: .init(Text("LHR"), subtitle: Text("London")),
    end: .init(Text("OPO"), subtitle: Text("Porto")),
    marker: Image(systemName: "airplane"),
    caption: Text("还剩 53 分钟"),
    tint: .blue
)
```

按时间推进时，传入至少两个时间严格递增的节点。调用方控制刷新频率，并通过 `spacing` 选择排列方式。

- `.equal` 是默认值。各段等长，图标在每段内按该段已经过的时间比例移动。
- `.proportional` 按实际时长分配轨迹长度。标签过近时会分开排列，用细线指向对应的时间点。

多段轨迹用实心圆显示已完成节点，用主题色空心圆和文字突出下一节点，其余节点显示为灰色空心圆。首个时间点之前会突出首个节点。图标为首尾圆环留出空间，完成时由终点对勾替代。

```swift
struct FlightProgress: View {
    let bagDropDeadline: Date
    let boarding: Date
    let arrival: Date

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let remaining = Duration.seconds(arrival.timeIntervalSince(context.date))
            MilestoneProgress(
                milestones: [
                    .init(Text("值机托运截止"), at: bagDropDeadline),
                    .init(Text("登机"), at: boarding),
                    .init(Text("到达"), at: arrival)
                ],
                currentTime: context.date,
                spacing: .proportional,
                marker: Image(systemName: context.date < boarding ? "suitcase.fill" : "airplane"),
                caption: Text("已到达")
            )
            .countdown(remaining) { Text("距到达还有 \($0)") }
        }
    }
}
```

`.countdown(_:color:label:)` 支持两种初始化方式。剩余时间向上取整到分钟，满一小时后以小时和分钟显示，单位随系统语言变化。到期后恢复 `caption`。业务侧可用 `.countdown(remaining, color: remaining <= .seconds(300) ? .red : .secondary)` 设置提醒色。

`marker` 可传入 SF Symbol 或资源图片。跨时区行程可为各节点传入 `timeLabel` 显示当地时间。普通更新时图标平滑移动，倒计时数字滚动。用滑块或手势控制时，将状态写入放在 `withTransaction(\.isContinuous, true) { currentTime = newTime }` 中即可实时跟随。

在灵动岛或锁屏实时活动中使用 `liveActivityMilestones`。系统根据首尾日期推进原生进度线，各节点按实际时长排列。图标位置、下一节点和完成标记在视图每次重新渲染时按 `snapshotTime` 校准，默认取当前时间。需要持续更新的文字时，直接传入系统计时 `Text`。

```swift
MilestoneProgress(
    liveActivityMilestones: [
        .init(Text("出发"), at: departure),
        .init(Text("预计抵达"), at: arrival)
    ],
    marker: Image(systemName: "train.side.front.car"),
    caption: Text(timerInterval: departure...arrival, countsDown: true),
    tint: .blue
)
```

打开 iOS Demo 的 **Motion & Data → Milestone Progress**，在 **Equal spacing** 和 **By duration** 之间切换，对比同一时刻的两种布局。拖动时间滑块预览各阶段，点按加减按钮逐分钟查看倒计时变化。

### 分段选择器

`AppSegmentedPicker` 直接读写页面提供的绑定。每项的值须唯一。重复点按选中项不会写入绑定，外部修改选中值也不会触发触觉反馈。

```swift
import AppDesignComponents
import SwiftUI

struct LibraryFilter: View {
    @State private var favoritesOnly = false

    var body: some View {
        AppSegmentedPicker("Filter", selection: $favoritesOnly, options: [
            .init(false, "All", systemImage: "square.grid.2x2"),
            .init(true, "Favorites", systemImage: "star")
        ])
    }
}
```

省略 `systemImage` 可只显示文字。组件默认横向等宽排列，空间不足或使用无障碍字号时改为纵向。选项支持独立的 `accessibilityIdentifier`。可用 `tint`、`unselectedColor`、`selectionBackground`、`minimumHeight` 和 `cornerRadius` 定制外观，通过 `feedbackEnabled` 绑定应用的触觉反馈偏好。

### 内容换位与完成反馈

`SwapStack` 支持两段自定义内容。切换顺序时，第一段始终保留高亮和自身状态。
`ConfettiButton` 在 `isCompleted` 从 false 变为 true 时播放一次彩纸并禁用按钮。
异步操作应在成功后更新状态。父视图裁剪会限制彩纸范围。两个组件都响应系统的“减弱动态效果”。

```swift
import AppDesignComponents
import SwiftUI

struct InteractionExample: View {
    @State private var swapped = false
    @State private var added = false

    var body: some View {
        VStack {
            SwapStack(isSwapped: $swapped, swapLabel: Text("交换语言")) {
                Text("Where is the station?")
            } second: {
                Text("¿Dónde está la estación?")
            }
            ConfettiButton(Text("添加"), completedTitle: Text("已添加"), isCompleted: added) {
                added = true
            }
        }
        .tint(.orange)
    }
}
```

### 灵动岛面板

在占满页面的根视图上添加 `.islandPresentation(isPresented:)`。面板可以放任意 SwiftUI 内容，直接修改绑定即可展开或收起。点按遮罩或使用 VoiceOver 退出手势也会关闭面板。

默认背景模糊半径为 6 pt，黑色遮罩不透明度为 0.24，面板无阴影。以下示例展示如何单独调整这三项，省略的参数保留默认值。

```swift
struct DownloadView: View {
    @State private var showsDetails = false

    var body: some View {
        Button("查看下载详情") { showsDetails = true }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .islandPresentation(
                isPresented: $showsDetails,
                backgroundBlurRadius: 9,
                backdropOpacity: 0.18,
                panelShadow: .drop(color: .black.opacity(0.10), radius: 10, y: 4)
            ) {
                Label("地图已下载", systemImage: "checkmark.circle")
                    .padding(.top)
                Button("完成") { showsDetails = false }
                    .padding(.bottom)
            }
    }
}
```

`backgroundBlurRadius` 为非负值，设为 0 或开启系统“减弱动态效果”都会关闭背景模糊。`backdropOpacity` 取值为 `0...1`，设为 0 时仍可点按面板外部关闭。`panelShadow` 使用 SwiftUI 的 `ShadowStyle`，设为 `nil` 可关闭阴影。

修饰器根据顶部安全区计算动画起点。请将它放在滚动内容外层，保留页面的顶部安全区。面板收起后仍参与布局测量，依赖可见性的任务应跟随绑定值启动和停止。

## Coach Mark 聚光灯引导

Coach Mark 源自 GoalMaster `vibe` 分支的页面级引导体系。公共包只负责目标注册、聚光灯、引导卡片和步骤推进；是否展示、版本号、完成状态和持久化由具体 App 决定。

### 定义流程

```swift
import AppDesignComponents
import SwiftUI

private enum HomeCoachTarget {
    static let create: CoachMarkTargetID = "home.create"
    static let filter: CoachMarkTargetID = "home.filter"
}

private let homeCoachFlow = CoachMarkFlow(
    id: "home.v1",
    steps: [
        CoachMarkStep(
            id: "create",
            targetID: HomeCoachTarget.create,
            title: "Create something",
            message: "Use this button to create your first item.",
            iconSystemName: "plus.circle.fill",
            preferredPlacement: .bottom
        ),
        CoachMarkStep(
            id: "filter",
            targetID: HomeCoachTarget.filter,
            title: "Narrow the list",
            message: "Filters help you focus on the items that matter now.",
            iconSystemName: "line.3.horizontal.decrease.circle",
            preferredPlacement: .top
        )
    ]
)
```

### 注册目标并展示

```swift
struct HomeView: View {
    @State private var coachMarkIndex: Int? = 0

    var body: some View {
        VStack {
            Button("Create") { }
                .coachMarkTarget(HomeCoachTarget.create)

            Button("Filter") { }
                .coachMarkTarget(HomeCoachTarget.filter)
        }
        .coachMarkFlow(
            homeCoachFlow,
            currentStepIndex: $coachMarkIndex,
            onSkip: {
                markHomeCoachFlowCompleted()
            },
            onCompletion: {
                markHomeCoachFlowCompleted()
            }
        )
    }

    private func markHomeCoachFlowCompleted() {
        // Persist completion in the App layer.
    }
}
```

注意事项：

- `currentStepIndex == nil` 时不会展示引导。
- `CoachMarkTargetID` 应使用稳定字符串，避免跟随页面文案变化。
- 默认按钮文案为 `Skip`、`Next` 和 `Got it`，可通过 `CoachMarkLabels` 注入 App 自己的本地化 Key。
- 当前步骤目标未注册时不会绘制 Overlay；这通常说明页面状态与流程配置不匹配。
- 公共包不使用 `UserDefaults`、SwiftData 或 iCloud 保存完成状态。

## Action Prompt 统一确认框

Action Prompt 用于替代分散的自定义确认弹层，并保持跨 App 一致的视觉、Dynamic Type、VoiceOver 焦点、Reduce Motion 和 Haptic 行为。

支持的样式：

```text
destructive
warning
info
completion
replacement
```

每个 Prompt 必须包含 1–3 个操作，并且最多只能有一个 `.cancel` 操作。

```swift
struct AccountView: View {
    @State private var prompt: ActionPromptState?

    var body: some View {
        Button("Delete account") {
            prompt = ActionPromptState(
                style: .destructive,
                title: "Delete account?",
                message: "This action cannot be undone.",
                detail: "Your synced data will also be removed.",
                actions: [
                    ActionPromptAction("Cancel", role: .cancel),
                    ActionPromptAction(
                        "Delete",
                        role: .destructive
                    ) {
                        deleteAccount()
                    }
                ]
            )
        }
        .actionPrompt($prompt)
    }

    private func deleteAccount() {
        // Perform the business operation in the App layer.
    }
}
```

`ActionPromptState` 支持：

- 默认或自定义 SF Symbol
- 基于 `AppTheme` 的默认状态颜色
- 单独传入 `accent`
- 主操作、次操作、破坏性操作和取消操作
- 可选背景点击关闭
- iPhone/iPad 底部展示，macOS 与 Mac Catalyst 居中展示

Prompt 的业务副作用只存在于 `ActionPromptAction` 闭包中，公共组件不访问业务模型。

### 格式化数据

```swift
import AppCore

let percentage = AppNumberFormatter.percentage(0.824)
let date = AppDateFormatter.string(from: .now)
```

## 语义字体体系

这套字体体系源自 GoalMaster 的语义字体实践，并被改造成不包含具体 App 命名的公共 API。

### 设计原则

- 所有普通文本均基于系统 Text Style，自动参与 Dynamic Type。
- 高强调标题、控件、徽章和指标使用 SF Rounded。
- 正文与辅助说明使用默认 SF Pro 设计，保证长文本可读性。
- 数值指标使用 monospaced digits，实时变化时不会造成布局跳动。
- 字体负责表达信息层级，颜色继续由 `AppTheme` 表达品牌和状态。
- 除 SF Symbol 几何尺寸外，业务文本不使用固定字号。

### App 角色

| Role | 用途 |
| --- | --- |
| `display` | Onboarding 宣言或少量活动型大标题 |
| `pageTitle` | 页面主标题 |
| `navigationTitle` | 内联工具栏标题 |
| `heroTitle` | Hero 卡片中的主信息 |
| `eyebrow` | 标题上方的模块或分类短标签 |
| `sectionTitle` | 页面内主要分区标题 |
| `cardTitle` | 卡片、目标、任务和事件名称 |
| `body` | 正文、编辑器内容和主要说明 |
| `supporting` | 副标题与补充解释 |
| `metadata` | 日期、单位和进度上下文 |
| `caption` | 三级说明和高密度辅助信息 |
| `control` | 按钮、分段控件和紧凑操作 |
| `badge` | 状态 Chip 与紧凑标签 |
| `metricLarge` | Dashboard 主指标 |
| `metric` | 卡片级指标 |
| `metricCompact` | 倒计时和高密度数字 |

### Widget 与 Live Activity 角色

WidgetKit 和 ActivityKit 使用更紧凑的 `AppWidgetTypographyRole`：

| Role | 用途 |
| --- | --- |
| `eyebrow` | 模块和状态短标签 |
| `title` | Widget 或 Live Activity 标题 |
| `body` | 主要紧凑文本 |
| `supporting` | 副标题、任务名和日期 |
| `caption` | 三级高密度信息 |
| `control` | 交互式 Widget 控件标签 |
| `metricLarge` | 锁屏主数值 |
| `metric` | Widget 或展开灵动岛数值 |
| `metricCompact` | Timer、计数和紧凑灵动岛数值 |

使用方式：

```swift
struct ExampleWidgetContent: View {
    var body: some View {
        VStack(alignment: .leading) {
            Text("TODAY")
                .appWidgetTextStyle(.eyebrow)

            Text("7 tasks")
                .appWidgetTextStyle(.metric)
        }
        .appWidgetTypographyScope()
    }
}
```

`appWidgetTypographyScope()` 应应用在每个 Widget 或 Live Activity 内容根节点。显式角色仍负责具体层级和数值样式。

### 迁移建议

把直接写在 Feature 中的字体：

```swift
Text(title)
    .font(.system(.headline, design: .rounded, weight: .semibold))
```

替换为：

```swift
Text(title)
    .appTextStyle(.cardTitle)
```

迁移不需要一次完成。先在根节点添加字体作用域，再在新代码或被修改的旧代码中逐步使用语义角色。

## 自定义字体策略

当前语义体系只使用系统字体，不引入字体文件、许可证风险或额外包体积。

需要共享自定义字体时：

1. 先确认字体许可证允许在多个 App 中分发。
2. 把字体放到独立资源 Target，例如 `AppFontResources`。
3. 通过 `Bundle.module` 注册字体。
4. 使用字体的 PostScript Name，而不是假设文件名就是字体名。
5. 不要让不需要字体资源的 App 被迫下载该 Target。
6. 自定义字体仍应映射到现有语义角色，而不是在 Feature 中直接指定字号。

## ArcWheelPicker

在 Demo 的 Interactions 分组打开 Arc Wheel Picker，可切换 2、3、4、5 或 12 个选项。点按当前行展开，拖动后松手吸附，点按可见行选中并收起。建议提供 320 点宽度。

2 到 5 个选项会全部显示，上下各留四分之一行。超过 5 个选项时，滚轮最多显示 5 行。指针和高亮会在首尾移动，主刻度与选项对齐，相邻选项之间有两根短刻度。

```swift
// options 为 Identifiable 数组，selectedID 绑定到其中一个元素的 ID。
ArcWheelPicker(options, selection: $selectedID, initiallyExpanded: true) { option in
    Label(option.title, systemImage: option.symbol)
}
```

默认收起。空数组隐藏控件，找不到选中 ID 时临时显示首项。

需要由外部按钮控制展开或协调多个滚轮时，使用 `isExpanded` 绑定。点按选项后，滚轮会在吸附完成时将绑定设为 `false`。拖动松手只更新选中值，滚轮保持展开。

```swift
ArcWheelPicker(options, selection: $selectedID, isExpanded: $isExpanded) { option in
    Text(option.title)
}
```

## ArcMenu

适合选择后直接执行的少量操作。默认列表按内容高度展开，靠近屏幕底部时可向上打开。点按外围或使用 VoiceOver 退出手势只会关闭菜单。列表中只有点按选项才调用 `onSelect`，单个选项也需要点按。

```swift
// actions 为 Identifiable 数组。把容器放在列表或滚动视图外层。
ScrollView {
    ArcMenu(actions, onSelect: perform) { open in
        Button("Start", action: open)
    } row: { action in
        Label(action.title, systemImage: action.symbol)
    }
}
.arcMenuContainer()
```

默认以触发视图定位。在整张卡片可点的场景中，给卡片内的按钮外观加上 `.arcMenuAnchor()`，菜单就会贴近该位置。选项为空时禁用触发视图。可在 Demo 的 Interactions 分组打开 Arc Menu，切换选项数量体验。

给 `ArcMenu` 传入 `style: .fan`，可将带短标题和图标的 `Label` 排成扇形。按钮按数组顺序从左到右排列，优先向上展开。展开后可以点选，也可以从触发区域或任一选项滑到目标上松手，滑出选项再松手会取消。使用辅助功能字号或空间不足时自动使用列表。

需要在原按钮的位置展示两个或三个操作时，用 `style: .inline`。在卡片中把 `.arcMenuAnchor()` 放到按钮外观上，左右各预留 8 pt，上下各预留 6 pt。每项至少 44 pt 宽，组件按实际图标和文字大小检查每一格。操作条等分排列，不预选。点按选项或滑动后松手可执行操作。点按外围、滑出松手或使用辅助功能退出手势都会收起菜单。启用减少动态效果时只做淡入淡出。

两种样式都优先原位展示两项或三项。两项空间不足时使用列表，三项空间不足时先按扇形的字体和间距检查能否放下，再决定使用扇形或列表。四项及以上用 `style: .adaptive` 可在空间足够时展开为扇形。辅助功能字号始终使用列表。仅一项时仍需用户点选，需要直接执行的场景由调用方自行处理。

## 抽取规则

代码进入本仓库前应满足以下条件：

1. 至少有两个 App 正在使用，或者已明确将在近期共同使用。
2. API 不包含单个 App 的业务术语。
3. 行为可以独立测试。
4. 公共层不依赖任何具体 App。
5. 抽取后比复制少量代码更容易维护。

以下内容通常不应进入公共包：

- SwiftData 或后端业务实体
- HealthKit 业务算法
- 视频分析、运动识别等 App 专属能力
- 只在单个 App 中出现的页面和业务组件
- 为兼容某一个页面而不断增加布尔参数的“万能组件”

## 版本管理

遵循语义化版本：

- `PATCH`：修复实现，不修改公开 API
- `MINOR`：新增向后兼容能力
- `MAJOR`：删除或修改已有公开 API

建议演进路径：

```text
0.1.0  首个可接入版本
0.x.y  快速验证 API
1.0.0  公共 API 稳定后发布
```

每个 App 应提交自己的 `Package.resolved`，确保 CI 与本地解析到一致依赖版本。

## 本地开发

```bash
swift test
```

由于 Package 包含 SwiftUI Target，完整构建和测试应在 macOS/Xcode 环境中运行。仓库的 GitHub Actions 会在 macOS runner 上执行同一命令。

开发远程 Package 时，可以在 Xcode 中使用本地 Package 替换远程依赖，完成验证后再发布版本标签。

## 贡献流程

请阅读 [CONTRIBUTING.md](CONTRIBUTING.md)。所有变更应通过分支和 Pull Request 提交，并说明：

- 为什么该能力属于公共层
- 哪些 App 会使用它
- 是否修改公开 API
- 如何验证行为
