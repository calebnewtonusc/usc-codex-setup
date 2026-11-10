---
description: Safely undo my last change
---
Look at `git status` and `git log --oneline -5` and tell me in plain English what my last change was. If it isn't saved yet, ask before throwing it away. If it's saved or live, use `git revert` so the history stays, and never force push. Then show me that it's back.
