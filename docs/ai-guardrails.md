# AI in the delivery flow, with guardrails

**Position:** AI agents are just another contributor. They get *less* trust than a human,
not more, and they go through the same pipeline. The pipeline built in phases 1–3 is what
makes AI safe to introduce. That's why AI comes in phase 4 and not before.

## Guardrails in layers

You can't rely on any single layer, because an agent might ignore its instructions.

| Layer | What | In the prototype |
|---|---|---|
| 1. Instructions | Agent-readable rules about what's allowed | `AGENTS.md`, `CLAUDE.md` |
| 2. Agent permissions | Technical blocks in the agent tool: no secrets, no prod config, no push, no cluster | `.claude/settings.json` |
| 3. Repository | Branch protection, CODEOWNERS, required reviews. An agent can open a PR but never merge it | `.github/CODEOWNERS` |
| 4. Pipeline | Tests, SAST, image scanning, signing. Same for everyone | `ci.yml` |
| 5. Runtime | Admission policies reject anything unsigned or insecure, whoever tried to deploy it | `platform/policies/` |
| 6. Data | Code never leaves the network: self-hosted/on-prem models or an approved enclave. Logging of prompts and responses | Policy decision, not in demo |

**Point to make in the presentation:** layer 1 is a request, layers 2–5 are enforcement.
Even if an agent ignores AGENTS.md, it can't get unreviewed code into production.

## Specific risks with AI-generated code

- **Hallucinated or typosquatted dependencies.** Allow-listed internal mirror only, and new
  dependencies flagged in review.
- **Plausible but subtly wrong code.** Mandatory tests; reviewers are told the PR is AI-generated.
- **Weakening checks to "make CI green".** Forbidden in AGENTS.md, CODEOWNERS on CI/policy files.
- **Prompt injection via code, issues or docs the agent reads.** Least privilege limits
  what a hijacked agent can do; no secrets in reach.
- **Data leakage.** For classified code, no external model APIs at all.
- **Review fatigue.** Large AI PRs get rubber-stamped. Keep PRs small, and limit how many
  agent PRs are open at once.

## Monorepo vs polyrepo, from an AI-agent perspective

The question: should related projects live in one repository so that an agent sees the
whole system and can make cross-cutting changes (e.g. change an API and all its consumers
in one PR)?

| | Monorepo | Polyrepo |
|---|---|---|
| **Agent context** | Full picture in one checkout. Can find all callers and change everything atomically | Must be given context from other repos explicitly |
| **Cross-cutting changes** | One PR, one review, atomic | N coordinated PRs, versioning, release ordering |
| **Consistency** | One set of tools, rules and AGENTS.md | Drift between repos |
| **Access control** | ⚠️ Coarse: hard to give someone access to *part* of the repo. **A big problem with need-to-know / classified code** | Natural boundary: repo = access boundary |
| **Blast radius** | An agent (or a person) with access can touch everything | Limited per repo |
| **CI/build** | Needs affected-only builds (Bazel/Nx/Turborepo), or everything is rebuilt | Simple per repo |
| **Context window** | Large repos exceed what the agent can hold. It still has to search | Smaller, more focused |

**My recommendation for this context:** don't pick monorepo *for the AI's sake*.
- Group by **security domain and team ownership**: one monorepo per domain or system
  where the same people have the same access is a good middle ground.
- Give agents cross-repo context with **tooling rather than repo structure**: multi-repo
  workspaces, a code search index, or MCP servers that expose other repos' APIs/contracts read-only.
- Cross-cutting changes over a stable contract (OpenAPI/protobuf) are better handled by
  versioned contracts than by atomic changes across a whole codebase. That's true for
  humans too.

In a defense environment, access control decides. The AI's convenience should not
dictate the repository structure.
