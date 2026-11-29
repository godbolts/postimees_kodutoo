INSTALL excel;
LOAD excel;

CREATE OR REPLACE TABLE raw_ratings AS
  SELECT * FROM read_xlsx('C:/Users/mkari/postimees/tv_data.xlsx', sheet = 'Ratings');
CREATE OR REPLACE TABLE raw_breaks AS
  SELECT * FROM read_xlsx('C:/Users/mkari/postimees/tv_data.xlsx', sheet = 'Breaks');

CREATE SCHEMA IF NOT EXISTS stg;

CREATE OR REPLACE TABLE stg.ratings AS
SELECT
    TRIM("Target")                          AS target_group,
    TRIM("Channel")                         AS channel_name_src,
    CAST("Year" AS INTEGER)                 AS year,
    CAST("Month in Year" AS INTEGER)        AS month,
    make_date(CAST("Year" AS INTEGER), CAST("Month in Year" AS INTEGER), 1) AS month_start,
    CASE TRIM("All Day (PT 17)")
         WHEN 'PT'     THEN 'PT'
         WHEN 'Off PT' THEN 'OPT'
    END                                     AS daypart,
    CAST("15 mint LIVE TRP" AS DOUBLE)      AS live_15,
    CAST("15 min TOTAL TRP" AS DOUBLE)      AS total_15,
    CAST("1 mint LIVE TRP"  AS DOUBLE)      AS live_1,
    CAST("1 min TOTAL TRP"  AS DOUBLE)      AS total_1
FROM raw_ratings;

CREATE OR REPLACE TABLE stg.breaks AS
SELECT
    TRIM("COMMCH_NAME_NM")                  AS channel_code_src,
    CAST("AASTA" AS INTEGER)                AS year,
    CAST("KUU" AS INTEGER)                  AS month,
    make_date(CAST("AASTA" AS INTEGER), CAST("KUU" AS INTEGER), 1) AS month_start,
    CASE TRIM("C_PRIMETIME")
         WHEN 'Y' THEN 'PT'
         WHEN 'N' THEN 'OPT'
    END                                     AS daypart,
    CAST("BREAK"  AS DOUBLE)                AS break_sec,
    CAST("BOOKED" AS DOUBLE)                AS booked_sec
FROM raw_breaks;

CREATE SCHEMA IF NOT EXISTS core;

CREATE OR REPLACE TABLE core.dim_channel AS
SELECT * FROM (VALUES
  ( 1, 'Kanal 2',        'Kanal 2 ee',     'K2',      'eesti', TRUE),
  ( 2, 'Duo 3',          'duo 3',          'DUO3EE',  'eesti', TRUE),
  ( 3, 'Duo 4',          'duo 4',          'DUO4',    'eesti', TRUE),
  ( 4, 'Duo 5',          'duo 5',          'DUO5',    'eesti', TRUE),
  ( 5, 'Duo 6',          'duo 6',          'DUO6EE',  'eesti', TRUE),
  ( 6, 'MyHits',         'MyHits',         'MH',      'eesti', TRUE),
  ( 7, 'Filmzone',       'Filmzone',       'FZ',      'eesti', TRUE),
  ( 8, 'Eesti Kanal',    'Eesti Kanal',    'EK',      'eesti', TRUE),
  ( 9, 'TLC',            'TLC',            'TLC',     'eesti', TRUE),
  (10, 'Discovery',      'Discovery',      'DIS',     'eesti', TRUE),
  (11, 'Viasat History', 'Viasat History', 'VH',      'eesti', TRUE),
  (12, 'Kanal 7',        'Kanal 7',        'KANAL7',  'vene',  TRUE),
  (13, 'Kino 7',         'Kino 7',         'KINO7',   'vene',  TRUE),
  (14, 'Kanal 7+',       'Kanal 7+',       'KANAL7P', 'vene',  FALSE),
  (15, 'Kidzone Max',    'Kidzone Max',    'KZMAX',   'laste', TRUE),
  (16, 'Kidzone Mini',   'Kidzone Mini',   'KZM',     'laste', TRUE),
  (17, 'Kidzone Max LV', NULL,             'KZMAXLV', 'laste', FALSE), 
  (18, 'Kidzone LT',     NULL,             'KZLT',    'laste', FALSE)  
) AS t(channel_key, channel_name, ratings_name, breaks_code, language_group, in_price_list_2026);

CREATE OR REPLACE TABLE core.dim_month AS
SELECT
    CAST(t.ts AS DATE)                  AS month_start,
    year(t.ts)                          AS year,
    month(t.ts)                         AS month,
    i.month_index,
    CAST(t.ts AS DATE) BETWEEN DATE '2022-09-01' AND DATE '2025-08-01' AS ratings_complete,
    CAST(t.ts AS DATE) >= DATE '2023-01-01'                            AS breaks_available
FROM range(TIMESTAMP '2022-09-01', TIMESTAMP '2026-01-01', INTERVAL 1 MONTH) AS t(ts)
JOIN (VALUES (1,1.00),(2,1.10),(3,1.25),(4,1.40),(5,1.70),(6,1.45),
             (7,1.00),(8,1.35),(9,1.45),(10,1.50),(11,1.50),(12,1.45)
     ) AS i(month, month_index)
  ON i.month = month(t.ts);

CREATE OR REPLACE TABLE core.dim_daypart AS
SELECT * FROM (VALUES
  ('PT',  'Prime time',     '17:00–23:59', 10.75),
  ('OPT', 'Off prime time', '24:00–16:59',  7.75)
) AS t(daypart, daypart_name, time_range, base_price_eur);

CREATE OR REPLACE TABLE core.fact_ratings AS
SELECT c.channel_key, r.month_start, r.daypart, r.target_group,
       r.live_15, r.total_15, r.live_1, r.total_1
FROM stg.ratings r
LEFT JOIN core.dim_channel c ON c.ratings_name = r.channel_name_src;

CREATE OR REPLACE TABLE core.fact_breaks AS
SELECT c.channel_key, b.month_start, b.daypart,
       b.break_sec, b.booked_sec,
       b.booked_sec > b.break_sec AS is_overbooked
FROM stg.breaks b
LEFT JOIN core.dim_channel c ON c.breaks_code = b.channel_code_src;

COPY core.dim_channel  TO 'C:/Users/mkari/postimees/dim_channel.parquet'  (FORMAT parquet);
COPY core.dim_month    TO 'C:/Users/mkari/postimees/dim_month.parquet'    (FORMAT parquet);
COPY core.dim_daypart  TO 'C:/Users/mkari/postimees/dim_daypart.parquet'  (FORMAT parquet);
COPY core.fact_ratings TO 'C:/Users/mkari/postimees/fact_ratings.parquet' (FORMAT parquet);
COPY core.fact_breaks  TO 'C:/Users/mkari/postimees/fact_breaks.parquet'  (FORMAT parquet);
