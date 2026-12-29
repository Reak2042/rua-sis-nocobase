# RUA Student Information System (SIS) — NocoBase Screening Submission

A normalized, production-minded Student Information System built in **NocoBase 2.2** with **PostgreSQL 18** for the RUA Junior Developer screening round.

> Database dump submitted as [`result.sql`](./result.sql) (PostgreSQL custom format `pg_dump -Fc`, ready to restore with `pg_restore`).

---

## 1. Requirements Coverage

From the screening brief:
- **Import all 4 faculty score sheets (`FIS`, `AS`, `FOR`, `ABE`) into a normalized database:** Complete (4 faculties, 12 unique courses, 18 curriculum mappings, 149 students, 641 scores).
- **Interface to see and search all students by name and major:** `RUA SIS → Students` (filter form with `English Name`, `Faculty / Major`, and `Sex`, plus a `View` mini-transcript drawer showing linked scores).
- **Interface to centrally view scores from each faculty:** `RUA SIS → Scores` (filter form with `Student`, `Course`, and `Faculty / Major`, widened `Course` column, and data-scoped tabs: `All | ABE | AS | FIS | FOR`).
- **Executive dashboard & reference views:** `RUA SIS → Overview` (live KPI cards + 2 faculty charts, first menu item), `Faculties`, and `Courses` (one main table per page).

---

## 2. Normalized Database Schema (3NF)

All collections were created through NocoBase's Collection Manager API so application metadata stays in sync with PostgreSQL.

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
- **No hardcoded subject columns:** Scores are modeled as a **junction table** (`scores`) linking `students` and `courses`, so adding/updating subjects never requires schema changes.
- **Shared courses stored once:** *Information Technology and Communication* (`ITC`, `2 (1-1)`) and *Agriculture and Food Systems* (`AFS`, `2 (2-0)`) appear across all 4 faculties and exist as single canonical records in `courses`.
- **Academic year stored as integer:** Following the RUA NocoBase guide, academic year `2025-2026` is stored as integer `2025` for efficient querying.
- **Referential safety:** Every foreign key (`facultyId`, `studentId`, `courseId`) uses `ON DELETE RESTRICT` to prevent accidental cascading data loss.
- **Database-level integrity constraints:**
  - `student_multiple_unique`: `UNIQUE NULLS NOT DISTINCT ("englishName", birthday)` — prevents duplicate students while still allowing different students to share the same name.
  - `score_student_course_year_unique`: `UNIQUE ("studentId", "courseId", "academicYear")`
  - `score_value_range_check`: `CHECK (value >= 0 AND value <= 100)`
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
| **Total** | **4 Faculties** | **149** | **12 unique** | **641** | — |

### Data Quality Notes (Source Spreadsheet)
1. **Broken formulas in `FOR` sheet:** All 15 student name cells in the source Excel workbook contained broken external links (`=_xlfn.CONCAT([1]FakeNameGenerator.com_e1cysg7g2!#REF!," ",...)`), evaluating to `#ERROR!`. Rather than fabricating names or dropping records, they were imported with explicit placeholders (`FOR Student 01 (Source #ERROR!)` … `FOR Student 15 (Source #ERROR!)`) and documented in each row's `notes` column.
2. **Floating-point precision:** Raw Excel values such as `67.4499999999999` were rounded cleanly to 2 decimal places (`67.45`).
3. **Zero scores:** Preserved faithfully as `0` (commonly representing absent/ungraded entries in source sheets).
4. **Source spelling retained:** `Forage and Pasteur` in the `AS` sheet was kept as written in the source sheet.
5. **Trailing empty columns in `AS`:** Ignored cleanly during import.

---

## 4. UI Pages (`RUA SIS` Menu Group)

Each page uses a built-in Ant Design sidebar icon (`dashboard`, `team`, `trophy`, `bank`, `book`) so the collapsed sidebar stays unambiguous, with a consistent faculty color palette (`ABE` blue `#1677ff`, `AS` purple `#722ed1`, `FIS` green `#52c41a`, `FOR` orange `#fa8c16`).

| Order | Page | Icon | Collection | Features |
|-------|------|------|------------|----------|
| 1 | **Overview** | `dashboard` | Dynamic API + SQL | 4 live KPI cards (dynamic JS block: `4 Faculties`, `12 Courses`, `149 Students`, `641 Scores`) and 2 color-coded side-by-side column charts ordered consistently (`ABE`, `AS`, `FIS`, `FOR`): **Students by Faculty** (Chart Builder) and **Average Score by Faculty** (Chart SQL mode joining `scores`, `students`, and `faculties`). |
| 2 | **Students** | `team` | `students` | Filter form (`English Name`, `Faculty / Major`, `Sex`), clean `Sex` badges, widened `Faculty / Major` column, `Academic Year` formatted as `2025` (no thousands separator), `Filter`, `Refresh`, `Add new`, and a **`View` mini-transcript drawer** showing student details plus their linked `Scores` table (`Course`, `Credit Breakdown`, `Academic Year`, `Score`). |
| 3 | **Scores** | `trophy` | `scores` | Filter form on `All` (`Student`, `Course`, and relabeled `Faculty / Major` filter), widened `Course` column (350px), no empty `Actions` column, `Academic Year` formatted as `2025`, and 5 data-scoped **faculty tabs**: `All` (641), `ABE` (150), `AS` (268), `FIS` (148), `FOR` (75). |
| 4 | **Faculties** | `bank` | `faculties` | Color-coded `Code` tag column (`ABE`, `AS`, `FIS`, `FOR`), widened `English Name` and `Khmer Name`, no empty `Actions` column. |
| 5 | **Courses** | `book` | `courses` | Reference table: `Code`, `English Name` (widened), `Khmer Name`, `Credits`, `Credit Breakdown`, `Lecture Hours`, `Lab Hours`, no empty `Actions` column. |

> **NocoBase 2.2 notes:** On `Scores`, the Filter Form `Course` dropdown's data-scope cascader only exposes direct `courses` fields (not `faculty_courses`), so per-tab `Course` dropdown filtering wasn't added to avoid fragile workarounds. On `Students`, association columns display as plain text without native per-value tag colors, so color-coded `Code` badges are applied on `Faculties` and in the `Overview` charts.

---

## 5. How to Run Locally & Restore `result.sql`

```bash
cp .env.example .env
# Edit .env with your DB_PASSWORD and APP_KEY
docker compose up -d
```

To restore the submitted database dump:

```bash
docker cp result.sql postgres:/tmp/result.sql
docker exec postgres pg_restore -U postgres -d erp --clean --if-exists /tmp/result.sql
docker exec postgres rm -f /tmp/result.sql
docker compose restart nocobase
```

Then open `http://localhost:13000` (default credentials: `nocobase` / `admin123`).

### How `result.sql` Was Exported

```bash
docker exec postgres pg_dump -Fc -U postgres -d erp > result.sql
```
