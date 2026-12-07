/**
 * Catalog works use the same rules as the pixel studio:
 * - 16-color palette: one lowercase hex digit per pixel (index into PixelPalette.fullPalette)
 * - Grid: width 1..64 and height 1..32, matching the import screen maximums
 *   (lib/screens/pixel_import_screen.dart). The hand-draw default is 32x16.
 * - PX1 share codes stay a separate offline exchange. This module only checks
 *   catalog rows.
 *
 * Keep these checks aligned with lib/core/pixel/community_catalog.dart.
 */

export const communityMaxWidth = 64;
export const communityMaxHeight = 32;
export const communityPaletteSize = 16;

const idPattern = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;
const labelPattern = /^[A-Za-z0-9][A-Za-z0-9 ]*$/;

export function isWorkId(id: string): boolean {
  return id.length >= 1 && id.length <= 64 && idPattern.test(id);
}

export interface CommunityWork {
  id: string;
  title: string;
  authorLabel: string;
  width: number;
  height: number;
  pixels: string;
}

export function parseWork(input: unknown): CommunityWork | null {
  if (input === null || typeof input !== "object") return null;
  const record = input as Record<string, unknown>;
  const work = {
    id: record.id,
    title: record.title,
    authorLabel: record.authorLabel,
    width: record.width,
    height: record.height,
    pixels: record.pixels,
  };
  return isCommunityWork(work) ? work : null;
}

export function isCommunityWork(input: {
  id: unknown;
  title: unknown;
  authorLabel: unknown;
  width: unknown;
  height: unknown;
  pixels: unknown;
}): input is CommunityWork {
  return workError(input) === null;
}

export function workError(input: {
  id: unknown;
  title: unknown;
  authorLabel: unknown;
  width: unknown;
  height: unknown;
  pixels: unknown;
}): string | null {
  if (typeof input.id !== "string" || !isWorkId(input.id)) return "id";
  if (!isLabel(input.title, 40)) return "title";
  if (!isLabel(input.authorLabel, 24)) return "authorLabel";
  if (!isGridSize(input.width, communityMaxWidth)) return "width";
  if (!isGridSize(input.height, communityMaxHeight)) return "height";
  if (typeof input.pixels !== "string") return "pixels";
  if (input.pixels.length !== input.width * input.height) return "pixels";
  if (!/^[0-9a-f]+$/.test(input.pixels)) return "pixels";
  return null;
}

function isLabel(value: unknown, maxLength: number): value is string {
  return typeof value === "string" && value.length <= maxLength && labelPattern.test(value);
}

function isGridSize(value: unknown, max: number): value is number {
  return typeof value === "number" && Number.isInteger(value) && value >= 1 && value <= max;
}
