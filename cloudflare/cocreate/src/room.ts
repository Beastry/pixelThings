import { DurableObject } from "cloudflare:workers";
import { json } from "./http";
import {
  CONFLICT,
  HEIGHT,
  WIDTH,
  applyCells,
  blankCells,
  isRoomId,
  type StrokeCell,
} from "./protocol";
import type { Env } from "./types";

type Attachment = { participantId: string };

/**
 * One Durable Object per co-create room. The object name is the room code.
 * Strokes are applied one at a time in arrival order. Each cell keeps the
 * last color written (per-cell last-write-wins). There are no accounts,
 * roles, or a moderation queue: anyone with the room code can draw.
 */
export class CoCreateRoom extends DurableObject<Env> {
  private roomId = "";
  private revision = 0;
  private cells = "";
  private ready = false;

  constructor(ctx: DurableObjectState, env: Env) {
    super(ctx, env);
    ctx.blockConcurrencyWhile(async () => {
      this.ctx.storage.sql.exec(`
        CREATE TABLE IF NOT EXISTS canvas (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          room_id TEXT NOT NULL,
          revision INTEGER NOT NULL,
          cells TEXT NOT NULL
        )
      `);
      const rows = this.ctx.storage.sql
        .exec<{ room_id: string; revision: number; cells: string }>(
          "SELECT room_id, revision, cells FROM canvas WHERE id = 1",
        )
        .toArray();
      if (rows.length > 0) {
        this.roomId = rows[0].room_id;
        this.revision = Number(rows[0].revision);
        this.cells = rows[0].cells;
        this.ready = true;
      }
    });
  }

  async fetch(request: Request): Promise<Response> {
    const roomId = roomIdFrom(request);
    if (request.headers.get("Upgrade") === "websocket") {
      return this.acceptRoomSocket(roomId);
    }
    if (request.method === "POST") {
      return this.create(roomId);
    }
    if (request.method === "GET") {
      return this.read(roomId);
    }
    return json({ error: "method not allowed" }, 405);
  }

  webSocketMessage(ws: WebSocket, message: string | ArrayBuffer): void {
    if (typeof message !== "string" || message.length > 20_000) {
      this.sendError(ws, "message is empty or too large");
      return;
    }
    let parsed: unknown;
    try {
      parsed = JSON.parse(message);
    } catch {
      this.sendError(ws, "message is not JSON");
      return;
    }
    if (!parsed || typeof parsed !== "object") {
      this.sendError(ws, "message must be an object");
      return;
    }
    const type = (parsed as { type?: unknown }).type;
    if (type === "hello") {
      ws.send(JSON.stringify(this.snapshotMessage(this.participantId(ws))));
      return;
    }
    if (type !== "stroke") {
      this.sendError(ws, "unsupported message");
      return;
    }
    if (!this.ready) {
      this.sendError(ws, "room is not open");
      return;
    }
    const result = applyCells(this.cells, (parsed as { cells?: unknown }).cells);
    if ("error" in result) {
      this.sendError(ws, result.error);
      return;
    }
    const revision = this.revision + 1;
    this.ctx.storage.sql.exec(
      "UPDATE canvas SET revision = ?, cells = ? WHERE id = 1",
      revision,
      result.cells,
    );
    this.revision = revision;
    this.cells = result.cells;
    this.broadcast({
      type: "paint",
      revision,
      cells: result.applied,
    });
  }

  webSocketClose(ws: WebSocket, code: number, reason: string, _wasClean: boolean): void {
    const closable = code >= 1000 && code < 5000 && ![1004, 1005, 1006, 1015].includes(code);
    try {
      if (closable) {
        ws.close(code, reason);
      } else {
        ws.close();
      }
    } catch {
      // The socket may already be closed.
    }
    this.broadcastPeers(ws);
  }

  private create(roomId: string): Response {
    if (!isRoomId(roomId)) {
      return json({ error: "room code is not valid", roomId }, 400);
    }
    if (this.ready) {
      return json({ error: "room already exists", roomId: this.roomId }, 409);
    }
    const cells = blankCells();
    this.ctx.storage.sql.exec(
      "INSERT INTO canvas (id, room_id, revision, cells) VALUES (1, ?, 0, ?)",
      roomId,
      cells,
    );
    this.roomId = roomId;
    this.cells = cells;
    this.revision = 0;
    this.ready = true;
    return json(this.snapshotBody(), 201);
  }

  private read(roomId: string): Response {
    if (!this.ready) {
      return json({ error: "room not found", roomId }, 404);
    }
    return json({
      ...this.snapshotBody(),
      peers: this.ctx.getWebSockets().length,
    });
  }

  private acceptRoomSocket(roomId: string): Response {
    if (!this.ready) {
      return json({ error: "room not found", roomId }, 404);
    }
    const pair = new WebSocketPair();
    const client = pair[0];
    const server = pair[1];
    const participantId = newParticipantId();
    this.ctx.acceptWebSocket(server);
    server.serializeAttachment({ participantId } satisfies Attachment);
    server.send(JSON.stringify(this.snapshotMessage(participantId)));
    this.broadcastPeers();
    return new Response(null, { status: 101, webSocket: client });
  }

  private snapshotBody(): Record<string, unknown> {
    return {
      roomId: this.roomId,
      width: WIDTH,
      height: HEIGHT,
      revision: this.revision,
      cells: this.cells,
      conflict: CONFLICT,
    };
  }

  private snapshotMessage(participantId: string): Record<string, unknown> {
    return {
      ...this.snapshotBody(),
      type: "snapshot",
      peers: this.ctx.getWebSockets().length,
      participantId,
    };
  }

  private broadcast(payload: unknown): void {
    const text = JSON.stringify(payload);
    for (const peer of this.ctx.getWebSockets()) {
      try {
        peer.send(text);
      } catch {
        // Drop a socket that closed between the list and the send.
      }
    }
  }

  private broadcastPeers(closing?: WebSocket): void {
    const peers = this.ctx.getWebSockets().filter((peer) => peer !== closing).length;
    this.broadcast({ type: "peers", peers });
  }

  private sendError(ws: WebSocket, message: string): void {
    try {
      ws.send(JSON.stringify({ type: "error", message }));
    } catch {
      // Ignore a caller that has already disconnected.
    }
  }

  private participantId(ws: WebSocket): string {
    const attached = ws.deserializeAttachment() as Attachment | null;
    return attached?.participantId ?? "";
  }

}

function roomIdFrom(request: Request): string {
  const header = request.headers.get("x-pixel-room") ?? "";
  if (isRoomId(header)) return header;
  const segment = new URL(request.url).pathname.split("/").find((part) => isRoomId(part));
  return segment ?? "";
}

function newParticipantId(): string {
  const bytes = crypto.getRandomValues(new Uint8Array(4));
  return [...bytes].map((byte) => byte.toString(16).padStart(2, "0")).join("");
}

export type { StrokeCell };
