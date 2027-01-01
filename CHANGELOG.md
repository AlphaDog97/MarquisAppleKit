# Changelog

所有重要变更都会记录在此文件中。

格式参考 Keep a Changelog，并遵循语义化版本。

## [Unreleased]

- `SelectableBarChart` 支持缺失数据留空、选择有效性校验与无障碍跳过空位，并提供首次可见时柱体增长及数据变化动画。保持现有调用的动画默认行为。

### Added

- 新增独立的 `AppCompanion` 表情系统。SwiftUI 与 Core Graphics 共用 36 种透明表情、3 档动效强度和交互反馈。使用方可通过 `CompanionRenderer` 接入自己的绘制逻辑，通过 `poses` 指定交互表情。

- `AppSharePreviewSheet` 新增可选的 `.onFeedback` 回调，应用可以自定义保存成功、照片权限被拒、保存失败和图片生成失败的提示。未设置回调时继续显示原有弹窗。

- `MilestoneProgress` 新增 `liveActivityMilestones` 初始化方式。系统按首尾日期推进进度线，图标与节点高亮随实时活动内容更新。普通进度和手动传入时间的用法保持不变。

- 新增 `.appIconProvider(_:)`，可按视图层级为组件内置图标提供自定义图片。分享导出沿用预览的图标配置，未配置时继续使用系统符号。

- 新增 `.islandPresentation(isPresented:)` 修饰器，支持自定义 SwiftUI 面板、背景模糊半径、遮罩不透明度和面板阴影。通知面板 Demo 沿用默认外观，保留点按遮罩关闭和减弱动态效果支持。

- 新增 `MilestoneProgress`，支持自定义移动图标、高亮下一节点、完成标记和可配置颜色的滚动倒计时。iOS Demo 可调整行程时间，对比等距与按实际时长排列的多段轨迹。

- `ArcMenu` 新增 `.inline` 和 `.adaptive` 样式，支持两项或三项原位展开、滑动高亮和滑出取消。三项在原位放不下时依次尝试扇形和列表。

- `ArcMenu` 支持可选的 `.fan` 样式，可点按或滑动到圆形选项后松手执行。默认保留列表样式。

- `ArcWheelPicker` 新增 `isExpanded` 绑定，允许父视图协调多个滚轮的展开和收起，保留原有的 `initiallyExpanded` 用法。

- 新增 `ArcMenu`，支持按内容展开、从卡片内指定位置弹出、点按选项执行与点按外围取消。iOS Demo 可切换选项数量。

- 新增 `ArcWheelPicker`，支持弧形滚动、惯性吸附、点选收起及自定义行内容。

- 新增 `SwapStack` 和 `ConfettiButton`，在 iOS Demo 中提供动态缩略图和交互示例。

- 初始化 `AppCore`、`AppDesignTokens` 和 `AppDesignComponents`。
- 增加基础单元测试与接入文档。
- 增加 App、Widget 和 Live Activity 的 Dynamic Type 语义字体角色。
- 增加字体 View Modifier、根作用域和等宽数字指标支持。
- 增加可复用的 Coach Mark 聚光灯引导流程、目标注册和引导卡片。
- 增加统一 Action Prompt 确认框，支持信息、警告、完成、替换和破坏性操作。
- 增加包含 App 图标、App 名称、自定义内容、系统分享与保存到照片操作的 `AppSharePreviewSheet`。
- 增加 `AppDesignComponentsTests`，覆盖 Coach Mark、Action Prompt 与 Share Preview 公共模型。
- 增加业务无关的 `AppDatePicker`，支持单日/范围选择、日期约束、排除日期、首日配置和可注入日期装饰。
- 增加 `AppClockTimePickerField`、`AppDateTimeClockPickerField` 与 `AppCompactClockTimePickerButton`，提供 24 小时双环表盘和日期时间组合选择。
- 增加公开 `BodyMapMorphology` 几何能力，支持肩、胸、腰、臀、上臂、前臂、大腿和小腿的受控区域 envelope scale。
- 增加 BodyMap Morphology 的 Metal 实时渲染、static export、placeholder 与 hit testing 一致性支持。

### Changed

- `ArcWheelPicker` 的展开高度和刻度随选项数量调整，最多显示 5 行。选中首项或末项时仍会填满可见区域。

- 公共 SwiftUI 组件改用语义字体角色。
- GoalMaster 的引导和确认框视觉实现已移除业务命名，并改用 `AppTheme` 与 `HapticFeedback`。
- `BodyMapAppearance` 重新公开 `inactiveColor`，允许业务侧覆盖人体基础轮廓颜色；`baseOpacity`、背景色和 glow 开关继续由 `BodyMap` 内部控制。
- BodyMap Morphology 默认保持 `.neutral`，未显式传入形态参数时继续使用现有视觉、颜色、Glow、Selection、Reveal、资源和交互行为。
- 四肢 Morphology 围绕各自局部肢体中心调整粗细，避免改变手臂位置或双腿站距；躯干继续围绕人体中线平滑变形。
- Morphology 更新不会参与既有颜色 transition，确保实时点击区域始终与当前几何状态一致。

### Fixed

- Coach Mark Overlay 会在延伸到全屏前保留真实安全区，避免说明卡进入状态栏或灵动岛区域。
- `BodyMap` 人体轮廓底色在浅色和深色模式下默认统一使用 `Color.black.opacity(0.6)`，组件容器背景保持透明。

## [0.8.2]

### Added

- `ActivityHeatmap` 增加日期格样式、首行留白、可注入日期文字、格子颜色与无障碍数值，默认圆形热力格行为不变。
- `SelectableBarChart` 增加未选中柱体颜色与非零值最小显示高度，默认视觉和选择行为不变。

## [0.8.1]

### Added

- `IntensityZoneGauge` 新增直接传入已计算区间与区间数量的初始化方式，显示值四舍五入时仍保留业务侧实际区间；原有整数阈值接口兼容不变。
