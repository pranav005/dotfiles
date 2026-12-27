---
name: treehouse
description: Do work in an isolated, pre-warmed git worktree leased from the treehouse pool, so it never touches the user's main checkout or collides with other agents working in the same repo. Use when the user asks to work in a separate or isolated worktree, run work in parallel with other agents or sessions, keep their current checkout untouched, mentions treehouse, or invokes /treehouse.
license: MIT
metadata:
  author: dotfiles (treehouse by Kun Chen, github.com/kunchenguid/treehouse)
  argument-hint: <task to do in a leased worktree>
---

# treehouse

`treehouse` keeps a pool of reusable git worktrees per repository (under `~/.treehouse/` by default). A **lease** reserves one worktree for you until you return it; returning resets it and puts it back in the pool, warm for the next agent. No daemon runs; every operation is a command.

`treehouse` is on PATH, pinned by the dotfiles (flake input `treehouse`). Do not run `treehouse update`: it refuses on a Nix install. For any flag or behavior not covered here, read `treehouse <command> --help` rather than guessing.

## Workflow

1. **Lease a worktree** from inside the repository, with a holder label that identifies this session and task:
   ```sh
   treehouse get --lease --lease-holder "claude:<short-task-name>" --json </dev/null
   ```
   Add `-b <branch>` to start on a new branch (it fails if the branch already exists), or `--base <branch>` to cut from a branch other than the default. Without `-b` the worktree is in detached HEAD. Keep `path` and `lease_id` from the JSON: you need both to return it.
2. **Work only inside `path`.** It is usually outside your working directory, so a `cd` does not carry over between shell calls: prefix every shell command with `cd "<path>" &&`, and give file tools absolute paths under `<path>`. Never edit the user's main checkout during the task.
3. **Commit and push** the work from the worktree before returning it. A returned worktree is reset, and its branch stays only in the repository's refs.
4. **Return it** when the task is done, without ever discarding work:
   ```sh
   treehouse return --if-lease-id "<lease_id>" --if-clean "<path>" </dev/null
   ```
   Exit `0` means it was returned. Exit `4` means it was refused, and stdout names the blocker (`processes`, `dirty`, `unpushed`, or `unsupported`); the worktree and lease are left exactly as they were. Resolve the blocker (commit, push, stop the process) and return again, or tell the user the worktree is still leased and why.

Always pass `</dev/null` to `get` and `return`: an agent shell's stdin may be a pipe nothing writes to, and a command waiting on a prompt would hang.

## Safety rules

- Never run `treehouse return --force`, `treehouse prune --yes`, `treehouse destroy ... --yes`, or any `--include-unlanded`, `--include-in-use` or `--include-leased` flag unless the user explicitly asks. They discard uncommitted or unpushed work or remove worktrees other agents may hold.
- Return only worktrees you leased in this session, using the `lease_id` you got. For anything else, show `treehouse status` to the user and let them decide.
- `treehouse prune` and `treehouse destroy` without `--yes` are dry runs and safe to show.

## Inspecting the pool

- `treehouse status` lists every slot with its state (`available`, `leased`, `in-use`, `dirty`, ...) and lease holder. `treehouse status --json` gives machine-readable output.
- Leases never expire. To find leftovers from earlier Claude sessions:
  `treehouse status --json | jq -r '.[] | select(.lease_holder | startswith("claude:")) | "\(.name)\t\(.lease_holder)\t\(.path)"'`
- A repository can commit a `.worktreeinclude` (gitignore syntax) to copy ignored files such as `.env` into each worktree.

## Request

$ARGUMENTS

If the request above is non-empty, the user invoked `/treehouse` explicitly: lease a worktree, do that task inside it following the workflow, then commit, push and return it. Report the branch, what was pushed, and whether the worktree was returned.
If it is empty, use treehouse for the task already under discussion, or show `treehouse status` if there is none.
