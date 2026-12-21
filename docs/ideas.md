# Ideas

- BHQF | 2026-12-21 | fix | accepted | /cleanup leaves empty folders behind - links.sh deletes dangling links into the repo but not the folders stow made for them, so a removed skill leaves an empty folder such as ~/.claude/skills/propose; remove each emptied parent folder too. Check: `ls -A ~/.claude/skills/propose` prints nothing, though the repo has no such folder. |  | Lessons: none
