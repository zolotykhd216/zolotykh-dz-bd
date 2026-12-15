BEGIN;

INSERT INTO task_tracker.app_user (email, display_name)
SELECT 'user' || n || '@example.test', 'User ' || n
FROM generate_series(1, 150) AS users(n)
ORDER BY n;

INSERT INTO task_tracker.category (name)
VALUES ('Study'), ('Work'), ('Household'), ('Health'), ('Finance'), ('Projects');

INSERT INTO task_tracker.priority (name, sort_rank)
VALUES ('Low', 1), ('Normal', 2), ('High', 3);

INSERT INTO task_tracker.task_status (code, name)
VALUES ('todo', 'To do'), ('active', 'In progress'),
       ('done', 'Completed'), ('cancelled', 'Cancelled');

INSERT INTO task_tracker.tag (name)
VALUES ('online'), ('deep work'), ('short'), ('errand'), ('phone'), ('review');

INSERT INTO task_tracker.task (owner_id, category_id, priority_id, title, created_at, due_on)
SELECT 1 + (n - 1) % 150, 1 + (n / 7) % 6, 1 + (n / 11) % 3,
       'Task ' || n, TIMESTAMPTZ '2026-09-01 09:00+00' + ((n - 1) % 91) * INTERVAL '1 day',
       DATE '2026-09-01' + ((n - 1) % 91) + 1 + n % 15
FROM generate_series(1, 30000) AS tasks(n)
ORDER BY n;

INSERT INTO task_tracker.task_tag (task_id, tag_id)
SELECT task_id, 1 + (task_id / 5) % 6
FROM task_tracker.task
WHERE task_id % 4 <> 0
UNION ALL
SELECT task_id, 1 + (task_id / 5 + 2) % 6
FROM task_tracker.task
WHERE task_id % 5 = 0 AND task_id % 4 <> 0;

INSERT INTO task_tracker.task_status_history (task_id, status_id, changed_at)
SELECT t.task_id, s.status_id, t.created_at + step.delay
FROM task_tracker.task AS t
CROSS JOIN LATERAL (
    VALUES ('todo', INTERVAL '0 days', true),
           ('active', INTERVAL '1 day', t.task_id % 7 < 5),
           ('done', INTERVAL '2 days' + (t.task_id % 13) * INTERVAL '1 day', t.task_id % 7 < 3),
           ('cancelled', INTERVAL '2 days', t.task_id % 7 = 5)
) AS step(code, delay, applies)
INNER JOIN task_tracker.task_status AS s ON s.code = step.code
WHERE step.applies;

COMMIT;

ANALYZE task_tracker.app_user;
ANALYZE task_tracker.category;
ANALYZE task_tracker.priority;
ANALYZE task_tracker.task_status;
ANALYZE task_tracker.task;
ANALYZE task_tracker.tag;
ANALYZE task_tracker.task_tag;
ANALYZE task_tracker.task_status_history;
