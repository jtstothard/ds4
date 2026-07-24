# 15 — Publish t10-wave64-broad-fix branch to GitHub remote

**What to build:**
The test scripts clone DS4 from `--branch t10-wave64-broad-fix` on the remote. This branch currently exists only locally. Push it to the fork (`jay-fork` remote) so disposable test hosts (Vultr, AMD DevCloud, any cloud box) can clone it.

Additionally, push the three test scripts under `scripts/` in the same branch or a sibling branch so they are co-located with the test target.

**Blocked by:** None — can start immediately.

**Status:** ready-for-agent

- [ ] Verify branch `t10-wave64-broad-fix` is clean (no uncommitted changes, HEAD at `1db16a8`)
- [ ] Push to `jay-fork` remote (or `origin` if using owned-direct mode)
- [ ] Verify the branch is cloneable from a clean environment (`git ls-remote`)
- [ ] Confirm the three scripts under `scripts/` (`ds4-mi300x-test.sh`, `ds4-vultr-budget-watchdog.sh`, `ds4-vultr-launch.sh`) are committed and present on the remote branch
