---
name: branch-per-plan
description: Use when starting, resuming or finishing an implementation plan or roadmap item (a docs/superpowers/plans/*.md file, a plan run by executing-plans or subagent-driven-development, or an sf-mode code task), before the first edit or commit, and before any merge into main.
---

# Branch per plan

One implementation plan gets one branch, cut from the latest `main`, and one pull request into `main`. Work reaches `main` only through that PR.

A roadmap of several plans gets several branches and several PRs. It never becomes one long branch, and no plan starts from another plan's branch unless the user chose stacking (see [Plan depends on an unmerged plan](#plan-depends-on-an-unmerged-plan)).

## Start a plan

Do these steps before the first edit for a plan, including before you commit the plan file itself.

1. **Name the plan.** Use its file, for example `docs/superpowers/plans/2026-12-17-sfstack-sf-setup-callouts.md`. With no file, use a one-line goal.
2. **Find the base.** Run `git symbolic-ref --short refs/remotes/origin/HEAD` and strip `origin/`. If that fails, use `main`. This is `<base>`.
3. **Fetch.** Run `git fetch origin <base>`. If the repo has no remote, use local `<base>`, say so, and skip the remote steps below.
4. **Check the working tree.** Run `git status --porcelain`.
   - Empty: continue.
   - Only this plan's own spec or plan docs: continue. They carry over to the new branch and become its first commit.
   - Anything else: stop. List the files and ask the user what to do with them. Never stash, reset, discard or commit them yourself.
5. **Check local `<base>`.** If `git log --oneline origin/<base>..<base>` prints anything, local `<base>` has commits that bypassed a PR. Stop, show them, and ask the user. Recommend branching from local `<base>` so that those commits ship in this plan's PR.
6. **Name the branch** `<type>/<slug>`. The slug is the plan file's name without its date prefix and `.md`. The type is `feat`, `fix`, `refactor`, `docs` or `chore`, taken from the plan's goal. For example, `2026-12-17-sfstack-sf-setup-callouts.md` becomes `feat/sfstack-sf-setup-callouts`. If `git branch -a --list "*<type>/<slug>*"` already shows that name, go to [Resume a plan](#resume-a-plan).
7. **Cut it from the base, not from HEAD:**
   ```
   git switch --no-track -c <type>/<slug> origin/<base>
   ```
   In a worktree, run `git worktree add --no-track -b <type>/<slug> <path> origin/<base>` instead. A bare `git switch -c <branch>` branches from wherever you are, and after an earlier plan that is the earlier plan's branch. `--no-track` stops the branch from tracking `origin/<base>`, so a plain `git push` can never reach `<base>`.
8. **Prove it.** Run `git log --oneline origin/<base>..HEAD`. It must print nothing. Make the branch name the first item in your todo list.

## Resume a plan

If the plan's branch already exists, switch to it with `git switch <type>/<slug>` and continue. Never cut a second branch for the same plan.

## Plan depends on an unmerged plan

If this plan needs code from an earlier plan whose PR is not merged yet, stop and ask the user to choose one:

- **Wait (recommended):** after the earlier PR merges, start this plan from a freshly fetched `origin/<base>`.
- **Stack:** cut this branch from the earlier plan's branch, and open its PR with `--base <earlier-branch>`. After the earlier PR merges, retarget this PR to `<base>`.

If there is no answer, wait. Don't start the plan.

## While working

- Before every commit, `git branch --show-current` must print this plan's branch. If it prints `<base>` or another plan's branch, stop, say what happened, and ask before you move any commits.
- Commit only this plan's work. An unrelated fix, or work for the next plan, gets its own branch.
- Never run `git push` to `<base>`, `git merge` into `<base>`, or `git push --force` against `<base>`. Never commit on `<base>`.
- Delegates (subagents) work on the branch their parent is on. They never create, switch, rebase, merge or push branches.

## Finish a plan

1. **Verify.** In sf-mode, use [verify-in-org](../verify-in-org/SKILL.md). Otherwise run the project's test suite. Fix any failures before going on.
2. **Catch up with the base.** Run `git fetch origin <base>`. If the branch was never pushed, run `git rebase origin/<base>`. If it was pushed, run `git merge origin/<base>`. If anything new came in, verify again.
3. **Ask once:** "Push `<branch>` and open a PR into `<base>`?" Pushing is outward-facing, and sf-mode's Autonomy rules pause on it.
4. **On yes:**
   ```
   git push -u origin <branch>
   gh pr create --base <base> --head <branch> --title "<conventional title>" --body-file <file>
   ```
   In sf-mode, write the body per [Opening a PR](../sf-mode/playbooks/opening-a-pr.md). In every case, link the plan file in the body. Open exactly one PR per plan.
5. **On no, no answer, or a failed push or `gh`:** leave the branch as it is. Reply with the branch name, the ready-to-paste PR title and body, and the two commands above.
6. **Never merge the PR yourself,** even with green CI and an approval. The user merges it.
7. **Next plan:** go back to [Start a plan](#start-a-plan) step 1 and cut a fresh branch from `origin/<base>`, not from this branch.

## With superpowers

- **executing-plans and subagent-driven-development** say to branch before the first edit. That step is [Start a plan](#start-a-plan), and this skill decides the base and the name.
- **using-git-worktrees:** create the worktree with the command in step 7, so it starts from `origin/<base>` on a branch that doesn't track it.
- **finishing-a-development-branch:** offer only "Push and create a Pull Request" and "Keep the branch as-is". Leave out "Merge back to `<base>` locally", and say that this project merges through PRs only. Its detached-HEAD menu has no merge, so it needs no change.

## Direct-to-main override

If the user's own message in this session says, in so many words, to commit this plan directly to `<base>` or to merge it locally, do that for this plan only, and say that the change skips review. "Go ahead", "implement it", "finish it" and "merge when done" don't count: they ask for the work, not for a way around the PR.

## Rationalizations

| Thought | Reality |
|---|---|
| "The plan is tiny, a branch is overhead" | One plan, one branch. Size doesn't change that. |
| "I'm already on a feature branch from the last plan" | Its PR would carry two plans. Cut a new branch from `origin/<base>`. |
| "Plan 2 builds on plan 1, so I'll branch from plan 1" | Only if the user chose stacking. Otherwise wait for plan 1's PR to merge. |
| "Local main is good enough as the base" | Local main can be stale or carry unpushed commits. Fetch, then branch from `origin/<base>`. |
| "The user said finish it" | Finishing means asking to push and open a PR. It never means a local merge. |
| "The push or `gh` failed, so I'll merge locally" | Report the failure and leave the branch. |
| "CI is green, so I'll merge the PR" | The user merges. |
| "finishing-a-development-branch says to show all 3 options" | In this project, the local-merge option is removed. |

## Quick reference

| Moment | Command | Must show |
|---|---|---|
| Start | `git fetch origin <base>` then `git switch --no-track -c <type>/<slug> origin/<base>` | `git log origin/<base>..HEAD` is empty |
| Each commit | `git branch --show-current` | this plan's branch |
| Finish | `git push -u origin <branch>` then `gh pr create --base <base>` | the PR URL |
| Next plan | back to Start | a new branch from `origin/<base>` |

**Make it stick:** this skill steers agents. Hard enforcement belongs in GitHub branch protection on `<base>`: require a pull request before merging, and block direct pushes.
