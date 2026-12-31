---
name: distill
description: Turn rejected and changed pitches into lessons for improve.
disable-model-invocation: true
argument-hint: "<folders...>"
---

# Distill

Write only to `memory.md` beside improve's real `SKILL.md`, not its symlink.

1. If no folders are given, ask for them.
2. Read `memory.md`, if it exists.
3. Read every `docs/ideas.md` in the folders.
4. Collect the `rejected` items, and the `accepted` ones whose reason says the fix changed.
5. Group them by reason. Skip groups of one.
6. Write one lesson per group that would have prevented every rejection or change in it.
7. Drop any lesson already in `memory.md`.
8. Drop any lesson that would have ruled out an item accepted as pitched.
9. If none is left, say only `No new lessons.` and stop.
10. Append the rest, numbered on from the last. Never change existing lessons.
11. Show the new lessons and say nothing else.

Lesson:

```
<number>. <name>: When <X>, <do Y>. | <repo>/<ID>, <repo>/<ID>
   - Pitched: <one item's logged title, copied as is>
   - Verdict: <accepted|rejected> - <the logged reason, copied as is>
```

Names are short and hyphenated, such as `delete-first`.
List IDs in alphabetical order. Use plain ASCII. Put commands in backticks.
