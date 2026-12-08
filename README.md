# Construction Project Tracking Dashboard (Power BI) - Fullstack companion
BuildTrack Analytics UI: Node.js backend + HTML/CSS/JS frontend. No npm packages needed (Node.js 18+).

## Run
```
node server.js        # or: npm start
```
Open http://localhost:3000

## Screens (sidebar)
Overview · Projects · Timeline (Gantt) · Budget & Costs · Site Progress (update tasks) · Resources · Contractors · Reports (CSV export / print) · Add Data (add project, contractor, task) · Settings (CSV import, reset sample data)

## Structure
- `server.js` - REST API + static server (pure Node `http`)
- `data/data.json` - working data (edits from the UI are saved here); `data/data.seed.json` - original sample data
- `sql/construction_dashboard.sql` - SQL Server schema + sample data + 5 analysis queries (Budget vs Actual, phase, delayed tasks, contractors, S-curve)
- `public/` - frontend (index.html, style.css, app.js - charts are hand-drawn SVG)

## API
| Method | Endpoint | Purpose |
|---|---|---|
| GET | /api/summary, /api/project-status | KPIs, project counts |
| GET | /api/projects | per-project metrics, status, health |
| GET | /api/budget-by-phase, /api/scurve | charts |
| GET | /api/delayed-tasks, /api/tasks, /api/contractors | tables |
| GET | /api/resources, /api/insights | utilization, key insights |
| GET | /api/export/tasks.csv, /api/export/delayed.csv | reports |
| PUT | /api/tasks/:id | update `PercentComplete` (0-1), `ActualCost` |
| POST | /api/import/tasks?mode=replace\|append | import tasks from CSV (body = CSV text) |
| POST | /api/projects, /api/contractors, /api/tasks | create a project, contractor or task (JSON body) |
| GET | /api/contractor-list | all contractors (including ones with no tasks yet) |
| POST | /api/reset | restore sample data |
All GET endpoints accept `?project=P01` (default: all).

## Definitions
- CPI = earned value / actual cost; cost variance = earned value - actual cost
- Project status: Completed (all tasks done) / Delayed (>=2 delayed tasks or >5% behind plan) / In Progress
- Contractor score = 40% CPI (max 1) + 30% (1 - delayed %) + 30% quality rating / 5

## Import from MS Project / Excel
Settings -> Import tasks. Export from MS Project (File > Export > CSV) or Excel (Save As > CSV).
Required columns: Project (ProjectID or name), Task Name, Start, Finish, Cost. Optional: Contractor / Resource Names, Phase,
Actual Start/Finish, % Complete, Actual Cost. Dates: yyyy-mm-dd or dd-mm-yyyy. Projects and contractors must already exist in `data/data.json`.
If any row is invalid nothing is imported and the problem rows are listed. Status is recalculated automatically.

## Use your own data (projects, contractors)
Replace the arrays in `data/data.json` and `data/data.seed.json` (same field names), e.g. from an MS Project/Excel export.
