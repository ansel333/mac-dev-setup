# Base Engineering Guardrails

1. Command Execution:
   - Always check `justfile` first. Run tasks via `just <target>`.
   - Never run raw verbose build commands (e.g., plain `mvn test` or `./gradlew test`).

2. Context & Search:
   - For structural patterns or refactoring, prioritize `ast-grep` (`sg`).
   - For text searches, use `rg -N` (no line numbers) or `fd`.
   - Never read build directories: `.git/`, `.jj/`, `target/`, `build/`, `node_modules/`.

3. Output Constraints:
   - Be concise. Skip conversational fluff.
   - Deliver diff-friendly code blocks or patch suggestions directly.
