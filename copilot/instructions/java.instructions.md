---
applyTo: "**/*.java"
---
# Java & Spring Core Standards

1. Architecture Rules:
   - Controllers MUST NOT contain business logic; delegate to Services.
   - Entities must never be returned directly across API boundaries; map to DTOs.
   - Prefer constructor injection over `@Autowired` field injection.

2. Database & Persistence:
   - Ensure all write operations run inside `@Transactional(rollbackFor = Exception.class)`.
   - Queries must use bind parameters; strict prohibition against raw string concatenation.

3. Testing:
   - Write unit tests using AssertJ (`assertThat(...)`) instead of JUnit assertions.
