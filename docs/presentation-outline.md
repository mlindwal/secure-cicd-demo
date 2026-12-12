# Presentation outline (15 min)

| Min | Slide / segment | Message |
|---|---|---|
| 0–1 | Title + why I picked case 1 | Security and speed are often seen as opposites. I want to show they aren't. |
| 1–3 | Assumptions + current state | Make assumptions explicit (air-gapped, separation of duties, skeptical team). Show I understand the context. |
| 3–5 | Principles + architecture diagram | Git as truth, same pipeline for everyone, pull not push, verify at the end too. |
| 5–10 | **Live demo** | 1. Show a PR → CI gates (test, SAST, scan, SBOM, sign). 2. Merge → Argo CD deploys to dev. 3. `demo.sh unsigned`: the cluster refuses an image not built by CI. 4. `demo.sh drift`: a manual change is reverted. 5. Promote-to-prod PR = change approval. |
| 10–12 | Roadmap + people | Phase 0 is *listening*. Pilot service, quick wins, DORA as baseline. Tooling is the easy part. |
| 12–14 | AI with guardrails | Layered guardrails (instructions are a request, the rest is enforcement). Monorepo: access control decides, not AI convenience. |
| 14–15 | Risks + summary | What I'd do first on Monday. |

## Demo prep checklist
- [ ] Cluster up, Argo CD UI logged in, terminals prepared with large font
- [ ] An open PR with a small change ready to merge (green CI already run)
- [ ] Pre-recorded video of the whole demo as a fallback
- [ ] `scripts/demo.sh status` tested just before

## Likely questions to prepare for
- How does this work in a fully air-gapped network? (Mirrors, internal registry, self-hosted runners, DB imports for the scanner)
- What if the security organization won't accept PR approval as change management?
- How do you handle the database and stateful parts?
- Rollback? (git revert → Argo CD syncs; the image is immutable and still in the registry)
- What does this cost, and who owns the platform?
- How do you convince the team member who's been doing it manually for 15 years?
- Why Kyverno and not OPA/Gatekeeper? (Simpler YAML-based policies, built-in image verification. Either works)
