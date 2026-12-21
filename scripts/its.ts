import yargs from "yargs";
import { hideBin } from "yargs/helpers";

const $ = Bun.$;

async function main() {
  const args = yargs(hideBin(process.argv))
    .option("list", {
      type: "boolean",
      description: "List open issues assigned to me",
    })
    .option("get", {
      type: "number",
      description: "Get details of a specific issue by ID",
    })
    .option("show", {
      type: "number",
      description: "Show details of a specific issue by ID",
    })
    .version(false)
    .help()
    .parseSync();

  if (args.list) {
    await listMyIssues();
  }

  if (args.show !== undefined) {
    await showIssue(args.show);
  }

  if (args.get !== undefined) {
    const issue = await getIssue(args.get);
    console.log(toJSON(issue));
    process.exit(0);
  }
}

await main().catch((error) => {
  console.error("Error:", error);
  process.exit(1);
});

////////////////////////////////////////////////////////////////////////////////////////////////////

async function getIssue(id: number) {
  const issueJson = await $`redmine issues get ${id} --attachments --output json`.text();

  return JSON.parse(issueJson) as Redmine.FullIssue;
}

async function getMyIssues() {
  const issues = await $`redmine issues list --assignee me --status open --output json`.text();

  return JSON.parse(issues) as Redmine.Issue[];
}

async function showIssue(id: number) {
  const issue = await getIssue(id);

  console.log(toJSON(issue));
  process.exit(0);
}

async function listMyIssues() {
  const issues = await getMyIssues();

  console.log("Open issues assigned to me:");
  for (const issue of issues) {
    console.log(`- #${issue.id} ${issue.subject} (Status: ${issue.status.name})`);
  }

  process.exit(0);
}

function toJSON(value: unknown): string {
  return JSON.stringify(value, null, 2);
}

// const args = process.argv.slice(2);
// const statePath = join(homedir(), ".cache", "its", "last-task-id");
//
// function run(command: string, commandArgs: string[]) {
//   return Bun.spawnSync([command, ...commandArgs], {
//     stdout: "pipe",
//     stderr: "inherit",
//   });
// }
//
// async function runInherited(command: string, commandArgs: string[]) {
//   const proc = Bun.spawn([command, ...commandArgs], {
//     stdin: "inherit",
//     stdout: "inherit",
//     stderr: "inherit",
//   });
//   return await proc.exited;
// }
//
// function usage(message: string): never {
//   console.error(message);
//   process.exit(2);
// }
//
// async function getIssue(id: string): Promise<{ output: string; taskId: string; exitCode: number }> {
//   const result = run("redmine", ["issues", "get", id]);
//   const output = new TextDecoder().decode(result.stdout);
//   const taskId =
//     output.match(/^Description:  Zadanie a komunikácia v nadúlohe #([0-9]+)/m)?.[1] ?? "";
//   return { output, taskId, exitCode: result.exitCode };
// }
//
// switch (args[0]) {
//   case "list":
//     process.exit(
//       await runInherited("redmine", ["issues", "list", "--assignee", "me", "--status", "open"]),
//     );
//     break;
//   case "get": {
//     if (!args[1]) usage("Usage: its get <id> [--id]");
//     const { output, taskId, exitCode } = await getIssue(args[1]);
//     if (args[2] === "--id") {
//       console.log(taskId || args[1]);
//     } else if (taskId) {
//       process.exit(await runInherited("redmine", ["issues", "get", taskId]));
//     } else {
//       process.stdout.write(output.replace(/\n*$/, "") + "\n");
//       process.exitCode = exitCode;
//     }
//     break;
//   }
//   case "show": {
//     if (!args[1]) usage("Usage: its show <id> [--comments]");
//     const { taskId } = await getIssue(args[1]);
//     const realId = taskId || args[1];
//     await mkdir(join(homedir(), ".cache", "its"), { recursive: true });
//     await writeFile(statePath, realId);
//
//     const withComments = args.includes("--comments");
//     const query = withComments
//       ? String.raw`([.description // "", (["## Comments", (.journals[]? | select(.notes != null and .notes != "") | "@@ITS_COMMENT_HEADER@@### \(.user.name // "Unknown") — \(.created_on // "unknown date")\n\n\(.notes)")] | if length > 1 then join("\n\n") else "" end)] | map(select(. != "")) | join("\n\n"))`
//       : '.description // ""';
//     const commandArgs = ["issues", "get", realId];
//     if (withComments) commandArgs.push("--journals");
//     commandArgs.push("-q", query);
//
//     const result = run("redmine", commandArgs);
//     let output = new TextDecoder().decode(result.stdout);
//     if (withComments) {
//       output = output.replace(/^@@ITS_COMMENT_HEADER@@(.*)$/gm, "\x1b[1;36m$1\x1b[0m");
//     }
//     process.stdout.write(output);
//     process.exitCode = result.exitCode;
//     break;
//   }
//   case "open": {
//     let id = args[1];
//     if (!id) {
//       try {
//         id = (await readFile(statePath, "utf8")).trim();
//       } catch {
//         console.error("No issue shown yet; use its show <id> first");
//         process.exit(1);
//       }
//     }
//     if (!/^[0-9]+$/.test(id)) usage("Usage: its open [taskid]");
//     process.exit(await runInherited("wslview", [`https://its.microstep-mis.com/issues/${id}`]));
//     break;
//   }
//   case "browse":
//     process.exit(
//       await runInherited("redmine", ["issues", "browse", "--assignee", "me", "--status", "open"]),
//     );
//     break;
//   default:
//     usage("Usage: its <list|get|show|open|browse>");
// }
