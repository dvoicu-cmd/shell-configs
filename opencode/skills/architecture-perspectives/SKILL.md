---
name: architecture-perspectives
description: Use when the user provides an architecture proposal and asks for repository-grounded optimistic, neutral, and pessimistic perspectives before choosing a design.
---

# Architecture Perspectives

Run a read-only, multi-perspective review of an architecture proposal against a target repository.

## Trigger

Use when the user supplies a design, schema, deployment, data model, integration, API, or component architecture and asks for analysis from optimistic, neutral, and pessimistic perspectives. The user should provide the proposal, intended outcome, and any constraints; use the repository extractor to ground the analysis in the actual codebase.

## Rules

- Do not edit application code, infrastructure, or deployment configuration unless the user separately asks for implementation.
- Do not expose credentials, tokens, connection strings, or other secrets.
- Analyze the user's stated proposal rather than substituting an unrelated preferred architecture.
- Distinguish established repository facts, explicit user assumptions, and open questions.

## Workflow

1. Launch one `extractor` task to inspect the target repository.
2. Ask the extractor to report the repository facts relevant to the proposal, including existing components, data flows, dependencies, conventions, tests, and exact file/line references.
3. In parallel, launch exactly three read-only `generalist` tasks. Include the user's complete proposal and the extractor findings in every prompt:
   - **Optimistic:** identify benefits, enabling assumptions, and the smallest practical adoption path.
   - **Neutral:** compare viable alternatives, tradeoffs, decision criteria, and an evidence-based default.
   - **Pessimistic:** identify failure modes, operational/security risks, scaling limits, migration concerns, and required mitigations.
4. Do not have subagents edit files or cloud resources.
5. Synthesize the results only after all four reports are available.

## Evaluation Checklist

Apply the relevant parts of this checklist to the proposal:

- Functional fit with existing code, team conventions, and delivery constraints.
- Data model, API, security, reliability, observability, performance, scalability, cost, and operational impact.
- Failure modes, rollback or recovery, migration, backward compatibility, testability, and ownership.
- The smallest useful implementation phase and which questions must be resolved before implementation.

## Response Format

Return a concise, decision-oriented report with these sections:

1. **Repository Context**: facts relevant to the proposal, with file references.
2. **Perspective Summary**: optimistic, neutral, and pessimistic findings.
3. **Recommendation**: the preferred option, rejected alternatives, and why.
4. **Required Changes**: architecture, data/API contracts, operational requirements, and tests.
5. **Phased Adoption**: smallest safe next step followed by future hardening.
6. **Open Questions and Risks**: what remains uncertain or needs a product decision.

State assumptions and remaining risks. Keep the recommendation tied to evidence from the inspected repository.
