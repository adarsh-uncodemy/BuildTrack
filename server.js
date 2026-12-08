// BuildTrack Analytics - Construction Project Tracking Dashboard
// Backend: pure Node.js (no npm packages). Run: node server.js
const http = require('http');
const fs = require('fs');
const path = require('path');

const PORT = process.env.PORT || 3000;
const DATA_FILE = path.join(__dirname, 'data', 'data.json');
const SEED_FILE = path.join(__dirname, 'data', 'data.seed.json');
const PUBLIC = path.join(__dirname, 'public');
let db = JSON.parse(fs.readFileSync(DATA_FILE, 'utf8'));

const save = () => fs.writeFileSync(DATA_FILE, JSON.stringify(db, null, 1));
const day = s => new Date(s + 'T00:00:00Z');
const diffDays = (a, b) => Math.round((day(b) - day(a)) / 86400000);
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const pick = pid => !pid || pid === 'all';

function taskView(t) {
  const end = t.ActualFinish || db.statusDate;
  const contractor = db.contractors.find(c => c.ContractorID === t.ContractorID);
  const project = db.projects.find(p => p.ProjectID === t.ProjectID);
  return { ...t, delayDays: Math.max(0, diffDays(t.PlannedFinish, end)),
           ContractorName: contractor?.ContractorName, ProjectName: project?.ProjectName };
}

function metrics(tasks, budget) {
  const planned = tasks.reduce((s, t) => s + t.PlannedCost, 0);
  const actual = tasks.reduce((s, t) => s + t.ActualCost, 0);
  const ev = tasks.reduce((s, t) => s + t.PlannedCost * t.PercentComplete, 0);
  const plannedToday = tasks.reduce((s, t) => {
    const span = Math.max(1, diffDays(t.PlannedStart, t.PlannedFinish));
    return s + t.PlannedCost * clamp(diffDays(t.PlannedStart, db.statusDate) / span, 0, 1);
  }, 0);
  const delayed = tasks.filter(t => t.Status === 'Delayed').length;
  return {
    totalTasks: tasks.length, delayedTasks: delayed,
    delayedPct: tasks.length ? delayed / tasks.length : 0,
    delayDays: tasks.map(taskView).reduce((s, t) => s + t.delayDays, 0),
    plannedCost: planned, actualCost: actual, earnedValue: ev, budget,
    costVariance: ev - actual,                       // negative = over cost for the work done
    cpi: actual ? ev / actual : 0,
    budgetUsedPct: budget ? actual / budget : 0,
    actualPctComplete: planned ? ev / planned : 0,
    plannedPctToday: planned ? plannedToday / planned : 0
  };
}

function projectStatus(tasks, m) {
  if (tasks.length && tasks.every(t => t.Status === 'Completed')) return { status: 'Completed', health: 'On Track' };
  const sv = m.actualPctComplete - m.plannedPctToday;
  if (sv < -0.05 || m.delayedTasks >= 2) return { status: 'Delayed', health: 'Delayed' };
  return { status: 'In Progress', health: sv < -0.02 ? 'At Risk' : 'On Track' };
}

const tasksOf = pid => db.tasks.filter(t => pick(pid) || t.ProjectID === pid);
const projectsOf = pid => db.projects.filter(p => pick(pid) || p.ProjectID === pid);
const budgetOf = pid => projectsOf(pid).reduce((s, p) => s + p.TotalBudget, 0);
const projectList = () => db.projects.map(p => {
  const ts = db.tasks.filter(t => t.ProjectID === p.ProjectID);
  const m = metrics(ts, p.TotalBudget);
  return { ...p, ...m, ...projectStatus(ts, m) };
});

function contractorStats(pid) {
  return db.contractors.map(c => {
    const ts = tasksOf(pid).filter(t => t.ContractorID === c.ContractorID);
    const m = metrics(ts, 0);
    const done = ts.filter(t => t.Status === 'Completed');
    const onTimePct = done.length ? done.filter(t => t.ActualFinish <= t.PlannedFinish).length / done.length : 0;
    // Score = 40% cost efficiency (CPI, max 1) + 30% schedule (1 - delayed %) + 30% quality rating / 5
    const score = ts.length ? 0.4 * Math.min(1, m.cpi) + 0.3 * (1 - m.delayedPct) + 0.3 * (c.QualityRating / 5) : null;
    return { ...c, tasks: ts.length, delayedTasks: m.delayedTasks, delayDays: m.delayDays, cpi: m.cpi,
             plannedCost: m.plannedCost, actualCost: m.actualCost, onTimePct, score };
  }).filter(c => c.tasks > 0);
}

// Portfolio S-curve: budget-weighted, 0% before a project starts, 100% planned after it ends
function sCurve(pid) {
  const projs = projectsOf(pid);
  const ids = projs.map(p => p.ProjectID);
  const months = [...new Set(db.progress.filter(r => ids.includes(r.ProjectID)).map(r => r.MonthEnd.slice(0, 7)))].sort();
  const statusMonth = db.statusDate.slice(0, 7);
  const totalBudget = projs.reduce((s, p) => s + p.TotalBudget, 0);
  return months.map(month => {
    let pl = 0, ac = 0;
    projs.forEach(p => {
      const rows = db.progress.filter(r => r.ProjectID === p.ProjectID).sort((a, b) => a.MonthEnd.localeCompare(b.MonthEnd));
      if (!rows.length) return;
      const rec = rows.find(r => r.MonthEnd.startsWith(month));
      const w = p.TotalBudget / totalBudget;
      if (rec) { pl += w * rec.PlannedCumPct; ac += w * (rec.ActualCumPct ?? 0); }
      else if (month < rows[0].MonthEnd.slice(0, 7)) { /* not started */ }
      else { const last = rows[rows.length - 1]; pl += w; ac += w * (last.ActualCumPct ?? 0); }
    });
    return { month, planned: pl, actual: month <= statusMonth ? ac : null };
  });
}

function insights(pid) {
  const m = metrics(tasksOf(pid), budgetOf(pid));
  const list = projectList().filter(p => pick(pid) || p.ProjectID === pid);
  const out = [];
  const a = Math.round(m.actualPctComplete * 100), p = Math.round(m.plannedPctToday * 100);
  out.push({ ok: a >= p - 2, text: a >= p - 2 ? `Project progress is on track (${a}% vs ${p}% planned)` : `Progress is behind plan (${a}% vs ${p}% planned)` });
  const bv = m.earnedValue ? (m.actualCost - m.earnedValue) / m.earnedValue : 0;
  out.push({ ok: bv <= 0.03, text: `Budget variance is ${bv >= 0 ? '+' : ''}${(bv * 100).toFixed(1)}% (actual cost vs value of work done)` });
  const dp = list.filter(x => x.status === 'Delayed').length;
  out.push({ ok: dp === 0, text: dp ? `${dp} project${dp > 1 ? 's are' : ' is'} delayed - immediate action required` : 'No projects are delayed' });
  const cs = contractorStats(pid).sort((x, y) => x.score - y.score)[0];
  if (cs) out.push({ ok: cs.score >= 0.85, text: `Lowest contractor score: ${cs.ContractorName} (${Math.round(cs.score * 100)}/100)` });
  return out;
}

const csv = (rows, cols) => [cols.join(',')].concat(rows.map(r => cols.map(c => `"${String(r[c] ?? '').replace(/"/g, '""')}"`).join(','))).join('\n');


// ---------- CSV import (MS Project / Excel -> Save As CSV) ----------
function parseCSV(text) {
  text = text.replace(/^\uFEFF/, '');
  const rows = []; let row = [], cur = '', inQ = false;
  for (let i = 0; i < text.length; i++) {
    const ch = text[i];
    if (inQ) { if (ch === '"') { if (text[i + 1] === '"') { cur += '"'; i++; } else inQ = false; } else cur += ch; }
    else if (ch === '"') inQ = true;
    else if (ch === ',') { row.push(cur); cur = ''; }
    else if (ch === '\n' || ch === '\r') { if (ch === '\r' && text[i + 1] === '\n') i++; row.push(cur); cur = ''; if (row.some(x => x.trim() !== '')) rows.push(row); row = []; }
    else cur += ch;
  }
  row.push(cur); if (row.some(x => x.trim() !== '')) rows.push(row);
  return rows;
}
const norm = h => String(h).toLowerCase().replace(/[^a-z0-9]/g, '');
const ALIASES = {
  taskid: ['taskid', 'id', 'uniqueid'], projectid: ['projectid'], projectname: ['projectname', 'project'],
  taskname: ['taskname', 'name', 'task'], phase: ['phase', 'category'],
  contractorid: ['contractorid'], contractorname: ['contractorname', 'contractor', 'resourcenames', 'resourcename', 'resource'],
  plannedstart: ['plannedstart', 'start', 'baselinestart'], plannedfinish: ['plannedfinish', 'finish', 'baselinefinish', 'end'],
  actualstart: ['actualstart'], actualfinish: ['actualfinish'],
  percentcomplete: ['percentcomplete', 'complete', 'pctcomplete'],
  plannedcost: ['plannedcost', 'cost', 'baselinecost', 'budget'], actualcost: ['actualcost']
};
function normDate(v) {
  v = String(v ?? '').trim(); if (!v || v.toUpperCase() === 'NA') return null;
  let m = v.match(/^(\d{4})-(\d{1,2})-(\d{1,2})/); if (m) return `${m[1]}-${m[2].padStart(2, '0')}-${m[3].padStart(2, '0')}`;
  m = v.match(/(\d{1,2})[-\/.](\d{1,2})[-\/.](\d{2,4})/);                // dd-mm-yyyy or dd/mm/yy
  if (m) { const y = m[3].length === 2 ? '20' + m[3] : m[3]; return `${y}-${m[2].padStart(2, '0')}-${m[1].padStart(2, '0')}`; }
  return undefined;                                                       // unparseable
}
const num = v => { const n = Number(String(v ?? '').replace(/[^0-9.\-]/g, '')); return String(v ?? '').trim() === '' ? NaN : n; };

function importTasks(text, mode) {
  const rows = parseCSV(text);
  if (rows.length < 2) return { error: 'CSV is empty or has no data rows' };
  const idx = {}; const header = rows[0].map(norm);
  for (const [key, names] of Object.entries(ALIASES)) { const i = header.findIndex(h => names.includes(h)); if (i >= 0) idx[key] = i; }
  const need = ['taskname', 'plannedstart', 'plannedfinish', 'plannedcost'];
  const missing = need.filter(k => idx[k] === undefined);
  if (idx.projectid === undefined && idx.projectname === undefined) missing.push('projectid (or projectname)');
  if (missing.length) return { error: 'Missing required columns: ' + missing.join(', '), details: ['Found columns: ' + rows[0].join(', ')] };
  const get = (r, k) => idx[k] === undefined ? '' : (r[idx[k]] ?? '').trim();
  const errors = [], out = []; let seq = mode === 'append' ? db.tasks.length : 0;
  rows.slice(1).forEach((r, n) => {
    const line = n + 2, bad = m => errors.push(`Row ${line}: ${m}`);
    const pref = get(r, 'projectid') || get(r, 'projectname');
    let proj = db.projects.find(p => p.ProjectID.toLowerCase() === pref.toLowerCase()) || db.projects.find(p => p.ProjectName.toLowerCase() === pref.toLowerCase());
    if (!proj) return bad(`unknown project "${pref}"`);
    const cname = get(r, 'contractorid') || get(r, 'contractorname');
    const con = db.contractors.find(c => c.ContractorID === cname) || db.contractors.find(c => c.ContractorName.toLowerCase() === cname.toLowerCase());
    if (!con) return bad(`unknown contractor "${cname}" (add it to contractors in data.json first)`);
    const ps = normDate(get(r, 'plannedstart')), pf = normDate(get(r, 'plannedfinish'));
    if (!ps || !pf) return bad('PlannedStart/PlannedFinish must be a valid date (yyyy-mm-dd or dd-mm-yyyy)');
    if (pf < ps) return bad('PlannedFinish is before PlannedStart');
    const asr = get(r, 'actualstart'), afr = get(r, 'actualfinish');
    const as = asr ? normDate(asr) : null, af = afr ? normDate(afr) : null;
    if (as === undefined || af === undefined) return bad('ActualStart/ActualFinish is not a valid date');
    let pc = get(r, 'percentcomplete') === '' ? 0 : num(get(r, 'percentcomplete'));
    if (Number.isNaN(pc) || pc < 0) return bad('PercentComplete must be a number');
    if (pc > 1) pc = pc / 100;
    if (pc > 1) return bad('PercentComplete cannot exceed 100%');
    const pcost = num(get(r, 'plannedcost')), acost = get(r, 'actualcost') === '' ? 0 : num(get(r, 'actualcost'));
    if (Number.isNaN(pcost) || pcost < 0) return bad('PlannedCost must be a number');
    if (Number.isNaN(acost) || acost < 0) return bad('ActualCost must be a number');
    const t = { TaskID: get(r, 'taskid') || 'T' + String(++seq).padStart(3, '0'), ProjectID: proj.ProjectID, TaskName: get(r, 'taskname'),
      Phase: get(r, 'phase') || 'General', ContractorID: con.ContractorID, PlannedStart: ps, PlannedFinish: pf,
      ActualStart: as, ActualFinish: af, PercentComplete: pc, PlannedCost: pcost, ActualCost: acost, Status: '' };
    if (!t.TaskName) return bad('TaskName is empty');
    // status is always recalculated by the backend
    if (pc >= 1) { t.Status = 'Completed'; t.ActualFinish = af || t.PlannedFinish; }
    else if (pc <= 0) { t.Status = 'Not Started'; t.ActualFinish = null; }
    else { t.ActualFinish = null; const span = Math.max(1, diffDays(ps, pf)); const pp = clamp(diffDays(ps, db.statusDate) / span, 0, 1);
      t.Status = (pp - pc > 0.1 || pf < db.statusDate) ? 'Delayed' : 'In Progress'; }
    out.push(t);
  });
  if (errors.length) return { error: `${errors.length} row(s) have problems - nothing was imported`, details: errors.slice(0, 12) };
  const ids = new Set(); for (const t of (mode === 'append' ? db.tasks.concat(out) : out)) { if (ids.has(t.TaskID)) return { error: `Duplicate TaskID ${t.TaskID}` }; ids.add(t.TaskID); }
  db.tasks = mode === 'append' ? db.tasks.concat(out) : out;
  save();
  return { ok: true, imported: out.length, mode, totalTasks: db.tasks.length };
}

// ---------- Data entry (add project / contractor / task from the UI) ----------
const isDate = v => typeof v === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(v) && !isNaN(day(v));
const str = (v, n) => String(v ?? '').trim().slice(0, n);
const nextId = (prefix, list, key, pad) => prefix + String(list.reduce((mx, x) => Math.max(mx, parseInt(String(x[key]).slice(1), 10) || 0), 0) + 1).padStart(pad, '0');
// Same status rule as the PUT /api/tasks route (kept in one place for new tasks)
function taskStatus(t) {
  if (t.PercentComplete >= 1) return 'Completed';
  if (t.PercentComplete <= 0) return 'Not Started';
  const span = Math.max(1, diffDays(t.PlannedStart, t.PlannedFinish));
  const plannedPct = clamp(diffDays(t.PlannedStart, db.statusDate) / span, 0, 1);
  return (plannedPct - t.PercentComplete > 0.1 || t.PlannedFinish < db.statusDate) ? 'Delayed' : 'In Progress';
}
function createRecord(pathname, b) {
  if (pathname === '/api/projects') {
    const name = str(b.ProjectName, 120);
    if (!name) return { error: 'Project name is required' };
    if (!isDate(b.StartDate) || !isDate(b.EndDate)) return { error: 'Enter valid start and end dates (yyyy-mm-dd)' };
    if (b.EndDate < b.StartDate) return { error: 'End date cannot be before start date' };
    const budget = Number(b.TotalBudget);
    if (!(budget > 0)) return { error: 'Budget must be a number greater than 0' };
    const p = { ProjectID: nextId('P', db.projects, 'ProjectID', 2), ProjectName: name, Location: str(b.Location, 80),
      TotalBudget: budget, StartDate: b.StartDate, EndDate: b.EndDate, ProjectManager: str(b.ProjectManager, 80), Latitude: null, Longitude: null };
    db.projects.push(p); save(); return { ok: true, created: p };
  }
  if (pathname === '/api/contractors') {
    const name = str(b.ContractorName, 120), trade = str(b.Trade, 60);
    if (!name) return { error: 'Contractor name is required' };
    if (!trade) return { error: 'Trade (e.g. Civil, Electrical) is required' };
    const rating = b.QualityRating === undefined || b.QualityRating === '' ? 3 : Number(b.QualityRating);
    if (!(rating >= 0 && rating <= 5)) return { error: 'Quality rating must be between 0 and 5' };
    const c = { ContractorID: nextId('C', db.contractors, 'ContractorID', 2), ContractorName: name, Trade: trade, QualityRating: rating };
    db.contractors.push(c); save(); return { ok: true, created: c };
  }
  if (pathname === '/api/tasks') {
    const proj = db.projects.find(x => x.ProjectID === b.ProjectID);
    if (!proj) return { error: 'Please select a project' };
    const con = db.contractors.find(x => x.ContractorID === b.ContractorID);
    if (!con) return { error: 'Please select a contractor' };
    const name = str(b.TaskName, 160);
    if (!name) return { error: 'Task name is required' };
    if (!isDate(b.PlannedStart) || !isDate(b.PlannedFinish)) return { error: 'Enter valid planned start and finish dates' };
    if (b.PlannedFinish < b.PlannedStart) return { error: 'Planned finish cannot be before planned start' };
    const planned = Number(b.PlannedCost);
    if (!(planned >= 0) || b.PlannedCost === '' ) return { error: 'Planned cost must be a number, 0 or more' };
    const actual = b.ActualCost === undefined || b.ActualCost === '' ? 0 : Number(b.ActualCost);
    if (!(actual >= 0)) return { error: 'Actual cost must be a number, 0 or more' };
    const pcRaw = b.PercentComplete === undefined || b.PercentComplete === '' ? 0 : Number(b.PercentComplete);
    if (!(pcRaw >= 0 && pcRaw <= 100)) return { error: '% complete must be between 0 and 100' };
    const pc = pcRaw / 100;
    const t = { TaskID: nextId('T', db.tasks, 'TaskID', 3), ProjectID: proj.ProjectID, TaskName: name, Phase: str(b.Phase, 60) || 'General',
      ContractorID: con.ContractorID, PlannedStart: b.PlannedStart, PlannedFinish: b.PlannedFinish,
      ActualStart: pc > 0 ? (isDate(b.ActualStart) ? b.ActualStart : b.PlannedStart) : null,
      ActualFinish: pc >= 1 ? db.statusDate : null, PercentComplete: pc, PlannedCost: planned, ActualCost: actual, Status: '' };
    t.Status = taskStatus(t);
    db.tasks.push(t); save(); return { ok: true, created: t };
  }
  return { error: 'Not found' };
}
const readRaw = req => new Promise((res, rej) => { let b = ''; req.on('data', c => { b += c; if (b.length > 5e6) req.destroy(); }); req.on('end', () => res(b)); req.on('error', rej); });

const api = {
  'GET /api/meta': () => ({ statusDate: db.statusDate }),
  'GET /api/projects': () => projectList(),
  'GET /api/summary': q => ({ statusDate: db.statusDate, ...metrics(tasksOf(q.project), budgetOf(q.project)) }),
  'GET /api/project-status': q => {
    const l = projectList().filter(p => pick(q.project) || p.ProjectID === q.project);
    const c = s => l.filter(p => p.status === s).length;
    return { total: l.length, completed: c('Completed'), inProgress: c('In Progress'), delayed: c('Delayed') };
  },
  'GET /api/budget-by-phase': q => {
    const out = {};
    tasksOf(q.project).forEach(t => {
      out[t.Phase] = out[t.Phase] || { phase: t.Phase, planned: 0, actual: 0 };
      out[t.Phase].planned += t.PlannedCost; out[t.Phase].actual += t.ActualCost;
    });
    return Object.values(out);
  },
  'GET /api/scurve': q => sCurve(q.project),
  'GET /api/delayed-tasks': q => tasksOf(q.project).map(taskView).filter(t => t.Status === 'Delayed').sort((a, b) => b.delayDays - a.delayDays),
  'GET /api/tasks': q => tasksOf(q.project).map(taskView),
  'GET /api/contractors': q => contractorStats(q.project),
  'GET /api/resources': q => {
    const active = projectList().filter(p => p.status !== 'Completed' && (pick(q.project) || p.ProjectID === q.project)).map(p => p.ProjectID);
    const rows = db.resources.filter(r => active.includes(r.ProjectID));
    const avg = k => rows.length ? Math.round(rows.reduce((s, r) => s + r[k], 0) / rows.length) : null;
    return { labour: avg('LabourPct'), equipment: avg('EquipmentPct'), machines: avg('MachinesPct'), projects: rows.length };
  },
  'GET /api/insights': q => insights(q.project),
  'GET /api/contractor-list': () => db.contractors,
  'GET /api/export/tasks.csv': q => ({ __csv: csv(tasksOf(q.project).map(taskView), ['TaskID', 'ProjectName', 'TaskName', 'Phase', 'ContractorName', 'PlannedStart', 'PlannedFinish', 'ActualFinish', 'PercentComplete', 'PlannedCost', 'ActualCost', 'Status', 'delayDays']), name: 'tasks.csv' }),
  'GET /api/export/delayed.csv': q => ({ __csv: csv(tasksOf(q.project).map(taskView).filter(t => t.Status === 'Delayed'), ['TaskID', 'ProjectName', 'TaskName', 'ContractorName', 'PlannedFinish', 'PercentComplete', 'delayDays']), name: 'delayed-tasks.csv' }),
  'POST /api/reset': () => { fs.copyFileSync(SEED_FILE, DATA_FILE); db = JSON.parse(fs.readFileSync(DATA_FILE, 'utf8')); return { ok: true }; }
};

function readBody(req) {
  return new Promise((resolve, reject) => {
    let b = '';
    req.on('data', c => { b += c; if (b.length > 1e6) req.destroy(); });
    req.on('end', () => { try { resolve(b ? JSON.parse(b) : {}); } catch (e) { reject(e); } });
  });
}
const send = (res, code, obj) => { res.writeHead(code, { 'Content-Type': 'application/json' }); res.end(JSON.stringify(obj)); };
const MIME = { '.html': 'text/html', '.css': 'text/css', '.js': 'text/javascript', '.svg': 'image/svg+xml', '.png': 'image/png', '.jpg': 'image/jpeg' };

http.createServer(async (req, res) => {
  const url = new URL(req.url, 'http://localhost');
  const key = `${req.method} ${url.pathname}`;
  const q = Object.fromEntries(url.searchParams);
  try {
    if (api[key]) {
      const out = api[key](q);
      if (out && out.__csv !== undefined) {
        res.writeHead(200, { 'Content-Type': 'text/csv', 'Content-Disposition': `attachment; filename="${out.name}"` });
        return res.end(out.__csv);
      }
      return send(res, 200, out);
    }
    if (req.method === 'POST' && ['/api/projects', '/api/contractors', '/api/tasks'].includes(url.pathname)) {
      let body;
      try { body = await readBody(req); } catch (e) { return send(res, 400, { error: 'Request body is not valid JSON' }); }
      const r = createRecord(url.pathname, body);
      return send(res, r.error ? 400 : 200, r);
    }
    if (key === 'POST /api/import/tasks') {
      const mode = q.mode === 'append' ? 'append' : 'replace';
      const r = importTasks(await readRaw(req), mode);
      return send(res, r.error ? 400 : 200, r);
    }
    const m = url.pathname.match(/^\/api\/tasks\/([A-Za-z0-9]+)$/);
    if (m && req.method === 'PUT') {
      const t = db.tasks.find(x => x.TaskID === m[1]);
      if (!t) return send(res, 404, { error: 'Task not found' });
      const body = await readBody(req);
      if (body.PercentComplete !== undefined) {
        const p = Number(body.PercentComplete);
        if (!(p >= 0 && p <= 1)) return send(res, 400, { error: 'PercentComplete must be between 0 and 1' });
        t.PercentComplete = p;
      }
      if (body.ActualCost !== undefined) {
        const c = Number(body.ActualCost);
        if (!(c >= 0)) return send(res, 400, { error: 'ActualCost must be a number >= 0' });
        t.ActualCost = c;
      }
      if (t.PercentComplete >= 1) { t.Status = 'Completed'; t.ActualFinish = t.ActualFinish || db.statusDate; }
      else if (t.PercentComplete <= 0) { t.Status = 'Not Started'; t.ActualFinish = null; }
      else {
        t.ActualFinish = null;
        const span = Math.max(1, diffDays(t.PlannedStart, t.PlannedFinish));
        const plannedPct = clamp(diffDays(t.PlannedStart, db.statusDate) / span, 0, 1);
        t.Status = (plannedPct - t.PercentComplete > 0.1 || t.PlannedFinish < db.statusDate) ? 'Delayed' : 'In Progress';
      }
      save();
      return send(res, 200, taskView(t));
    }
    if (req.method === 'GET') {
      const rel = url.pathname === '/' ? 'index.html' : url.pathname.slice(1);
      const file = path.normalize(path.join(PUBLIC, rel));
      if (!file.startsWith(PUBLIC)) { res.writeHead(403); return res.end('Forbidden'); }
      if (fs.existsSync(file) && fs.statSync(file).isFile()) {
        res.writeHead(200, { 'Content-Type': MIME[path.extname(file)] || 'application/octet-stream' });
        return fs.createReadStream(file).pipe(res);
      }
    }
    send(res, 404, { error: 'Not found' });
  } catch (e) { console.error(e); send(res, 500, { error: 'Server error' }); }
}).listen(PORT, () => console.log(`BuildTrack Analytics running at http://localhost:${PORT}`));
