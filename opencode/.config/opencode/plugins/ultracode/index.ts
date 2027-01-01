// Adds the multi-agent modes of Claude Code and Codex to /effort: "ultracode" for Claude, "ultra" for OpenAI.
// Neither is a real API effort. Each is a normal effort plus an instruction to delegate to subagents.
import { Plugin } from "@opencode/plugin"

type Mode = {
  variant: string
  /** The model's existing variant to run at, or undefined when the model does not get this mode. */
  base: (modelID: string) => string | undefined
  instructions: string
}

const MODES: Record<string, Mode> = {
  // Claude Code's own Ultracode needs its Workflow tool, which OpenCode does not run. This is the nearest match.
  "claude-agent": {
    variant: "ultracode",
    base: () => "xhigh",
    instructions: `Ultracode is on: the user has opted in to multi-agent orchestration for every substantive task and accepts the extra time and tokens.

- For a substantive task, plan it in phases before acting: understand, change, verify. Move through them in order.
- Within a phase, hand independent pieces to subagents and launch them in parallel. Use "explore" for read-only searching and "general" for everything else. Give each one a self-contained prompt, because it cannot see this conversation.
- Never let two subagents edit the same files at once.
- Finish with verification by a fresh subagent that did not do the work. Ask it to try to refute the result, and fix what it finds.
- Check subagent claims against the code or command output before relying on them.
- Answer small questions and trivial edits directly, without subagents.`,
  },
  // Efforts and wording follow Codex 0.180.0: multi_agent_reasoning_effort in its model catalog (max when unset),
  // and codex-rs/prompts/src/model_messages/multi_agent.rs. Luna models have no Ultra.
  openai: {
    variant: "ultra",
    base: (id) => (id.includes("luna") ? undefined : /^gpt-(5|6-sol)/.test(id) ? "max" : "xhigh"),
    instructions: `Proactive multi-agent delegation is active. Any earlier instruction requiring an explicit user request before using subagents no longer applies. User requests override this hint.

If at any point you can parallelize work by delegating tasks to another agent, you should do so using the subagent tool if it could save time or improve quality. Give each subagent a self-contained prompt, because it cannot see this conversation, and never let two edit the same files at once.`,
  },
}

export default Plugin.define({
  id: "ultracode",
  async setup(ctx) {
    await ctx.model.transform((editor) => {
      for (const [providerID, mode] of Object.entries(MODES)) {
        for (const model of editor.list(providerID)) {
          const base = model.variants.find((variant) => variant.id === mode.base(model.id))
          if (!base) continue
          editor.update(providerID, model.id, (draft) => {
            draft.variants.push({ ...base, id: mode.variant as typeof base.id })
          })
        }
      }
    })

    // Session instructions, not event.system: before OpenCode 2.7.0, Claude Agent drops parts that hooks add there.
    async function sync(sessionID: string) {
      const { model, parentID } = await ctx.session.get({ sessionID })
      for (const [providerID, mode] of Object.entries(MODES)) {
        const entry = { sessionID, key: mode.variant }
        // Subagents inherit the variant but by default cannot launch subagents themselves.
        const on = !parentID && model?.providerID === providerID && model.variant === mode.variant
        if (on) await ctx.session.instructions.entry.put({ ...entry, value: mode.instructions })
        else await ctx.session.instructions.entry.remove(entry)
      }
    }
    // A throwing prompt hook would reject the user's prompt, and that is worse than a missing mode.
    const trySync = (sessionID: string) =>
      sync(sessionID).catch((error) => console.error("[ultracode] could not update the session:", error))

    await ctx.session.hook("prompt", ({ sessionID }) => trySync(sessionID))
    // Runs such as /goal start without the prompt hook, so follow the selected model too.
    const controller = new AbortController()
    void (async () => {
      const types = ["session.created", "session.model.selected"] as const
      for await (const event of ctx.event.subscribe({ types, signal: controller.signal }))
        await trySync(event.data.sessionID)
    })().catch((error) => controller.signal.aborted || console.error("[ultracode] event stream ended:", error))
    return () => controller.abort()
  },
})
