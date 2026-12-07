import { env } from "cloudflare:workers";
import {
  createExecutionContext,
  evictDurableObject,
  waitOnExecutionContext,
} from "cloudflare:test";
import { describe, expect, it } from "vitest";
import worker from "../src/index";
import { HEIGHT, WIDTH, applyCells, blankCells, cellIndex } from "../src/protocol";

type Frame = {
  type?: string;
  roomId?: string;
  cells?: { x: number; y: number; c: number }[] | string;
  revision?: number;
  peers?: number;
  conflict?: string;
  message?: string;
  width?: number;
  height?: number;
  participantId?: string;
};

type Participant = {
  socket: WebSocket;
  frames: Frame[];
};

async function call(request: Request): Promise<Response> {
  const ctx = createExecutionContext();
  const response = await worker.fetch(request, env, ctx);
  await waitOnExecutionContext(ctx);
  return response;
}

async function createRoom(): Promise<Frame> {
  const response = await call(new Request("http://cocreate.test/rooms", { method: "POST" }));
  expect(response.status).toBe(201);
  return response.json() as Promise<Frame>;
}

async function openParticipant(roomId: string): Promise<Participant> {
  const response = await call(
    new Request(`http://cocreate.test/rooms/${roomId}/ws`, {
      headers: { Upgrade: "websocket" },
    }),
  );
  const socket = response.webSocket;
  if (!socket) {
    throw new Error(`expected a websocket, got HTTP ${response.status}: ${await response.text()}`);
  }
  const frames: Frame[] = [];
  socket.addEventListener("message", (event) => {
    frames.push(JSON.parse(String(event.data)) as Frame);
  });
  socket.accept();
  socket.send(JSON.stringify({ type: "hello" }));
  return { socket, frames };
}

async function waitFor(label: string, frames: Frame[], ready: () => boolean): Promise<void> {
  for (let attempt = 0; attempt < 50; attempt++) {
    if (ready()) return;
    await new Promise((resolve) => setTimeout(resolve, 20));
  }
  throw new Error(`${label} timed out with frames ${JSON.stringify(frames)}`);
}

function sawPaint(frames: Frame[], x: number, y: number, c: number): boolean {
  return frames.some(
    (frame) =>
      frame.type === "paint" &&
      Array.isArray(frame.cells) &&
      frame.cells.some((cell) => cell.x === x && cell.y === y && cell.c === c),
  );
}

describe("co-create durable object", () => {
  it("applies later cells over earlier cells in one stroke", () => {
    const result = applyCells(blankCells(), [
      { x: 0, y: 0, c: 1 },
      { x: 0, y: 0, c: 7 },
      { x: 3, y: 2, c: 4 },
    ]);
    expect("error" in result).toBe(false);
    if ("error" in result) return;
    expect(result.cells[cellIndex(0, 0)]).toBe("7");
    expect(result.cells[cellIndex(3, 2)]).toBe("4");
    expect(result.applied).toEqual([
      { x: 0, y: 0, c: 7 },
      { x: 3, y: 2, c: 4 },
    ]);
    expect(applyCells(blankCells(), [{ x: 0, y: 0, c: 16 }])).toEqual({
      error: "color out of palette",
    });
  });

  it("puts two participants' strokes on the same canvas", async () => {
    const created = await createRoom();
    expect(created.roomId).toMatch(/^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{6}$/);
    expect(created.width).toBe(WIDTH);
    expect(created.height).toBe(HEIGHT);
    expect(created.cells).toBe(blankCells());
    expect(created.conflict).toBe("per-cell-last-write-wins");

    const first = await openParticipant(created.roomId!);
    const second = await openParticipant(created.roomId!);
    try {
      await waitFor("both snapshots", [...first.frames, ...second.frames], () => {
        const firstSnapshot = first.frames.find((frame) => frame.type === "snapshot");
        const secondSnapshot = second.frames.find((frame) => frame.type === "snapshot");
        return firstSnapshot?.cells === blankCells() && secondSnapshot?.peers === 2;
      });

      first.socket.send(JSON.stringify({ type: "stroke", cells: [{ x: 1, y: 1, c: 4 }] }));
      second.socket.send(JSON.stringify({ type: "stroke", cells: [{ x: 2, y: 3, c: 8 }] }));
      await waitFor("both strokes on both sockets", [...first.frames, ...second.frames], () =>
        sawPaint(first.frames, 1, 1, 4) &&
        sawPaint(first.frames, 2, 3, 8) &&
        sawPaint(second.frames, 1, 1, 4) &&
        sawPaint(second.frames, 2, 3, 8),
      );

      const shared = (await (await call(
        new Request(`http://cocreate.test/rooms/${created.roomId}`),
      )).json()) as Frame;
      expect(shared.cells?.[cellIndex(1, 1)]).toBe("4");
      expect(shared.cells?.[cellIndex(2, 3)]).toBe("8");

      first.socket.send(JSON.stringify({ type: "stroke", cells: [{ x: 1, y: 1, c: 5 }] }));
      await waitFor("second sees the first overwrite", second.frames, () =>
        sawPaint(second.frames, 1, 1, 5),
      );
      second.socket.send(JSON.stringify({ type: "stroke", cells: [{ x: 1, y: 1, c: 9 }] }));
      await waitFor("first sees the last write", first.frames, () =>
        sawPaint(first.frames, 1, 1, 9),
      );

      const resolved = (await (await call(
        new Request(`http://cocreate.test/rooms/${created.roomId}`),
      )).json()) as Frame;
      expect(resolved.cells?.[cellIndex(1, 1)]).toBe("9");
      expect(resolved.cells?.[cellIndex(2, 3)]).toBe("8");
      expect(resolved.conflict).toBe("per-cell-last-write-wins");
    } finally {
      first.socket.close(1000, "done");
      second.socket.close(1000, "done");
    }
  });

  it("keeps rooms isolated and stores the canvas across eviction", async () => {
    const left = await createRoom();
    const right = await createRoom();
    expect(left.roomId).not.toBe(right.roomId);

    const painter = await openParticipant(left.roomId!);
    try {
      await waitFor("snapshot", painter.frames, () =>
        painter.frames.some((frame) => frame.type === "snapshot"),
      );
      painter.socket.send(JSON.stringify({ type: "stroke", cells: [{ x: 4, y: 5, c: 3 }] }));
      await waitFor("paint", painter.frames, () => sawPaint(painter.frames, 4, 5, 3));
    } finally {
      painter.socket.close(1000, "done");
    }

    const untouched = (await (await call(
      new Request(`http://cocreate.test/rooms/${right.roomId}`),
    )).json()) as Frame;
    expect(untouched.cells).toBe(blankCells());

    const stub = env.COCREATE_ROOM.getByName(left.roomId!);
    await evictDurableObject(stub);
    const restored = (await (await call(
      new Request(`http://cocreate.test/rooms/${left.roomId}`),
    )).json()) as Frame;
    expect(restored.cells?.[cellIndex(4, 5)]).toBe("3");
    expect(restored.revision).toBeGreaterThan(0);
  });

  it("rejects a bad stroke without changing the grid", async () => {
    const room = await createRoom();
    const painter = await openParticipant(room.roomId!);
    try {
      await waitFor("snapshot", painter.frames, () =>
        painter.frames.some((frame) => frame.type === "snapshot"),
      );
      painter.socket.send(JSON.stringify({ type: "stroke", cells: [{ x: 1, y: 1, c: 16 }] }));
      await waitFor("error", painter.frames, () =>
        painter.frames.some((frame) => frame.type === "error" && frame.message === "color out of palette"),
      );
    } finally {
      painter.socket.close(1000, "done");
    }
    const stored = (await (await call(
      new Request(`http://cocreate.test/rooms/${room.roomId}`),
    )).json()) as Frame;
    expect(stored.cells).toBe(blankCells());
    expect(stored.revision).toBe(0);
  });

  it("rejects unknown and malformed room codes", async () => {
    const missing = await call(new Request("http://cocreate.test/rooms/ZZZZZZ"));
    expect(missing.status).toBe(404);

    const lowercase = await call(new Request("http://cocreate.test/rooms/zzzzzz"));
    expect(lowercase.status).toBe(400);

    const ambiguous = await call(new Request("http://cocreate.test/rooms/IIIIII"));
    expect(ambiguous.status).toBe(400);

    const health = await call(new Request("http://cocreate.test/health"));
    expect(health.status).toBe(200);
    const body = (await health.json()) as Frame & { ok?: boolean; service?: string };
    expect(body.ok).toBe(true);
    expect(body.service).toBe("pixelthings-cocreate");
  });
});

describe("beastry.app path prefix", () => {
  it("creates, reads, and opens a socket under /pixelthings/cocreate", async () => {
    const created = await call(
      new Request("http://beastry.app/pixelthings/cocreate/rooms", { method: "POST" }),
    );
    expect(created.status).toBe(201);
    const body = (await created.json()) as Frame;
    expect(body.roomId).toMatch(/^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{6}$/);

    const health = await call(new Request("http://www.beastry.app/pixelthings/cocreate/health/"));
    expect(health.status).toBe(200);

    const opened = await call(
      new Request(`http://beastry.app/pixelthings/cocreate/rooms/${body.roomId}`),
    );
    expect(opened.status).toBe(200);

    const socketResponse = await call(
      new Request(`http://beastry.app/pixelthings/cocreate/rooms/${body.roomId}/ws`, {
        headers: { Upgrade: "websocket" },
      }),
    );
    const socket = socketResponse.webSocket;
    expect(socket).toBeTruthy();
    socket?.accept();
    socket?.close(1000, "done");

    const root = await call(new Request("http://cocreate.test/health"));
    expect(root.status).toBe(200);
  });
});
