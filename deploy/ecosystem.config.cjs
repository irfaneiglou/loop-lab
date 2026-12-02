const path = require("node:path");

const { APP_NAME, APP_DIR, APP_PORT } = process.env;

module.exports = {
  apps: [
    {
      name: APP_NAME,
      cwd: APP_DIR,
      // Goes through the "current" symlink, so a restart picks up the active release.
      script: path.join(APP_DIR, "current", "src", "start.js"),
      env: { NODE_ENV: "production", HOST: "127.0.0.1", PORT: APP_PORT },
    },
  ],
};
