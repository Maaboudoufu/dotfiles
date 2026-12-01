#!/usr/bin/env node
// Plays <name>.json frames (default: ghostty, the ghosttime frames) over fastfetch's logo (rows 2.., col 1) at 30ms/frame, like ghosttime.
// Runs in the background; the shell kills it on the next command (see ~/.zshrc).
const fs = require("fs");
const frames = JSON.parse(fs.readFileSync(`${__dirname}/${process.argv[2] || "ghostty"}.json`, "utf8"));
const TOP = 2, MS = 30, N = frames.length, ppid = process.ppid, start = Date.now();

// Precompute one buffer per frame holding only the rows that differ from the previous frame.
const bufs = frames.map((f, i) => {
  const prev = frames[(i + N - 1) % N];
  const rows = f.map((l, r) => l === prev[r] ? "" : `\x1b[${TOP + r};1H${l}`).join("");
  return rows && Buffer.from("\x1b7" + rows + "\x1b8");
});
const full = i => Buffer.from("\x1b7" + frames[i].map((l, r) => `\x1b[${TOP + r};1H${l}`).join("") + "\x1b8");

const stop = () => process.exit(0);
["SIGTERM", "SIGHUP", "SIGINT"].forEach(s => process.on(s, stop));
process.stdout.on("error", stop); // terminal closed

let last = -1, tick = 0;
(function loop() {
  if (++tick % 33 === 0) try { process.kill(ppid, 0); } catch { stop(); } // shell gone (~1/s)
  const t = Date.now() - start, i = Math.floor(t / MS) % N;
  if (i !== last) {
    // A skipped frame means the diff chain broke; redraw in full.
    const b = i === (last + 1) % N ? bufs[i] : full(i);
    if (b) fs.writeSync(1, b);
    last = i;
  }
  setTimeout(loop, MS - (t % MS)); // wake at the next frame boundary, no drift
})();
