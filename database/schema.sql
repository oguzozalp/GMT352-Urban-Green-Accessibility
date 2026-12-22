PRAGMA foreign_keys = ON;

CREATE TABLE neighborhood (
    neighborhood_id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    district TEXT,
    population INTEGER NOT NULL,
    area_sqm REAL NOT NULL
);
SELECT AddGeometryColumn('neighborhood', 'geom_polygon', 4326, 'MULTIPOLYGON', 'XY');
SELECT CreateSpatialIndex('neighborhood', 'geom_polygon');

CREATE TABLE green_space (
    park_id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    park_type TEXT NOT NULL,
    area_sqm REAL NOT NULL,
    lifecycle_status TEXT NOT NULL
);
SELECT AddGeometryColumn('green_space', 'geom_polygon', 4326, 'MULTIPOLYGON', 'XY');
SELECT CreateSpatialIndex('green_space', 'geom_polygon');

CREATE TABLE facility (
    facility_id INTEGER PRIMARY KEY,
    park_id INTEGER,
    facility_type TEXT NOT NULL,
    condition_status TEXT NOT NULL,
    FOREIGN KEY (park_id) REFERENCES green_space(park_id)
);
SELECT AddGeometryColumn('facility', 'geom_point', 4326, 'POINT', 'XY');
SELECT CreateSpatialIndex('facility', 'geom_point');

CREATE TABLE thermal_reading (
    reading_id INTEGER PRIMARY KEY,
    neighborhood_id INTEGER NOT NULL,
    acquisition_date TEXT NOT NULL,
    mean_lst_celsius REAL NOT NULL,
    max_lst_celsius REAL NOT NULL,
    sensor_source TEXT NOT NULL,
    FOREIGN KEY (neighborhood_id) REFERENCES neighborhood(neighborhood_id)
);

CREATE TABLE accessibility_metric (
    metric_id INTEGER PRIMARY KEY,
    neighborhood_id INTEGER NOT NULL,
    park_id INTEGER NOT NULL,
    distance_m REAL NOT NULL,
    coverage_ratio REAL NOT NULL,
    calculated_date TEXT NOT NULL,
    FOREIGN KEY (neighborhood_id) REFERENCES neighborhood(neighborhood_id),
    FOREIGN KEY (park_id) REFERENCES green_space(park_id)
);

CREATE TABLE stakeholder_report (
    report_id INTEGER PRIMARY KEY,
    neighborhood_id INTEGER NOT NULL,
    park_id INTEGER,
    actor_role TEXT NOT NULL,
    report_category TEXT NOT NULL,
    priority_score INTEGER NOT NULL CHECK (priority_score BETWEEN 1 AND 5),
    created_at TEXT NOT NULL,
    FOREIGN KEY (neighborhood_id) REFERENCES neighborhood(neighborhood_id),
    FOREIGN KEY (park_id) REFERENCES green_space(park_id)
);