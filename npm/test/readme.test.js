const { test } = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const root = path.resolve(__dirname, "..");

test("the package readme ships and says how to install, log in and where the docs are", () => {
  const readme = fs.readFileSync(path.join(root, "README.md"), "utf8");
  assert.ok(readme.length > 0, "README.md is empty");
  for (const needle of ["npm install -g --prefix ~/.local @xenoci/box", "box login", "https://docs.xenobox.dev", "box build", "box test", "box mcp"]) {
    assert.ok(readme.includes(needle), "README.md is missing: " + needle);
  }
  const pkg = JSON.parse(fs.readFileSync(path.join(root, "package.json"), "utf8"));
  assert.ok(pkg.files.includes("README.md"), "package.json files omits README.md, so npm publish drops it");
});
