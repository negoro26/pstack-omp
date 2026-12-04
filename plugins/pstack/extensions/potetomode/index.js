const ENTRY = "poteto-mode";

const REMINDER =
  "poteto-mode is PINNED for this session.\n" +
  "Before acting on a new task: read `skill://poteto-mode` in full (including its Principles index), " +
  "then read `skill://omp-mechanics` for the omp-specific levers every pstack skill assumes, " +
  "match the request against its playbook table, and copy the matched playbook's steps verbatim into " +
  "your todo list as the first items. A step you skip stays listed with `skip: <reason>`.\n" +
  "Route delegation through `skill://pstack-omp` using the live tool schema and available roster. " +
  "Casual turns, or an explicit opt-out, do not need the playbook.";

export default function potetomode(pi) {
  let pinned = false;
  let isActive = false;

  const syncStatus = (c) => {
    if (!c?.ui?.setStatus) return;
    let theme;
    try {
      theme = c.ui.theme;
      if (!theme?.fg) return;
    } catch {
      return;
    }

    if (!pinned) {
      c.ui.setStatus("poteto-mode", "");
      return;
    }

    const indicator = isActive ? theme.fg("accent", "●") : theme.fg("dim", "○");
    const pill = indicator + " " + theme.fg("muted", "poteto ") + theme.fg("warning", "pinned");

    c.ui.setStatus("poteto-mode", pill);
  };

  const restore = (entries) => {
    for (let i = entries.length - 1; i >= 0; i--) {
      const e = entries[i];
      if (e?.type === "custom" && e?.customType === ENTRY) return e.data?.pinned === true;
    }
    return undefined;
  };
  const setPinned = (next, ctx) => {
    pinned = next;
    pi.appendEntry(ENTRY, { pinned });
    syncStatus(ctx);
    ctx?.ui?.notify?.(
      pinned ? "poteto-mode pinned for this session." : "poteto-mode unpinned.",
      "info"
    );
  };

  pi.registerCommand("poteto-mode", {
    description: "Pin pstack's poteto-mode router for this session (on|off|status; default: toggle on)",
    handler: async (args, ctx) => {
      const arg = args.trim().toLowerCase();
      if (arg === "status") {
        syncStatus(ctx);
        ctx?.ui?.notify?.(`poteto-mode: ${pinned ? "pinned" : "not pinned"}`, "info");
        return;
      }
      if (arg === "off" || arg === "unpin") return setPinned(false, ctx);
      setPinned(true, ctx);
      const rest = args.trim();
      if (rest && !["on", "off", "pin", "unpin", "status"].includes(rest.toLowerCase())) {
        pi.sendUserMessage(rest, ctx?.isIdle?.() === false ? { deliverAs: "followUp" } : undefined);
      }
    },
  });

  // print mode (`-p`) has no slash dispatch
  pi.registerFlag("poteto", {
    description: "Pin pstack's poteto-mode for this run (works in -p print mode)",
    type: "boolean",
  });

  pi.registerShortcut("alt+shift+t", {
    description: "Toggle poteto-mode pin",
    handler: (ctx) => setPinned(!pinned, ctx),
  });

  const reload = async (_event, ctx) => {
    pinned = restore(ctx.sessionManager.getBranch()) ?? pi.getFlag?.("poteto") === true;
    isActive = false;
    syncStatus(ctx);
  };
  // /new, /fork and /resume arrive as session_switch
  for (const event of ["session_start", "session_switch", "session_branch", "session_tree"]) {
    pi.on(event, reload);
  }

  pi.on("agent_start", async (_event, ctx) => {
    isActive = true;
    syncStatus(ctx);
  });

  pi.on("agent_end", async (_event, ctx) => {
    isActive = false;
    syncStatus(ctx);
  });

  pi.on("before_agent_start", async (event) => {
    if (!pinned) return;
    // interpolating the block list comma-joins it and collapses provider cache segmentation
    return { systemPrompt: [...event.systemPrompt, REMINDER] };
  });
}
