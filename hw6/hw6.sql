\echo подключение
SELECT current_user, current_database();

\echo внешняя таблица
DROP EXTERNAL TABLE IF EXISTS team10_ext;
CREATE EXTERNAL TABLE team10_ext (
    pickup_day date,
    pickup_zone_id int,
    passenger_count numeric,
    trip_distance numeric,
    amount_cents int,
    vendor_id int,
    pickup_at timestamp,
    dropoff_at timestamp
)
LOCATION ('gpfdist://team-05-en:8081/team10/taxi_small.csv')
FORMAT 'CSV' (HEADER);

SELECT count(*) AS ext_rows FROM team10_ext;

\echo внутренняя таблица
DROP TABLE IF EXISTS team10_daily;
DROP TABLE IF EXISTS team10_taxi;
CREATE TABLE team10_taxi (
    pickup_day date,
    pickup_zone_id int,
    passenger_count numeric,
    trip_distance numeric,
    amount_cents int,
    vendor_id int,
    pickup_at timestamp,
    dropoff_at timestamp
)
DISTRIBUTED BY (pickup_zone_id);

INSERT INTO team10_taxi SELECT * FROM team10_ext;
ANALYZE team10_taxi;

SELECT count(*) AS taxi_rows FROM team10_taxi;

\echo распределение по сегментам
SELECT gp_segment_id, count(*) AS rows
FROM team10_taxi
GROUP BY gp_segment_id
ORDER BY gp_segment_id;

\echo топ зон посадки
SELECT z.borough, z.zone, count(*) AS trips, round(sum(t.amount_cents) / 100.0, 2) AS revenue
FROM team10_taxi t
JOIN public.taxi_zones z ON z.location_id = t.pickup_zone_id
GROUP BY t.pickup_zone_id, z.borough, z.zone
ORDER BY trips DESC
LIMIT 10;

\echo поездки по часам
SELECT extract(hour FROM pickup_at)::int AS hour,
       count(*) AS trips,
       round(avg(trip_distance), 2) AS avg_distance,
       round(avg(amount_cents) / 100.0, 2) AS avg_amount
FROM team10_taxi
GROUP BY 1
ORDER BY 1;

\echo витрина по дням
CREATE TABLE team10_daily AS
SELECT pickup_day,
       count(*) AS trips,
       round(sum(amount_cents) / 100.0, 2) AS revenue,
       round(avg(trip_distance), 2) AS avg_distance
FROM team10_taxi
GROUP BY pickup_day
DISTRIBUTED BY (pickup_day);
ANALYZE team10_daily;

SELECT * FROM team10_daily ORDER BY pickup_day;

\echo размер в бд
SELECT pg_size_pretty(pg_total_relation_size('team10_taxi')) AS taxi_size,
       pg_size_pretty(pg_total_relation_size('team10_daily')) AS daily_size;

\echo удаление внешней таблицы
DROP EXTERNAL TABLE team10_ext;
\dt team10.*
