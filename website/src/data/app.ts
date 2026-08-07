import type { AppMeta, NavItem } from "./types";

const repositoryUrl = "https://github.com/tallietian/mac-water-reminder";

export const appMeta = {
  name: "喝水提醒",
  fullName: "macOS 喝水、护眼与起身提醒",
  description:
    "一款面向久坐办公者的轻量 macOS 菜单栏工具，提醒你定时起身走动、让眼睛离开屏幕并规律补水。",
  version: "1.3.0",
  build: "4",
  minMacOS: "13.0",
  architecture: "arm64",
  architectureLabel: "Apple 芯片",
  packageSizeLabel: "约 1.5 MB",
  language: "zh-CN",
  repositoryUrl,
  releaseUrl: `${repositoryUrl}/releases/latest`,
  issuesUrl: `${repositoryUrl}/issues`,
  licenseUrl: `${repositoryUrl}/blob/main/LICENSE`,
  license: "MIT",
  localStorageDays: 7,
  isNetworked: false,
  notarization: "未公证",
  signing: "ad-hoc",
  reminders: {
    workMorning: "08:30–12:00",
    workAfternoon: "13:30–18:00",
    eyeIntervalMinutes: 20,
    eyeRestSeconds: 50,
    movementIntervalMinutes: 60,
    movementDurationMinutes: 5,
    movementSnoozeMinutes: 10,
    dailyWaterGoalMl: 2000,
    waterQuickAddsMl: [50, 100, 250, 500, 850, 1000]
  }
} as const satisfies AppMeta;

export const windowsMeta = {
  version: "0.1.0-preview.7",
  versionLabel: "Preview 7",
  tag: "windows-v0.1.0-preview.7",
  architecture: "x64",
  testedSystems: "Windows 10 / 11",
  assetName: "WaterReminder-Windows-x64-preview.7.zip",
  releaseUrl: `${repositoryUrl}/releases/tag/windows-v0.1.0-preview.7`,
  downloadUrl: `${repositoryUrl}/releases/download/windows-v0.1.0-preview.7/WaterReminder-Windows-x64-preview.7.zip`,
  checksumUrl: `${repositoryUrl}/releases/download/windows-v0.1.0-preview.7/WaterReminder-Windows-x64-preview.7.zip.sha256`,
  signing: "未使用商业代码签名",
  runtime: "自包含，无需安装 .NET Runtime"
} as const;

export const primaryNav = [
  { label: "首页", href: "/" },
  { label: "下载", href: "/download/" },
  { label: "Windows 版", href: "/windows/" },
  { label: "使用帮助", href: "/help/" },
  { label: "隐私", href: "/privacy/" },
  { label: "更新记录", href: "/changelog/" }
] as const satisfies readonly NavItem[];

export const siteName = `${appMeta.name} · 喝水、护眼与起身提醒`;
