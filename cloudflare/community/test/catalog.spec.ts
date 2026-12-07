import { env } from "cloudflare:workers";
import { beforeEach, describe, expect, it } from "vitest";
import worker from "../src/index";
import migrationSql from "../migrations/0001_create_works.sql?raw";
import { worksTableSql } from "../src/schema";
import { bundledSeedWorks } from "../src/seed";
import { parseWork, workError } from "../src/validate";

interface ListedWork {
  id: string;
  title: string;
  authorLabel: string;
  width: number;
  height: number;
  pixels: string;
}

async function call(path: string, method = "GET"): Promise<Response> {
  return worker.fetch(new Request(`http://example.com${path}`, { method }), env);
}

async function resetCatalog(): Promise<void> {
  await env.CATALOG.prepare(worksTableSql).run();
  await env.CATALOG.prepare("DELETE FROM works").run();
}

describe("community catalog worker", () => {
  beforeEach(async () => {
    await resetCatalog();
  });

  it("keeps the migration file aligned with the schema the worker applies", () => {
    expect(migrationSql).toContain(worksTableSql);
  });

  it("accepts the bundled seed and rejects off-palette rows", () => {
    const seed = bundledSeedWorks();
    expect(seed.map((work) => work.id)).toEqual([
      "amber-sun",
      "green-sprout",
      "red-mark",
      "wide-dusk",
    ]);
    for (const work of seed) {
      expect(work.pixels).toHaveLength(work.width * work.height);
      expect(workError(work)).toBeNull();
    }
    expect(parseWork({ ...seed[0], pixels: "g".repeat(seed[0].pixels.length) })).toBeNull();
    expect(parseWork({ ...seed[0], width: 65 })).toBeNull();
    expect(parseWork({ ...seed[0], height: 33 })).toBeNull();
    expect(parseWork({ ...seed[0], pixels: seed[0].pixels.toUpperCase() })).toBeNull();
    expect(parseWork({ ...seed[0], pixels: seed[0].pixels.slice(1) })).toBeNull();
  });

  it("lists the seeded catalog from local D1", async () => {
    const response = await call("/v1/works");
    expect(response.status).toBe(200);
    expect(response.headers.get("access-control-allow-origin")).toBe("*");
    const body = (await response.json()) as { palette: string; encoding: string; works: ListedWork[] };
    expect(body.palette).toBe("16");
    expect(body.encoding).toBe("px1-hex");
    expect(body.works.map((work) => work.id)).toEqual([
      "amber-sun",
      "green-sprout",
      "red-mark",
      "wide-dusk",
    ]);
    const sun = body.works[0];
    expect(sun.title).toBe("AMBER SUN");
    expect(sun.authorLabel).toBe("sample");
    expect(sun.width).toBe(8);
    expect(sun.height).toBe(8);
    expect(sun.pixels).toHaveLength(64);
  });

  it("returns one work and 404s for an unknown id", async () => {
    const found = await call("/v1/works/wide-dusk");
    expect(found.status).toBe(200);
    const body = (await found.json()) as { work: ListedWork };
    expect(body.work.id).toBe("wide-dusk");
    expect(body.work.width).toBe(16);
    expect(body.work.height).toBe(8);
    expect(body.work.pixels).toHaveLength(128);

    const missing = await call("/v1/works/not-a-work");
    expect(missing.status).toBe(404);
  });

  it("hides a stored row that breaks the palette", async () => {
    await call("/v1/works");
    await env.CATALOG.prepare(
      `INSERT INTO works (id, title, author_label, width, height, pixels, sort_order)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
    )
      .bind("bad-row", "BAD ROW", "sample", 1, 1, "zz", 99)
      .run();

    const response = await call("/v1/works");
    const body = (await response.json()) as { works: ListedWork[] };
    expect(body.works.map((work) => work.id)).not.toContain("bad-row");
    expect(body.works.map((work) => work.id)).toContain("amber-sun");

    const detail = await call("/v1/works/bad-row");
    expect(detail.status).toBe(404);
  });

  it("is read-only and answers health without claiming a deploy", async () => {
    const posted = await call("/v1/works", "POST");
    expect(posted.status).toBe(405);
    const health = await call("/health");
    expect(health.status).toBe(200);
    const body = (await health.json()) as { ok: boolean; service: string };
    expect(body).toEqual({ ok: true, service: "pixelthings-community" });
    const options = await call("/v1/works", "OPTIONS");
    expect(options.status).toBe(204);
  });

  it("serves the same catalog under the beastry.app path prefix", async () => {
    const health = await call("/pixelthings/community/health");
    expect(health.status).toBe(200);
    expect(await health.json()).toEqual({ ok: true, service: "pixelthings-community" });

    const listed = await call("/pixelthings/community/v1/works/");
    expect(listed.status).toBe(200);
    const body = (await listed.json()) as { works: ListedWork[] };
    expect(body.works.map((work) => work.id)).toContain("amber-sun");

    const detail = await call("/pixelthings/community/v1/works/amber-sun");
    expect(detail.status).toBe(200);

    const prefixRoot = await call("/pixelthings/community/");
    expect(prefixRoot.status).toBe(200);
    expect(await prefixRoot.json()).toEqual({ ok: true, service: "pixelthings-community" });
  });
});
