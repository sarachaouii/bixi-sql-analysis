-- 1. First 10 rows, all columns
SELECT * 
FROM bixi_trips_raw
limit 10;

-- 2. ONLY the start station name & borough, 20 rows
SELECT startstationname, startstationarrondissement   
FROM bixi_trips_raw
limit 20;

-- 3. Trips starting in Ville-Marie
SELECT startstationarrondissement, startstationname
FROM bixi_trips_raw
where startstationarrondissement  = 'Ville-Marie'
limit 10; 

-- 4. Trips starting in Le Plateau-Mont-Royal
SELECT startstationarrondissement, startstationname, endstationname    
FROM bixi_trips_raw
where startstationarrondissement  = 'Le Plateau-Mont-Royal'
limit 10;

-- 5. Trips that did not start in Ville-Marie
SELECT startstationarrondissement, startstationname
FROM bixi_trips_raw
where startstationarrondissement != 'Ville-Marie'
limit 10;

-- 6. Trips with no end station (IS NULL)
SELECT startstationname
FROM bixi_trips_raw
where endstationname is null 
limit 10;

-- 7. Trips that have an end station (IS NOT NULL)
SELECT startstationname
FROM bixi_trips_raw
where endstationname is not null 
limit 10;

-- 8. Trips starting and ending in the same borough
SELECT startstationname
FROM bixi_trips_raw
where startstationarrondissement = endstationarrondissement 
limit 10;

-- 9. Round trips: the start station equals the end station
SELECT startstationname
FROM bixi_trips_raw
where startstationname  = endstationname 
limit 10;

-- 10. Start stations whose name contains “Métro” (LIKE)
SELECT DISTINCT startstationname
FROM bixi_trips_raw
where startstationname like '%Métro%';

-- 11. Trips starting north of latitude 45.55
SELECT startstationname
FROM bixi_trips_raw
where startstationlatitude > 45.55
limit 10;

-- 12. Trips with a start longitude BETWEEN -73.60 and -73.55
SELECT startstationname
FROM bixi_trips_raw
where startstationlongitude between -73.60 and -73.55
limit 10;

-- 13. Trips starting in Ville-Marie or Le Plateau-Mont-Royal (use IN)
SELECT startstationname
FROM bixi_trips_raw
where startstationarrondissement in ('Ville-Marie', 'Le Plateau-Mont-Royal')
limit 10;

-- 14. The list of all distinct start boroughs
SELECT distinct startstationarrondissement 
FROM bixi_trips_raw;

-- 15. All distinct start station names, sorted A to Z
SELECT distinct startstationname  
FROM bixi_trips_raw
order by startstationname ASC;

-- 16. The 10 earliest trips of the year
SELECT startstationname , starttimems
FROM bixi_trips_raw
order by starttimems ASC
limit 10;

-- 17. The 10 latest trips of the year
SELECT startstationname, starttimems 
FROM bixi_trips_raw
order by starttimems DESC
limit 10;

-- 18. The northernmost start station
SELECT startstationname, startstationlatitude
FROM bixi_trips_raw
order by startstationlatitude desc 
limit 1;

-- 19. Stretch: the 10 longest trips, where duration = endtimems - starttimems
-- I noticed that the result is weird, because the data says 6187 hrs (once converted) is the longest bike ride which is 258 days, which is impossible, although the query is correct, so this means there is a data quality issue. 
SELECT startstationname, (endtimems - starttimems ) as duration   
FROM bixi_trips_raw
where endtimems is not null
and starttimems is not null 
order by duration desc 
limit 10;

-- 20. Stretch: trips shorter than one minute (60,000 ms)
-- My query is correct, however real data comes from machines, and they make errors, so there could be a case where an endtime is earlier than a starttime, so we need to add a where endtime is greater than starttime:
SELECT startstationname, round((endtimems - starttimems)/60000.0, 1) as duration_min
FROM bixi_trips_raw
where endtimems is not null
and starttimems is not null 
and ((endtimems - starttimems)/60000.0) <1
and starttimems < endtimems
limit 10;

-- Day 2: aggregations

-- 1. Number of trips per start borough, from most to least
SELECT btr.startstationarrondissement, count (*) as total_trips
from bixi_trips_raw btr
group by btr.startstationarrondissement
order by total_trips DESC;

-- 2.The 10 busiest start stations 
select btr.startstationname, count(*) as trips
from bixi_trips_raw btr 
group by btr.startstationname 
order by trips desc
limit 10; 

-- 3. Number of trips per hour of the day (0–23), in hour order
select EXTRACT(HOUR FROM (to_timestamp(btr.starttimems / 1000.0) AT TIME ZONE 'America/Toronto')) AS hour, count(*) as trips
	from bixi_trips_raw btr 
	group by hour
	order by hour ASC;  

-- 4. Number of trips per day of the week, Montreal time (0 = Sunday … 6 = Saturday)

SELECT EXTRACT(DOW FROM (TO_TIMESTAMP(starttimems / 1000.0)AT TIME ZONE 'America/Toronto')) AS day_of_week, count (*) AS trips
from bixi_trips_raw btr
group by day_of_week 
order by day_of_week;

-- 5.Average trip duration in minutes per start borough, showing only boroughs with more than 100,000 trips (use HAVING)
-- Assumptions:
--   - Trips with a missing start or end time are excluded (duration unknown)
--   - Durations of 0 or less are recording errors and are excluded
--   - Trips over 3 hours are excluded: 0.2% of trips, mostly undocked bikes so simply errors
--   - total_trips therefore counts valid trips only (slightly below the real total)

SELECT startstationarrondissement,
       COUNT(*) AS total_trips,
       ROUND(AVG((endtimems - starttimems) / 60000.0), 2) AS avg_duration_minutes
FROM bixi_trips_raw
WHERE starttimems IS NOT NULL
  AND endtimems IS NOT NULL
  AND endtimems > starttimems
  AND endtimems - starttimems < 10800000    --this number represents 3 hours in milliseconds
GROUP BY startstationarrondissement
HAVING COUNT(*) > 100000
ORDER BY avg_duration_minutes DESC;

-- 6. count the trips with no end station, per borough. 
SELECT btr.startstationarrondissement, count (*) as total_trips
from bixi_trips_raw btr
where btr.endstationname is null
group by btr.startstationarrondissement 
order by total_trips DESC;

                      -- Day 3: stations table

-- Problem found: a first version of the stations table (grouped by name AND borough)
-- had 1,299 rows, but there are only 1,296 distinct station names.

-- Investigation 1: any station with no name? Result: none
SELECT * FROM stations WHERE station_name IS NULL;

-- Investigation 2: which station names appear more than once?
-- -- Which station names appear more than once, and with which boroughs?
SELECT *
FROM stations
WHERE station_name IN (
    SELECT station_name
    FROM stations
    GROUP BY station_name
    HAVING COUNT(*) > 1
)
ORDER BY station_name;

-- Result: 3 stations, each twice:
--   Campus MIL (Outremont / NULL), Hochelaga / Dézéry (Mercier–Hochelaga-Maisonneuve / NULL),
--   Boyer / Jean-Talon (Rosemont–La Petite-Patrie / Villeray–Saint-Michel–Parc-Extension)

-- Evidence for Boyer / Jean-Talon: which borough do most of its trips use?
-- Result: Villeray–Saint-Michel–Parc-Extension has the most trips
SELECT startstationarrondissement,
       COUNT(*) AS trips,
       MIN(to_timestamp(starttimems / 1000.0)) AS first_trip,
       MAX(to_timestamp(starttimems / 1000.0)) AS last_trip
FROM bixi_trips_raw
WHERE startstationname = 'Boyer / Jean-Talon'
GROUP BY startstationarrondissement;

-- Finding: Task 2's INNER vs LEFT JOIN difference (51,932) was 109 trips larger
-- than the NULL end-station count (51,823). The first stations table was built from
-- START stations only, so 7 stations used only as arrivals were missing.

-- End stations missing from the (first) stations table — result: 7 names, 109 trips
--   Real stations: REM Ste-Dorothée, Hôpital Notre-Dame, Jacinthes / des Nénuphars
--   Operational/test: Cyclo winter station, Cyclo PBSC, Cyclo Gervais, Test ECO5.1.1
SELECT btr.endstationname,
       COUNT(*) AS trips
FROM bixi_trips_raw btr
LEFT JOIN stations s
       ON btr.endstationname = s.station_name
WHERE s.station_name IS NULL
  AND btr.endstationname IS NOT NULL
GROUP BY btr.endstationname
ORDER BY trips DESC;

-- Final build: one row per station, from BOTH start and end columns.
-- Assumptions:
--   - Where a station has a borough and a NULL, the NULL is ignored
--   - Boyer / Jean-Talon: assigned to Villeray–Saint-Michel–Parc-Extension (most trips)
--   - Operational/test stations (Cyclo…, Test…, MTL-lab…) are kept here,
--     and their trips will be excluded during Day 4 cleaning
DROP TABLE stations;

CREATE TABLE stations AS
SELECT station_name,
       MAX(borough)   AS borough,
       AVG(latitude)  AS latitude,
       AVG(longitude) AS longitude
FROM (
    SELECT startstationname AS station_name, startstationarrondissement AS borough,
           startstationlatitude AS latitude, startstationlongitude AS longitude
    FROM bixi_trips_raw
    UNION ALL
    SELECT endstationname, endstationarrondissement,
           endstationlatitude, endstationlongitude
    FROM bixi_trips_raw
    WHERE endstationname IS NOT NULL
) AS all_station_rows
GROUP BY station_name;

UPDATE stations
SET borough = 'Villeray—Saint-Michel—Parc-Extension'
WHERE station_name = 'Boyer / Jean-Talon';

-- Checks (all passed):
SELECT COUNT(*) FROM stations;  -- 1,303 (1,296 start stations + 7 arrival-only)
-- Missing end stations query above now returns no rows
-- Duplicates query (Investigation 2) returns no rows


                -- Day 3: joins

--1. INNER JOIN: trips per borough, using the stations table's borough

select count(btr.startstationname) as trips, s.borough
from bixi_trips_raw btr 
join stations s 
on 	btr.startstationname = s.station_name 
group by s.borough 
ORDER BY trips DESC;

--2. LEFT JOIN vs INNER JOIN: trips per end borough
-- 2a. INNER JOIN: only trips whose end station matches a station
SELECT s.borough AS end_borough,
       COUNT(*)   AS trips
FROM bixi_trips_raw btr
JOIN stations s
  ON btr.endstationname = s.station_name
GROUP BY s.borough
ORDER BY trips DESC;

-- 2b. LEFT JOIN: every trip, including those with no end station
SELECT s.borough AS end_borough,
       COUNT(*)   AS trips
FROM bixi_trips_raw btr
LEFT JOIN stations s
  ON btr.endstationname = s.station_name
GROUP BY s.borough
ORDER BY trips DESC;

-- Checks:
-- Total INNER JOIN: 14197540   Total LEFT JOIN: 14249363 (should be 14,249,363)
-- Difference: 51823 trips
-- Why: INNER JOIN drops trips whose endstationname is NULL (no match is possible),
-- and LEFT JOIN keeps them, with a NULL end_borough.
-- Confirm: the difference should equal the count below
SELECT COUNT(*) FROM bixi_trips_raw WHERE endstationname IS NULL;  -- 51823


-- Task 3: stations that were never an end station (zero arrivals)
-- Result: 1 station, MTL-lab-20-docks (likely an internal test station)
-- Checks:
--   - Raw table: 0 trips ended at MTL-lab-20-docks
--   - 1 (this result) + 1302 (stations with at least one arrival, EXISTS count) = 1,303

--3. Anti-join: stations that were never an end station (zero arrivals)
      --WHERE NOT EXISTS approach :
SELECT s.station_name
FROM stations s
WHERE NOT EXISTS (
    SELECT 1
    FROM bixi_trips_raw btr
    WHERE btr.endstationname = s.station_name
);

  --LEFT JOIN + IS NULL approach :
SELECT s.station_name
FROM stations s
LEFT JOIN bixi_trips_raw btr
       ON btr.endstationname = s.station_name
WHERE btr.endstationname IS NULL;

--Quick sanity check : trips whose end station is missing from the stations table
-- Result (after the rebuild, aka the fix): no rows
SELECT btr.endstationname,
       COUNT(*) AS trips
FROM bixi_trips_raw btr
LEFT JOIN stations s
       ON btr.endstationname = s.station_name
WHERE s.station_name IS NULL
  AND btr.endstationname IS NOT NULL
GROUP BY btr.endstationname
ORDER BY trips DESC;

-- Day 3: view

CREATE VIEW trips_with_stations AS
SELECT t.startstationname AS start_station,
       ss.borough         AS start_borough,
       t.endstationname   AS end_station,
       es.borough         AS end_borough,
       to_timestamp(t.starttimems / 1000.0) AT TIME ZONE 'America/Toronto' AS start_time,
       to_timestamp(t.endtimems / 1000.0)   AT TIME ZONE 'America/Toronto' AS end_time,
       (t.endtimems - t.starttimems) / 60000.0 AS duration_min
FROM bixi_trips_raw t
left join stations ss
on t.startstationname = ss.station_name
left join stations es
on t.endstationname = es.station_name;

--PS : I aliased stations table 2 different ways (i.e, ss & es) to demonstrate start station and end station

-- Day 4: CTEs
--PS: used the values from the created view table above
WITH per_borough AS (select count (*) as total_trips, tws.start_borough  as start_borough
from trips_with_stations tws 
group by tws.start_borough 
)
SELECT start_borough,
       total_trips,
       ROUND(total_trips * 100.0 / (SELECT SUM(total_trips) FROM per_borough), 2) AS pct_of_trips
FROM per_borough
ORDER BY pct_of_trips DESC;
 --a smell test to check with is to see if percentages add up to 100

 -- Day 4: data quality report

--Now I need to start reading into the data and cleaning when i can, so i needed to weed out:
--Stations that are either tests, bike docks, recharges, mechanics, so not a customer ride
-- incomplete_trips:   no end time or no end station
-- negative_or_zero:   end time not after start time
-- over_3_hours:       duration over 10,800,000 ms, mostly undocked bikes
-- under_1_minute:     duration under 60,000 ms (but above 0), riders re-docking faulty bikes, not real trips
 SELECT
    COUNT(*) AS total_trips,
    SUM(CASE WHEN startstationname LIKE 'Cyclo%'
               OR endstationname   LIKE 'Cyclo%'
               OR startstationname LIKE 'Test%'
               OR endstationname   LIKE 'Test%'
               OR startstationname LIKE 'MTL-lab%'
               OR endstationname   LIKE 'MTL-lab%'
             THEN 1 ELSE 0 END) AS test_station_trips, 
    SUM(case when startstationname is null
    		 or endstationname is null
    		 OR endtimems IS NULL
    	     then 1 else 0 end) as incomplete_trips,
    SUM(case when starttimems > endtimems
    	   then 1 else 0 end) as negative_or_zero,
    SUM(case when endtimems - starttimems >= 10800000
    	   then 1 else 0 end) as over_3_hours,
    SUM(case when endtimems - starttimems < 60000
        and endtimems - starttimems > 0
    	   then 1 else 0 end) as under_1_minute
FROM bixi_trips_raw;

--Result is the following : 
test_station_trips:104, incomplete_trips : 51823, negative_or_zero:0, over 3 hours: 28583, under 1 min: 184996


-- Day 4: trips_clean
--the clean table that will be used from now on 
CREATE VIEW trips_clean AS
SELECT *
FROM trips_with_stations
WHERE start_station not like 'MTL-lab%' and start_station not like 'Test%' and start_station not like 'Cyclo%'
and end_station not like 'MTL-lab%' and end_station not like 'Test%' and end_station not like 'Cyclo%'
and end_station is not null 
and end_time is not null
and duration_min between 1 and 180;

-- Day 4: business questions
--1.Which 10 stations have the most departures?
--2.When does Montreal ride: busiest hours on weekdays vs weekends?
--3.How does ridership change month by month over the season?
--4.Which boroughs have the most trips, and which have the longest average trips?
--5.What are the 10 most popular routes (start → end station)?
--6.What share of trips are round trips, and which stations have the most?
--7.Which stations have far more departures than arrivals? (BIXI then has to truck bikes back, which is called rebalancing.)
--8.Are weekend trips longer than weekday trips?

--1.Which 10 stations have the most departures?
          select start_station, count (*) as trips 
          from trips_clean
          group by start_station 
          order by trips desc
          limit 10;

NOTE : outcome was very similar to day 2 top 10 busiest start stations, the slight difference was due to data cleaning 

--2.When does Montreal ride: busiest hours on weekdays vs weekends?
        SELECT 
    EXTRACT(HOUR FROM start_time) AS hour_of_day,
    CASE WHEN EXTRACT(DOW FROM start_time) IN (0, 6) THEN 'Weekend' ELSE 'Weekday' END AS day_type,
    COUNT(*) AS trips
FROM trips_clean 
GROUP BY hour_of_day, day_type 
ORDER BY trips DESC;


--3.How does ridership change month by month over the season?
        select count (*) as trips,
        EXTRACT(MONTH FROM start_time) as months
        from trips_clean 
        group by months 
        order by months ASC; 

--I ordered by months instead of trips so that the outcome will be able to tell a story of how trips went up or down by month
Seemingly the busiest months are the hottest ones, which is normal given montreals weather

--4.Which boroughs have the most trips, and which have the longest average trips?
        select start_borough, 
count (*) as trips,
ROUND(AVG(duration_min ), 2) AS avg_trip_length
from trips_clean 
group by start_borough 
order by trips  desc;

--5.What are the 10 most popular routes (start → end station)?
select start_station, tc.end_station, count (*) as trips  
from trips_clean tc 
group by start_station, end_station 
order by trips desc 
limit 10;

--6.What share of trips are round trips, and which stations have the most?
--the stations with the highest share are :
SELECT 
    tc.start_station ,
    COUNT(*) AS trips,
    SUM(CASE WHEN start_station = end_station THEN 1 ELSE 0 END) AS round_trips,
    ROUND(SUM(case when start_station = end_station then 1 else 0 end)* 100.0 / count (*) ,2) AS pct_of_round_trips    
FROM trips_clean tc 
group by start_station
having count (*)>=1000
order by pct_of_round_trips desc;   

--2.49% of trips are round trips :
SELECT ROUND(SUM(case when start_station = end_station then 1 else 0 end)* 100.0 / count (*) ,2) AS pct_of_round_trips    
FROM trips_clean tc ;

--7.Which stations have far more departures than arrivals? (BIXI then has to truck bikes back, which is called rebalancing.)
with departures as (
select tc.start_station as station, count(*) as departures
from trips_clean tc
group by start_station ),
arrivals as 
(select tc.end_station as station, count(*) as arrivals
from trips_clean tc
group by end_station )
select  s.station_name, arrivals, departures, COALESCE(departures , 0) - coalesce(arrivals,0) as net_outflow
from stations s 
left join arrivals a on s.station_name = a.station 
left join departures d on s.station_name = d.station 
order by net_outflow desc ;

--8.Are weekend trips longer than weekday trips?

-- Q8 finding: yes. Weekend trips are longer: median 11.0 vs 10.5 min (avg 14.8 vs 13.8).
-- Average > median in both groups: a few long rides skew the average, so median = typical trip.
--What the result likely means: weekend riding leans more toward leisure, and weekday riding toward commuting.


select case when extract (dow from start_time) in (0,6) then 'weekend' else 'weekday' end as day_type,
 round(avg(duration_min) ,2) as avg_duration,
--PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY duration_min) AS median_duration_min
 from trips_clean tc
 group by day_type
 order by avg_duration desc;

--the percentile line is only added to calculate median and reinforce results 


-- Day 5, Exercise 1: rank every station by number of departures
WITH departures AS (
    SELECT
        start_station,
        start_borough,
        COUNT(*) AS trips
    FROM trips_clean
    GROUP BY
        start_station,
        start_borough
)

SELECT
    start_station,
    start_borough,
    trips,
    RANK() OVER (ORDER BY trips DESC) AS station_rank
FROM departures
ORDER BY station_rank;


-- Day 5, Exercise 2: top 3 stations by departures in each borough
-- ROW_NUMBER (not RANK): exactly 3 stations per borough, even if two stations tie for 3rd
WITH departures AS (
    SELECT
        start_station,
        start_borough,
        COUNT(*) AS trips
    FROM trips_clean
    GROUP BY
        start_station,
        start_borough
),

ranked AS (
    SELECT
        start_station,
        start_borough,
        trips,
        ROW_NUMBER() OVER (
            PARTITION BY start_borough
            ORDER BY trips DESC
        ) AS rank_in_borough
    FROM departures
)

SELECT
    start_borough,
    rank_in_borough,
    start_station,
    trips
FROM ranked
WHERE rank_in_borough <= 3
ORDER BY
    start_borough,
    rank_in_borough;

-- Day 5, Exercise 3 :month-over-month change in trips
-- First month has no previous month: change is left NULL (unknown, not zero)

WITH monthly AS (
SELECT EXTRACT (MONTH FROM tc.start_time ) AS month_num,
count(*) AS trips,
COUNT(*) * 1.0 / COUNT(DISTINCT start_time::date) AS avg_trips_per_day
FROM trips_clean tc 
GROUP BY month_num 
),
previous AS (
SELECT
	month_num,
	trips,
	LAG(trips) OVER(ORDER BY month_num) AS prev_month_trips
FROM
	monthly 
)
SELECT
	month_num,
	trips,
	prev_month_trips,
	trips - prev_month_trips AS monthly_trip_comparison,
	round((trips - prev_month_trips ) * 100.0/ prev_month_trips , 1) AS prcnt_change
FROM
	previous
ORDER BY month_num ASC  ;

-- Day 5, Exercise 4: monthly change and running total (running total meaning the cumulative amount up to that exact point)

WITH monthly_stats AS (
SELECT
	EXTRACT (MONTH FROM	tc.start_time ) AS month_num,
	COUNT(*) AS trips
FROM
	trips_clean tc
GROUP BY
	month_num 
),
previous AS (
SELECT
	month_num,
	trips,
	LAG(trips) OVER(ORDER BY month_num) AS prev_month_trips,
	SUM(trips) OVER (
	ORDER BY month_num ) AS running_total
FROM
	monthly 
)
SELECT
	month_num,
	trips,
	prev_month_trips,
	trips - prev_month_trips AS change_in_trips,
	ROUND((trips - prev_month_trips ) * 100.0 / prev_month_trips , 1) AS pct_change, 
	running_total, 
	ROUND(running_total * 100.0 / SUM(trips) OVER() , 1) AS pct_of_year
FROM
	previous
ORDER BY
	month_num ;

    -- Concentration: each borough's share of trips

SELECT start_borough, 
COUNT (*) AS trips, 
ROUND(COUNT (*) * 100.0/SUM(COUNT(*))  OVER() ,2) AS share_of_trips, 
ROUND(SUM(count(*)) OVER (ORDER BY count(*) DESC)*100.0 / SUM(count(*)) OVER() ,2) AS cumulative_total
FROM trips_clean  
GROUP BY start_borough
ORDER BY  trips desc;


-- =====================================================================
-- Day 10: station name standardisation
-- =====================================================================
-- Problem: Power BI refused the relationship fact_trips → stations because of a
-- "duplicate" station name. PostgreSQL is case-sensitive, Power BI is not:
-- 7 stations appear with two spellings that differ only by capitals
-- (e.g. "Parc Jean-Drapeau (Chemin MacDonald)" vs "(Chemin Macdonald)").

-- Investigation: station names that are duplicates when capitalisation is ignored
-- Result: 7 stations, 2 spellings each
SELECT
    LOWER(station_name)                   AS name_lowercase,
    COUNT(*)                              AS spellings,
    ARRAY_AGG(DISTINCT s.station_name)    AS variations
FROM stations s
GROUP BY LOWER(s.station_name)
HAVING COUNT(DISTINCT s.station_name) > 1;

-- Decision: for each station, keep the spelling used by the most trips.
-- Mapping table: every spelling → one clean name
CREATE TABLE station_name_map AS
WITH spelling_counts AS (
    SELECT
        start_station AS raw_name,
        COUNT(*)      AS trips
    FROM fact_trips
    GROUP BY start_station
),
ranked AS (
    SELECT
        raw_name,
        LOWER(raw_name) AS name_key,
        ROW_NUMBER() OVER (
            PARTITION BY LOWER(raw_name)
            ORDER BY trips DESC
        ) AS spelling_rank
    FROM spelling_counts
)
SELECT
    r.raw_name,
    winner.raw_name AS clean_name
FROM ranked r
JOIN ranked winner
  ON winner.name_key = r.name_key
 AND winner.spelling_rank = 1;

-- Check: spellings that change. Result: 7 rows, each pointing to the most-used spelling
SELECT * FROM station_name_map WHERE raw_name <> clean_name;

-- Rebuild fact_trips with clean station names
-- (fact_trips was first created on Day 8 as a slim table for Power BI)
-- COALESCE keeps the original name when a station isn't in the map
DROP TABLE fact_trips;

CREATE TABLE fact_trips AS
SELECT
    COALESCE(ms.clean_name, t.start_station)  AS start_station,
    COALESCE(me.clean_name, t.end_station)    AS end_station,
    t.start_time::date                        AS start_date,
    EXTRACT(HOUR FROM t.start_time)           AS start_hour,
    ROUND(t.duration_min, 1)                  AS duration_min
FROM trips_clean t
LEFT JOIN station_name_map ms ON ms.raw_name = t.start_station
LEFT JOIN station_name_map me ON me.raw_name = t.end_station;

-- Checks (all passed):
-- 1. Row count unchanged: 13,983,671
SELECT COUNT(*) FROM fact_trips;

-- 2. No old spellings left: 0
SELECT COUNT(*)
FROM fact_trips
WHERE start_station IN (SELECT raw_name FROM station_name_map WHERE raw_name <> clean_name)
   OR end_station   IN (SELECT raw_name FROM station_name_map WHERE raw_name <> clean_name);

-- 3. Parc Jean-Drapeau (Chemin MacDonald) now has one spelling: 38,046 trips
--    (the other row, Chemin du Tour-de-l'Isle, is a different station)
SELECT
    start_station,
    COUNT(*) AS trips
FROM fact_trips
WHERE LOWER(start_station) LIKE 'parc jean-drapeau%'
GROUP BY start_station;