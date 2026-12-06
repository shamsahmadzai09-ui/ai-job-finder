const JSON_HEADERS = {
  "content-type": "application/json; charset=utf-8",
  "cache-control": "no-store",
  "x-content-type-options": "nosniff"
};

function json(data, status = 200) {
  return new Response(JSON.stringify(data), { status, headers: JSON_HEADERS });
}

async function health(env) {
  let database = "not_configured";
  if (env.DB) {
    try {
      const row = await env.DB.prepare("SELECT 1 AS ok").first();
      database = row?.ok === 1 ? "connected" : "error";
    } catch {
      database = "error";
    }
  }
  return json({
    ok: database === "connected",
    service: "ai-job-finder-api",
    platform: "cloudflare-workers",
    database,
    timestamp: new Date().toISOString()
  }, database === "connected" ? 200 : 503);
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (url.pathname === "/api/health") {
      if (request.method !== "GET") {
        return json({ error: "method_not_allowed" }, 405);
      }
      return health(env);
    }

    if (url.pathname.startsWith("/api/")) {
      return json({ error: "not_found" }, 404);
    }

    return env.ASSETS.fetch(request);
  }
};
