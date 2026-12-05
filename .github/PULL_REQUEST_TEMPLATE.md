## Summary
<!-- Briefly describe what changed and why. Link related issues: Fixes #123 -->

## Type of change
- [ ] Bug fix
- [ ] UI / visual polish
- [ ] Feature
- [ ] Refactor / performance
- [ ] Documentation

## Visual and mode checklist
<!-- Required for any UI or styling change. -->
- [ ] Tested in **Dark Mode**
- [ ] Tested in **Light Mode**
- [ ] Tested with **Liquid Glass** (blur on) and **Blur off (Solid)**
- [ ] Checked fractional display scaling and `Reduce Motion` / `High Contrast` where relevant
- [ ] Attached before / after screenshots or a short recording below

## Code and test checklist
- [ ] Ran `sh tests/run.sh` (or relevant `Mac/tests/*.test.sh`) and `qmllint`
- [ ] Used `Theme` tokens / `GlassPolicy` / `Paths` (no hardcoded machine paths or raw one-off colors)
- [ ] Kept `config/quickshell/Mac/ui/` free of service imports and `LerpSettings` read-only via IPC

## AI assistance
- [ ] This PR was written or assisted by an AI tool (all changes were reviewed and tested locally in both Dark and Light modes)

## Before / after
<!-- Paste screenshots or a short clip for any visual change. -->
