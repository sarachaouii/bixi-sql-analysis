# How Montreal Rides BIXI: 2025 Trip Analysis (SQL)

Analysis of 14.2 million BIXI bike-share trips from 2025 using PostgreSQL, with an Excel executive summary.

## Key findings
- **Concentrated demand:** Le Plateau-Mont-Royal and Ville-Marie generate 58% of all trips; 10 of 31 boroughs generate 96%.
- **Strong seasonality:** ridership peaks in July (2.29M trips) and drops 98% by February.
- **Commuting vs leisure:** weekdays peak at the evening commute (5 pm); weekend trips are longer (median 11.0 vs 10.5 min).
- **Rebalancing need:** Laurier / St-Denis has the largest net outflow (20,903 more departures than arrivals).

![Monthly BIXI trips, 2025](images/monthly_trips.png)
![Top 10 boroughs by trips](images/top_boroughs.png)

## Data
- Source: [BIXI Montréal open data](https://bixi.com/en/open-data/), 2025
- 14,249,363 raw trips → 13,983,671 after cleaning
- Columns: start/end station, borough, coordinates, start/end time

## Data cleaning
| Issue | Trips removed | Decision |
| --- | --- | --- |
| Test/operational stations | 1,066 | Not customer rides |
| Incomplete trips (no end) | 51,823 | No duration or destination |
| Under 1 minute | 184,996 | Re-docks, not real trips |
| Over 3 hours | 28,583 | Mostly undocked bikes |
| **Total** | **265,692** (1.9%) | Trips with several issues counted once |

Also fixed: 3 stations recorded with two boroughs, and 7 stations that only appeared as arrivals.

## Business questions answered
1. Which stations have the most departures? → Métro Mont-Royal (Utilités publiques / Rivard) (130,056), du Mont-Royal / Clark (119,876), Laurier / St-Denis (94,702).
2. When does Montreal ride? → Weekdays have more riding, peaking at the 5 pm commute. 
3. How does ridership change over the season? → Peaks in July (2.29M trips), lowest in February (42,685 trips), a 98% drop. 
4. Which boroughs have the most trips and the longest trips? → Le Plateau and Ville-Marie generate the most trips (58% combined). However, the longest average trips are in outer suburbs (Deux-Montagnes, Terrebonne, Saint-Eustache), likely because stations there are farther apart; these areas have few trips (2,887 in total), so their averages are less stable.
5. What are the most popular routes? → The most popular route is a leisure loop at Parc Jean-Drapeau; the most popular A→B route is Métro Pie-IX → Desjardins / Ontario.
6. What share of trips are round trips? → 2.49%; highest at Quai Yvon-Julien (Marie-Victorin / de Montarville)
7. Which stations need rebalancing? → Laurier / St-Denis has the largest net outflow (20,903 more departures than arrivals), followed by Berri / Cherrier and Métro Mont-Royal. BIXI must truck bikes back to these stations.
8. Are weekend trips longer? → A typical weekend trip is slightly longer than a weekday trip (11.0 vs 10.5 min, half a minute or about 5%). The difference is real but small.

## Tools
PostgreSQL · DBeaver · SQL (joins, CTEs, window functions) · Excel (pivot tables, XLOOKUP, charts) · Git/GitHub

## Files
- `queries.sql`: all queries, with checks and assumptions as comments
- `exports/trips_summary_source.csv`: summary exported from SQL
- `exports/trips_summary.xlsx`: Excel workbook with pivots and the executive summary

## Limitations
- No member vs casual rider data in the 2025 release
- Causes of the seasonal pattern (weather, holidays) can't be confirmed with this data alone