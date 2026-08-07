import { appMeta } from "./app";
import type { FaqItem } from "./types";

export const faqItems = [
  {
    question: "为什么第一次启动时 macOS 提示无法验证？",
    answer:
      "当前公开版使用本地 ad-hoc 签名，没有 Apple Developer ID 签名和 Apple 公证。请只对从本项目 GitHub Releases 下载的版本，在系统设置的“隐私与安全性”中选择“仍要打开”。"
  },
  {
    question: "可以关闭程序坞图标吗？",
    answer:
      "可以。v1.3.0 默认显示程序坞图标，方便重新打开和退出 App；在设置中关闭“在程序坞中显示图标”后，菜单栏水杯仍会保留。"
  },
  {
    question: "升级 macOS 后菜单栏图标消失怎么办？",
    answer:
      "先从程序坞打开 App，再进入“系统设置 → 菜单栏”，确认“喝水提醒”已允许显示，然后退出并重新启动 App。建议确认恢复前先保留程序坞图标。"
  },
  {
    question: "提醒会不会打断我正在输入的内容？",
    answer:
      "护眼和起身提示设计为不抢输入焦点。每小时的起身提醒会和饮水进度检查合并，避免同一分钟连续出现多条提醒。"
  },
  {
    question: "数据会上传到服务器吗？",
    answer: `不会。App 没有网络功能，不需要账号；饮水与休息记录只保存在当前 Mac，并仅保留最近 ${appMeta.localStorageDays} 个日历日。`
  },
  {
    question: "支持 Intel 芯片的 Mac 吗？",
    answer: `当前公开版只提供 ${appMeta.architectureLabel}（${appMeta.architecture}）版本，不支持 Intel Mac。最低系统要求是 macOS ${appMeta.minMacOS}。`
  },
  {
    question: "退出窗口后提醒还会继续吗？",
    answer:
      "关闭主面板不会退出 App，提醒仍会继续。可以从菜单栏右键菜单、程序坞菜单或设置页选择退出，彻底停止提醒。"
  }
] as const satisfies readonly FaqItem[];
