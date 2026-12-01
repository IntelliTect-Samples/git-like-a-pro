# Changelog

## 0.2.0 (unreleased)

- `lab doctor` warns when your Git signs commits: repos you clone yourself in a Try-it (folder-remote, submodule-bump) don't get the labs' override, and those Try-its now say how to turn it off there.
- Fixed: escape-room room 3's stretch has one conflict, not two. submodule-trap says to branch from the detached HEAD before switching away. Clearer steps in peek-inside (which hash to copy), ff-only (the hint before the error), cherry-pick-hotfix (run the extra on release/1.0), revert (newer Git says Reapply) and force-push step 2 (the second rejection's message).
- New labs: force-push (Rebase workflows with Bitbucket), bisect (Finding when and why things changed) and the air-gap capstone (History cleanup, strategies and structure), which needs git-lfs.
- 26 more Try-its, at least one for every section, plus rerere. `try/README.md` is now generated from `try/parts/` by `bash tests/build-try-readme.sh`.
- The tool tells you plainly when a lab needs git-lfs and it isn't installed.
- peek-inside now opens with a look around `.git` (HEAD, a branch file, the objects folder) and takes 4 minutes.
- Started from WSL against a Windows folder (typing `bash` in PowerShell), the tool stops and tells you to use `.\lab.cmd` or Git Bash. `lab doctor` reports this too.
- Lab READMEs tell Windows users to work in Git Bash.
- Fixed the `git lfs ls-files` and `bundle verify` hints. The bare-repo-on-the-stick stretch now uses a named remote, which LFS needs. Autofetch wording corrected (it's off by default in VS Code). Clearer hints in reviewable, escape-room, force-push and conflicts.
- In bisect and force-push, `--check` no longer counts a goal as done before you've worked on it. Force-push step 3 now passes only after you've tried to rewrite and delete `main` and both were refused.
- `lab doctor` warns when Git's editor is VS Code without `--wait`, which makes `rebase -i` do nothing.
- After building a lab, the ready message prints the `show`, `--check` and `hint` commands with the kit's full path, so you can copy them and run them from inside the lab folder.
- Mistyped names get a suggestion ("Did you mean: bash lab conflicts"), and a Try-it typed without `try` (or a lab typed with it) says which it is. `escape-room --step` points you to `--room`.
- `bash lab clean` deletes every practice folder the kit built, after listing them and asking (`--yes` skips the question). Folders the kit didn't make are left alone.
- For Try-its you work on from a subfolder (folder-remote, pull-rebase, revert, tracking), the ready message's "Go there" line takes you straight into it, so `../usb.git` and the like land inside the workspace.
- Every Try-it step now works the same in PowerShell (7 and Windows PowerShell 5.1) and Git Bash. `@{...}` revisions are quoted. `git am` names its patch files instead of using `*`. Steps that changed a file with `echo ... >>` now say to edit it, because Windows PowerShell 5.1 writes UTF-16. blame-reformat writes its ignore file with `git log --output`.
- tracking and force-push: run Alex's script with `git teammate`, a Git alias that uses Git's own bash from any shell. Run with WSL's bash by mistake, the script stops and says so instead of failing with an ssh error.
- air-gap: the Step 2 goals no longer show done before all three patches are applied.
- escape-room: the room 3 stretch says you'll resolve `prices.txt` twice, and that the check shows room 3 as not done afterwards.
- Messages from `lab.cmd` name `.\lab.cmd` (or its full path) instead of `bash lab`.
- `bash lab list` and `try/README.md` follow the order of the slides. The commit-msg hook asks for a Jira key, as the slides do.
- `bash lab show <name>` prints the instructions for one lab or Try-it, and `bash lab show <lab> <step>` just one step. Building a Try-it prints its steps right away, and the ready message names the `show` command. `bash lab try <name> show` and `bash lab <lab> --show` work too, and never rebuild anything.
- Two one-page handouts in `handouts/`: a Git cheat sheet and a recovery card ("I messed up - now what?"), each with a printable PDF.

## 0.1.0

- The `lab` tool with list, doctor, play, try, hint, open and version. It can build a lab at any step (`--step`), rebuild one room (`--room`) and check a lab (`--check`).
- `lab.cmd` launcher for Windows (cmd and PowerShell).
- Labs: conflicts (Merging vs. rebasing), reviewable (Crafting clean history), escape-room (Undo almost anything).
- Try-its: playground, peek-inside.
- Tests on Linux, macOS and Windows, with the same commit hashes everywhere (`tests/expected-refs.txt`).
