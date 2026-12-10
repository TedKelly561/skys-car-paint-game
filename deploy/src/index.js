// Serves the game files from KV storage. The big engine file is stored
// brotli-compressed and sent as-is.
const TYPES = {
  html: "text/html; charset=utf-8", js: "text/javascript", json: "application/json",
  png: "image/png", wasm: "application/wasm", pck: "application/octet-stream",
};

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    let key = url.pathname.slice(1) || "index.html";
    const body = await env.FILES.get(key, "stream");
    if (!body) return new Response("Not found", { status: 404 });
    const headers = {
      "Content-Type": TYPES[key.split(".").pop()] || "application/octet-stream",
      // Only the engine file is cached; everything else is always fetched fresh so updates show up at once.
      "Cache-Control": key === "index.wasm" ? "public, max-age=86400" : "no-cache, no-store, must-revalidate",
    };
    if (key === "index.wasm") {
      headers["Content-Encoding"] = "br";
      return new Response(body, { headers, encodeBody: "manual" });
    }
    return new Response(body, { headers });
  },
};
