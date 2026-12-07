import { bundledSeedWorks } from "./seed";
import { worksTableSql } from "./schema";
import { parseWork, type CommunityWork } from "./validate";

interface WorkRow {
  id: string;
  title: string;
  author_label: string;
  width: number;
  height: number;
  pixels: string;
}

export async function ensureSchema(db: D1Database): Promise<void> {
  await db.prepare(worksTableSql).run();
}

export async function ensureSeed(db: D1Database): Promise<number> {
  const countRow = await db.prepare("SELECT COUNT(*) AS n FROM works").first<{ n: number }>();
  const count = Number(countRow?.n ?? 0);
  if (count > 0) return 0;

  const works = bundledSeedWorks();
  if (works.length === 0) return 0;

  const statement = db.prepare(
    `INSERT OR IGNORE INTO works
      (id, title, author_label, width, height, pixels, sort_order)
     VALUES (?, ?, ?, ?, ?, ?, ?)`,
  );
  await db.batch(
    works.map((work, index) =>
      statement.bind(
        work.id,
        work.title,
        work.authorLabel,
        work.width,
        work.height,
        work.pixels,
        index,
      ),
    ),
  );
  console.log(JSON.stringify({ event: "catalog_seeded", count: works.length }));
  return works.length;
}

export async function listWorks(db: D1Database): Promise<CommunityWork[]> {
  await ensureSchema(db);
  try {
    await ensureSeed(db);
  } catch (error) {
    console.error(
      JSON.stringify({
        event: "catalog_seed_error",
        message: error instanceof Error ? error.message : "unknown",
      }),
    );
  }

  const queried = await db
    .prepare(
      `SELECT id, title, author_label, width, height, pixels
       FROM works
       ORDER BY sort_order ASC
       LIMIT 100`,
    )
    .all<WorkRow>();

  const works: CommunityWork[] = [];
  for (const row of queried.results ?? []) {
    const work = rowToWork(row);
    if (work) {
      works.push(work);
    } else {
      console.error(JSON.stringify({ event: "catalog_row_skipped", id: row?.id ?? null }));
    }
  }
  return works;
}

export async function getWork(db: D1Database, id: string): Promise<CommunityWork | null> {
  await ensureSchema(db);
  try {
    await ensureSeed(db);
  } catch (error) {
    console.error(
      JSON.stringify({
        event: "catalog_seed_error",
        message: error instanceof Error ? error.message : "unknown",
      }),
    );
  }

  const row = await db
    .prepare(
      `SELECT id, title, author_label, width, height, pixels
       FROM works
       WHERE id = ?`,
    )
    .bind(id)
    .first<WorkRow>();
  if (!row) return null;
  return rowToWork(row);
}

function rowToWork(row: WorkRow): CommunityWork | null {
  return parseWork({
    id: row.id,
    title: row.title,
    authorLabel: row.author_label,
    width: asGridNumber(row.width),
    height: asGridNumber(row.height),
    pixels: row.pixels,
  });
}

function asGridNumber(value: unknown): number {
  if (typeof value === "number") return value;
  if (typeof value === "bigint") return Number(value);
  if (typeof value === "string" && value.trim() !== "") return Number(value);
  return Number.NaN;
}
