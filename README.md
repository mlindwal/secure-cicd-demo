# Modern delivery pipeline for a legacy team (prototype)

A working prototype of a secure, automated delivery flow: from commit to a signed,
scanned image running in Kubernetes, with **no manual steps and no human or CI access to the cluster**.

- Reasoning, assumptions, roadmap: [docs/approach.md](docs/approach.md)
- AI guardrails and monorepo discussion: [docs/ai-guardrails.md](docs/ai-guardrails.md)
- Presentation plan: [docs/presentation-outline.md](docs/presentation-outline.md)

## Architecture

```mermaid
flowchart LR
    dev[Developer or AI agent] -->|PR| git[(Git)]
    git --> ci

    subgraph ci[CI: same gates for everyone]
      t[Test] --> s[SAST<br/>Semgrep] --> b[Build] --> sc[Image scan<br/>Trivy] --> sb[SBOM<br/>Syft] --> sig[Sign + attest<br/>cosign]
    end

    sig -->|push| reg[(Registry)]
    sig -->|commit digest<br/>to dev overlay| git
    git -->|promote-prod PR<br/>CODEOWNER approval| git

    subgraph cluster[Kubernetes]
      argo[Argo CD] -->|apply| adm{Kyverno<br/>admission}
      adm -->|signed + hardened| ok[parts-api<br/>dev / prod]
      adm -.->|unsigned / root| rej[Rejected]
    end

    argo -->|pull desired state| git
    ok -->|pull image| reg
```

## Repository layout

```
app/                     Go service + Dockerfile (distroless, non-root)
.github/workflows/       ci.yml (gates + sign + promote dev), promote-prod.yml (PR-based)
gitops/                  Kustomize base, dev/prod overlays, Argo CD applications
platform/                kind cluster config, Kyverno policies
scripts/                 gen-signing-key.sh, bootstrap.sh, demo.sh
AGENTS.md, CLAUDE.md,    AI agent rules and enforced permissions
.claude/settings.json
```

## Running it

**Prerequisites:** a public GitHub repo with this code, plus locally:
`brew install colima docker kind kubectl helm cosign` (or Docker Desktop instead of Colima).

```sh
# 1. Push to GitHub (public repo, so Argo CD and the cluster can pull without credentials)
git init && git add . && git commit -m "Initial prototype"
gh repo create <name> --public --source . --push

# 2. Signing key → GitHub secrets. Commit the public key.
scripts/gen-signing-key.sh
git add cosign.pub && git commit -m "Add CI signing public key" && git push

# 3. Trigger CI once (any change under app/), wait for it to go green, then:
#    GitHub → Packages → parts-api → Package settings → change visibility to Public
git pull   # fetch the digest commit made by CI

# 4. Local platform
colima start --cpu 4 --memory 8
scripts/bootstrap.sh

# 5. Demo
scripts/demo.sh status
scripts/demo.sh unsigned   # unsigned image is rejected
scripts/demo.sh unsafe     # root pod is rejected
scripts/demo.sh drift      # manual change is reverted by Argo CD
gh workflow run promote-prod   # opens a promotion PR
```

**Repository settings needed:**
- Settings → Actions → General → Workflow permissions: *Read and write* and
  *Allow GitHub Actions to create and approve pull requests* (for promote-prod).
- Branch protection on `main` (require PR + CODEOWNER review + status checks). Note that
  `promote-dev` pushes straight to `main`: either allow the Actions bot to bypass, or
  (cleaner, as in production) put the GitOps config in a separate repo.

## Prototype simplifications (and what production would look like)

| Prototype | Production in a restricted environment |
|---|---|
| GitHub + GitHub Actions + GHCR | Self-hosted GitLab/Gitea, self-hosted runners, Harbor |
| GitOps config in the same repo | Separate config repo with its own access control |
| Signing key as a CI secret | Key in HSM / Vault transit, rotation |
| Public base images | Internal mirror, pinned by digest, pre-scanned |
| kind on a laptop | OpenShift / RKE2 on-prem, multiple clusters per security domain |
| Actions pinned by tag | Pinned by commit SHA, updated via Renovate |
