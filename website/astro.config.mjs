import { defineConfig } from "astro/config";
import sitemap from "@astrojs/sitemap";

const configuredSite = process.env.SITE_URL?.trim();
let site;

if (configuredSite) {
  try {
    site = new URL(configuredSite).href;
  } catch {
    throw new Error("SITE_URL 必须是包含协议的完整网址，例如 https://example.com");
  }
}

export default defineConfig({
  site,
  output: "static",
  trailingSlash: "always",
  compressHTML: true,
  integrations: site ? [sitemap()] : [],
  build: {
    format: "directory"
  }
});
