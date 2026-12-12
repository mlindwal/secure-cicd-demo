# Case 1: Modern Delivery Pipeline for a Legacy Team

## The core argument

> Speed and security are not a trade-off. A manual process *feels* safe but is slow,
> inconsistent and hard to audit. An automated pipeline applies every security check to
> every change, leaves an audit trail without anyone writing one, and makes "who approved
> what, and what exactly is running?" a question git can answer in seconds.

## Assumptions

The case leaves a lot open, so I've made these assumptions explicit. Each one changes the design.

| Assumption | Consequence for the design |
|---|---|
| Strict security = defense context: classified or restricted networks, possibly air-gapped | Self-hosted everything (Git, CI runners, registry, AI models). No dependence on public SaaS at runtime. Key-based signing instead of keyless/public Sigstore. |
| Separation of duties and change approval are compliance requirements | Can't drop approvals, but can make them **faster and better**: an approval becomes a reviewed PR with an exact diff, not a ticket describing a change. |
| The team deploys by hand: copying artifacts, SSH, manual config on servers | Biggest wins: reproducibility (containers) and removing human hands from prod. |
| Some version control exists, but there are few automated tests | Tests are phase 1. Without them, automation only ships bugs faster. |
| The team is skeptical: "we've always done it this way, and it works" | Change is incremental, starts with one pilot service, and every step needs a visible benefit for *the team*, not just for management. |
| On-prem Kubernetes / OpenShift is available or can be | GitOps target. If not, the same principles apply to VMs with Ansible. The pipeline stays the same, only the last step changes. |

## Current state → target state

| | Today (assumed) | Target |
|---|---|---|
| Build | On a developer's machine | Reproducible, in CI, from a reviewed commit |
| Security checks | Manual review late in the process, or none | SAST, dependency and image scanning on **every** change |
| Artifact | "The jar on the share" | Immutable, signed container image + SBOM |
| Approval | Change board ticket, weekly meeting | PR approval by CODEOWNERS, recorded in git |
| Deploy | Someone with prod access runs a script | Argo CD pulls from git; no human or CI has push access to prod |
| Config drift | Unknown | Detected and reverted automatically |
| Audit | Reconstruct from tickets and memory | `git log` + signatures + SBOM per image |

## Design principles

1. **Git is the single source of truth.** For code, infrastructure and what runs where.
2. **Same pipeline for everyone.** Humans, bots and AI agents. No bypass, no fast lane.
3. **Shift security left, verify again at the end.** Scan in CI, but the cluster also
   checks signatures at admission (defense in depth). CI being compromised is not enough.
4. **Pull, don't push.** CI never holds cluster credentials. Argo CD inside the network pulls.
5. **Policy as code.** Hardening rules live in versioned, reviewed, testable files, not in a wiki.
6. **Incremental adoption.** One service first. Prove it, then scale.

## The prototype

See the [README](../README.md) for the architecture diagram and how to run it.
What it shows, mapped to the principles:

- `app/`: a small Go service with a multi-stage, distroless, non-root Dockerfile
- `.github/workflows/ci.yml`: test → SAST (Semgrep) → build → image scan (Trivy, blocks on
  fixable HIGH/CRITICAL) → SBOM (Syft) → sign + attest (cosign) → GitOps commit to dev
- `.github/workflows/promote-prod.yml`: promotion to prod is a PR that moves an already
  tested and signed digest. The image is not rebuilt.
- `gitops/`: Kustomize base + dev/prod overlays, Argo CD apps with self-heal
- `platform/policies/`: Kyverno rejects unsigned images and pods that don't meet hardening rules
- `AGENTS.md`, `.claude/settings.json`, `CODEOWNERS`: AI guardrails (see [ai-guardrails.md](ai-guardrails.md))

GitHub Actions + GHCR are stand-ins for the demo. The design maps 1:1 to an internal
GitLab with self-hosted runners and Harbor, which is what I'd expect in a restricted environment.

**Terraform / IaC:** deliberately not in the demo. In the target state, Terraform (or
OpenTofu) provisions the platform itself (VMs on vSphere, clusters, registry, DNS) through
the same PR → plan → review → apply flow. I'd introduce it in phase 3, after the team has
gotten used to "change via PR" for application code.

## Roadmap

| Phase | Weeks | What | Visible benefit for the team |
|---|---|---|---|
| **0. Listen** | 1–2 | Map the actual current flow with the team (value stream map). Measure the baseline. Pick a pilot service. | They're heard. We fix *their* pain points first. |
| **1. Foundation** | 2–6 | Everything in git, trunk-based with short-lived branches, CI with build + unit tests, PR reviews. | Fewer "works on my machine" problems, faster feedback |
| **2. Secure artifacts** | 6–12 | Containerize the pilot service, scans, SBOM, signing, internal registry. | Security findings in minutes rather than at the end of the project |
| **3. GitOps & policy** | 12–20 | Argo CD, PR-based promotion, Kyverno policies, IaC for the platform. Remove manual prod access. | Deploying is a merge. No more evening deploys by hand. |
| **4. Scale & AI** | 20+ | Roll out to more services through templates ("golden path"), AI assistance with guardrails. | New service to prod in a day, not a month |

## How to measure (DORA + security)

- **Lead time for changes**: commit → prod
- **Deployment frequency**
- **Change failure rate**
- **Time to restore**: rolling back = reverting a commit
- Security: % of prod images that are signed and have an SBOM, time from CVE disclosure to
  patched in prod, number of manual prod logins (target: 0)

Measure the baseline in phase 0, otherwise improvement can't be shown.

## Risks and how to handle them

| Risk | Mitigation |
|---|---|
| The team sees it as imposed from outside | Pilot with volunteers, pair programming, let them own the pipeline |
| Security/compliance does not accept the PR flow as change approval | Involve them early. Show that the audit trail is *better*, map controls to existing requirements |
| Scanners generate noise and people start ignoring them | Start with "fixable HIGH/CRITICAL" only, triage process, tighten gradually |
| Platform becomes a single point of failure | Platform as a product with an owner, runbooks, and redundancy |
| Air-gapped: dependencies and CVE databases can't be fetched | Internal mirrors (Artifactory/Nexus, Harbor proxy cache), controlled import of the vulnerability DB |
| Signing key leaks | HSM/Vault, key rotation, the key never in plaintext in CI |
