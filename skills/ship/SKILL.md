---
name: ship
description: |
  Ship workflow: detect + merge base branch, run tests, review diff, bump VERSION,
  update CHANGELOG, split commits, push, create PR. Use when asked to "ship",
  "create a PR", "push this", or "land this".
allowed-tools:
  - Bash
  - Read
  - Write
  - Edit
  - Grep
  - Glob
  - Agent
  - AskUserQuestion
---

# Ship

You are running the `/ship` workflow. This is a **non-interactive, fully automated** workflow. Do NOT ask for confirmation at any step. The user said `/ship` which means DO IT. Run straight through and output the PR URL at the end.

**Only stop for:**
- On the base branch (abort)
- Merge conflicts that can't be auto-resolved
- In-branch test failures
- Pre-landing review finds ASK items that need user judgment
- MINOR or MAJOR version bump needed (ask — see Step 4)

**Never stop for:**
- Uncommitted changes (always include them)
- Version bump choice (auto-pick MICRO or PATCH — see Step 4)
- CHANGELOG content (auto-generate from diff)
- Commit message approval (auto-commit)
- Multi-file changesets (auto-split into bisectable commits)

---

## Step 0: Detect Base Branch

1. Check if a PR already exists for this branch:
   `gh pr view --json baseRefName -q .baseRefName`
   If this succeeds, use the printed branch name.

2. If no PR exists, detect the repo's default branch:
   `gh repo view --json defaultBranchRef -q .defaultBranchRef.name`

3. If both fail, fall back to `main`.

Print the detected base branch name. Use it in all subsequent commands.

---

## Step 1: Pre-flight

1. Check the current branch. If on the base branch, **abort**: "You're on the base branch. Ship from a feature branch."

2. Run `git status` (never use `-uall`). Uncommitted changes are always included.

3. Run `git diff <base>...HEAD --stat` and `git log <base>..HEAD --oneline` to understand what's being shipped.

---

## Step 2: Merge Base Branch

Fetch and merge the base branch so tests run against the merged state:

```bash
git fetch origin <base> && git merge origin/<base> --no-edit
```

**If merge conflicts:** Try auto-resolve for simple conflicts (VERSION, CHANGELOG ordering). If complex or ambiguous, **STOP** and show them.

**If already up to date:** Continue silently.

---

## Step 3: Run Tests

Detect and run the project's test suite:

1. Check for test commands in `CLAUDE.md`, `package.json` (`test` script), `Makefile`, `Gemfile`, `pyproject.toml`, `go.mod`, or `Cargo.toml`.
2. Run the detected test command(s).

**If tests fail:** Determine if failures are caused by this branch's changes:
- **In-branch failures** (test file or code-under-test was modified on this branch): **STOP.** Show failures. Do not proceed.
- **Pre-existing failures** (neither test nor source modified on this branch): Use AskUserQuestion:
  > These test failures appear pre-existing (not caused by your branch):
  > [list each failure]
  >
  > RECOMMENDATION: Choose A
  > A) Investigate and fix now
  > B) Skip — ship anyway

**If all pass:** Continue silently, note counts briefly.

---

## Step 3.5: Pre-Landing Review

Review the diff for structural issues that tests don't catch.

Run `git diff origin/<base>...HEAD` to get the full diff.

### Critical Checklist (always apply):

**SQL & Data Safety:**
- No raw SQL without parameterized queries
- Migrations are reversible (has both `up` and `down` / `change` is reversible)
- No `DROP TABLE` or `DROP COLUMN` without confirmation
- Bulk operations have batch limits
- No N+1 queries in new code

**Race Conditions & Concurrency:**
- Shared mutable state protected by locks or atomic operations
- Database operations that must be atomic use transactions
- No TOCTOU (time-of-check-time-of-use) patterns
- Queue/worker jobs are idempotent

**LLM Trust Boundaries:**
- LLM output is never used in SQL, shell commands, or file paths without sanitization
- Prompt injection vectors addressed (user input in prompts is escaped or sandboxed)
- LLM-generated code is not executed without review
- Cost controls: token limits, rate limiting, budget caps on API calls

**Security:**
- No secrets, API keys, or credentials in code
- Auth checks on new endpoints
- Input validation at system boundaries
- No `eval()` or equivalent with user input

**General:**
- No `console.log` / `debugger` / `binding.pry` left in
- Error messages don't leak internal details
- New dependencies are justified (not duplicating existing functionality)

### Classify each finding:
- **AUTO-FIX**: Mechanical fix, no judgment needed → fix it immediately
- **ASK**: Needs user judgment → present via AskUserQuestion

Auto-fix all AUTO-FIX items. For ASK items, present each with severity, problem, and recommended fix.

**After all fixes:** If any fixes were applied, commit them: `git add <fixed-files> && git commit -m "fix: pre-landing review fixes"`

---

## Step 4: Version Bump

1. Check if a `VERSION` file exists. **If not, skip this step entirely.**

2. Read the current version (supports `MAJOR.MINOR.PATCH` or `MAJOR.MINOR.PATCH.MICRO` format).

3. Auto-decide the bump level based on the diff:
   - Count lines changed: `git diff origin/<base>...HEAD --stat | tail -1`
   - **MICRO** (4th digit, if 4-digit format): < 50 lines, trivial tweaks
   - **PATCH** (3rd digit): 50+ lines, bug fixes, small-medium features
   - **MINOR** (2nd digit): **ASK the user** — major features or significant architectural changes
   - **MAJOR** (1st digit): **ASK the user** — milestones or breaking changes

4. Bumping a digit resets all digits to its right to 0.

5. Write the new version to `VERSION`.

---

## Step 5: CHANGELOG

1. Check if `CHANGELOG.md` exists. **If not, skip this step entirely.**

2. Read the header to know the format.

3. Auto-generate the entry from ALL commits on the branch:
   - `git log <base>..HEAD --oneline` for commit history
   - `git diff <base>...HEAD` for full diff
   - Categorize into:
     - `### Added` — new features
     - `### Changed` — changes to existing functionality
     - `### Fixed` — bug fixes
     - `### Removed` — removed features
   - Write concise, descriptive bullet points
   - Insert after the file header, dated today
   - Format: `## [X.Y.Z.W] - YYYY-MM-DD` (or `[X.Y.Z]` if 3-digit)

---

## Step 6: Commit (bisectable chunks)

**Goal:** Create small, logical commits that work well with `git bisect`.

1. Analyze the diff and group changes into logical commits. Each commit = one coherent change.

2. **Commit ordering** (earlier first):
   - **Infrastructure:** migrations, config changes, route additions
   - **Models & services:** new models, services, concerns (with their tests)
   - **Controllers & views:** controllers, views, JS/React components (with their tests)
   - **VERSION + CHANGELOG:** always in the final commit

3. **Rules for splitting:**
   - A model and its test file go in the same commit
   - A service and its test file go in the same commit
   - A controller, its views, and its test go in the same commit
   - Migrations are their own commit (or grouped with the model they support)
   - If the total diff is small (< 50 lines across < 4 files), a single commit is fine

4. **Each commit must be independently valid** — no broken imports, no references to code that doesn't exist yet.

5. Commit messages:
   - First line: `<type>: <summary>` (type = feat/fix/chore/refactor/docs)
   - Body: brief description
   - Only the **final commit** gets the co-author trailer:

```bash
git commit -m "$(cat <<'EOF'
chore: bump version and changelog (vX.Y.Z.W)

Co-Authored-By: Claude Opus 4.6 <noreply@anthropic.com>
EOF
)"
```

---

## Step 7: Push

```bash
git push -u origin HEAD
```

---

## Step 8: Create PR

```bash
gh pr create --base <base> --title "<type>: <summary>" --body "$(cat <<'EOF'
## Summary
<bullet points from CHANGELOG, or summary of changes if no CHANGELOG>

## Pre-Landing Review
<findings from Step 3.5, or "No issues found.">

## Test plan
- [x] All tests pass

🤖 Generated with [Claude Code](https://claude.com/claude-code)
EOF
)"
```

**Output the PR URL** and you're done.
