---
description: Perform a precision semantic review of uncommitted changes
---
Execute the following review workflow on the modified files:
1. Run `jj diff` or `git dft` internally to evaluate exact semantic deltas.
2. Verify if any logging statement leaks sensitive parameters (token, password, PII).
3. Validate error-handling paths: ensure exceptions are neither swallowed nor rethrown untyped.
4. Output findings in a concise table: `| File | Line | Severity | Issue | Recommended Fix |`.
