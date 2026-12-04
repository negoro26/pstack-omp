// backstop, not a sandbox: omp's `browser` and `computer` preludes emit no `tool_call` (omp://hooks.md)

import { execFileSync } from "node:child_process";
import { resolve } from "node:path";

const TRUNK = new Set(["main", "master", "trunk"]);

const GH_FLAGS = String.raw`(?:\s+(?:-[A-Za-z]|[-]{2}[A-Za-z][\w-]*)(?:[= ]\S+)?)*`;

const gh = (group, verbs) =>
  String.raw`\bgh\b${GH_FLAGS}\s+(?:${group})${GH_FLAGS}\s+(?:${verbs})\b`;

const REPO_DELETE = new RegExp(gh("repo", "delete"));

const normalize = (command) =>
  command
    .replace(/\\\n/g, "")
    .replace(/(["'])([^"'\n]*)\1(\s*,)?/g, (_, _quote, body, comma) => (comma ? `${body} ` : body))
    .replace(/`([^`]*)`/g, "$$ $1 ")
    .replace(/[()[\]{},]/g, " ");

function separates(text, i) {
  const ch = text[i];
  if (ch === ";") return true;
  if (ch === "|") return text[i - 1] !== ">";
  if (ch === "&") return !/[<>]/.test(text[i - 1] ?? "") && text[i + 1] !== ">";
  return false;
}

function shellTokens(command) {
  const out = [];
  let current = "";
  let open = false;
  let quote = null;
  for (let i = 0; i < command.length; i += 1) {
    const ch = command[i];
    if (quote === "'") {
      if (ch === "'") quote = null;
      else current += ch;
      continue;
    }
    if (ch === "\\" && command[i + 1] === "\n") {
      i += 1;
      continue;
    }
    if (quote === '"') {
      if (ch === '"') quote = null;
      else if (ch === "\\" && command[i + 1] !== undefined) {
        i += 1;
        current += command[i];
      } else current += ch;
      continue;
    }
    if (ch === "'" || ch === '"') {
      quote = ch;
      open = true;
      continue;
    }
    if (ch === "\\" && command[i + 1] !== undefined) {
      i += 1;
      current += command[i];
      open = true;
      continue;
    }
    if (/\s/.test(ch) || separates(command, i)) {
      if (open) out.push(current);
      current = "";
      open = false;
      continue;
    }
    current += ch;
    open = true;
  }
  if (open) out.push(current);
  return out;
}

function simpleCommands(command) {
  const out = [];
  let kept = "";
  let start = 0;
  let quote = null;
  const groups = [];
  const cut = (at) => {
    out.push(kept + command.slice(start, at));
    kept = "";
    start = at + 1;
  };
  for (let i = 0; i < command.length; i += 1) {
    const ch = command[i];
    if (quote === "'") {
      if (ch === "'") quote = null;
    } else if (ch === "\\") {
      i += 1;
    } else if (quote) {
      if (ch === quote) quote = null;
    } else if (ch === "'" || ch === '"' || ch === "`") {
      quote = ch;
    } else if (ch === "#" && /^$|[\s;&|()]/.test(command[i - 1] ?? "")) {
      kept += command.slice(start, i);
      start = command.indexOf("\n", i);
      if (start < 0) start = command.length;
      i = start - 1;
    } else if ("([{".includes(ch)) {
      groups.push(ch !== "[" && /^[\s({]*$/.test(kept + command.slice(start, i)));
    } else if (")]}".includes(ch)) {
      groups.pop();
    } else if (groups.every(Boolean) && (ch === "\n" || separates(command, i))) {
      cut(i);
    }
  }
  out.push(kept + command.slice(start));
  return out;
}

const BASENAME = (name) => (token) => new RegExp(`(?:^|[/\\\\])${name}(?:\\.exe)?$`).test(token);
const isGit = BASENAME("git");
const isGh = BASENAME("gh");

const GIT_VALUE_OPTIONS = new Set([
  "-c",
  "-C",
  "--git-dir",
  "--work-tree",
  "--namespace",
  "--exec-path",
  "--attr-source",
  "--super-prefix",
  "--config-env",
]);

function gitSubcommand(tokens, start) {
  for (let i = start + 1; i < tokens.length; i += 1) {
    const token = tokens[i];
    if (token === "--") return i + 1 < tokens.length ? i + 1 : -1;
    if (!token.startsWith("-")) return i;
    if (GIT_VALUE_OPTIONS.has(token)) i += 1;
  }
  return -1;
}

function gitDirectory(tokens, start, at, base) {
  let dir = base;
  for (let i = start + 1; i < at; i += 1) {
    if (tokens[i] === "-C" && i + 1 < at) {
      dir = resolve(dir, tokens[i + 1]);
      i += 1;
    } else if (GIT_VALUE_OPTIONS.has(tokens[i])) i += 1;
  }
  return dir;
}

function eachGitCommand(command, base, visit) {
  for (const simple of simpleCommands(command)) {
    const tokens = shellTokens(normalize(simple));
    for (let i = 0; i < tokens.length; i += 1) {
      if (!isGit(tokens[i])) continue;
      const at = gitSubcommand(tokens, i);
      if (at < 0) continue;
      visit(tokens[at], tokens.slice(at + 1), gitDirectory(tokens, i, at, base));
    }
  }
}

function probe(dir, args) {
  try {
    return execFileSync("git", ["-C", dir, ...args], {
      encoding: "utf8",
      stdio: ["ignore", "pipe", "ignore"],
      timeout: 3000,
    }).trim();
  } catch {
    return null;
  }
}

function defaultBranch(dir, remote) {
  const ref = probe(dir, ["symbolic-ref", "--short", `refs/remotes/${remote}/HEAD`]);
  return ref?.startsWith(`${remote}/`) ? ref.slice(remote.length + 1) : null;
}

const currentBranch = (dir) => probe(dir, ["symbolic-ref", "--short", "HEAD"]);

const REDIRECTION = /^(?:\d+|&)?[<>]/;
const REDIRECTION_ALONE = /^(?:\d+|&)?[<>]+[&|]?$/;

const REASON_TRUNK = "force-pushing a default or trunk branch";
const REASON_SHELL_NAMED = `${REASON_TRUNK} that the shell names at run time`;

function pushRefuse(argv, dir) {
  const args = argv.filter(
    (token, i) => !REDIRECTION.test(token) && !REDIRECTION_ALONE.test(argv[i - 1] ?? "")
  );
  const has = (token) => args.includes(token);
  if (has("--dry-run") || has("-n") || has("--delete")) return null;
  if (has("--mirror")) {
    return "mirroring the repository, which force-updates every ref including the default branch";
  }
  const forced = args.some((t) => /^--force/.test(t) || /^-[A-Za-z]*f[A-Za-z]*$/.test(t));
  if (forced && has("--all")) return "force-pushing every branch, including the default branch";
  let sawRefspec = false;
  const bare = args.filter((t) => !t.startsWith("-"));
  let remote = "origin";
  let remoteSeen = bare.length === 0 || bare[0].includes(":") || bare[0] === "HEAD";
  const onTrunk = (branch, name) => branch && (TRUNK.has(branch) || branch === defaultBranch(dir, name));
  for (const token of args) {
    if (token.startsWith("-")) continue;
    if (!remoteSeen && !token.includes(":")) {
      remoteSeen = true;
      remote = token;
      continue;
    }
    sawRefspec = true;
    if (token.startsWith(":")) continue;
    if (!forced && !token.startsWith("+")) continue;
    const dest = token
      .slice(token.lastIndexOf(":") + 1)
      .replace(/^\+/, "")
      .replace(/^refs\/heads\//, "");
    if (dest.startsWith("$")) return REASON_SHELL_NAMED;
    if (dest === "*") return "force-pushing every branch, including the default branch";
    if (dest === "HEAD") {
      if (onTrunk(currentBranch(dir), remote)) return `${REASON_TRUNK} through HEAD`;
      continue;
    }
    if (onTrunk(dest, remote)) return REASON_TRUNK;
  }
  if (forced && !sawRefspec && onTrunk(currentBranch(dir), remote)) {
    return `${REASON_TRUNK} through the checked-out branch`;
  }
  return null;
}

function pushOffence(command, base) {
  let why = null;
  eachGitCommand(command, base, (subcommand, args, dir) => {
    if (subcommand === "push" && !why) why = pushRefuse(args, dir);
  });
  return why;
}

const GH_API_VALUE_FLAGS = new Set([
  "-X",
  "--method",
  "-f",
  "-F",
  "--field",
  "--raw-field",
  "-H",
  "--header",
  "--input",
  "-q",
  "--jq",
  "-t",
  "--template",
  "--cache",
  "--hostname",
  "-p",
  "--preview",
]);

function eachGhApi(command, visit) {
  for (const simple of simpleCommands(command)) {
    for (const text of [simple, normalize(simple)]) {
      const tokens = shellTokens(text);
      for (let i = 0; i < tokens.length; i += 1) {
        if (!isGh(tokens[i])) continue;
        let at = i + 1;
        while (at < tokens.length && tokens[at].startsWith("-")) {
          at += tokens[at] === "-R" || tokens[at] === "--repo" || tokens[at] === "--hostname" ? 2 : 1;
        }
        if (tokens[at] !== "api") continue;
        let method = "GET";
        let endpoint = null;
        const fields = [];
        for (let j = at + 1; j < tokens.length; j += 1) {
          const token = tokens[j];
          const long = /^(?:--method|-X)=?(.+)$/.exec(token);
          if (long && token !== "--method" && token !== "-X") method = long[1].toUpperCase();
          else if (token === "-X" || token === "--method") method = (tokens[(j += 1)] ?? "").toUpperCase();
          else if (GH_API_VALUE_FLAGS.has(token)) fields.push(tokens[(j += 1)] ?? "");
          else if (token.startsWith("-")) fields.push(token);
          else endpoint ??= token;
        }
        visit(method, endpoint?.split("?")[0] ?? "", fields);
      }
    }
  }
}

const API_ORIGIN = String.raw`(?:https://api\.github\.com)?`;
const REPO_ENDPOINT = new RegExp(String.raw`^${API_ORIGIN}/?repos/[^/\s]+/[^/\s]+/?$`);
const HEADS_ENDPOINT = new RegExp(
  String.raw`^${API_ORIGIN}/?repos/[^/\s]+/[^/\s]+/git/refs/heads/(.+)$`
);
const FORCE_FIELD = /(?:^|[=:])force=true$/i;

function apiOffence(command) {
  let why = null;
  eachGhApi(command, (method, endpoint, fields) => {
    if (why) return;
    if (method === "DELETE" && REPO_ENDPOINT.test(endpoint)) {
      why = "deleting the repository through the API";
      return;
    }
    const heads = HEADS_ENDPOINT.exec(endpoint);
    if (heads && method !== "GET" && fields.some((f) => FORCE_FIELD.test(f.replace(/^-[fF]/, "")))) {
      const branch = heads[1].replace(/\/$/, "");
      if (TRUNK.has(branch)) why = `${REASON_TRUNK} through the API`;
    }
  });
  return why;
}

function repoDeletion(command) {
  for (const simple of simpleCommands(command)) {
    if (REPO_DELETE.test(normalize(simple))) return "deleting the repository";
  }
  return null;
}

function subject(event) {
  if (event?.toolName === "bash") {
    return typeof event.input?.command === "string" ? event.input.command : null;
  }
  if (event?.toolName === "eval") {
    return typeof event.input?.code === "string" ? event.input.code : null;
  }
  return null;
}

// ctx.cwd, not process.cwd: an isolated owner runs in a worktree
const baseDirectory = (event, ctx) =>
  resolve(ctx.cwd, typeof event.input?.cwd === "string" ? event.input.cwd : "");

const STOP = "Stop here and return this step to the operator, saying what is blocked.";
const HANDOFF =
  "Ask them to confirm it and run it themselves. A different command for the same push or delete " +
  "is the same blocked action.";

export default function pstackpolicy(pi) {
  pi.on("tool_call", async (event, ctx) => {
    const command = subject(event);
    if (!command) return;

    const why =
      pushOffence(command, baseDirectory(event, ctx)) ?? repoDeletion(command) ?? apiOffence(command);
    if (!why) return;
    if (why === REASON_SHELL_NAMED) {
      return {
        block: true,
        reason:
          `pstackpolicy: refused ${why}. The command does not show which branch it forces. ` +
          `If the branch is not the default branch, write its name out literally and retry. ` +
          `If it is the default branch, pstack's pause list says to always pause for that. ${STOP}`,
      };
    }
    return {
      block: true,
      reason:
        `pstackpolicy: refused ${why}. pstack's pause list says to always pause for ` +
        `irreversible writes, and a force-push to the default branch and repository deletion ` +
        `are two of them. ${STOP} ${HANDOFF}`,
    };
  });
}
