import rawSeed from "../seed/works.json";
import { parseWork, type CommunityWork } from "./validate";

export function bundledSeedWorks(): CommunityWork[] {
  if (!Array.isArray(rawSeed)) return [];
  const works: CommunityWork[] = [];
  for (const entry of rawSeed) {
    const work = parseWork(entry);
    if (work) works.push(work);
  }
  return works;
}
