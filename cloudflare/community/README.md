# Community catalog Worker

This Worker serves a small browsable catalog of pixel art for the pixel studio. It is a separate Worker from any later co-creation service: its config, source, and D1 database live only in `cloudflare/community/`.

D1 fits this catalog better than R2. Each work is a short palette-index string plus a title, not an image file, and the app needs to list those rows.

This phase is read-only. There is no account system, no submission API, and no moderation or report backend. `POST` returns 405.

## What the app calls

`GET /v1/works` returns JSON:

```json
{
  "palette": "16",
  "encoding": "px1-hex",
  "works": [
    {
      "id": "amber-sun",
      "title": "AMBER SUN",
      "authorLabel": "sample",
      "width": 8,
      "height": 8,
      "pixels": "..."
    }
  ]
}
```

`pixels` is one lowercase hex digit per cell. The digit is an index into the studio's 16-color palette. `width` is 1..64 and `height` is 1..32, the same maximums as the image-import screen. Rows that fail those checks are left out of the list.

`GET /v1/works/:id` returns one work. `GET /health` returns `{ "ok": true, "service": "pixelthings-community" }`.

Cloudflare routes do not strip a path prefix. The same routes also answer under `/pixelthings/community`, and trailing slashes on that prefix are ignored. Root paths (`/health`, `/v1/works`, `/v1/works/:id`) stay in place for a workers.dev hostname. The app appends `/v1/works` to `COMMUNITY_CATALOG_URL`, so that value can be an origin or an origin plus `/pixelthings/community`. The app does not embed a production URL.

The PX1 share-code copy and paste flow in the app is unchanged and does not call this Worker.

## Sample works

`seed/works.json` is the only copy of the sample art. The Flutter app bundles that same file. When `works` is empty, the Worker inserts those rows. They are samples so browse and adopt can be tried without a live community. The author label `sample` is not an account.

## Local tests

From this directory:

```bash
npm ci
npm test
npm run check
```

`npm test` runs Vitest inside the local Workers runtime (Miniflare) with `remoteBindings` off. It applies the schema to a local D1 database and does not call a Cloudflare account. No public URL is involved. `npm run check` typechecks the Worker with `tsc`.

## Local Worker

```bash
npm ci
npx wrangler d1 migrations apply pixelthings-community --local
npx wrangler dev
```

Wrangler prints the local address, usually `http://127.0.0.1:8787`. The first catalog request inserts the sample rows when the table is empty. Point the app at that address only for a machine where this dev server is running:

```bash
flutter run --dart-define=COMMUNITY_CATALOG_URL=http://127.0.0.1:8787
```

Leave `COMMUNITY_CATALOG_URL` unset to use the bundled samples and make no network request. Do not put a guessed production hostname in the app.

## Deploy

Nothing in this repository is deployed. `database_id` in `wrangler.jsonc` is the placeholder `00000000-0000-0000-0000-000000000000`. There is no account id and no API token in the config.

When a maintainer wants this on the same Cloudflare account as other Workers:

1. `npx wrangler login` or set `CLOUDFLARE_API_TOKEN` in the environment. Do not commit the token.
2. `npx wrangler d1 create pixelthings-community`
3. Replace `database_id` with the id that command prints. Do not add `account_id` unless you intend to, and do not commit tokens.
4. `npx wrangler d1 migrations apply pixelthings-community --remote`
5. `npx wrangler deploy`

The deploy command prints the workers.dev hostname. Pass that origin to the app with `COMMUNITY_CATALOG_URL`. The first `GET /v1/works` inserts the sample rows if the table is still empty. This document does not record a deploy, and the app does not ship a production URL.
