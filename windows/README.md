# 喝水提醒 Windows 版（Preview）

这是现有 macOS「喝水提醒」的独立 Windows 实现。它保留起身、护眼和饮水三类提醒，但使用 Windows 原生桌面能力重新开发，不是网页封装。

## v7 提醒卡精修范围

- 护眼、起身和饮水提醒卡高度从 238 缩短到 204 个逻辑像素，在 150% 缩放下减少约 51 个屏幕像素，降低底部空白。
- 卡片内部渐变改为完全不透明，继续保留透明圆角窗口，但不会再让桌面或后方窗口文字透进内容区。
- 倒计时进度条增加标准轨道标记，彩色进度会随倒计时正确缩短；轨道加高到 5 个逻辑像素并提高对比度。

## v6 Windows 11 与高 DPI 修复范围

> v6.1 构建修正：高 DPI 模式只通过项目中的 `ApplicationHighDpiMode` 配置，不再在应用清单中重复声明，避免 .NET 10 的 `WF0003` 构建错误。

- 继续使用同一份 x64 程序兼容 Windows 10 和 Windows 11，不拆分两个版本。
- EXE 已嵌入 16–256 px 的多尺寸水瓶图标，文件资源管理器、窗口和任务栏可以使用同一品牌图标。
- 水杯名称从画布底部绘制改为独立文字控件，避免 125%、150% 等缩放比例下被裁切。
- 设置输入框改为固定安全高度和垂直居中，数值、时间和输入光标不再被上下边缘挤压。
- 应用声明 Per-Monitor V2 DPI 感知；设置页和历史页的默认白色滚动条改为深色细滚动条。
- Windows 11 Build 22000 及以上通过系统 DWM 请求原生圆角；Windows 10 会自动跳过该调用并保持正常窗口。

Windows 在窗口最大化、贴靠或部分远程/虚拟化环境中可能按系统策略暂时取消圆角，这是系统行为，不需要单独构建版本。

## 当前范围

- Windows 系统托盘常驻与饮水进度图标
- `+50`、`+100`、`+250`、`+500`、`+850`、`+1000 ml` 快捷记录与撤销
- 最近 7 天饮水、护眼和起身完成情况
- 两段工作时间与午休跳过逻辑
- 护眼倒计时、起身操作卡与活动倒计时
- 饮水和久坐稍后提醒
- 系统提示音、任务栏图标和登录启动设置
- 本机离线 JSON 存储，无账号、数据库或网络请求
- 护眼、起身、饮水三种即时测试入口

## 运行环境

- 已验证：Windows 10 与 Windows 11 x64
- 可构建：Windows ARM64
- 开发构建：Microsoft .NET 10 SDK
- 最终自包含版不要求测试电脑另装 .NET Runtime

## 直接下载

普通用户不需要安装 SDK 或自行编译。请在 GitHub Releases 下载 `WaterReminder-Windows-x64-preview.7.zip`，解压后运行 `WaterReminder.exe`。

当前 Preview 尚未使用商业代码签名证书，Windows SmartScreen 可能提示“Windows 已保护你的电脑”。请只使用本项目 GitHub Releases 提供的压缩包，并可通过同页的 `.sha256` 文件核对完整性。

## 构建

第一次测试时，先双击 `CHECK-WINDOWS.cmd`，将完整黑色窗口截图发给开发者。它只读取 Windows 版本、系统架构和已安装的 .NET SDK，不会安装或修改任何内容。

确认系统兼容后，直接双击 `build-win-x64.cmd`。它只负责构建，不会自动安装任何软件。构建成功后会自动打开输出文件夹，再双击 `WaterReminder.exe` 运行。

在 PowerShell 中进入本目录后运行：

```powershell
.\build.ps1
```

默认生成 x64 自包含单文件：

```text
artifacts\win-x64\WaterReminder.exe
```

ARM64：

```powershell
.\build.ps1 -Runtime win-arm64
```

完整验证：

```powershell
.\verify.ps1
```

脚本不会自动安装 SDK，也不会修改源码。若缺少 .NET 10 SDK，会显示 `BUILD STOPPED`、明确说明未生成 `WaterReminder.exe`，然后停止。

发布目录会同时生成 `LICENSE.txt`；对外传递测试版时，请把它与 `WaterReminder.exe` 放在一起。

## 本地数据

正式运行数据保存在：

```text
%LOCALAPPDATA%\Tallie\WaterReminder\data.json
```

同时保留最近一次成功写入前的 `data.json.previous`，便于异常时恢复。记录只保留最近 7 个日历日。

登录启动记录的是当前 `WaterReminder.exe` 的完整路径。开启后请不要再移动该文件；如果需要换位置，先关闭登录启动，移动后再重新开启。

## 关闭与退出

- 点击主窗口关闭按钮只会隐藏窗口，提醒仍在后台运行。
- 左键单击系统托盘水瓶图标可重新打开。
- 只有托盘菜单或设置页中的“退出喝水提醒”才会停止提醒。

## 当前发布边界

这是首个 Windows Preview 下载版。源码已在 Windows 10 与 Windows 11 x64 上完成实际构建、功能与界面检查；GitHub Actions 会在 Windows 环境重新执行构建、核心规则测试、无联网调用检查，并生成自包含 ZIP 和 SHA-256 校验文件。

首轮暂不制作安装器或商业代码签名，因此仍属于预览版。不同系统缩放、多显示器和登录启动等行为如有异常，请按测试清单提供完整环境信息。
