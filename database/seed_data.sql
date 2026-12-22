-- 1. neighborhood (391 real Ankara neighborhood polygons from neighborhood_raw)
INSERT INTO neighborhood (neighborhood_id, name, district, population, area_sqm, geom_polygon)
SELECT
    ogc_fid,
    COALESCE(NULLIF(TRIM(name), ''), NULLIF(TRIM(alt_name), ''), 'Neighborhood ' || ogc_fid),
    COALESCE(NULLIF(TRIM(district), ''), NULLIF(TRIM(city), ''), 'Ankara'),
    2500 + ((ogc_fid * 4739) % 35000),
    ROUND(ST_Area(ST_Transform(GEOMETRY, 32636)), 2),
    SetSRID(CastToMultiPolygon(GEOMETRY), 4326)
FROM neighborhood_raw
WHERE GEOMETRY IS NOT NULL
  AND ST_IsEmpty(GEOMETRY) = 0
  AND ST_Area(ST_Transform(GEOMETRY, 32636)) > 0;

-- 2. green_space (2379 real Ankara park polygons from green_space_raw)
INSERT INTO green_space (park_id, name, park_type, area_sqm, lifecycle_status, geom_polygon)
SELECT
    ogc_fid,
    COALESCE(NULLIF(TRIM(name), ''), 'Unnamed Park ' || ogc_fid),
    COALESCE(NULLIF(TRIM(leisure), ''), 'park'),
    ROUND(ST_Area(ST_Transform(GEOMETRY, 32636)), 2),
    CASE ogc_fid % 10
        WHEN 0 THEN 'UnderMaintenance'
        WHEN 1 THEN 'Proposed'
        WHEN 2 THEN 'UnderConstruction'
        ELSE 'Active'
    END,
    SetSRID(CastToMultiPolygon(GEOMETRY), 4326)
FROM green_space_raw
WHERE GEOMETRY IS NOT NULL
  AND ST_IsEmpty(GEOMETRY) = 0
  AND ST_Area(ST_Transform(GEOMETRY, 32636)) > 0;

-- 3a. facility (509 real facility points and types from facility_raw2)
INSERT INTO facility (facility_id, park_id, facility_type, condition_status, geom_point)
SELECT
    ogc_fid,
    NULL,
    COALESCE(NULLIF(TRIM(amenity), ''), NULLIF(TRIM(leisure), ''), 'other'),
    CASE ogc_fid % 5
        WHEN 0 THEN 'NeedsMaintenance'
        WHEN 1 THEN 'Damaged'
        ELSE 'Operational'
    END,
    SetSRID("GEOMETRY", 4326)
FROM facility_raw2
WHERE "GEOMETRY" IS NOT NULL
  AND ST_IsEmpty("GEOMETRY") = 0;

-- 3b. facility park matching (344 facilities matched within ~150 m)
UPDATE facility
SET park_id = sub.park_id
FROM (
    SELECT facility_id, park_id
    FROM (
        SELECT
            f.facility_id,
            g.park_id,
            ROW_NUMBER() OVER (
                PARTITION BY f.facility_id
                ORDER BY ST_Distance(f.geom_point, g.geom_polygon)
            ) AS rn
        FROM facility f
        JOIN green_space g
          ON MbrMaxX(g.geom_polygon) >= ST_X(f.geom_point) - 0.0015
         AND MbrMinX(g.geom_polygon) <= ST_X(f.geom_point) + 0.0015
         AND MbrMaxY(g.geom_polygon) >= ST_Y(f.geom_point) - 0.0015
         AND MbrMinY(g.geom_polygon) <= ST_Y(f.geom_point) + 0.0015
    )
    WHERE rn = 1
) AS sub
WHERE facility.facility_id = sub.facility_id;

-- 4. thermal_reading (782 synthetic LST records: June + August 2026)
INSERT INTO thermal_reading (neighborhood_id, acquisition_date, mean_lst_celsius, max_lst_celsius, sensor_source)
SELECT
    neighborhood_id,
    '2026-06-20',
    ROUND(29.5 + ((neighborhood_id * 17) % 75) / 10.0, 1),
    ROUND(29.5 + ((neighborhood_id * 17) % 75) / 10.0 + 3.0 + ((neighborhood_id * 3) % 25) / 10.0, 1),
    'Landsat 8 TIRS'
FROM neighborhood
UNION ALL
SELECT
    neighborhood_id,
    '2026-08-15',
    ROUND(34.0 + ((neighborhood_id * 19) % 95) / 10.0, 1),
    ROUND(34.0 + ((neighborhood_id * 19) % 95) / 10.0 + 3.5 + ((neighborhood_id * 7) % 30) / 10.0, 1),
    'Landsat 9 TIRS'
FROM neighborhood;

-- 5. accessibility_metric (380 neighborhoods, real EPSG:32636 distance & coverage)
INSERT INTO accessibility_metric (neighborhood_id, park_id, distance_m, coverage_ratio, calculated_date)
WITH nearest_park AS (
    SELECT neighborhood_id, park_id
    FROM (
        SELECT
            n.neighborhood_id,
            g.park_id,
            ROW_NUMBER() OVER (
                PARTITION BY n.neighborhood_id
                ORDER BY ST_Distance(n.geom_polygon, g.geom_polygon)
            ) AS rn
        FROM neighborhood n
        JOIN green_space g
          ON MbrMaxX(g.geom_polygon) >= MbrMinX(n.geom_polygon) - 0.02
         AND MbrMinX(g.geom_polygon) <= MbrMaxX(n.geom_polygon) + 0.02
         AND MbrMaxY(g.geom_polygon) >= MbrMinY(n.geom_polygon) - 0.02
         AND MbrMinY(g.geom_polygon) <= MbrMaxY(n.geom_polygon) + 0.02
    )
    WHERE rn = 1
),
park_coverage AS (
    SELECT
        n.neighborhood_id,
        SUM(g.area_sqm) AS green_area_sqm
    FROM neighborhood n
    JOIN green_space g
      ON MbrIntersects(n.geom_polygon, g.geom_polygon)
     AND ST_Intersects(n.geom_polygon, g.geom_polygon)
    GROUP BY n.neighborhood_id
)
SELECT
    np.neighborhood_id,
    np.park_id,
    ROUND(ST_Distance(ST_Transform(n.geom_polygon, 32636), ST_Transform(g.geom_polygon, 32636)), 1),
    ROUND(MIN(1.0, COALESCE(pc.green_area_sqm, 0.0) / n.area_sqm), 4),
    '2026-12-22'
FROM nearest_park np
JOIN neighborhood n ON n.neighborhood_id = np.neighborhood_id
JOIN green_space g ON g.park_id = np.park_id
LEFT JOIN park_coverage pc ON pc.neighborhood_id = np.neighborhood_id;

-- 6. stakeholder_report (250 synthetic stakeholder reports)
INSERT INTO stakeholder_report (neighborhood_id, park_id, actor_role, report_category, priority_score, created_at)
SELECT
    n.neighborhood_id,
    MIN(g.park_id),
    CASE n.neighborhood_id % 4
        WHEN 0 THEN 'Citizen'
        WHEN 1 THEN 'Urban Planner'
        WHEN 2 THEN 'Maintenance Crew'
        ELSE 'GIS Data Analyst'
    END,
    CASE n.neighborhood_id % 5
        WHEN 0 THEN 'Broken Playground/Lighting'
        WHEN 1 THEN 'Insufficient Shade/Green Cover'
        WHEN 2 THEN 'Irrigation/Water Fountain Issue'
        WHEN 3 THEN 'High Heat Complaint'
        ELSE 'New Park Proposal'
    END,
    1 + ((n.neighborhood_id * 7) % 5),
    date('2026-06-01', '+' || ((n.neighborhood_id * 13) % 180) || ' days')
FROM neighborhood n
LEFT JOIN green_space g
  ON MbrIntersects(g.geom_polygon, n.geom_polygon)
 AND ST_Intersects(g.geom_polygon, n.geom_polygon)
GROUP BY n.neighborhood_id
ORDER BY n.neighborhood_id
LIMIT 250;