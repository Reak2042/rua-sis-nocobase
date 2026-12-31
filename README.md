# RUA Student Information System (SIS) — NocoBase Screening Submission

A normalized, strict-3NF Student Information System built in **NocoBase 2.2** with **PostgreSQL 18** for the RUA Junior Developer screening round.

> Database dump submitted as [`result.sql`](./result.sql) (PostgreSQL custom format `pg_dump -Fc`, verified against a fresh empty `postgres:18` restore with exit code `0`).

---

## 1. Requirements Coverage & Key Features

From the screening brief:
- **Normalized database holding all 4 faculty sheets (`FIS`, `AS`, `FOR`, `ABE`):** Complete — **4** faculties, **12** unique courses, **18** curriculum mappings, **149** students, **641** scores in strict 3NF.
- **Original dataset preserved unmodified:** Zero student names, sex labels, birthdates, or score values were altered or deleted during upgrades (verified via PostgreSQL MD5 table checksums before and after every change).
- **Student search by name & major:** `RUA SIS → Students` with a compact 3-column horizontal Filter Form (`English Name`, `Faculty / Major`, `Sex`), `Export` / `Refresh` / `+ Add new`, `Edit`, and a **`View` Student Transcript drawer**.
- **Centralized score view by faculty:** `RUA SIS → Scores` opens directly to the dynamic **`Faculty Score Sheet`** JS Block tab (matching the RUA faculty spreadsheet matrix: select any faculty & academic year to render the bilingual Khmer/English banner, grouped subject headers with `total (theory-practice)` credits, sticky pinned headers/columns, instant student search, and UTF-8 CSV export), alongside data-scoped flat CRUD tabs (`All | ABE | AS | FIS | FOR`) with color-coded `Faculty` badges, widened `Course` column, and `+ Add new` / `Edit` / `Delete` / `Export` actions.
- **Executive dashboard & reference views:** `RUA SIS → Overview` (live KPI cards + 4 charts), `Faculties` (with `View` drawer showing linked Students & Courses), and `Courses` (with related `Faculties` column and `View` drawer showing linked Scores).
- **Global polish:** App title set to `RUA SIS`, built-in sidebar icons for all 5 pages, `Academic Year` formatted as `2025` (no thousands comma), and built-in `aiEmployees` disabled so no floating assistant bubble overlaps table pagination.

> **Optional UI-Level Enhancements (Assumed Grading Scale):**
> To make transcripts and score tables easier to scan without violating strict 3NF or adding unrequested database columns, **`Letter Grade`** (`A ≥ 85`, `B ≥ 75`, `C ≥ 65`, `D ≥ 50`, `F < 50`), **`Status`** (`Pass ≥ 50` / `Fail < 50`), **`Pass Rate (UI ≥50)`**, and **`Grade Distribution (UI — Assumed Scale)`** are implemented strictly as **virtual UI-level JS columns / SQL queries**. **Zero** grade or status columns exist in the PostgreSQL `scores` table.

---

## 2. Normalized Database Schema (Strict 3NF)

All collections and associations were created through NocoBase's Collection Manager API so application metadata stays in sync with PostgreSQL.

```mermaid
erDiagram
    faculties ||--o{ students : "hasMany (RESTRICT)"
    faculties ||--o{ faculty_courses : "hasMany (RESTRICT)"
    courses ||--o{ faculty_courses : "hasMany (RESTRICT)"
    courses ||--o{ scores : "hasMany (RESTRICT)"
    students ||--o{ scores : "hasMany (RESTRICT)"

    faculties {
        bigint id PK
        string code UK
        string englishName UK
        string khmerName
    }

    students {
        bigint id PK
        string englishName
        string sex "CHECK IN ('M','F')"
        date birthday
        bigint facultyId FK "ON DELETE RESTRICT"
        integer academicYear "e.g. 2025 for 2025-2026"
        text notes
    }

    courses {
        bigint id PK
        string code UK
        string englishName UK
        string khmerName
        integer credits
        string creditBreakdown
        integer lectureHours
        integer labHours
    }

    faculty_courses {
        bigint id PK
        bigint facultyId FK "ON DELETE RESTRICT"
        bigint courseId FK "ON DELETE RESTRICT"
        integer academicYear
    }

    scores {
        bigint id PK
        bigint studentId FK "ON DELETE RESTRICT"
        bigint courseId FK "ON DELETE RESTRICT"
        integer academicYear
        double value "CHECK 0..100"
    }
```

### Key Design Decisions
- **Strict 3NF (zero denormalization):** `scores` stores only `(id, studentId, courseId, academicYear, value)` plus audit timestamps — no `facultyId`, no hardcoded subject columns, and no stored grade/status columns.
- **Shared courses stored once:** *Information Technology and Communication* (`ITC`, `2 (1-1)`) and *Agriculture and Food Systems* (`AFS`, `2 (2-0)`) appear across all 4 faculties and exist as single canonical records in `courses`, linked via `faculty_courses` (exposed as M2M `faculties.courses` and `courses.faculties`).
- **Academic year stored as integer:** Following the RUA NocoBase guide, `2025-2026` is stored as integer `2025` for efficient querying and rendered without thousands separators.
- **Referential & data integrity:**
  - All foreign keys use `ON DELETE RESTRICT`.
  - `student_multiple_unique`: `UNIQUE NULLS NOT DISTINCT ("englishName", birthday)`
  - `score_student_course_year_unique`: `UNIQUE ("studentId", "courseId", "academicYear")`
  - `score_value_range_check`: `CHECK (value >= 0 AND value <= 100)` (mirrored by UI form `0..100` validation)
  - `faculty_course_year_unique`: `UNIQUE ("facultyId", "courseId", "academicYear")`
  - `student_sex_check`: `CHECK (sex IN ('M', 'F'))`

---

## 3. Data Import & Audit Summary

| Code | Faculty | Students | Courses | Scores | Avg Score |
|------|---------|----------|---------|--------|-----------|
| `ABE` | Faculty of Agricultural Biosystem Engineering | 30 | 5 | 150 | 79.37 |
| `AS` | Faculty of Animal Science | 67 | 4 | 268 | 69.96 |
| `FIS` | Faculty of Fishery and Aquaculture | 37 | 4 | 148 | 66.82 |
| `FOR` | Faculty of Forestry and Climate Change | 15 | 5 | 75 | 74.48 |
| **Total** | **4 Faculties** | **149** | **12 unique** | **641** | **71.96** |

### Source Spreadsheet Data Notes
1. **Broken formulas in `FOR` sheet:** All 15 student name cells in the source Excel workbook contained broken external links (`=_xlfn.CONCAT([1]FakeNameGenerator.com_e1cysg7g2!#REF!," ",...)`), evaluating to `#ERROR!`. Rather than fabricating names or dropping records, they were imported with explicit placeholders (`FOR Student 01 (Source #ERROR!)` … `FOR Student 15 (Source #ERROR!)`) and documented in each row's `notes` column.
2. **Floating-point precision:** Raw Excel values such as `67.4499999999999` were rounded cleanly to 2 decimal places (`67.45`).
3. **Zero scores & source labels:** All zero scores, sex labels, and source spellings (e.g., `Forage and Pasteur`) were preserved faithfully without alteration.
4. **Trailing empty columns in `AS`:** Ignored cleanly during import.

---

## 4. UI Pages (`RUA SIS` Menu Group)

Each page uses a built-in Ant Design sidebar icon (`dashboard`, `team`, `trophy`, `bank`, `book`) and a consistent faculty color palette (`ABE` blue `#1677ff`, `AS` purple `#722ed1`, `FIS` green `#52c41a`, `FOR` orange `#fa8c16`).

| Order | Page | Icon | Collection | Highlights |
|-------|------|------|------------|------------|
| 1 | **Overview** | `dashboard` | Dynamic API + SQL | 6 live KPI cards (`4 Faculties`, `12 Courses`, `149 Students`, `641 Scores`, `Overall Avg Score: 71.96`, optional UI `Pass Rate (UI ≥50): 93.14%`) + 4 charts with unified above-bar labels: **Students by Faculty**, **Average Score by Faculty**, **Average Score by Course** (high → low), and optional **Grade Distribution (UI — Assumed Scale)**. |
| 2 | **Students** | `team` | `students` | Compact 3-column horizontal Filter Form (`English Name`, `Faculty / Major`, `Sex`), `Refresh` / `+ Add new` / `Export`, `Notes` hidden from default table (kept in `View`/`Edit` drawers), and **`View` Student Transcript drawer** (Details + live `Transcript Summary` stats + linked `Scores` with virtual `Letter Grade` & `Status` tags). |
| 3 | **Scores** | `trophy` | JS Block + `scores` | Opens on the **`Faculty Score Sheet`** JS Block tab (dynamic server-filtered, paginated matrix replicating the source faculty Excel layout: Faculty & Academic Year selectors, Khmer/English dynamic year banner, merged grouped subject headers with `total (theory-practice)` credits, sticky pinned headers & left columns, live student search, styled `0` vs missing `—`, and UTF-8 BOM `Export CSV`), plus 5 flat CRUD tabs (`All` 641, `ABE` 150, `AS` 268, `FIS` 148, `FOR` 75). |
| 4 | **Faculties** | `bank` | `faculties` | Compact horizontal Filter Form (`Code`, `English Name`), color-coded `Code` badge, `+ Add new` / `Edit`, and **`View` relational drawer** showing linked **Students** and linked **Courses**. |
| 5 | **Courses** | `book` | `courses` | Compact 3-column horizontal Filter Form (`Code`, `English Name`, `Faculties`), widened English/Khmer names, related `Faculties` column, `+ Add new` / `Edit`, and **`View` relational drawer** showing linked **Scores** (with virtual `Letter Grade` & `Status`). |

> **NocoBase 2.2 Filter Form Note:** In NocoBase 2.2, `scores → student → faculty` is a 2-hop association and the Filter Form only exposes scalar subfields (not a relational dropdown select) without denormalizing `scores`. To preserve strict 3NF, the plain-text faculty box was removed from `All` in favor of the one-click `ABE | AS | FIS | FOR` tabs.

---

## 5. Quick Start & Restore Guide

The template [`docker-compose.yml`](./docker-compose.yml) is kept unmodified, and no `.env` secrets or `storage/` runtime files are committed. All schemas, UI models (`flowModels`), routes, charts, and seed records are self-contained inside [`result.sql`](./result.sql).

### 1. Start the Stack
```bash
cp .env.example .env
# Update DB_PASSWORD and APP_KEY in .env (any local dev values work)
docker compose up -d
```
Wait ~30–45 seconds on first boot for PostgreSQL and NocoBase to finish initializing.

### 2. Restore `result.sql`
Using the provided helper scripts:

- **Windows (PowerShell):**
  ```powershell
  .\scripts\restore.ps1
  ```
- **macOS / Linux (Bash):**
  ```bash
  bash scripts/restore.sh
  ```
- **Or manually:**
  ```bash
  docker cp result.sql postgres:/tmp/result.sql
  docker exec postgres pg_restore -U postgres -d erp --clean --if-exists --no-owner /tmp/result.sql
  docker exec postgres rm -f /tmp/result.sql
  docker restart nocobase
  ```

### 3. Open the App
- **URL:** `http://localhost:13000`
- **Demo Credentials:** `nocobase` / `admin123`

### Exporting `result.sql`
```bash
docker exec postgres pg_dump -Fc -U postgres -d erp -f /tmp/result.sql
docker cp postgres:/tmp/result.sql ./result.sql
docker exec postgres rm -f /tmp/result.sql
```
