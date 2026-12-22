// Compare the Zen state after every step with the actual browser game functions.
const fs = require("node:fs");
const vm = require("node:vm");
const { execFileSync } = require("node:child_process");

const source = fs.readFileSync("web/game.js", "utf8");
function section(start, end) {
  const first = source.indexOf(start);
  const last = source.indexOf(end, first);
  if (first < 0 || last < 0) throw new Error(`Browser section not found: ${start}`);
  return source.slice(first, last);
}

const browser = [
  section("const DATA_1220 =", "// DATA 1230"),
  section("function buildHillProfile()", "const JUDGE_COUNTRY_CODES"),
  section("function clampIndex(", "// ---------------------------------------------------------------------------\n// Game state"),
  section("function recordMark(", "// line 460"),
  `
  const statusEl = {};
  const input = { raise: false, lower: false, jump: false };
  const t = value => value;
  function setSkiAngle() {}
  function stanceAngle() { return 0; }
  function updateStance() {}
  function finishJump() { phase = "result"; }
  let phase = "approach", x = 4, H = 0, K = 0, ST = 1, S = 0;
  let triggered = false, E = 0, PK = 0;
  let L0 = 1, L1 = 0, L4 = 0, LM = 0, prevMark = 0, lastMark = 0;
  let skierX = 4, skierY = M[4] - 17, skierSprite = 10;
  let crashZ = 0, landingZ = 0, runoutX = 0, crashLandX = 0, crashKneeOffset = 0;
  const output = [];
  for (let frame = 0; frame < 500; frame++) {
    if (scenario !== "missed" && phase === "approach" && x === 65) takeOff();
    input.raise = input.lower = input.jump = false;
    if (phase === "flight") {
      if (scenario === "flightfall") input.lower = true;
      else if (scenario === "clean" || scenario === "touchdownfall") {
        if (S < 3) input.lower = true;
        else if (scenario === "clean" && x >= 115 && S > 2) input.raise = true;
      }
    } else if (phase === "runout") {
      if (runoutX < 205) input.lower = true;
      else if (runoutX < 215) input.raise = true;
      else input.jump = true;
    }
    if (phase === "approach") stepApproach();
    else if (phase === "flight") stepFlight();
    else if (phase === "tail") stepCrashSlide();
    else if (phase === "landing") stepLanding();
    else if (phase === "runout") stepRunout();
    else if (phase === "crash-land") stepCrashLand();
    if (phase === "result") { output.push("result"); break; }
    const mapped = phase === "tail" ? "crash" : phase === "crash-land" ? "crash_land" : phase;
    output.push([mapped, x, skierX, skierY.toFixed(5), skierSprite, S, H, K.toFixed(5),
                 L0, L1, L4, LM, PK].join(","));
  }
  output.join("\\n");
  `,
].join("\n");

const lua = process.env.LUA51 || "lua5.1";
for (const scenario of ["clean", "flightfall", "touchdownfall", "missed"]) {
  const expected = vm.runInNewContext(browser, { scenario }).split("\n");
  const actual = execFileSync(lua, ["zen/test_trace.lua", scenario], { encoding: "utf8" }).trim().split("\n");
  const length = Math.max(expected.length, actual.length);
  for (let i = 0; i < length; i++) {
    if (expected[i] !== actual[i]) {
      throw new Error(`${scenario}, step ${i + 1}:\nbrowser: ${expected[i]}\nzen:     ${actual[i]}`);
    }
  }
}
console.log("Browser/Zen frame-by-frame state parity passed");
