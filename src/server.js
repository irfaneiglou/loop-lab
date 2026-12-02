const http = require("node:http");

function createServer({ version = "unknown" } = {}) {
  return http.createServer((req, res) => {
    const path = req.url.split("?")[0];
    const found = path === "/health" && (req.method === "GET" || req.method === "HEAD");
    const body = found ? { status: "ok", version } : { error: "not found" };
    res.writeHead(found ? 200 : 404, { "Content-Type": "application/json" });
    res.end(JSON.stringify(body));
  });
}

module.exports = { createServer };
