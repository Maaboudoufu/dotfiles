---
description: Search past sessions and lessons in agentmemory
---

Search agentmemory for: $ARGUMENTS

1. Call `memory_smart_search` with the query and `limit: 10`, and `memory_lesson_recall` with `limit: 5`.
2. Group the results by session. Show each one's type, title and narrative, and list lessons separately.
3. If nothing matches, suggest 2-3 other search terms. Only report what the tools returned.
