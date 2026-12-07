import { emptyCors, json } from "./http";
import { isRoomId, randomRoomId } from "./protocol";
import type { Env } from "./types";

export { CoCreateRoom } from "./room";

const ROOM_PATH = /^\/rooms\/([^/]+)(\/ws)?$/;

/** Public path on beastry.app. Root paths still work on workers.dev. */
const PUBLIC_PREFIX = "/pixelthings/cocreate";

export function servicePath(pathname: string): string {
  const raw = pathname.replace(/\/+$/, "") || "/";
  if (raw === PUBLIC_PREFIX) return "/";
  if (raw.startsWith(`${PUBLIC_PREFIX}/`)) {
    return raw.slice(PUBLIC_PREFIX.length) || "/";
  }
  return raw;
}

export default {
  async fetch(request, env): Promise<Response> {
    if (request.method === "OPTIONS") {
      return emptyCors();
    }

    const url = new URL(request.url);
    const path = servicePath(url.pathname);
    if (path === "/" || path === "/health") {
      return json({
        ok: true,
        service: "pixelthings-cocreate",
        grid: "32x16",
        palette: 16,
        conflict: "per-cell-last-write-wins",
      });
    }

    if (path === "/rooms") {
      if (request.method !== "POST") {
        return json({ error: "use POST to create a room" }, 405);
      }
      return createRoom(env);
    }

    const match = path.match(ROOM_PATH);
    if (!match) {
      return json({ error: "not found" }, 404);
    }
    const roomId = match[1];
    if (!isRoomId(roomId)) {
      return json(
        {
          error:
            "room code must be 6 uppercase characters from ABCDEFGHJKLMNPQRSTUVWXYZ23456789",
        },
        400,
      );
    }
    const stub = env.COCREATE_ROOM.getByName(roomId);
    if (match[2] === "/ws") {
      if (request.headers.get("Upgrade") !== "websocket") {
        return json({ error: "expected websocket upgrade" }, 426);
      }
      return stub.fetch(request);
    }
    if (request.method !== "GET") {
      return json({ error: "method not allowed" }, 405);
    }
    return stub.fetch(request);
  },
} satisfies ExportedHandler<Env>;

async function createRoom(env: Env): Promise<Response> {
  for (let attempt = 0; attempt < 5; attempt++) {
    const roomId = randomRoomId();
    const stub = env.COCREATE_ROOM.getByName(roomId);
    const created = await stub.fetch(`https://cocreate.internal/rooms/${roomId}`, {
      method: "POST",
      headers: { "x-pixel-room": roomId },
    });
    if (created.status === 201) {
      return created;
    }
    await created.body?.cancel();
    if (created.status !== 409) {
      return json({ error: "could not create room", status: created.status }, 502);
    }
  }
  return json({ error: "could not allocate a room code" }, 503);
}
