# Git cheat sheet

Everyday commands and the power moves we skipped in class, written for Git Bash. PowerShell tip at the bottom.

| | Command | What it does |
|---|---|---|
| **Inspect** | `git status -sb` | Short status, with ahead/behind |
| | `git log --oneline --graph --all` | The whole commit graph |
| | `git diff` / `git diff --staged` | Unstaged / staged changes |
| **Sync** | `git fetch --prune` | Update `origin/*`, drop deleted branches |
| | `git pull --rebase` | Fetch, then replay your commits on top |
| | `git range-diff main '@{u}' @` | After a rebase, pushed vs. new commits |
| | `git push --force-with-lease --force-if-includes` | Safer force push. See the recovery card |
| | `git rebase --update-refs main` | Stacked PRs. The whole stack moves |
| **History** | `git add -p` | Stage hunks. `s` splits, `e` edits |
| | `git rebase -i main` | Reword, squash, fixup, drop, reorder |
| | `git commit --fixup=<commit>` | Then `git rebase -i --autosquash main` |
| | `git rebase --exec "<test>" main` | Run the tests on every commit |
| | `git cherry-pick -x A..B` | Commits after A up to B (`A^..B` adds A) |
| **Stash** | `git stash -u -m "<message>"` | Named stash, new files included |
| | `git stash push -- <path>` | Only those files (`-u` for new ones, `-p` picks hunks) |
| | `git stash --staged` | Only what's staged |
| | `git stash branch <name>` | New branch from where you stashed, stash applied |
| **Find** | `git log -S <text>` or `-G <regex>` | Commits that add or remove it / touch it |
| | `git log -L :<function>:<file>` | One function's history (`-L 10,20:<file>`) |
| | `git blame -w -C -C <file>` | Skip whitespace, follow moved lines |
| | `git config blame.ignoreRevsFile <file>` | Blame skips commits listed there (the file must exist) |
| | `git bisect start <bad> <good>` | Then `bisect run <test>`, `bisect reset` |
| **Scale** | `git worktree add -b fix ../fix main` | A second working folder, same repo |
| | `git clone --filter=blob:none <url>` | Partial clone. Files download on demand |
| | `git sparse-checkout set <folder>` | Only that folder plus top-level files on disk (`disable` to undo) |
| | `git maintenance start` | Scheduled housekeeping for this repo |
| **Offline** | `git bundle create <file> A..main` | Commits after A in one file. `main` alone packs all |
| | `git fetch <file> main:<branch>` | Bundle's `main` into a local branch (`git bundle verify` first) |
| | `git format-patch main..feature` | One patch file per commit (`-o <dir>`) |
| | `git am <dir>/*.patch` | Apply them as commits (new hashes) |
| **Dots** | `git log A..B` | On B but not on A |
| | `git log --left-right A...B` | On one side only (`<` A, `>` B) |
| | `git diff A...B` | B's changes since it left A (a PR's diff) |
| | `git diff A B` | Snapshot vs. snapshot (`A..B` is the same) |

**PowerShell:** quote anything with braces, like `'HEAD@{1}'`, `'stash@{1}'` or `'@{u}'`. Unquoted, PowerShell mangles them. Quotes work in Git Bash too. PowerShell also doesn't expand `*.patch` for Git, so use `git am (Get-ChildItem <dir>\*.patch)`.
