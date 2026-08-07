# 喝水提醒 Windows v0.1.0-preview.7

首个可下载的 Windows 预览版，已在 Windows 10 与 Windows 11 x64 上完成实际运行和界面检查。

## 本版内容

- 提供饮水、护眼和起身三类提醒。
- 提供今日饮水记录、最近 7 天统计和完整设置页。
- 支持系统托盘、登录启动、提醒音和本机离线存储。
- 修复 Windows 11 高 DPI 下的文字裁切、输入框数值挤压、程序图标和窗口圆角问题。
- 精修护眼、起身、活动和饮水提醒卡，缩短高度、增强对比度并修正倒计时进度。

## 下载与运行

1. 下载 `WaterReminder-Windows-x64-preview.7.zip`。
2. 解压到一个固定文件夹。
3. 双击 `WaterReminder.exe` 运行。

该包是 x64 自包含单文件，不需要另行安装 .NET Runtime。开启“登录 Windows 后自动启动”后，请勿移动 EXE；如需换位置，先在设置中关闭自动启动。

## 安全提示

此预览版尚未购买 Windows 代码签名证书，SmartScreen 可能显示“Windows 已保护你的电脑”。请只从本 GitHub Release 下载；如确认来源无误，可选择“更多信息 → 仍要运行”。压缩包对应的 SHA-256 校验文件与下载包一同提供。

应用没有账号、远程数据库或联网请求。设置和最近 7 天记录保存在当前电脑的 `%LOCALAPPDATA%\Tallie\WaterReminder\`。
