\echo BEFORE
EXPLAIN (ANALYZE, BUFFERS)
SELECT task_id, owner_name, title, category, priority, current_status, due_on, tags
FROM task_tracker.task_dashboard
WHERE owner_id = 42
  AND due_on >= DATE '2026-10-01'
  AND due_on < DATE '2026-12-01'
ORDER BY due_on, task_id;

CREATE INDEX task_owner_due_date_idx
    ON task_tracker.task (owner_id, due_on, task_id);

\echo AFTER
EXPLAIN (ANALYZE, BUFFERS)
SELECT task_id, owner_name, title, category, priority, current_status, due_on, tags
FROM task_tracker.task_dashboard
WHERE owner_id = 42
  AND due_on >= DATE '2026-10-01'
  AND due_on < DATE '2026-12-01'
ORDER BY due_on, task_id;
