// Records OpenCode sessions in agentmemory and brings relevant memories back.
// The capture code comes from the global npm package, so updating that updates this:
//   npm install -g @agentmemory/agentmemory
import { spawn } from "node:child_process"
import { realpathSync } from "node:fs"
import { homedir } from "node:os"
import { resolve } from "node:path"

const HEALTH_URL = "http://localhost:3111/agentmemory/livez"
const cli = Bun.which("agentmemory")

async function startServer(command: string) {
  const running = await fetch(HEALTH_URL, { signal: AbortSignal.timeout(2000) }).then((r) => r.ok, () => false)
  if (running) return
  // Run from home: agentmemory would otherwise pick up a project's ./data folder.
  spawn(command, { cwd: homedir(), detached: true, stdio: "ignore" })
    .on("error", (error) => console.error("[agentmemory] server failed to start:", error))
    .on("exit", (code) => code && console.error("[agentmemory] server exited with code", code))
    .unref()
}

// OpenCode sets plugins up once per project, but only one server is needed.
// Forgotten after a minute, so a server that died is started again by the next project.
let started: Promise<void> | undefined
function ensureServer(command: string) {
  if (!started) {
    started = startServer(command)
    setTimeout(() => (started = undefined), 60_000).unref()
  }
  return started
}

export default {
  id: "agentmemory",
  async setup(ctx: unknown) {
    if (!cli) return console.error("[agentmemory] not installed. Run: npm install -g @agentmemory/agentmemory")
    await ensureServer(cli)
    const capture = resolve(realpathSync(cli), "../../plugin/opencode/agentmemory-capture.ts")
    const plugin = await import(capture)
    return plugin.default.setup(ctx)
  },
}
