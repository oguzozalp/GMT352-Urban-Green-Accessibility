-- Q1: August 2026 hottest 15 neighborhoods and nearest park distance
SELECT
    n.name AS neighborhood_name,
    n.district,
    n.population,
    t.mean_lst_celsius,
    t.max_lst_celsius,
    a.distance_m AS nearest_park_m,
    ROUND(a.coverage_ratio * 100, 2) AS green_coverage_pct
FROM neighborhood n
JOIN thermal_reading t ON t.neighborhood_id = n.neighborhood_id
LEFT JOIN accessibility_metric a ON a.neighborhood_id = n.neighborhood_id
WHERE t.acquisition_date = '2026-08-15'
ORDER BY t.mean_lst_celsius DESC
LIMIT 15;

-- Q2: SDG 11.7 critical access neighborhoods (>300 m) and high-priority reports
SELECT
    n.name AS neighborhood_name,
    n.district,
    n.population,
    a.distance_m AS nearest_park_m,
    ROUND(a.coverage_ratio * 100, 2) AS green_coverage_pct,
    COUNT(sr.report_id) AS high_priority_reports
FROM accessibility_metric a
JOIN neighborhood n ON n.neighborhood_id = a.neighborhood_id
LEFT JOIN stakeholder_report sr
  ON sr.neighborhood_id = n.neighborhood_id
 AND sr.priority_score >= 4
WHERE a.distance_m > 300
GROUP BY n.neighborhood_id, n.name, n.district, n.population, a.distance_m, a.coverage_ratio
ORDER BY a.distance_m DESC
LIMIT 20;

-- Q3: Spatial join (ST_Intersects) - parks per neighborhood and m2 per capita
SELECT
    n.neighborhood_id,
    n.name AS neighborhood_name,
    n.population,
    COUNT(g.park_id) AS intersecting_parks,
    ROUND(COALESCE(SUM(g.area_sqm), 0), 1) AS total_green_sqm,
    ROUND(COALESCE(SUM(g.area_sqm), 0) / n.population, 2) AS green_sqm_per_capita
FROM neighborhood n
LEFT JOIN green_space g
  ON MbrIntersects(n.geom_polygon, g.geom_polygon)
 AND ST_Intersects(n.geom_polygon, g.geom_polygon)
GROUP BY n.neighborhood_id, n.name, n.population
ORDER BY green_sqm_per_capita ASC
LIMIT 20;

-- Q4: Spatial distance (ST_Distance) - facilities within 300 m of any park
SELECT
    f.facility_type,
    f.condition_status,
    COUNT(DISTINCT f.facility_id) AS facility_count_within_300m
FROM facility f
JOIN green_space g
  ON MbrMaxX(g.geom_polygon) >= ST_X(f.geom_point) - 0.005
 AND MbrMinX(g.geom_polygon) <= ST_X(f.geom_point) + 0.005
 AND MbrMaxY(g.geom_polygon) >= ST_Y(f.geom_point) - 0.005
 AND MbrMinY(g.geom_polygon) <= ST_Y(f.geom_point) + 0.005
 AND ST_Distance(ST_Transform(g.geom_polygon, 32636), ST_Transform(f.geom_point, 32636)) <= 300
GROUP BY f.facility_type, f.condition_status
ORDER BY facility_count_within_300m DESC;

-- Q5: Seasonal LST change (June vs August 2026) and stakeholder report summary
SELECT
    n.name AS neighborhood_name,
    t_jun.mean_lst_celsius AS june_mean_lst,
    t_aug.mean_lst_celsius AS aug_mean_lst,
    ROUND(t_aug.mean_lst_celsius - t_jun.mean_lst_celsius, 1) AS lst_increase_c,
    COUNT(sr.report_id) AS total_reports,
    ROUND(AVG(sr.priority_score), 2) AS avg_priority
FROM neighborhood n
JOIN thermal_reading t_jun
  ON t_jun.neighborhood_id = n.neighborhood_id
 AND t_jun.acquisition_date = '2026-06-20'
JOIN thermal_reading t_aug
  ON t_aug.neighborhood_id = n.neighborhood_id
 AND t_aug.acquisition_date = '2026-08-15'
LEFT JOIN stakeholder_report sr
  ON sr.neighborhood_id = n.neighborhood_id
GROUP BY n.neighborhood_id, n.name, t_jun.mean_lst_celsius, t_aug.mean_lst_celsius
ORDER BY lst_increase_c DESC
LIMIT 15;

-- Q6: Map layer (ST_Buffer) - 300 m service buffer for top 25 largest active parks
SELECT
    park_id,
    name,
    ROUND(area_sqm / 10000.0, 2) AS area_ha,
    ST_Transform(ST_Buffer(ST_Transform(geom_polygon, 32636), 300), 4326) AS geom_buffer_300m
FROM green_space
WHERE lifecycle_status = 'Active'
ORDER BY area_sqm DESC
LIMIT 25;