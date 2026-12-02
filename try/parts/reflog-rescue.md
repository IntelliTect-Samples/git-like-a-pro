### reflog-rescue

```
bash lab try reflog-rescue
```

`experiment` has two commits that aren't on `main`. You can see them with `git lg --all`.

1. Delete the branch, as if by accident:

   ```
   git branch -D experiment
   ```

   `git lg --all` no longer shows its commits.

2. Look at where HEAD has been:

   ```
   git reflog
   ```

   Find `commit: Limit coupons to one per order`, the last commit made on `experiment`. Its name is on the same line: `HEAD@{2}` if you've done nothing else since building the Try-it. The number counts moves of HEAD, so every switch, commit or GUI undo shifts it. Use the name your reflog shows.

3. Check it's the right commit, then put a branch back on it (use your number if it isn't 2):

   ```
   git log -1 'HEAD@{2}'
   git branch experiment 'HEAD@{2}'
   git lg --all
   ```

   The quotes keep PowerShell from reading `@{...}` as its own syntax. Git Bash doesn't need them, but they do no harm.

   A wrong number doesn't give an error: `git branch` makes the branch at whatever commit that name points to. That's why you check first.

`experiment` should be back with both commits, "Try coupons" and "Limit coupons to one per order".

Extra: run `git reflog experiment` now and it shows only one entry. Deleting a branch deletes its own reflog too, so it was HEAD's reflog that saved you. `git branch -D` also printed the hash (`was <hash>`), and `git branch experiment <hash>` works as well.
