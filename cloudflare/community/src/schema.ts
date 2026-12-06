/** Kept in sync with migrations/0001_create_works.sql (the test checks that). */
export const worksTableSql =
  "CREATE TABLE IF NOT EXISTS works (id TEXT PRIMARY KEY, title TEXT NOT NULL, author_label TEXT NOT NULL, width INTEGER NOT NULL, height INTEGER NOT NULL, pixels TEXT NOT NULL, sort_order INTEGER NOT NULL)";
