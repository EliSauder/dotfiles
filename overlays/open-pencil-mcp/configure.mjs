import { randomBytes } from "node:crypto";
import * as fs from "node:fs";
import * as path from "node:path";
import { applyEdits, modify, parse, printParseErrorCode } from "jsonc-parser";

const [command, copilotHome, home] = process.argv.slice(2);
if (!command || !copilotHome || !home) {
  throw new Error("Expected MCP command, Copilot home, and home directory");
}

const updates = [];
for (const [file, server] of [
  [
    path.join(copilotHome, "mcp-config.json"),
    { type: "local", command, args: [] },
  ],
  [
    path.join(home, ".claude.json"),
    { type: "stdio", command, args: [] },
  ],
]) {
  let contents;
  let mode = 0o600;
  try {
    const stat = fs.lstatSync(file);
    if (!stat.isFile()) throw new Error(`${file} is not a regular file`);
    mode = stat.mode & 0o777;
    contents = fs.readFileSync(file, "utf8");
  } catch (error) {
    if (error.code !== "ENOENT") throw error;
    contents = "{}\n";
  }

  const errors = [];
  const config = parse(contents, errors, { allowTrailingComma: true });
  if (errors.length) {
    throw new Error(`${file}: ${printParseErrorCode(errors[0].error)} at offset ${errors[0].offset}`);
  }
  if (!config || typeof config !== "object" || Array.isArray(config)) {
    throw new Error(`${file}: expected a configuration object`);
  }
  if (
    config.mcpServers !== undefined &&
    (!config.mcpServers || typeof config.mcpServers !== "object" || Array.isArray(config.mcpServers))
  ) {
    throw new Error(`${file}: mcpServers must be an object`);
  }
  const existing = config.mcpServers?.["open-pencil"];
  if (existing !== undefined && (!existing || typeof existing !== "object" || Array.isArray(existing))) {
    throw new Error(`${file}: open-pencil server must be an object`);
  }
  let updated = contents;
  for (const [key, value] of Object.entries(server)) {
    if (JSON.stringify(existing?.[key]) === JSON.stringify(value)) continue;
    updated = applyEdits(updated, modify(updated, ["mcpServers", "open-pencil", key], value, {
      formattingOptions: { insertSpaces: true, tabSize: 2 },
    }));
  }
  if (updated === contents) continue;
  updates.push({ file, mode, updated });
}

for (const { file, mode, updated } of updates) {
  fs.mkdirSync(path.dirname(file), { recursive: true, mode: 0o700 });
  const temp = path.join(path.dirname(file), `.${path.basename(file)}.${randomBytes(8).toString("hex")}`);
  try {
    fs.writeFileSync(temp, updated, { flag: "wx", mode });
    fs.chmodSync(temp, mode);
    fs.renameSync(temp, file);
  } finally {
    try {
      fs.unlinkSync(temp);
    } catch (error) {
      if (error.code !== "ENOENT") throw error;
    }
  }
}
