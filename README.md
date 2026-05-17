# BrickCounter 搬砖计

> 一个住在 macOS 菜单栏里的"摸鱼搬砖可视化工具"——实时追踪你的搬砖收入、摸鱼收入和资本家利润。

A macOS menu bar app that visualizes your work earnings in real-time — tracking brick-laying (working), fish-catching (slacking), and how much your boss profits from your overtime.

---

## Features / 功能

- **实时秒薪计算** — 输入月薪和工时，自动换算每秒收入并实时累计
- **智能状态检测** — 通过键鼠活动和屏幕状态自动判断搬砖/摸鱼/离开
- **等级系统** — 搬砖7档（泥砖→王者砖）+ 摸鱼6档（沙丁鱼→鲸鱼）
- **加班警告** — 超出标准工时后切换为红色警告，显示资本家"白赚"了多少
- **毒舌文案** — 随机生成讽刺打工人现状的段子
- **攒钱目标** — 设定想买的东西，实时显示"还差多少天"
- **周/月统计** — 历史数据持久化，查看搬砖/摸鱼/加班趋势
- **毛玻璃 UI** — 原生 macOS 风格，搬砖白/摸鱼蓝/加班红三种主题自动切换

---

## Screenshots / 截图

> TODO: 添加截图

---

## Requirements / 系统要求

- macOS 14.0 (Sonoma) +
- Swift 5.9+

---

## Installation / 安装

### From Source / 从源码构建

```bash
git clone https://github.com/YOUR_USERNAME/BrickCounter.git
cd BrickCounter
swift build -c release
```

构建产物位于 `.build/release/BrickCounter`，双击运行即可。

### First Launch / 首次启动

首次启动会弹出设置界面，输入：
- 月薪（税后）
- 每月工作天数
- 每天标准工时

设置完成后 app 常驻菜单栏，点击图标展开面板。

---

## Usage / 使用

| 菜单栏图标 | 含义 |
|:---:|---|
| 🧱 | 搬砖中 |
| 🐟🐠🐡🐬🦈🐋 | 摸鱼中（等级越高鱼越大） |
| 🚨 | 免费加班中 |
| 💤 | 已离开 |
| ✅ | 今日收工 |

**状态自动切换逻辑：**
- 有键鼠活动 + 屏幕亮 → 搬砖
- 无键鼠活动（超过阈值）+ 屏幕亮 → 摸鱼
- 屏幕锁定/休眠 → 已离开
- 超过标准工时 → 免费加班

---

## Architecture / 项目结构

```
BrickCounter/
├── AppDelegate.swift          # 菜单栏 + Popover 管理
├── BrickCounterApp.swift      # App 入口
├── Models/
│   ├── UserConfig.swift       # 用户薪资配置
│   ├── DailyRecord.swift      # 日统计数据模型
│   └── Achievement.swift      # 成就系统
├── Services/
│   ├── WorkSessionManager.swift    # 核心状态机 + 计时
│   ├── SalaryCalculator.swift      # 薪资计算器
│   ├── InputActivityDetector.swift # 键鼠活动检测
│   ├── ScreenActivityDetector.swift# 屏幕状态检测
│   ├── DailyRecordStore.swift      # 历史数据持久化
│   └── CopyWriter.swift           # 毒舌文案生成
├── Views/
│   ├── PopoverMainView.swift  # 主面板 UI
│   ├── MenuBarView.swift      # 菜单栏格式化
│   └── OnboardingView.swift   # 首次设置引导
└── Utilities/
    └── TimeFormatter.swift    # 时间/金额格式化
```

---

## Permissions / 权限说明

App 需要 **辅助功能权限（Accessibility）** 来检测键盘鼠标活动。首次启动时系统会弹出授权提示。

> 所有数据存储在本地 `~/Library/Application Support/BrickCounter/`，不联网、不上传。

---

## Contributing / 贡献

欢迎 PR！如果你有好的毒舌文案或者功能建议，直接提 Issue 即可。

---

## License / 开源协议

[MIT](LICENSE)

---

## Acknowledgments / 致谢

- 灵感来源：每一个在格子间搬砖的打工人
- Built with SwiftUI + Swift Package Manager
