# 12  Git workflow

The original folder had no Git repository. The first local commit captures the existing starter on main. Develop branches off main. Work proceeds on feature/marketplace-foundation. No remote repository was supplied. Keep this private until the owner chooses a GitHub destination and authorizes publication.

## Save a verified change

```sh
git status --short --branch
git diff
dart format .
flutter analyze
flutter test
git add lib test
git diff --cached --check
git diff --cached
git commit -m "feat: add locality selection"
git log --oneline --decorate -8
```

Stage only reviewed files belonging to the change. Include related configuration, lockfiles and documentation intentionally. If Git reports an identity error, configure a suitable repository-local name and email. Check `git status` before switching. Never discard another person's changes.

## Integration

Create each new branch from current develop using `git switch -c feature/name` or `git switch -c fix/name`. Review small commits, tests, device evidence and migration impact. Integrate verified work into develop. Promote release candidates to main only after review. Use a reverting commit for rollback. Never force-push shared history. Check that secrets, signing assets, logs, emulator exports and real customer data remain untracked.
