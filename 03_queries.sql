-- 1. How many October tasks in each category reached done before November?
WITH october_tasks AS (
    SELECT t.category_id,
           EXISTS (
               SELECT 1
               FROM task_tracker.task_status_history AS h
               INNER JOIN task_tracker.task_status AS s ON s.status_id = h.status_id
               WHERE h.task_id = t.task_id
                 AND s.code = 'done'
                 AND h.changed_at < TIMESTAMPTZ '2026-11-01 00:00+00'
           ) AS reached_done
    FROM task_tracker.task AS t
    WHERE t.created_at >= TIMESTAMPTZ '2026-10-01 00:00+00'
      AND t.created_at < TIMESTAMPTZ '2026-11-01 00:00+00'
), category_totals AS (
    SELECT category_id, count(*) AS created,
           count(*) FILTER (WHERE reached_done) AS completed
    FROM october_tasks
    GROUP BY category_id
)
SELECT c.name AS category, ct.created, ct.completed,
       round(100.0 * ct.completed / ct.created, 1) AS completion_pct
FROM category_totals AS ct
INNER JOIN task_tracker.category AS c ON c.category_id = ct.category_id
ORDER BY completion_pct DESC, c.name;

-- 2. Dashboard for one owner and due-date range. Its INNER and LEFT JOINs
--    are defined once in task_dashboard and reused in 04_explain.sql.
SELECT task_id, owner_name, title, category, priority, current_status, due_on, tags
FROM task_tracker.task_dashboard
WHERE owner_id = 42
  AND due_on >= DATE '2026-10-01'
  AND due_on < DATE '2026-12-01'
ORDER BY due_on, task_id;

-- 3. Number the events per task and measure time since the previous event.
SELECT h.task_id, s.code AS status, h.changed_at,
       row_number() OVER timeline AS event_number,
       h.changed_at - lag(h.changed_at) OVER timeline AS time_since_previous
FROM task_tracker.task_status_history AS h
INNER JOIN task_tracker.task_status AS s ON s.status_id = h.status_id
WHERE h.task_id BETWEEN 1 AND 12
WINDOW timeline AS (PARTITION BY h.task_id ORDER BY h.changed_at, h.status_event_id)
ORDER BY h.task_id, h.changed_at, h.status_event_id;
