export interface ReminderDefaults {
  workMorning: string;
  workAfternoon: string;
  eyeIntervalMinutes: number;
  eyeRestSeconds: number;
  movementIntervalMinutes: number;
  movementDurationMinutes: number;
  movementSnoozeMinutes: number;
  dailyWaterGoalMl: number;
  waterQuickAddsMl: readonly number[];
}

export interface AppMeta {
  name: string;
  fullName: string;
  description: string;
  version: string;
  build: string;
  minMacOS: string;
  architecture: "arm64";
  architectureLabel: string;
  packageSizeLabel: string;
  language: "zh-CN";
  repositoryUrl: string;
  releaseUrl: string;
  issuesUrl: string;
  licenseUrl: string;
  license: "MIT";
  localStorageDays: number;
  isNetworked: false;
  notarization: "未公证";
  signing: "ad-hoc";
  reminders: ReminderDefaults;
}

export interface NavItem {
  label: string;
  href: string;
}

export interface FaqItem {
  question: string;
  answer: string;
}

export interface ReleaseEntry {
  version: string;
  build: string;
  summary: string;
  order: number;
  releaseUrl: string;
}
