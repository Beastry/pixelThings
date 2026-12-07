# Co-create Worker

Realtime pixel-art rooms for Pixel Art Studio. One Cloudflare Worker, `pixelthings-cocreate`, and one Durable Object class, `CoCreateRoom`. This folder has its own Wrangler config so it does not share files with a community Worker.

No account id, API token, or live URL is stored here. This repository does not record a production deploy.

## Room model

- The same routes also work under `/pixelthings/cocreate`, because the public route does not strip that prefix. `POST /pixelthings/cocreate/rooms` is the same call as `POST /rooms`. Root paths stay valid for `workers.dev` and `wrangler dev`.
- `POST /rooms` creates a room and returns a 6-character room code.
- The code is the Durable Object name (`getByName`). The same code always reaches the same room.
- The grid is 32×16, the same default as hand draw. Each cell stores a palette index `0`–`15`, in the same order as `PixelPalette.fullPalette` in `lib/core/theme/pixel_palette.dart`. Index `0` is the background and the eraser.
- Join with `GET /rooms/{code}` for a snapshot, then open `GET /rooms/{code}/ws` and upgrade to a WebSocket.
- The first socket message is a `snapshot`. Clients may also send `{"type":"hello"}` to receive the snapshot again.
- A stroke is `{"type":"stroke","cells":[{"x":1,"y":1,"c":4}]}`. The object broadcasts `{"type":"paint","revision":N,"cells":[...]}` to every socket in the room, including the sender.

The room code uses `ABCDEFGHJKLMNPQRSTUVWXYZ23456789` (no `I`, `O`, `0`, or `1`). Send it in uppercase. Anyone with the code can draw. There are no accounts, roles, or a moderation queue in this phase.

## Conflict rule

Per-cell last-write-wins.

The Durable Object handles one room and applies strokes in the order it receives them. SQLite is updated before the paint is broadcast. Inside one stroke, a later cell on the same coordinate replaces the earlier color. Cells on different coordinates both stay. Two people drawing different cells both see both strokes. Two people drawing the same cell keep whichever stroke the room applied last.

The snapshot field `conflict` is `per-cell-last-write-wins`.

## Local check

```bash
cd cloudflare/cocreate
npm install
npm test
npx wrangler dev
```

`npm install` uses `legacy-peer-deps` (see `.npmrc`) because current npm can fail to resolve Vitest's optional peer dependencies.

`wrangler dev` serves `http://127.0.0.1:8787` by default. Point the app at that origin:

```bash
flutter run --dart-define=COCREATE_BASE_URL=http://127.0.0.1:8787
```

Or type the origin on the Co-create screen. Open two app sessions, create a room in one, and join that code in the other.

## Deploy

Deploy is manual and was not run for this change. From this folder, after `npx wrangler login` on the Cloudflare account that will also host the community Worker:

```bash
npx wrangler deploy
```

Wrangler prints the `workers.dev` hostname. Use that origin as `COCREATE_BASE_URL` or paste it into the Co-create screen. Do not commit the hostname, an account id, or an API token. `account_id` is omitted from `wrangler.jsonc` on purpose; the logged-in account is the target. This Worker stays separate from any community Worker even when both use the same account.

## Tests

`npm test` runs Vitest inside the Workers runtime. The suite opens two WebSocket clients against one Durable Object, checks that each client receives the other client's stroke, checks last-write-wins on one cell, checks that a second room stays blank, and checks that the grid is still there after the object is evicted. It does not call the Cloudflare network and it does not use two physical devices.
