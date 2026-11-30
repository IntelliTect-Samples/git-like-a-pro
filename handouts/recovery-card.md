# I messed up - now what?

Committed work is hard to lose. Uncommitted work is easy to lose. Start with `git status`, which often names the way out. Braces are quoted for PowerShell.

Your safety nets are `git reflog` (everywhere HEAD has been, kept 90 days, or 30 once off the branch), `ORIG_HEAD` (HEAD before the last reset, rebase, merge or `am`) and `'<branch>@{1}'` (where a branch was one move ago).

| If you... | Do this |
|---|---|
| 2 commits on `main` by mistake | `git branch <new>`, `git reset --hard HEAD~2`, `git switch <new>` |
| ...they belong on `<other>` | `git switch <other>`, `git cherry-pick main~2..main`, then back on `main`, `git reset --hard HEAD~2` |
| Deleted a branch | `git branch <name> <hash>`, hash from the delete message or `git reflog` |
| Bad reset or local merge | `git reset --hard ORIG_HEAD`, or a hash from `git reflog` |
| ...and committed since | `git reset --hard <lost hash>`, then `git cherry-pick <new commit>` |
| Finished a bad rebase | `git reset --hard '<branch>@{1}'` |
| Detached HEAD commits | `git switch -c <name>`, or after leaving, `git branch <name> <hash>` (hash in the "leaving ... behind" warning) |
| Dropped a stash | `git stash apply <hash>`, hash from the "Dropped" line. Lost it? `git show` each dangling commit that `git fsck --no-reflogs` lists |
| Pushed a bad commit | `git revert <commit>`, then push. Nothing is rewritten |
| Pushed a bad merge | `git revert -m 1 <merge>`. Revert that revert before re-merging |
| Got stuck halfway | `git merge --abort` (or `rebase`, `cherry-pick`, `revert`, `am`), `git bisect reset` |

**Discarding changes - no undo**

| Command | Throws away |
|---|---|
| `git restore <file>` | Unstaged edits to that file |
| `git restore --staged <file>` | Nothing. It only unstages |
| `git restore -SW <file>` | Staged and unstaged edits to that file |
| `git reset --hard` | All changes to tracked files (several fixes above use it, so commit or stash first) |
| `git clean -nd`, then `-fd` | Lists, then deletes untracked files and folders |

- Git never saved those edits, so the reflog can't help. Unsure? `git stash -u` first.
- Lost something you had staged? `git fsck --lost-found` puts copies in `.git/lost-found/other/`.
- `git reset --hard <commit>` overwrites an untracked file if that commit tracks the same path. `git switch` refuses.

**Force-push safely**

- Never plain `--force` on a shared branch. Use `git push --force-with-lease --force-if-includes`.
- Rejected as "stale info"? Someone pushed. `git fetch`, see their commits with `git log 'HEAD..@{u}'`, then `git pull --rebase`, fix conflicts, push.
- That keeps your old pushed commits too. Rewrote to remove something, like a secret? Cherry-pick only their commits instead, then `git push --force-with-lease`.
- Pushed over a teammate? The old tip is in your push output (`+ old...new`). If you have it, `git log new..old` lists what you dropped. Cherry-pick their commits back and push. Warn them before they pull.
