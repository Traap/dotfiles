---
name: worktree-workflow
description: Use when a task is in a Git checkout and its repository instructions or configured roots require the user's Worktrunk issue-worktree workflow. Do not apply it to work outside a Git checkout.
metadata:
  short-description: Help with Worktree Workflow tasks
---

# Worktrunk issue worktrees

First identify the task directory and read all applicable `AGENTS.md` files,
including nested vendor instructions. Follow repository-specific instructions
for the files being changed.

## Decide whether the workflow applies

- If the task is outside a Git repository, work in the requested directory.
  There is no issue or worktree to create.
- In a Git repository, apply `~/git/worktree/AGENTS.md` only when the primary
  checkout is under a path listed in `~/git/worktree/.config/roots` or the
  overriding `~/.config/worktree/roots`. If no roots file exists, no path is
  allowed. Respect the guide's instructions about checking the roots.
- If the workflow does not apply, follow that repository's own instructions
  and do not create a Worktrunk worktree just because this skill was selected.
- If it does apply, inspect the current checkout and branch with `wt list`
  before coding. Work in the task's own worktree and do not switch another
  session's worktree. Leave the primary checkout untouched until the new
  worktree exists.
- Repository or nested vendor instructions can prohibit issue or PR creation
  or otherwise override the shared workflow for their scope. Read and follow
  them before any external action.

## Create and use a worktree

The shared workflow requires a GitHub issue for each change. Create it in the
repository that owns the change, unless applicable repository instructions
explicitly prohibit it. Use the issue number in the branch and directory:

- Branch: `issue/<number>-<lowercase-slug>`
- Directory: `worktrees/<number>` under the primary checkout
- Slug: lowercase letters and digits separated by single hyphens

Assign every issue and pull request created for this workflow to the
authenticated GitHub user with `--assignee @me`. If an existing issue or PR is
the one being worked, ensure that item is assigned to `@me` as well.

Every issue must have exactly one of these labels:

- `bug` for a defect or regression.
- `enhancement` for a feature, improvement, or documentation change.

Use `--label` when creating the issue. If the needed label is absent from the
repository, create that label before creating the issue. Do not add unrelated
labels.

Set the project config for non-interactive `wt` commands; the binary does not
set it itself:

```bash
export WORKTRUNK_PROJECT_CONFIG_PATH="${WORKTREEHOME:-$HOME/git/worktree}/.config/wt.toml"
```

Create the worktree with an explicit path. Pass `--yes` until the pre-start
hook has been approved on this machine:

```bash
wt switch --create "issue/<number>-<slug>" \
  --path "worktrees/<number>" --yes
```

Use `wt switch issue/<number>-<slug>` to return to an existing worktree. Use
`wt list` to inspect worktrees and `wt switch pr:<number>` to check out a GitHub
pull request. Keep the primary checkout on its default branch. Use `git mv` to
move tracked files.

## Pull requests, commits, and cleanup

- Worktrunk manages Git worktrees, not GitHub issues or project boards. Issues
  belong to the GitHub repository that owns the change. The GitHub Project is
  the board; its statuses are Backlog, In Progress, and Done. Moving a card is
  separate from Worktrunk commands.
- Open a pull request when the task asks for one and repository instructions
  permit it. Assign it to `@me` and put `Closes #<number>` in its body.
- Propose a commit message; commit only when the task asks for a commit.
  Use the repository's commit rules. The shared format is an imperative
  subject of at most 72 characters without a period, a blank line, then
  unindented body lines no longer than 80 characters.
- When the user says the PR is merged, follow the shared guide's cleanup
  sequence in that same turn: update the default branch, stop the worktree's
  dev server if present, remove the worktree, then delete the remote branch
  only if it still exists. A closed but unmerged PR keeps its remote branch.
- A repository without `bin/stopservers` has no dev server to stop.

## Machine setup and tmux

The configured Worktrunk pre-start hook copies `.env` and `.env.local` from the
primary checkout only when the destination file does not already exist. It
skips missing source files. It runs only when
`WORKTRUNK_PROJECT_CONFIG_PATH` names `~/git/worktree/.config/wt.toml`. Existing
files stay in place on later creates.

The shared tmux server serves every checkout. Its window is
`<Dirname>•Issue•<number>`, where `<Dirname>` is the primary checkout's final
path component with its first letter capitalized. `wt remove` releases that
window as `<Dirname>•spare•<number>` and sends its shells to the repository
root. It also releases legacy names `<dirname>#issue#<number>` and
`issue#<number>`. Already released names (`<Dirname>•spare•<number>`,
`Spare#nn`, or `Sparenn`) and another checkout's window stay untouched. Window
rename turns off allow-rename and sets the same name again, so a shell title
does not replace it. A branch outside `issue/<number>-<slug>` does not rename
the window. Outside tmux, window actions do nothing; a repeated release finds
nothing else to rename.

The configured `worktree-server stop` action passes the worktree directory to
`bin/stopservers`, even if the directory was deleted. A repository without
that script has nothing to stop. Repeating a stop is safe and exits 0 when
there is nothing to stop.

Use the Omarchy command-line program that prompts for sudo for privileged
system actions. In Daryn, use `bin/postgresql` for PostgreSQL service actions;
do not invoke `pkexec` or `systemctl` directly.

## Cleanup after merge

When the pull request is merged, or the user says `PR merged`, clean up in the
same turn. From the primary checkout, update its default branch, stop the
worktree server, remove the worktree, and delete the remote branch only if it
still exists:

```bash
export WORKTRUNK_PROJECT_CONFIG_PATH="${WORKTREEHOME:-$HOME/git/worktree}/.config/wt.toml"
cd /path/to/primary
default=$(git symbolic-ref --short refs/remotes/origin/HEAD)
default=${default#origin/}
git switch "$default"
git pull --ff-only
worktree-server stop issue/123-short-title
wt remove issue/123-short-title
remote=issue/123-short-title
if git ls-remote --exit-code --heads origin "$remote" >/dev/null; then
  git push origin --delete "$remote"
fi
```

Removal waits until the worktree is clean. GitHub normally deletes the head
branch on merge, so the remote delete is skipped when it is already gone. A
closed but unmerged pull request loses its worktree and keeps its branch.

## Principles for judgment calls

These principles guide judgment calls and never replace a rule in this skill,
an applicable `AGENTS.md`, or an accepted decision:

- Build less: Laziness Protocol, Subtract Before You Add, Minimize Reader Load,
  Redesign from First Principles, Outcome-Oriented Execution.
- Think first: Foundational Thinking, Attack the Premise, Experience First,
  Exhaust the Design Space, Build the Lever.
- Architecture: Model the Domain, Boundary Discipline, Type System Discipline,
  Make Operations Idempotent, Migrate Callers Then Delete Legacy APIs,
  Separate Before Serializing Shared State.
- Verification: Prove It Works, Fix Root Causes, Sequence Work into Verifiable
  Units, Test Behavior Not Implementation, Explain the Number.
- Delegation and meta: Guard the Context Window, Never Block on the Human,
  Encode Lessons in Structure.

When an issue, pull request, or implementation note explains a non-obvious
decision, cite the principle and the decision it changed as
`Principle: <name> - <decision>`. A principle name alone is insufficient.

Before calling a task done, run the real thing and report evidence requested
for the task; a green test run alone is a proxy. State-changing scripts or CI
steps should describe what a second run and a run after a crash do. When a
correction has been made twice, encode it as a test or CI check instead of
adding another prose rule. A new accepted choice becomes a rule here; do not
overturn an accepted decision in code without changing that rule. `Never Block
on the Human` applies only to reversible local work and does not override
approval requirements.

Repository-local and vendor instructions remain authoritative for their
scope. Read `~/git/worktree/AGENTS.md` for the roots whitelist, Worktrunk
configuration, and check command for that repository.
