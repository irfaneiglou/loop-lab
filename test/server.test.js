const test = require("node:test");
const assert = require("node:assert");
const { createServer } = require("../src/server");

async function withServer(run) {
  const server = createServer({ version: "abc123" });
  await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
  try {
    await run(`http://127.0.0.1:${server.address().port}`);
  } finally {
    server.closeAllConnections();
    server.close();
  }
}

test("health reports ok and the running version", () =>
  withServer(async (base) => {
    const res = await fetch(`${base}/health`);
    assert.strictEqual(res.status, 200);
    assert.strictEqual(await res.text(), '{"status":"ok","version":"abc123"}');
  }));

test("unknown paths return 404", () =>
  withServer(async (base) => {
    const res = await fetch(`${base}/nope`);
    assert.strictEqual(res.status, 404);
  }));
