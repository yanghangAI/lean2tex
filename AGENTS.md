# For coding agents

This repository is lean2tex: Lean 4 theorem statements ⇄ LaTeX, with Lean checking
every translation. To use it from an agent, read `skills/lean2tex/SKILL.md`; it is a
Claude Code skill (copy the folder to `~/.claude/skills/` or `.claude/skills/`) and
plain instructions for any other agent.

Working on lean2tex itself:
- After editing `Lean2Tex.lean`, copy it to `docs/Lean2Tex.lean` (the web page loads that copy).
- Tests: `lake build`, then `lake env lean test/Practice.lean` (every result ✓) and
  `lake env lean test/Planted.lean` (must compile: every planted wrong form refused).
- Rebuild the examples page: `python3 test/make_examples.py PRACTICE_OUT PLANTED_OUT docs/examples.html`.
