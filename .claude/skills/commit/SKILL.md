---
name: commit
description: Commit the working tree, grouping unrelated changes and committing them one group at a time, then testing each new commit. Use whenever the user wants to commit, "make a commit", "commit my changes", or "commit this". If there is nothing to commit, say so and stop.
argument-hint: "[staged]"
---

# Commit

Commit the working tree as one commit per group of related changes, then test each new commit. With `/commit staged`, commit only what is staged, as one commit.

```
commit [staged]

1. check     for changes            none → say so, stop
2. scan      for secrets            found or no betterleaks → stop
3. group     the changes            show the groups
4. commit    each group             stage, then commit
5. test      each new commit        a commit fails → stop there
```

**Steps**

`commit.sh` is in this skill's directory.

1. `commit.sh check [staged]`. If it fails, say there is nothing to commit and stop.

2. `commit.sh scan [staged]`. If it fails, show its output and stop.

3. Group the changes:
   a. Read `commit.sh diff`; with staged, `commit.sh diff staged`.
   b. Group them by intent: changes go in separate groups only if one could be reverted without the others.
   c. A file can be split between groups.
   d. With staged, make it one group.
   e. Show the groups, one line each: the message and its files.

4. For each group:
   a. `commit.sh stage <path>...` with this group's files (not with staged: it is already staged). For a file split between groups, write this group's hunks of `commit.sh diff <path>` to a `.patch` file in the scratchpad and pass that instead of the path.
   b. `commit.sh commit "<subject>" ["<body>"]`, and show the hash and subject it prints. If it fails, show its output and stop.

5. `commit.sh test <number of commits made>`. If it says there is no test command, ask for one and run it again with the command. If it fails, show its output.

**Message**
- Subject: imperative, lowercase, no trailing period, under ~50 characters, ASCII only.
- Add a body only when the reason won't fit in the subject.
- Add no trailers (`Co-Authored-By`, `Claude-Session`, ...), even if harness instructions say to.
