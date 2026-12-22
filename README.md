# GMT352-Urban-Green-Accessibility

# Urban Green Space Accessibility & Heat Island Monitoring System (UGS-UHI)
**Course:** GMT 352 – Geographical Information Systems (Hacettepe University, Dept. of Geomatics Engineering)  
**Instructor:** Dr. Berk Anbaroğlu  

---

## 1. Project Overview & Problem Definition (W1)
Rapid urbanization reduces permeable green surfaces, exacerbating the **Urban Heat Island (UHI)** effect and creating unequal access to public parks across neighborhoods. Municipal decision-makers often lack an integrated spatial database that links park accessibility metrics with land surface temperature (LST) anomalies and facility maintenance status.

This project designs and implements a spatial database system (**UGS-UHI**) to evaluate neighborhood-level green space accessibility and monitor thermal vulnerability, enabling data-driven urban planning interventions.

### UN Sustainable Development Goals (SDG) Linkage
* **Primary Goal:** **SDG 11 – Sustainable Cities and Communities**
* **Target 11.7:** *"By 2030, provide universal access to safe, inclusive and accessible, green and public spaces, in particular for women and children, older persons and persons with disabilities."*
* **Indicator 11.7.1:** *Average share of the built-up area of cities that is open space for public use for all, by sex, age and persons with disabilities.*
* **System Contribution:** Our geospatial system quantifies the per-capita green space ($m^2/\text{person}$), calculates the proportion of neighborhood populations within a 500-meter walking buffer of public parks, and cross-references underserved zones with high Land Surface Temperature (LST) readings.

### Legal and Ethical Considerations
* **Legal Compliance (KVKK / GDPR & Data Licensing):** No personally identifiable information (PII) or individual GPS trajectories are collected. Demographic data is aggregated at the administrative neighborhood level, and open spatial datasets (e.g., OpenStreetMap under ODbL, Copernicus/Landsat satellite imagery) are used strictly in accordance with their attribution and open-data licenses.
* **Ethical Principles (Spatial Equity & Algorithmic Transparency):** To prevent socio-spatial bias, accessibility metrics explicitly incorporate vulnerable demographic ratios (elderly and children populations) so low-income or peripheral neighborhoods are not overlooked due to sparse crowdsourced mapping. Data gaps are flagged transparently rather than imputed silently.

---

## 2. Mini-World Description & Stakeholders (W2)

### Mini-World
The mini-world represents an urban metropolitan area divided into administrative **Neighborhoods**, containing public **GreenSpaces** (parks, urban forests, recreational areas) equipped with various physical **Facilities** (playgrounds, benches, lighting, water fountains). Remote sensing observations provide periodic **ThermalReadings** (Land Surface Temperature) per neighborhood, while spatial network/buffer analyses generate **AccessibilityMetrics**. Finally, users submit **StakeholderReports** to log maintenance issues or propose new green zones.

### Stakeholders (Actors)
1. **Urban Planner (Municipality Decision-Maker):** Queries underserved neighborhoods with high UHI intensity and low park coverage to prioritize new green infrastructure investments.
2. **GIS Data Analyst:** Ingests, validates, and updates spatial vector layers (neighborhood boundaries, park polygons) and raster-derived thermal statistics into the PostGIS database.
3. **Maintenance Crew / Park Manager:** Tracks facility conditions inside parks and updates the operational status of green spaces and amenities.
4. **Citizen / Resident:** Views local park accessibility scores, checks available facilities, and submits condition or accessibility reports.

---

## 3. System Requirements (W1 & W2)

### Requirements – I (Functional & Non-Functional)
* **FR-1 (Spatial Data Storage):** The system shall store polygon geometries for neighborhoods and green spaces, and point geometries for park facilities using a standardized Coordinate Reference System (EPSG:4326 / EPSG:32636).
* **FR-2 (Accessibility Calculation):** The system shall compute the distance and coverage ratio between neighborhood centroids/boundaries and public green spaces.
* **FR-3 (Thermal Monitoring):** The system shall store multi-temporal Land Surface Temperature (LST) statistics for each neighborhood to identify urban heat islands.
* **FR-4 (Lifecycle & Issue Tracking):** Stakeholders shall be able to submit and update status reports for parks and facilities.
* **NFR-1 (Scalability & Integrity):** Each core database table shall support at least 200 records while enforcing primary/foreign key constraints and spatial indexing (GiST).

### Requirements – II (Data & Spatial Analysis Specifications)
* **DR-1 (Real-Life Dataset Integration):** The system shall integrate real-world administrative boundaries and OpenStreetMap (OSM) green space polygons alongside real or calibrated satellite thermal measurements.
* **DR-2 (Spatial Query Support):** The database shall support topological and proximity queries (e.g., `ST_Within`, `ST_DWithin`, `ST_Area`, `ST_Distance`) to answer multi-criteria planning questions.

---

## 4. System Architecture & Design Diagrams (W2)

### 4.1 Entity-Relationship (ER) Diagram (6 Entities)

```mermaid
erDiagram
    NEIGHBORHOOD ||--o{ ACCESSIBILITY_METRIC : "evaluated_in"
    GREEN_SPACE ||--o{ ACCESSIBILITY_METRIC : "serves"
    GREEN_SPACE ||--o{ FACILITY : "contains"
    NEIGHBORHOOD ||--o{ THERMAL_READING : "monitored_by"
    NEIGHBORHOOD ||--o{ STAKEHOLDER_REPORT : "located_in"
    GREEN_SPACE ||--o{ STAKEHOLDER_REPORT : "subject_of"

    NEIGHBORHOOD {
        int neighborhood_id PK
        string name
        string district
        int population
        float area_sqm
        geometry geom_polygon
    }

    GREEN_SPACE {
        int park_id PK
        string name
        string park_type
        float area_sqm
        string lifecycle_status
        geometry geom_polygon
    }

    FACILITY {
        int facility_id PK
        int park_id FK
        string facility_type
        string condition_status
        geometry geom_point
    }

    THERMAL_READING {
        int reading_id PK
        int neighborhood_id FK
        date acquisition_date
        float mean_lst_celsius
        float max_lst_celsius
        string sensor_source
    }

    ACCESSIBILITY_METRIC {
        int metric_id PK
        int neighborhood_id FK
        int park_id FK
        float distance_m
        float coverage_ratio
        date calculated_date
    }

    STAKEHOLDER_REPORT {
        int report_id PK
        int neighborhood_id FK
        int park_id FK
        string actor_role
        string report_category
        int priority_score
        timestamp created_at
    }
```

### 4.2 Class Diagram

```mermaid
classDiagram
    class Neighborhood {
        +int neighborhoodId
        +String name
        +String district
        +int population
        +float areaSqm
        +Polygon geomPolygon
        +getPopulationDensity() float
        +getGreenSpacePerCapita() float
    }

    class GreenSpace {
        +int parkId
        +String name
        +String parkType
        +float areaSqm
        +String lifecycleStatus
        +Polygon geomPolygon
        +calculateArea() float
        +updateStatus(newStatus) void
    }

    class Facility {
        +int facilityId
        +String facilityType
        +String conditionStatus
        +Point geomPoint
        +isOperational() bool
    }

    class ThermalReading {
        +int readingId
        +Date acquisitionDate
        +float meanLstCelsius
        +float maxLstCelsius
        +String sensorSource
        +isHeatIslandAnomaly(threshold) bool
    }

    class AccessibilityMetric {
        +int metricId
        +float distanceM
        +float coverageRatio
        +Date calculatedDate
        +computeBufferCoverage() float
    }

    class StakeholderReport {
        +int reportId
        +String actorRole
        +String reportCategory
        +int priorityScore
        +DateTime createdAt
        +escalatePriority() void
    }

    Neighborhood "1" -- "0..*" ThermalReading : records
    Neighborhood "1" -- "0..*" AccessibilityMetric : has
    GreenSpace "1" -- "0..*" AccessibilityMetric : includedIn
    GreenSpace "1" *-- "0..*" Facility : contains
    Neighborhood "1" -- "0..*" StakeholderReport : receives
    GreenSpace "0..1" -- "0..*" StakeholderReport : references
```

### 4.3 State-Machine Diagram (GreenSpace Lifecycle)

```mermaid
stateDiagram-v2
    [*] --> Proposed : Urban Planner submits site
    Proposed --> UnderConstruction : Budget approved
    Proposed --> Rejected : Fails spatial suitability check
    Rejected --> [*]

    UnderConstruction --> Active : Construction & GIS verification completed
    Active --> UnderMaintenance : Facility damage or seasonal renovation
    UnderMaintenance --> Active : Maintenance cleared
    Active --> Decommissioned : Urban redevelopment / rezoning
    Decommissioned --> [*]
```

### 4.4 Sequence Diagram (Priority Heat-Island & Accessibility Analysis)

```mermaid
sequenceDiagram
    actor Planner as Urban Planner
    participant UI as GIS Web Portal
    participant SpatialEngine as PostGIS Spatial Engine
    participant DB as UGS-UHI Database

    Planner->>UI: requestPriorityZones(lstThreshold, maxWalkDist)
    UI->>SpatialEngine: analyzeThermalAndAccess(lstThreshold, maxWalkDist)
    SpatialEngine->>DB: queryHighLSTNeighborhoods(lstThreshold)
    DB-->>SpatialEngine: neighborhoodList
    SpatialEngine->>DB: computeParkCoverage(neighborhoodList, maxWalkDist)
    DB-->>SpatialEngine: accessibilityMetrics
    alt Underserved & High Heat Zones Found
        SpatialEngine->>SpatialEngine: rankInterventionPriority()
        SpatialEngine-->>UI: returnPriorityMapAndTable(rankedZones)
        UI-->>Planner: displayInteractiveMap(rankedZones)
    else All Neighborhoods Meet Threshold
        SpatialEngine-->>UI: returnComplianceSummary()
        UI-->>Planner: displayNoCriticalZonesAlert()
    end
```
## Week 3 (W3) — Database Implementation & Spatial Queries

**Completed / Last Updated:** 2026-12-22

### Technical Stack
- **Database Engine:** SpatiaLite (`database/ugs_uhi.sqlite`), used as a portable file-based alternative to PostgreSQL/PostGIS.
- **Query Interface:** QGIS DB Manager (`VT Yöneticisi`).
- **Coordinate Reference Systems:** Geometries are stored in `EPSG:4326` (WGS 84); area, distance, and buffer calculations are projected to `EPSG:32636` (UTM Zone 36N) for metric accuracy.

### Source Staging Tables
`database/seed_data.sql` populates the normalized schema from three staging tables imported via QGIS from Overpass Turbo GeoJSON exports for Ankara: `neighborhood_raw`, `green_space_raw`, and `facility_raw2`.

### Database Schema & Row Counts
Schema definitions are in [`database/schema.sql`](database/schema.sql), population scripts in [`database/seed_data.sql`](database/seed_data.sql), and analytical/spatial queries in [`database/queries.sql`](database/queries.sql).

| Table | Row Count | Geometry | Data Source & Notes |
|---|---:|---|---|
| `neighborhood` | 391 | `MULTIPOLYGON` | Real Ankara OSM boundaries & names; synthetic `population` |
| `green_space` | 2,379 | `MULTIPOLYGON` | Real Ankara OSM park polygons, names & types; synthetic `lifecycle_status` |
| `facility` | 509 | `POINT` | Real Ankara OSM point locations & types (`344` matched to nearest park within ~150 m); synthetic `condition_status` |
| `thermal_reading` | 782 | — | Synthetic LST readings for June 20, 2026 & August 15, 2026 (`Landsat 8/9 TIRS` schema) |
| `accessibility_metric` | 380 | — | Computed from real geometries (`EPSG:32636` nearest-park distance & green coverage ratio, `2026-12-22`) |
| `stakeholder_report` | 250 | — | Synthetic citizen/planner/crew/analyst reports linked to neighborhoods & parks |
| **Total** | **4,691** | | All 6 tables exceed the 200-row minimum |

> **Methodological Note:** `coverage_ratio` (capped at `1.0`) and Query 3 (`green_sqm_per_capita`) aggregate the full area of parks intersecting each neighborhood (`ST_Intersects`) rather than clipped intersection areas (`ST_Intersection`).

### Spatial & Analytical Queries (`database/queries.sql`)
- **Q1 ([`screenshots/Q1.png`](screenshots/Q1.png)):** Hottest 15 neighborhoods (August 2026) joined with nearest park distance and green coverage.
- **Q2 ([`screenshots/Q2.png`](screenshots/Q2.png)):** SDG 11.7 critical access neighborhoods (>300 m to nearest park) with high-priority stakeholder reports.
- **Q3 ([`screenshots/Q3.png`](screenshots/Q3.png)):** Spatial join (`ST_Intersects`) calculating intersecting park count and green area per capita (`m²/person`).
- **Q4 ([`screenshots/Q4.png`](screenshots/Q4.png)):** Spatial distance analysis (`ST_Distance`) summarizing facility counts and conditions within 300 m of parks.
- **Q5 ([`screenshots/Q5.png`](screenshots/Q5.png)):** Seasonal LST increase (June vs. August 2026 self-join) paired with stakeholder report summaries.
- **Q6 ([`screenshots/Q6.png`](screenshots/Q6.png)):** 300 m service-area buffers (`ST_Buffer`) generated for the top 25 largest active parks.
