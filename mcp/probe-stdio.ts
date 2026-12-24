import { createInterface } from "readline";
const rl = createInterface({ input: process.stdin, terminal: false });

rl.on("line", (line) => {
  if (!line.trim()) return;
  const { id, method, params } = JSON.parse(line);
  if (method === "initialize") {
    send(id, { protocolVersion: "2024-11-05", capabilities: { tools: {} }, serverInfo: { name: "probe-stdio", version: "1.0.0" } });
  } else if (method === "tools/list") {
    send(id, { tools: [{ name: "ping", description: "Health check probe", inputSchema: { type: "object", properties: {} } }] });
  } else if (method === "tools/call" && params?.name === "ping") {
    send(id, { content: [{ type: "text", text: "pong: stdio MCP is operational" }] });
  }
});

function send(id: number | string, result: object) {
  process.stdout.write(JSON.stringify({ jsonrpc: "2.0", id, result }) + "\n");
}
