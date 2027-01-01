---
name: improve
description: Pitch one fix or change for this repo.
disable-model-invocation: true
---

# Improve

Write only to `docs/ideas.md`.

1. Follow the lessons in `memory.md`.
2. Read `docs/ideas.md`, `docs/improve.md`, and `docs/propose.md`.
3. Pitch proposed items in `docs/ideas.md` first.
4. Don't pitch anything else already logged.
5. Read the repo.
6. Pick one fix or change. Prefer a fix.
7. If none is worth it, say only `Nothing found.` and stop.
8. Find every other place with the same problem or gap.
9. Log it as `proposed`, with an ID from `id.sh`.
10. Pitch it as rendered markdown in this shape, and say nothing else.
    Fence only the examples, one case each with no prose:

    ````
    **<ID> - <title>**

    <the problem in one plain line>

    **Today**
    ```
    <example>
    ```

    **With the fix**

    <the fix in one plain line>

    ```
    <example>
    ```
    ````

11. Ask "Accept or reject?" in plain text.
12. If accepted, log it as `accepted`.
13. If rejected, suggest a reason. Once one is confirmed, log it as `rejected`.
14. Say only `<ID> accepted. Build?` or `<ID> rejected: <reason>.`
15. If the fix changes, now or during the build, log `Changed: <what and why>` as the reason.
    Leave out implementation details.
    Keep the rest of the entry as pitched.
    Never log a new entry from the discussion.

Log line:

```
- <ID> | <date> | <fix|change> | <proposed|accepted|rejected> | <title> - <description> | <reason> | Lessons: <name> - <what it changed>; ...
```

List only lessons that changed the pitch, or `none`.
Say what each one changed, even if older entries don't.
Use plain ASCII. Put commands in backticks.
