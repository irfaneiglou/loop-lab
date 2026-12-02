// Process entry point (run by PM2). Kept apart from server.js so tests can import the server.
const fs = require("node:fs");
const path = require("node:path");
const { createServer } = require("./server");

// The deploy writes REVISION into each release; it is absent in a development checkout.
function readRevision() {
  try {
    return fs.readFileSync(path.join(__dirname, "..", "REVISION"), "utf8").trim();
  } catch {
    return "unknown";
  }
}

const port = Number(process.env.PORT || 3000);
const host = process.env.HOST || "127.0.0.1";
const server = createServer({ version: readRevision() });

server.listen(port, host, () => console.log(`loop-lab listening on ${host}:${port}`));

for (const signal of ["SIGINT", "SIGTERM"]) {
  process.on(signal, () => {
    server.close(() => process.exit(0));
    server.closeAllConnections();
  });
}
