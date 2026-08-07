# 喝水提醒官网

中文静态官网，使用 Astro 7、TypeScript 和原生 CSS 构建。网站与 macOS、Windows App 位于同一仓库，但构建和发布互不影响。

## 本地运行

需要 Node.js 24。

```bash
npm ci
npm run check
npm run dev
```

本地开发地址默认为 `http://localhost:4321`。

## 生产构建

```bash
npm run build
npm run preview
```

静态输出位于 `website/dist/`。

未配置 `SITE_URL` 时，网站会输出 `noindex,nofollow`，`robots.txt` 也会禁止抓取，避免本地或临时预览被搜索引擎收录。

正式上线时使用完整网址构建：

```bash
SITE_URL=https://example.com npm run build
```

配置后才会输出 canonical、可抓取的 `robots.txt` 和 sitemap。

## Cloudflare Pages 生产配置

- 项目根目录：`website`
- 构建命令：`npm run build`
- 输出目录：`dist`
- Node.js：24
- Pages 项目：`mac-water-reminder`
- 正式网址：`https://mac-water-reminder-5to.pages.dev`
- 环境变量：`SITE_URL=https://mac-water-reminder-5to.pages.dev`

当前通过 Cloudflare Pages Direct Upload 发布，尚未绑定自定义域名。部署前应使用正式网址重新构建，确保 canonical、robots.txt 和 sitemap 指向线上地址。

## 更新产品信息

macOS 与 Windows 的版本、系统要求、架构和下载地址集中在 `src/data/app.ts`。macOS 发布新版本时还需在 `src/content/changelog/` 新增对应 Markdown；Windows Preview 的发布说明与自动打包流程位于仓库的 `windows/` 和 `.github/workflows/`。

网站公开素材只使用 App 图标、真实 App 截图和单独制作的分享图，不使用仓库外层的五张参考照片。
