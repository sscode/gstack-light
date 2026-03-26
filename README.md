# gstack-light

Lightweight forks of 4 [gstack](https://github.com/sscode/gstack) skills for Claude Code — same core value, ~78% fewer tokens.

## Skills

| Skill | What it does | Lines (original → lite) |
|-------|-------------|------------------------|
| `/office-hours` | YC-style product diagnostic with 6 forcing questions (Startup mode) or design brainstorming (Builder mode). Produces a design doc. | 1166 → 398 |
| `/plan-eng-review` | Engineering plan review — scope challenge, architecture, code quality, test coverage, performance. Interactive, one issue at a time. | 1013 → 161 |
| `/design-review` | Visual QA with 80-item checklist across 10 categories, AI slop detection, dual scoring (Design + AI Slop), and automated fix loop. | 1187 → 326 |
| `/ship` | Ship workflow — merge base, run tests, pre-landing review, version bump, CHANGELOG, bisectable commits, PR creation. | 1761 → 248 |

## What was cut

- Telemetry, session tracking, update checks (~230 lines per skill)
- Codex / cross-model "outside voice" integration
- Contributor mode & field reports
- Review readiness dashboards
- Metrics persistence to `~/.gstack/`
- Completion status protocol
- Browse binary (`$B`) commands
- Skill-specific bloat (Greptile triage, adversarial review, plan verification, eval suites, etc.)

## Install

### Option A: Symlink (recommended — stays in sync with repo)

```bash
git clone https://github.com/sscode/gstack-light.git
cd gstack-light
./install.sh
```

### Option B: Copy

```bash
cp -r skills/* ~/.claude/skills/
```

## License

MIT
