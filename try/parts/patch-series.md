### patch-series

```
bash lab try patch-series
```

`shop` has a `feature` branch with two commits. `offline` is a copy of `shop`'s `main` with no remote, like a repo on a network you can't push to.

1. Turn the two commits into patch files:

   ```
   cd shop
   git log --oneline main..feature
   git format-patch main..feature -o ../patches
   ```

   You get one file per commit, numbered in order. Open one and you'll see it's an email with the author, date, message and diff.

2. Apply them in the other repo:

   ```
   cd ../offline
   git am ../patches/0001-Add-a-discount-setting.patch ../patches/0002-Explain-discounts.patch
   ```

   Each file is named after its commit's subject. In Git Bash, `git am ../patches/*.patch` does the same, but PowerShell doesn't expand `*` for Git.

3. Compare the commits on both sides:

   ```
   git log --oneline -3
   git -C ../shop log --oneline -3 feature
   ```

   Same messages and same changes, but the two new commits have different hashes.

4. See why:

   ```
   git log --format=fuller -1
   ```

   The author and author date came from the patch. The committer is you and the commit date is now, so the commit object differs and so does its hash.

To go further, run `git show HEAD | git patch-id` from `offline`, then `git -C ../shop show feature | git patch-id`. The first column, the patch ID, matches. The second, the commit, doesn't. Use Git Bash or PowerShell 7 for this: Windows PowerShell 5.1 adds a byte-order mark when it pipes text, so the IDs don't match. `patch-id` hashes only the change, so it spots the same change even when the hashes differ. Rebase and `git cherry` use it to skip changes that are already there.
