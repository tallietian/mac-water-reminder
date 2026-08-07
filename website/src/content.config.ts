import { defineCollection } from "astro:content";
import { glob } from "astro/loaders";
import { z } from "astro/zod";

const changelog = defineCollection({
  loader: glob({ pattern: "**/*.md", base: "./src/content/changelog" }),
  schema: z.object({
    version: z.string(),
    build: z.string(),
    summary: z.string(),
    order: z.number().int(),
    releaseUrl: z.url()
  })
});

export const collections = { changelog };
