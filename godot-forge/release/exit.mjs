// Plays a finished build for a moment and shuts it, a few times over: by the menu, by the window's own cross, and straight from the first page.
//   node godot-forge/release/exit.mjs <the game's .exe or binary> [--times 3] [--headless]
// It works on Windows too. The saves of these runs go to a folder of their own that is thrown away; the build is left as it was.
import { spawnSync } from "node:child_process"
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync, unlinkSync, mkdirSync } from "node:fs"
import { tmpdir } from "node:os"
import { dirname, join, resolve } from "node:path"
const a = process.argv.slice(2), exe = resolve(a.find((x, i) => !x.startsWith("--") && a[i - 1] !== "--times") ?? "")
const times = Number(a[a.indexOf("--times") + 1] * (a.includes("--times") ? 1 : 0)) || 3
if (!existsSync(exe)) throw Error("node exit.mjs <built game>")
const over = join(dirname(exe), "override.cfg")
if (existsSync(over)) throw Error("there is an override.cfg beside the game already: " + over)
const home = mkdtempSync(join(tmpdir(), "moshi-exit-"))
for (const d of ["Roaming", "Local", "data"]) mkdirSync(join(home, d))
const env = { ...process.env, APPDATA: join(home, "Roaming"), LOCALAPPDATA: join(home, "Local"), XDG_DATA_HOME: join(home, "data") }
const plays = `[autoload]\nWalk="*res://everything.gd"\n[application]\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name="MoshiIslandExitCheck"\n`
let bad = 0, nth = 0
try {
  for (const [name, cfg, args] of [["after playing, by the menu", plays, []], ["after playing, by the window's cross", plays, ["cross"]], ["from the first page", "", ["--quit-after", "60"]]].filter(q => !(a.includes("--headless") && q[2][0] === "cross"))) // there is no window to cross
    for (let i = 0; i < times; i++) {
      if (cfg) writeFileSync(over, cfg); else if (existsSync(over)) unlinkSync(over)
      const book = join(home, `log-${++nth}.txt`) // a game with a window says nothing on Windows; what it writes down is read instead
      const r = spawnSync(exe, ["--log-file", book, ...(a.includes("--headless") ? ["--headless"] : []), ...args.filter(x => x !== "cross")], { env: { ...env, MOSHI_EXIT: args[0] ?? "" }, encoding: "utf8", timeout: a.includes("--headless") ? 90000 : 400000, maxBuffer: 1 << 26 })
      const said = [r.stdout ?? "", r.stderr ?? "", existsSync(book) ? readFileSync(book, "utf8") : ""].join("\n"), played = !cfg || /^played\s*$/m.test(said)
      const odd = said.split("\n").filter(l => /SCRIPT ERROR|corruption|leaked at exit|in use at exit|Pages in use/.test(l))
      const fine = r.status === 0 && played && !odd.some(l => /SCRIPT ERROR|corruption/.test(l))
      bad += !fine
      console.log(fine ? "  ok   " : "PROBLEM", name, "exit", r.status === null ? r.signal : r.status > 255 ? "0x" + r.status.toString(16) : r.status, played ? "" : existsSync(book) ? "did not finish playing" : "did not finish playing, and wrote no log", odd.length ? "\n        " + odd.slice(0, 8).join("\n        ") : "")
    }
} finally {
  if (existsSync(over)) unlinkSync(over)
  rmSync(home, { recursive: true, force: true })
}
console.log("problems", bad)
process.exit(bad ? 1 : 0)
