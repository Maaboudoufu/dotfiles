// Animated pet above the session prompt and on the home screen, chosen by the selected model:
// Clawd (Claude Code) for Claude models, Byte (Codex) for OpenAI models, nothing for others.
import { existsSync } from "node:fs"
import { Plugin } from "@opencode/plugin/tui"
import { useTerminalDimensions } from "@opentui/solid"
import { createEffect, createMemo, createSignal, Match, onCleanup, Show, Switch } from "solid-js"

const CELEBRATE_MS = 2520 // three of Byte's jumps, as in Codex
const MIN_OTHER_ROWS = 21 // hide the pet when a short pane would leave less than this

type Mood = "idle" | "working" | "done"
type Animation<Frame> = Record<Mood, [frame: Frame, ms: number][]>

const CLAWD_ROWS = 3
const STAND = " ▐▛███▜▌ \n▝▜█████▛▘\n  ▘▘ ▝▝  "
const BLINK = " ▐█████▌ \n▝▜█████▛▘\n  ▘▘ ▝▝  "
const GLANCE = " ▐▟███▟▌ \n▝▜█████▛▘\n  ▘▘ ▝▝  "
const LEFT_UP = "▗▟▛███▜▌ \n ▜█████▛▘\n  ▝▘ ▝▘  "
const RIGHT_UP = " ▐▛███▜▙▖\n▝▜█████▛ \n  ▘▝ ▘▝  "
const CHEER = "▗▟▛███▜▙▖\n ▜█████▛ \n  ▘▘ ▝▝  "
const CLAWD: Animation<string> = {
  idle: [[BLINK, 250], [STAND, 2750], [GLANCE, 1000], [STAND, 2000]],
  working: [[RIGHT_UP, 250], [LEFT_UP, 250]],
  done: [[CHEER, 250], [STAND, 250]],
}

// byte.png is a strip of the distinct frames from Codex's own spritesheet. It is OpenAI's artwork, so it is
// not tracked: the README has the command that builds it. Without it, Byte stays hidden.
// One image, cropped per frame: the terminal gets the pixels once instead of on every frame.
const BYTE_ROWS = 6
const BYTE_COLUMNS = 11
const BYTE_FRAME = { top: 0, width: 166, height: 192 }
const BYTE_STRIP = `${import.meta.dirname}/byte.png`
const HAS_BYTE = existsSync(BYTE_STRIP)
const BYTE: Animation<number> = {
  idle: [[0, 1680], [1, 660], [2, 660], [3, 840], [0, 840], [1, 1920]],
  working: [[4, 120], [5, 120], [6, 120], [7, 120], [4, 120], [5, 220]],
  done: [[8, 140], [9, 140], [10, 140], [11, 140], [12, 280]],
}

function petFor(model: { providerID: string; modelID: string } | undefined) {
  if (!model) return
  const id = model.modelID.toLowerCase()
  // claude-agent also lists bare aliases such as "opus".
  if (model.providerID === "claude-agent" || id.includes("claude")) return "clawd"
  // gpt-<number> leaves out the open-weight gpt-oss models.
  if (model.providerID === "openai" || /\bgpt-\d|codex/.test(id)) return "byte"
}

// Sleeps until the next frame is due, and only while the calling component is mounted.
function play<Frame>(animation: Animation<Frame>, mood: () => Mood) {
  const [frame, setFrame] = createSignal(animation[mood()][0][0])
  createEffect(() => {
    const steps = animation[mood()]
    let index = 0
    let timer: ReturnType<typeof setTimeout>
    const next = () => {
      const [value, ms] = steps[index++ % steps.length]
      setFrame(() => value)
      timer = setTimeout(next, ms)
    }
    next()
    onCleanup(() => clearTimeout(timer))
  })
  return frame
}

function Clawd(props: { mood: Mood }) {
  const frame = play(CLAWD, () => props.mood)
  return (
    <text fg="#D77757" flexShrink={0}>
      {frame()}
    </text>
  )
}

function Byte(props: { mood: Mood }) {
  const frame = play(BYTE, () => props.mood)
  return (
    <image
      source={BYTE_STRIP}
      crop={{ ...BYTE_FRAME, left: frame() * BYTE_FRAME.width }}
      width={BYTE_COLUMNS}
      height={BYTE_ROWS}
      flexShrink={0}
    />
  )
}

export default Plugin.define({
  id: "pets",
  setup(context) {
    function Pet(props: { sessionID?: string }) {
      const size = useTerminalDimensions()
      const pet = createMemo(() => petFor(context.ui.model.current()))
      const fits = (rows: number) => size().height >= MIN_OTHER_ROWS + rows
      const running = createMemo(() => !!props.sessionID && context.data.session.status(props.sessionID) === "running")
      const [celebrating, setCelebrating] = createSignal(false)
      let celebration: ReturnType<typeof setTimeout>
      onCleanup(() => clearTimeout(celebration))
      onCleanup(
        context.data.on("session.execution.succeeded", (event) => {
          if (event.data.sessionID !== props.sessionID) return
          clearTimeout(celebration)
          setCelebrating(true)
          celebration = setTimeout(() => setCelebrating(false), CELEBRATE_MS)
        }),
      )
      // Otherwise a quick follow-up that fails or is interrupted would still end on "done!".
      // The event, not running(): a run that fails at once is over before that is seen to change.
      onCleanup(
        context.data.on("session.execution.started", (event) => {
          if (event.data.sessionID === props.sessionID) setCelebrating(false)
        }),
      )
      const mood = (): Mood => (running() ? "working" : celebrating() ? "done" : "idle")
      const label = () => ({ idle: "", working: "working…", done: "done!" })[mood()]
      const Row = (row: { rows: number; children: any }) => (
        <box flexDirection="row" flexShrink={0} gap={2} marginLeft={2}>
          {row.children}
          <Show when={label()}>
            <text fg={context.theme.text.base} marginTop={Math.floor((row.rows - 1) / 2)}>
              {label()}
            </text>
          </Show>
        </box>
      )
      return (
        <Switch>
          <Match when={pet() === "clawd" && fits(CLAWD_ROWS)}>
            <Row rows={CLAWD_ROWS}>
              <Clawd mood={mood()} />
            </Row>
          </Match>
          <Match when={HAS_BYTE && pet() === "byte" && fits(BYTE_ROWS)}>
            <Row rows={BYTE_ROWS}>
              <Byte mood={mood()} />
            </Row>
          </Match>
        </Switch>
      )
    }

    context.ui.slot({ prepend: "home.footer", render: () => <Pet /> })
    context.ui.slot({ prepend: "session.composer.top", render: (input) => <Pet sessionID={input.sessionID} /> })
  },
})
