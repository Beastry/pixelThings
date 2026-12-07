import { getWork, listWorks } from "./catalog";
import { isWorkId } from "./validate";

const jsonHeaders = {
  "content-type": "application/json; charset=utf-8",
  "access-control-allow-origin": "*",
  "access-control-allow-methods": "GET, OPTIONS",
  "access-control-allow-headers": "Content-Type",
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...jsonHeaders,
      "cache-control": status === 200 ? "public, max-age=60" : "no-store",
    },
  });
}

function empty(status: number): Response {
  return new Response(null, { status, headers: jsonHeaders });
}

/** Public path on beastry.app. Root paths still work on workers.dev. */
const PUBLIC_PREFIX = "/pixelthings/community";

export function servicePath(pathname: string): string {
  const raw = pathname.replace(/\/+$/, "") || "/";
  if (raw === PUBLIC_PREFIX) return "/";
  if (raw.startsWith(`${PUBLIC_PREFIX}/`)) {
    return raw.slice(PUBLIC_PREFIX.length) || "/";
  }
  return raw;
}

/**
 * Read-only community catalog. There is no account system, no submission
 * route, and no moderation backend in this phase.
 */
export default {
  async fetch(request, env): Promise<Response> {
    const url = new URL(request.url);
    const path = servicePath(url.pathname);

    console.log(JSON.stringify({ event: "request", method: request.method, path }));

    if (request.method === "OPTIONS") {
      return empty(204);
    }
    if (request.method !== "GET") {
      return json(
        {
          error:
            "This catalog is read-only. Browsing does not include accounts, submissions, or moderation.",
        },
        405,
      );
    }

    try {
      if (path === "/" || path === "/health") {
        return json({ ok: true, service: "pixelthings-community" });
      }
      if (path === "/v1/works") {
        const works = await listWorks(env.CATALOG);
        console.log(JSON.stringify({ event: "catalog_list", count: works.length }));
        return json({ palette: "16", encoding: "px1-hex", works });
      }

      const detail = /^\/v1\/works\/([^/]+)$/.exec(path);
      if (detail) {
        const id = decodeURIComponent(detail[1]);
        if (!isWorkId(id)) return json({ error: "Not found." }, 404);
        const work = await getWork(env.CATALOG, id);
        if (!work) return json({ error: "Not found." }, 404);
        return json({ palette: "16", encoding: "px1-hex", work });
      }

      return json({ error: "Not found." }, 404);
    } catch (error) {
      console.error(
        JSON.stringify({
          event: "catalog_error",
          message: error instanceof Error ? error.message : "unknown",
        }),
      );
      return json({ error: "Catalog database is not ready." }, 500);
    }
  },
} satisfies ExportedHandler<Env>;
