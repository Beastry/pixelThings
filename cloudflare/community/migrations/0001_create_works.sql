-- Schema only. The Worker inserts seed/works.json when this table is empty.
-- Do not copy pixel rows into this file; the JSON file is the only sample set.

CREATE TABLE IF NOT EXISTS works (id TEXT PRIMARY KEY, title TEXT NOT NULL, author_label TEXT NOT NULL, width INTEGER NOT NULL, height INTEGER NOT NULL, pixels TEXT NOT NULL, sort_order INTEGER NOT NULL);
