BEGIN;

CREATE SCHEMA task_analytics;

CREATE TABLE task_analytics.dim_date (
    calendar_date date PRIMARY KEY,
    calendar_year smallint NOT NULL,
    calendar_month smallint NOT NULL CHECK (calendar_month BETWEEN 1 AND 12),
    day_of_month smallint NOT NULL CHECK (day_of_month BETWEEN 1 AND 31)
);

CREATE TABLE task_analytics.dim_user (
    user_id integer PRIMARY KEY,
    display_name text NOT NULL
);

CREATE TABLE task_analytics.dim_category (
    category_id integer PRIMARY KEY,
    name text NOT NULL
);

CREATE TABLE task_analytics.dim_priority (
    priority_id integer PRIMARY KEY,
    name text NOT NULL,
    sort_rank smallint NOT NULL
);

CREATE TABLE task_analytics.dim_status (
    status_id integer PRIMARY KEY,
    code text NOT NULL,
    name text NOT NULL
);

CREATE TABLE task_analytics.fact_task_status_event (
    status_event_id bigint PRIMARY KEY,
    task_id integer NOT NULL,
    event_date date NOT NULL REFERENCES task_analytics.dim_date (calendar_date),
    user_id integer NOT NULL REFERENCES task_analytics.dim_user (user_id),
    category_id integer NOT NULL REFERENCES task_analytics.dim_category (category_id),
    priority_id integer NOT NULL REFERENCES task_analytics.dim_priority (priority_id),
    previous_status_id integer REFERENCES task_analytics.dim_status (status_id),
    new_status_id integer NOT NULL REFERENCES task_analytics.dim_status (status_id),
    event_count smallint NOT NULL DEFAULT 1 CHECK (event_count = 1),
    hours_in_previous_status numeric CHECK (hours_in_previous_status >= 0),
    CHECK ((previous_status_id IS NULL) = (hours_in_previous_status IS NULL))
);

INSERT INTO task_analytics.dim_date
SELECT calendar_date,
       extract(year FROM calendar_date)::smallint,
       extract(month FROM calendar_date)::smallint,
       extract(day FROM calendar_date)::smallint
FROM (
    SELECT DISTINCT (changed_at AT TIME ZONE 'UTC')::date AS calendar_date
    FROM task_tracker.task_status_history
) AS dates;

INSERT INTO task_analytics.dim_user
SELECT user_id, display_name FROM task_tracker.app_user;

INSERT INTO task_analytics.dim_category
SELECT category_id, name FROM task_tracker.category;

INSERT INTO task_analytics.dim_priority
SELECT priority_id, name, sort_rank FROM task_tracker.priority;

INSERT INTO task_analytics.dim_status
SELECT status_id, code, name FROM task_tracker.task_status;

INSERT INTO task_analytics.fact_task_status_event (
    status_event_id, task_id, event_date, user_id, category_id, priority_id,
    previous_status_id, new_status_id, hours_in_previous_status
)
SELECT h.status_event_id, h.task_id, (h.changed_at AT TIME ZONE 'UTC')::date,
       t.owner_id, t.category_id, t.priority_id,
       lag(h.status_id) OVER timeline, h.status_id,
       extract(epoch FROM h.changed_at - lag(h.changed_at) OVER timeline) / 3600.0
FROM task_tracker.task_status_history AS h
INNER JOIN task_tracker.task AS t ON t.task_id = h.task_id
WINDOW timeline AS (PARTITION BY h.task_id ORDER BY h.changed_at, h.status_event_id);

COMMIT;

-- How long were tasks in the previous status before completion?
SELECT d.calendar_year, d.calendar_month, c.name AS category,
       sum(f.event_count) AS completion_events,
       round(avg(f.hours_in_previous_status), 1) AS mean_hours_before_completion
FROM task_analytics.fact_task_status_event AS f
INNER JOIN task_analytics.dim_date AS d ON d.calendar_date = f.event_date
INNER JOIN task_analytics.dim_category AS c ON c.category_id = f.category_id
INNER JOIN task_analytics.dim_status AS s ON s.status_id = f.new_status_id
WHERE s.code = 'done'
GROUP BY d.calendar_year, d.calendar_month, c.name
ORDER BY d.calendar_year, d.calendar_month, c.name;
