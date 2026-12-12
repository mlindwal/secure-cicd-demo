# Instructions for AI coding agents

These rules apply to every AI agent working in this repository (Claude Code, Copilot, Cursor, etc.).
They are a guide; the **hard** guardrails are enforced by CI, branch protection, CODEOWNERS,
agent permission settings (`.claude/settings.json`) and cluster admission policies.
An agent that ignores this file still cannot get unreviewed code into production.

## You may
- Change code under `app/` and add or update tests in the same change.
- Run `go vet ./...` and `go test ./...` in `app/`.
- Propose changes through a branch and a pull request.

## You must not
- Push to `main`, merge pull requests, or approve your own changes.
- Edit `gitops/overlays/prod/`, `.github/`, `platform/policies/` or this file. These are
  human-owned control points: propose the change in the PR description instead.
- Read, print or handle secrets or signing keys (`cosign.key`, `.env*`, tokens).
- Run `kubectl`, `helm`, `cosign` or anything that talks to a cluster or a registry.
- Add dependencies without stating why in the PR. Every dependency is reviewed and scanned.
- Disable, skip or weaken a test, linter rule or scan to make a check pass.

## Every PR from an agent
- States that it was AI-generated and which agent/model produced it.
- Explains *why*, not just *what*, so the human reviewer can judge it.
- Goes through exactly the same pipeline as human changes. There is no fast lane.
