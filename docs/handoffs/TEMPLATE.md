<!-- Continuation handoff (Rule 16). Working state for resuming this task in a fresh
     session. Copy to docs/handoffs/<branch>.md, keep it current, delete it when the task
     merges. Goal: a fresh session resumes from THIS FILE ALONE. -->

# Continuation — <branch>

> Resuming in a new session? Assume zero memory of the prior one. Read this top-to-bottom,
> run **Verify current state**, then start at **Next action**.

**Task:** <one line — what you're building/fixing>
**Success =** <the done criteria you're working toward>
**Branch:** `<branch>`

## Done so far (this task)
- <commit / file / step already completed>

## In progress right now
<the exact half-finished thing: which file, what's left on it, the test you were chasing>

## Next action
1. <the precise next step>
2. <…>

## Verify current state
```
<command>        # expected: <result, e.g. "375 passed">
```

## Decisions & assumptions not yet in the code
- <choices made this session a fresh agent couldn't infer from the code>

## Gotchas
- <anything that will trip up the next session>
