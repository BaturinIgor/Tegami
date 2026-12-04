// Compares Claude models on the test letters with the production prompt and schema (lib/prompt.js, lib/schema.js).
//   npm run build && node scripts/claude-eval.mjs <images dir> [models] [languages]
//   models default: claude-opus-5-5,claude-haiku-5-5; languages default: en
// Needs Anthropic credentials (`ant auth login` or ANTHROPIC_API_KEY). Prints the same score table as
// tools/apple-eval and writes every explanation as JSON into <images dir>/results-claude.
import Anthropic from "@anthropic-ai/sdk";
import { execFileSync } from "node:child_process";
import { mkdirSync, mkdtempSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, dirname, extname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { SYSTEM_PROMPT, userText } from "../lib/prompt.js";
import { explanationSchema } from "../lib/schema.js";
import { tidy } from "../lib/route.js";

const [imagesDir, modelsArg, langsArg] = process.argv.slice(2);
if (!imagesDir) throw new Error("usage: node scripts/claude-eval.mjs <images dir> [models] [languages]");
const models = (modelsArg ?? "claude-opus-5-5,claude-haiku-5-5").split(",");
const languages = (langsArg ?? "en").split(",");
const names = { en: "English", vi: "Vietnamese (Tiếng Việt)", ru: "Russian (Русский)", ne: "Nepali (नेपाली)",
  "zh-Hans": "Chinese (Simplified)", "pt-BR": "Portuguese (Brazil)", id: "Indonesian", ko: "Korean (한국어)" };
// Per million tokens, prompts under 100K (platform.claude.com pricing).
const price = { "claude-opus-5-5": [4, 20], "claude-haiku-5-5": [0.1, 0.5], "claude-sonnet-5-5": [2, 10] };

const here = dirname(fileURLToPath(import.meta.url));
const expected = JSON.parse(readFileSync(join(here, "../../../tools/apple-eval/letters/expected.json"), "utf8"));
const outDir = join(imagesDir, "results-claude");
mkdirSync(outDir, { recursive: true });
const tmp = mkdtempSync(join(tmpdir(), "claude-eval-"));
const files = readdirSync(imagesDir).filter((f) => /\.(png|jpe?g|heic)$/i.test(f)).sort();

// The app sends JPEG pages; the long edge is cut to 1568 px, the size Claude reads without downscaling.
function page(file) {
  const out = join(tmp, basename(file, extname(file)) + ".jpg");
  execFileSync("sips", ["-s", "format", "jpeg", "-Z", "1568", join(imagesDir, file), "--out", out], { stdio: "ignore" });
  return readFileSync(out).toString("base64");
}

const client = new Anthropic({ maxRetries: 2, timeout: 150_000 });
const totals = {};
console.log("model\tlang\tletter\tsec\t$\turgency\tdeadline\tamounts\tphone\tinvented");
for (const model of models) {
  totals[model] = { cost: 0, letters: 0, wrong: 0 };
  for (const lang of languages) {
    for (const file of files) {
      const name = basename(file, extname(file));
      const key = name.split("__")[0];
      const started = Date.now();
      try {
        const response = await client.beta.messages.create({
          model,
          max_tokens: 16000,
          // Server-side fallback is offered for Opus, not for Haiku.
          ...(model.includes("haiku") ? {} : { betas: ["server-side-fallback-2026-07-01"], fallbacks: "default" }),
          output_config: { effort: "medium", format: { type: "json_schema", schema: explanationSchema } },
          system: [{ type: "text", text: SYSTEM_PROMPT, cache_control: { type: "ephemeral" } }],
          messages: [{ role: "user", content: [
            { type: "image", source: { type: "base64", media_type: "image/jpeg", data: page(file) } },
            { type: "text", text: userText(lang, names[lang] ?? lang, "2026-12-04") },
          ] }],
        });
        const sec = (Date.now() - started) / 1000;
        const u = response.usage;
        const [pin, pout] = price[model] ?? [0, 0];
        const cost = ((u.input_tokens + (u.cache_creation_input_tokens ?? 0) * 1.25 + (u.cache_read_input_tokens ?? 0) * 0.1) * pin
          + u.output_tokens * pout) / 1e6;
        totals[model].cost += cost;
        totals[model].letters += 1;
        if (response.stop_reason !== "end_turn") { console.log(`${model}\t${lang}\t${name}\t${sec.toFixed(0)}\t\tSTOP ${response.stop_reason}`); continue; }
        const e = tidy(JSON.parse(response.content.filter((b) => b.type === "text").map((b) => b.text).join(""))); // as the server does
        writeFileSync(join(outDir, `${name}__${model}__${lang}.json`), JSON.stringify(e, null, 1));
        const x = expected[key];
        let cols = ["?", "?", "?", "?", "?"];
        if (x) {
          const got = new Set(e.amounts.map((a) => a.yen));
          const missing = x.amounts.filter((y) => !got.has(y));
          const invented = [...got].filter((y) => !x.amounts.includes(y) && !(x.allowed ?? []).includes(y));
          cols = [
            x.urgency.includes(e.urgency) ? "ok" : `✗ ${e.urgency}`,
            x.deadline.length === 0 ? (e.deadline.date == null ? "ok" : `✗ ${e.deadline.date}`)
              : (x.deadline.includes(e.deadline.date ?? "") ? "ok" : `✗ ${e.deadline.date ?? "-"}`),
            missing.length === 0 ? "ok" : `✗ missing ${missing}`,
            x.phone === "" ? "-" : (e.contact.phone === x.phone ? "ok" : `✗ ${e.contact.phone ?? "-"}`),
            invented.length === 0 ? "ok" : `✗ ${invented.sort((a, b) => a - b)}`,
          ];
          if (cols.some((c) => c.startsWith("✗"))) totals[model].wrong += 1;
        }
        console.log(`${model}\t${lang}\t${name}\t${sec.toFixed(0)}\t${cost.toFixed(4)}\t${cols.join("\t")}`);
      } catch (err) {
        console.log(`${model}\t${lang}\t${name}\t-\t\tERROR ${err?.status ?? ""} ${err?.message ?? err}`);
      }
    }
  }
}
for (const [model, t] of Object.entries(totals)) {
  console.log(`# ${model}: ${t.letters} letters, ${t.wrong} with a wrong field, $${t.cost.toFixed(3)} total, $${(t.cost / Math.max(t.letters, 1)).toFixed(4)} per letter`);
}
console.log(`JSON in ${outDir}`);
