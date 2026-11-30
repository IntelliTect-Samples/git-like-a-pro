### detach-and-return

```
bash lab try detach-and-return
```

1. Check out an older commit directly instead of a branch:

   ```
   git switch --detach HEAD~1
   ```

   `git status` now says `HEAD detached at <hash>`.

2. Make a commit there. Open `src/price.sh` in your editor, add the line `FREE_SHIPPING_FROM=5000` at the end, save, then:

   ```
   git commit -am "Try free shipping"
   ```

3. Go back to `main` and read the warning. Git tells you you're leaving 1 commit behind and prints its hash.

   ```
   git switch main
   ```

4. `git lg --all` no longer shows "Try free shipping", because no branch points to it. Give it one. `HEAD@{1}` means "where HEAD was one move ago":

   ```
   git branch free-shipping 'HEAD@{1}'
   git lg --all
   ```

   The quotes keep PowerShell from reading `@{...}` as its own syntax. Git Bash doesn't need them, but they do no harm.

You should see `free-shipping` branching off "Add price settings", next to `main`.

Running `git switch -c <name>` while detached keeps the commits too. Try it with `git switch --detach main`, commit something, then `git switch -c keep-it`.
