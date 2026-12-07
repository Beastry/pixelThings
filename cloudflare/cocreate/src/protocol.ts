// Grid and palette match hand-draw in the Flutter app:
// PixelEditorScreen defaults and PixelPalette.fullPalette (16 colors).
// Index 0 is the background and is also the eraser.
// Do not reorder those Dart colors without migrating stored rooms.

export const WIDTH = 32;
export const HEIGHT = 16;
export const PALETTE_SIZE = 16;
export const ROOM_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
export const CONFLICT = "per-cell-last-write-wins";
export const MAX_STROKE_CELLS = WIDTH * HEIGHT;

export type StrokeCell = { x: number; y: number; c: number };

export function isRoomId(value: string): boolean {
  return new RegExp(`^[${ROOM_ALPHABET}]{6}$`).test(value);
}

export function randomRoomId(): string {
  const bytes = new Uint8Array(6);
  crypto.getRandomValues(bytes);
  let id = "";
  for (const byte of bytes) {
    id += ROOM_ALPHABET[byte % ROOM_ALPHABET.length];
  }
  return id;
}

export function blankCells(): string {
  return "0".repeat(WIDTH * HEIGHT);
}

export function cellIndex(x: number, y: number): number {
  return y * WIDTH + x;
}

/**
 * Per-cell last-write-wins.
 * Cells are applied in array order. A later cell on the same coordinate
 * replaces the earlier color. Cells on different coordinates both remain.
 * The returned list keeps only the last write for each coordinate.
 */
export function applyCells(
  cells: string,
  stroke: unknown,
): { cells: string; applied: StrokeCell[] } | { error: string } {
  if (!Array.isArray(stroke) || stroke.length === 0 || stroke.length > MAX_STROKE_CELLS) {
    return { error: `stroke must contain 1 to ${MAX_STROKE_CELLS} cells` };
  }
  if (cells.length !== WIDTH * HEIGHT) {
    return { error: "room grid is not ready" };
  }

  const next = cells.split("");
  const lastWrite = new Map<string, StrokeCell>();
  for (const raw of stroke) {
    if (!raw || typeof raw !== "object") {
      return { error: "invalid cell" };
    }
    const cell = raw as { x?: unknown; y?: unknown; c?: unknown };
    const { x, y, c } = cell;
    if (!Number.isInteger(x) || !Number.isInteger(y) || !Number.isInteger(c)) {
      return { error: "invalid cell" };
    }
    if ((x as number) < 0 || (y as number) < 0 || (x as number) >= WIDTH || (y as number) >= HEIGHT) {
      return { error: "cell out of range" };
    }
    if ((c as number) < 0 || (c as number) >= PALETTE_SIZE) {
      return { error: "color out of palette" };
    }
    const written: StrokeCell = { x: x as number, y: y as number, c: c as number };
    next[cellIndex(written.x, written.y)] = written.c.toString(16);
    lastWrite.set(`${written.x},${written.y}`, written);
  }

  return { cells: next.join(""), applied: [...lastWrite.values()] };
}
