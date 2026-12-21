import { basename, join } from "node:path";
import { tmpdir } from "node:os";
import { mkdtemp, rm } from "node:fs/promises";
import yargs from "yargs";
import { hideBin } from "yargs/helpers";

const helpContext = `
Examples:
  bun scripts/its.ts issue 123
  bun scripts/its.ts --json issue 123
  bun scripts/its.ts list
  bun scripts/its.ts --json list --status '*'
  bun scripts/its.ts download 456
  bun scripts/its.ts --json time 123 --hours 1.5 --activity Development --comment 'Fixed the bug'

Agent workflow:
  1. Read issue to get description, comments/history, and attachment metadata.
  2. Download each relevant attachment by its attachment ID; JSON output gives its local path.
  3. Inspect downloaded files before acting on issue details.
  4. Log time only when requested, with an issue ID and positive hours.

Output:
  Human mode is default. Add --json for machine-readable JSON on stdout.
  JSON issue/list/time output is Redmine CLI JSON. JSON download output is
  {"id": 456, "filename": "error.png", "path": "/tmp/its-.../error.png"}.
  Human issue/list/time output uses Redmine CLI's human-readable format.

Requirements and safety:
  The Redmine CLI must be installed and authenticated with redmine auth login.
  This script delegates requests to redmine; it never accepts or exposes API keys.
  Read failures from stderr and stop on non-zero exit; do not retry writes blindly.
  The list command defaults to open issues assigned to the current user; use
  --status '*' to include every status. It fetches all matching issues.
  Download never overwrites an existing file and stores each file in a unique
  directory under /tmp. Time is a server-side write; verify issue and hours first.
`;

let action: (() => Promise<void>) | undefined;

const cli = yargs(hideBin(process.argv))
  .scriptName("its")
  .usage("Usage: bun scripts/its.ts [--json] <command>")
  .option("json", {
    type: "boolean",
    default: false,
    describe: "Use machine-readable JSON output for an AI agent",
  })
  .command(
    "issue <id>",
    "Read issue details, comments/history, and attachment metadata",
    (command) =>
      command.positional("id", {
        type: "number",
        demandOption: true,
        describe: "Redmine issue ID",
      }),
    (args) => {
      action = () => showIssue(args.id as number, args.json as boolean);
    },
  )
  .command(
    "list",
    "List issues assigned to the current user",
    (command) =>
      command
        .option("status", {
          type: "string",
          default: "open",
          describe: "Status filter: open, closed, *, or a status name/ID",
        })
        .option("limit", {
          type: "number",
          default: 0,
          describe: "Maximum results (0 means all)",
        }),
    (args) => {
      action = () => listIssues(args.status as string, args.limit as number, args.json as boolean);
    },
  )
  .command(
    "download <id>",
    "Download one issue attachment to a unique directory under /tmp",
    (command) =>
      command.positional("id", {
        type: "number",
        demandOption: true,
        describe: "Redmine attachment ID",
      }),
    (args) => {
      action = () => downloadAttachment(args.id as number, args.json as boolean);
    },
  )
  .command(
    "time <issue>",
    "Log hours against an issue",
    (command) =>
      command
        .positional("issue", {
          type: "number",
          demandOption: true,
          describe: "Redmine issue ID",
        })
        .option("hours", {
          type: "number",
          demandOption: true,
          describe: "Positive number of hours to log",
        })
        .option("activity", {
          type: "string",
          describe: "Time-entry activity name or ID",
        })
        .option("comment", {
          type: "string",
          describe: "Time-entry comment",
        })
        .option("date", {
          type: "string",
          default: "today",
          describe: "Date in YYYY-MM-DD format or today",
        })
        .check((args) => {
          if (!Number.isFinite(args.hours) || args.hours <= 0) {
            throw new Error("--hours must be a positive number");
          }
          return true;
        }),
    (args) => {
      action = () => logTime(args as TimeArgs);
    },
  )
  .demandCommand(1)
  .strict()
  .help()
  .epilog(helpContext);

interface TimeArgs {
  issue: number;
  hours: number;
  activity?: string;
  comment?: string;
  date: string;
  json: boolean;
}

await cli.parseSync();

if (action) {
  await action().catch((error: unknown) => {
    console.error(error instanceof Error ? error.message : error);
    process.exitCode = 1;
  });
}

async function runRedmine(args: string[]): Promise<string | undefined> {
  const child = Bun.spawn(["redmine", ...args], {
    stdout: "pipe",
    stderr: "inherit",
  });
  const output = await new Response(child.stdout).text();
  const exitCode = await child.exited;

  if (exitCode !== 0) {
    process.exitCode = exitCode;
    return undefined;
  }
  return output;
}

async function printRedmine(args: string[], json: boolean): Promise<void> {
  const output = await runRedmine(json ? [...args, "--output", "json"] : args);
  if (output !== undefined) process.stdout.write(output);
}

async function showIssue(id: number, json: boolean): Promise<void> {
  if (!Number.isSafeInteger(id) || id < 1) throw new Error("Issue ID must be a positive integer");
  await printRedmine(["issues", "get", String(id), "--journals", "--attachments"], json);
}

async function listIssues(status: string, limit: number, json: boolean): Promise<void> {
  if (!Number.isSafeInteger(limit) || limit < 0)
    throw new Error("--limit must be a non-negative integer");
  await printRedmine(
    ["issues", "list", "--assignee", "me", "--status", status, "--limit", String(limit)],
    json,
  );
}

async function downloadAttachment(id: number, json: boolean): Promise<void> {
  if (!Number.isSafeInteger(id) || id < 1)
    throw new Error("Attachment ID must be a positive integer");

  const metadataOutput = await runRedmine(["attachments", "get", String(id), "--output", "json"]);
  if (metadataOutput === undefined) return;

  let metadata: { attachment?: { filename?: string }; filename?: string };
  try {
    metadata = JSON.parse(metadataOutput);
  } catch {
    throw new Error("Redmine returned invalid attachment metadata JSON");
  }
  const filename = metadata.attachment?.filename ?? metadata.filename;
  if (!filename) throw new Error(`Redmine returned no filename for attachment ${id}`);

  const directory = await mkdtemp(join(tmpdir(), "its-"));
  const safeFilename = basename(filename);
  const storedFilename =
    safeFilename && safeFilename !== "." && safeFilename !== ".."
      ? safeFilename
      : `attachment-${id}`;
  const path = join(directory, storedFilename);
  let result: string | undefined;
  try {
    result = await runRedmine([
      "attachments",
      "download",
      String(id),
      "--path",
      path,
      "--output",
      "json",
    ]);
  } catch (error) {
    await rm(directory, { recursive: true, force: true });
    throw error;
  }
  if (result === undefined) {
    await rm(directory, { recursive: true, force: true });
    return;
  }

  const output = { id, filename: storedFilename, path };
  if (json) {
    console.log(JSON.stringify(output, null, 2));
  } else {
    console.log(`Downloaded attachment #${id} (${filename})\n${path}`);
  }
}

async function logTime(args: TimeArgs): Promise<void> {
  if (!Number.isSafeInteger(args.issue) || args.issue < 1)
    throw new Error("Issue ID must be a positive integer");
  const command = [
    "time",
    "log",
    "--issue",
    String(args.issue),
    "--hours",
    String(args.hours),
    "--date",
    args.date,
  ];
  if (args.activity) command.push("--activity", args.activity);
  if (args.comment) command.push("--comment", args.comment);
  await printRedmine(command, args.json);
}
