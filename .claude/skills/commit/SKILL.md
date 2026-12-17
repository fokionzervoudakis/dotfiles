---
name: commit
description: Commit the working tree, one commit per group of related changes, and test each.
disable-model-invocation: true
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

The scripts are in this skill's directory. Run them by absolute path from the repo you are working in; they run git in the current directory, so don't `cd` into the skill's directory.

1. `check.sh [staged]`. If it fails, show its output and stop.

2. `scan.sh [staged]`. If it fails, show its output and stop.

3. Group the changes:
   a. Read `diff.sh`; with staged, `diff.sh staged`.
   b. Group them by intent. Keep closely related changes as one group; split only changes that are clearly distinct pieces of work.
   c. A file can be split between groups.
   d. With staged, make it one group.
   e. Show the groups, one line each: the message and its files.

4. For each group:
   a. `stage.sh <path>...` with this group's files (not with staged: it is already staged). For a file split between groups, write this group's hunks of `diff.sh <path>` to a `.patch` file in the scratchpad and pass that instead of the path.
   b. `commit.sh "<subject>" ["<body>"]`, and show the hash and subject it prints. If it fails, show its output and stop.

5. `test.sh <number of commits made>`. If it says there is no test command, ask for one and run `test.sh <number of commits made> "<command>"`. If it fails, show its output.

**Message**
- Subject: imperative, lowercase, no trailing period, under ~50 characters, ASCII only.
- Add a body only when the reason won't fit in the subject.
