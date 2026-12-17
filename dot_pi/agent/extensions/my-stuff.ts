import { existsSync, readFileSync } from "node:fs";
import { basename, join, resolve } from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const PONYTAIL = readFileSync(new URL("./ponytail.md", import.meta.url), "utf8");
const CAVEMAN = readFileSync(new URL("./caveman.md", import.meta.url), "utf8");

export default function (pi: ExtensionAPI) {
  pi.registerCommand("exportdesktop", {
    description: "Export current session to Desktop with an optional filename (without extension)",
    handler: async (args, ctx) => {
      const sessionFile = ctx.sessionManager.getSessionFile();
      const outputName = args.trim();

      if (outputName && basename(outputName) !== outputName) {
        ctx.ui.notify("Export filename must not include a path.", "error");
        return;
      }

      if (!sessionFile) {
        ctx.ui.notify("Cannot export an unsaved session.", "error");
        return;
      }

      const desktop = await pi.exec("wslupath", ["-D"]);
      const outputDir = desktop.stdout.trim();
      if (desktop.code !== 0 || desktop.killed || desktop.truncated || !outputDir) {
        ctx.ui.notify(
          `Could not find the Desktop directory: ${desktop.stderr.trim() || "wslupath -D failed"}`,
          "error",
        );
        return;
      }

      const outputPath = join(outputDir, `${outputName || basename(sessionFile, ".jsonl")}.html`);
      const result = await pi.exec("pi", ["--export", sessionFile, outputPath], { cwd: ctx.cwd });
      if (result.code !== 0 || result.killed || result.truncated) {
        ctx.ui.notify(
          `Session export failed: ${result.stderr.trim() || "pi --export failed"}`,
          "error",
        );
        return;
      }

      ctx.ui.notify(`Session exported to ${outputPath}`, "info");
    },
  });

  pi.on("input", (event, ctx) => {
    if (event.source === "interactive" && event.text.trim() === "exit") {
      ctx.shutdown();
      return { action: "handled" };
    }
  });

  pi.on("before_agent_start", (event, ctx) => {
    const personalPath = resolve(ctx.cwd, "PERSONAL.md");

    if (existsSync(personalPath)) {
      event.systemPromptOptions.sections["my-personal-instructions"] = readFileSync(
        personalPath,
        "utf8",
      );
    }

    event.systemPromptOptions.sections.ponytail = PONYTAIL;
    event.systemPromptOptions.sections.caveman = CAVEMAN;
  });
}
