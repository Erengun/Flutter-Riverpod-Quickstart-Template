# AGENTS.md

The instructions for coding agents live in Claude Code's files. Every agent follows them the same way:

1. Read [CLAUDE.md](CLAUDE.md) at the start of every task. It holds the working style, the rules that always apply, the repo layout and the commands.
2. Before reading or editing a file, read every rule in [`.claude/rules/`](.claude/rules) whose `paths:` frontmatter matches that file. Claude Code loads these on its own; other agents have to open them.
3. When you're done, run `melos run analyze` and `melos run test` from the repo root and fix what they report. The analyzer plugin in `packages/app_lints` enforces the architecture rules, and only `dart analyze` runs it (`flutter analyze` doesn't).

The project's vocabulary (Module, Feature, Flavor, Session, ...) is in [CONTEXT.md](CONTEXT.md).
