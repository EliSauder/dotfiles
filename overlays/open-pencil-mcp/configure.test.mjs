import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import * as fs from "node:fs";
import * as os from "node:os";
import * as path from "node:path";
import { test } from "node:test";

const configure = process.env.OPEN_PENCIL_CONFIGURE_MCP;
const command = "/nix/store/example/bin/openpencil-mcp";

function fixture(t) {
  const home = fs.mkdtempSync(path.join(os.tmpdir(), "open-pencil-mcp-test-"));
  t.after(() => fs.rmSync(home, { recursive: true, force: true }));
  const copilotHome = path.join(home, "custom-copilot");
  return { home, copilotHome, args: [command, copilotHome, home] };
}

test("merges existing configurations without removing other servers or comments", (t) => {
  const { home, copilotHome, args } = fixture(t);
  fs.mkdirSync(copilotHome);
  const copilot = path.join(copilotHome, "mcp-config.json");
  const claude = path.join(home, ".claude.json");
  fs.writeFileSync(copilot, '{\n  // keep this comment\n  "mcpServers": { "other": { "command": "other" }, "open-pencil": { "env": { "CUSTOM": "value" }, "command": "old" }, },\n}\n', { mode: 0o640 });
  fs.writeFileSync(claude, JSON.stringify({ setting: true, mcpServers: { other: { command: "other" } } }));

  execFileSync(configure, args);
  const text = fs.readFileSync(copilot, "utf8");
  assert.match(text, /\/\/ keep this comment/);
  assert.match(text, /"other":\s*\{\s*"command":\s*"other"\s*\}/);
  assert.match(text, /"CUSTOM":\s*"value"/);
  assert.match(text, /"command": "\/nix\/store\/example\/bin\/openpencil-mcp"/);
  assert.equal(fs.statSync(copilot).mode & 0o777, 0o640);
  const parsedClaude = JSON.parse(fs.readFileSync(claude, "utf8"));
  assert.equal(parsedClaude.setting, true);
  assert.equal(parsedClaude.mcpServers.other.command, "other");
  assert.deepEqual(parsedClaude.mcpServers["open-pencil"], { type: "stdio", command, args: [] });

  execFileSync(configure, args);
  assert.equal(fs.readFileSync(copilot, "utf8"), text);
});

test("creates missing configurations with private permissions", (t) => {
  const { home, copilotHome, args } = fixture(t);
  execFileSync(configure, args);
  for (const file of [path.join(copilotHome, "mcp-config.json"), path.join(home, ".claude.json")]) {
    assert.equal(JSON.parse(fs.readFileSync(file, "utf8")).mcpServers["open-pencil"].command, command);
    assert.equal(fs.statSync(file).mode & 0o777, 0o600);
  }
});

test("rejects malformed configuration before modifying either file", (t) => {
  const { home, copilotHome, args } = fixture(t);
  fs.mkdirSync(copilotHome);
  const copilot = path.join(copilotHome, "mcp-config.json");
  const original = '{"mcpServers":{"other":{"command":"other"}}}';
  fs.writeFileSync(copilot, original);
  fs.writeFileSync(path.join(home, ".claude.json"), "{ broken");
  assert.notEqual(spawnSync(configure, args).status, 0);
  assert.equal(fs.readFileSync(copilot, "utf8"), original);
});
