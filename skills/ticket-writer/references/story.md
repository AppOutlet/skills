# Story tickets

Use for a distinct capability or improvement that benefits a person, partner, or other system. Stories apply to client and backend work.

## Body

```markdown
## Context
[Motivation, who benefits, relevant background, constraints, and dependencies]

## Reference
- [Relevant design, API contract, docs, or related issue]

## Acceptance Criteria
- [ ] **GIVEN** [precondition],\
  **WHEN** [action or event],\
  **THEN** [observable outcome].\

## Out of Scope
[Boundaries or related work, when needed]
```

Write one testable GIVEN/WHEN/THEN criterion per important behavior. Cover relevant edge cases (e.g. empty, loading, error, permissions, compatibility); don't pad with irrelevant states. Describe constraints and outcomes, not implementation decisions. Omit empty sections.
