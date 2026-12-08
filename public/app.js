// BuildTrack Analytics - frontend (vanilla JS, SVG charts, no libraries)
const $ = id => document.getElementById(id);
const state = { project: 'all', view: 'overview' };
// Safe API helper: never fails silently. Always returns an object; errors come back as { error }.
async function api(p, o) {
  try {
    const r = await fetch('/api/' + p, o);
    let body;
    try { body = await r.json(); } catch (_) { body = { error: 'Server did not return a valid response (HTTP ' + r.status + ')' }; }
    if (!r.ok && !body.error) body = { ...body, error: 'Request fail hui (HTTP ' + r.status + ')' };
    return body;
  } catch (e) {
    return { error: 'Could not reach the server. Is "node server.js" running and is the correct URL (localhost:3000) open?' };
  }
}
const q = () => `project=${state.project}`;
const C = { blue: '#1e88e5', orange: '#f5a623', green: '#2e9e6a', red: '#e04848', grey: '#8a94ab' };
const MON = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const inr = n => 'Rs ' + (Math.abs(n) >= 1e7 ? (n / 1e7).toFixed(2) + ' Cr' : Math.abs(n) >= 1e5 ? (n / 1e5).toFixed(2) + ' L' : Math.round(n).toLocaleString('en-IN'));
const cr = n => { const v = n / 1e7; return (v >= 10 ? v.toFixed(0) : v.toFixed(1)).replace(/\.0$/, '') + ' Cr'; };
const pct = (n, d = 1) => (n * 100).toFixed(d) + '%';
const esc = s => String(s ?? '').replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
const slug = s => s.replace(/\s/g, '');
const pill = s => `<span class="pill ${slug(s)}">${s}</span>`;
const statusColor = s => ({ Completed: C.green, 'In Progress': C.orange, Delayed: C.red }[s] || C.grey);
const toast = m => { const t = $('toast'); t.textContent = m; t.classList.add('show'); setTimeout(() => t.classList.remove('show'), 2300); };
const monthLabel = m => { const [y, mo] = m.split('-'); return MON[+mo - 1] + ' ' + y.slice(2); };
const D = s => new Date(s + 'T00:00:00Z');

// ---------- charts ----------
function barChart(el, labels, series, fmt, vals = true) {
  const W = 560, H = 270, m = { l: 52, r: 8, t: 14, b: 44 };
  const rawMax = Math.max(...series.flatMap(s => s.values)) * 1.08 || 1;
  const pw = Math.pow(10, Math.floor(Math.log10(rawMax))), nn = rawMax / pw;
  const max = (nn <= 1 ? 1 : nn <= 2 ? 2 : nn <= 5 ? 5 : 10) * pw;
  const gw = (W - m.l - m.r) / labels.length, bw = Math.min(36, gw / (series.length + 0.8));
  let g = '';
  for (let i = 0; i <= 5; i++) {
    const y = H - m.b - (H - m.t - m.b) * i / 5;
    g += `<line x1="${m.l}" x2="${W - m.r}" y1="${y}" y2="${y}" stroke="#e6eaf2"/><text x="${m.l - 6}" y="${y + 4}" text-anchor="end">${fmt(max * i / 5)}</text>`;
  }
  labels.forEach((lb, i) => {
    const x0 = m.l + gw * i + gw / 2 - bw * series.length / 2;
    series.forEach((s, k) => {
      const h = (H - m.t - m.b) * s.values[i] / max, x = x0 + bw * k, y = H - m.b - h;
      g += `<rect x="${x}" y="${y}" width="${bw - 2}" height="${h}" rx="3" fill="${s.color}"><title>${esc(lb)} · ${s.name}: ${fmt(s.values[i])}</title></rect>`;
      if (vals && labels.length <= 8) g += `<text x="${x + (bw - 2) / 2}" y="${y - 4}" text-anchor="middle" style="font-size:9px;font-weight:bold">${fmt(s.values[i]).replace(' Cr', '')}</text>`;
    });
    const cut = t => t.length > 11 ? t.slice(0, 10) + '…' : t, words = lb.split(' ');
    const l1 = cut(words[0]), l2 = cut(words.slice(1, 3).join(' '));
    g += `<text x="${m.l + gw * i + gw / 2}" y="${H - m.b + 15}" text-anchor="middle" style="font-size:9px">${esc(l1)}</text><text x="${m.l + gw * i + gw / 2}" y="${H - m.b + 27}" text-anchor="middle" style="font-size:9px">${esc(l2)}</text>`;
  });
  el.innerHTML = `<div class="legend">${series.map(s => `<span><i style="background:${s.color}"></i>${s.name}</span>`).join('')}</div><svg viewBox="0 0 ${W} ${H}" width="100%">${g}</svg>`;
}

function lineChart(el, rows, tall = false) {
  const W = 560, H = tall ? 340 : 270, m = { l: 42, r: 26, t: 22, b: 30 };
  const X = i => m.l + (W - m.l - m.r) * i / Math.max(1, rows.length - 1);
  const Y = v => H - m.b - (H - m.t - m.b) * v;
  let g = '';
  for (let i = 0; i <= 4; i++) { const v = i / 4; g += `<line x1="${m.l}" x2="${W - m.r}" y1="${Y(v)}" y2="${Y(v)}" stroke="#e6eaf2"/><text x="${m.l - 6}" y="${Y(v) + 4}" text-anchor="end">${v * 100}%</text>`; }
  const step = Math.ceil(rows.length / 8);
  rows.forEach((r, i) => { if (i % step === 0) g += `<text x="${X(i)}" y="${H - m.b + 16}" text-anchor="middle">${monthLabel(r.month)}</text>`; });
  const path = (key, color, dash) => {
    let d = ''; rows.forEach((r, i) => { if (r[key] !== null) d += (d ? 'L' : 'M') + X(i).toFixed(1) + ',' + Y(r[key]).toFixed(1); });
    return `<path d="${d}" fill="none" stroke="${color}" stroke-width="2.6" ${dash ? 'stroke-dasharray="6 4"' : ''}/>`;
  };
  g += path('planned', C.blue, true) + path('actual', C.orange, false);
  rows.forEach((r, i) => { if (r.actual !== null) g += `<circle cx="${X(i)}" cy="${Y(r.actual)}" r="3.4" fill="${C.orange}"><title>${monthLabel(r.month)} · Actual ${pct(r.actual)} / Planned ${pct(r.planned)}</title></circle>`; });
  let last = -1; rows.forEach((r, i) => { if (r.actual !== null) last = i; });
  if (last >= 0) {
    const x = X(last), y = Y(rows[last].actual);
    g += `<rect x="${x - 22}" y="${y - 30}" width="44" height="19" rx="5" fill="#2b3a5c"/><text x="${x}" y="${y - 17}" text-anchor="middle" style="fill:#fff;font-weight:bold">${Math.round(rows[last].actual * 100)}%</text>`;
  }
  el.innerHTML = `<div class="legend"><span><i class="dash"></i>Planned Progress</span><span><i style="background:${C.orange};border-radius:2px;height:3px;width:16px;vertical-align:3px"></i>Actual Progress</span></div><svg viewBox="0 0 ${W} ${H}" width="100%">${g}</svg>`;
}

function donut(el, parts, total) {
  const R = 62, Cc = 2 * Math.PI * R; let off = 0, arcs = '';
  parts.forEach(p => {
    const len = total ? Cc * p.value / total : 0;
    if (len > 0) arcs += `<circle r="${R}" cx="90" cy="90" fill="none" stroke="${p.color}" stroke-width="30" stroke-dasharray="${len} ${Cc - len}" stroke-dashoffset="${-off}" transform="rotate(-90 90 90)"><title>${p.label}: ${p.value}</title></circle>`;
    off += len;
  });
  el.innerHTML = `<div style="display:flex;align-items:center;gap:18px;flex-wrap:wrap;justify-content:center">
    <svg viewBox="0 0 180 180" width="170">${arcs}<circle r="46" cx="90" cy="90" fill="#fff"/><text x="90" y="92" text-anchor="middle" style="font-size:30px;font-weight:bold;fill:#14203a">${total}</text><text x="90" y="110" text-anchor="middle" style="font-size:12px">Total</text></svg>
    <div>${parts.map(p => `<div style="display:flex;gap:8px;align-items:center;margin:9px 0;font-size:14px"><i style="width:13px;height:13px;border-radius:50%;background:${p.color}"></i><span style="width:84px">${p.label}</span><b>${total ? Math.round(p.value / total * 100) : 0}%</b></div>`).join('')}</div></div>`;
}

function gantt(list, showNote = true) {
  if (!list.length) return '<p class="note">No projects.</p>';
  const s = new Date(Math.min(...list.map(p => D(p.StartDate)))), e = new Date(Math.max(...list.map(p => D(p.EndDate))));
  s.setUTCDate(1);
  const total = (e - s) / 86400000, pos = d => ((D(d) - s) / 86400000) / total * 100;
  const ticks = []; const t = new Date(s);
  while (t <= e) { ticks.push(new Date(t)); t.setUTCMonth(t.getUTCMonth() + 1); }
  const step = Math.ceil(ticks.length / 7);
  const head = ticks.map((d, i) => i % step === 0 ? `<span style="position:absolute;left:${(d - s) / 86400000 / total * 100}%;transform:translateX(-2px)">${MON[d.getUTCMonth()]}${d.getUTCMonth() === 0 || i === 0 ? ' ' + String(d.getUTCFullYear()).slice(2) : ''}</span>` : '').join('');
  const today = pos(window.__status);
  const todayLine = today >= 0 && today <= 100 ? `<div style="position:absolute;left:${today}%;top:0;bottom:0;border-left:2px dashed ${C.red}"></div>` : '';
  const rows = list.map(p => {
    const l = pos(p.StartDate), w = pos(p.EndDate) - l, col = statusColor(p.status);
    return `<div style="display:flex;align-items:center;margin:7px 0;font-size:13px"><div style="width:150px;flex:none;padding-right:8px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap" title="${esc(p.ProjectName)}">${esc(p.ProjectName)}</div>
      <div style="position:relative;flex:1;height:20px;background:#f2f5fa;border-radius:4px"><div title="${esc(p.ProjectName)}: ${p.StartDate} to ${p.EndDate} (${pct(p.actualPctComplete, 0)} complete)" style="position:absolute;left:${l}%;width:${w}%;height:100%;background:${col}55;border-radius:4px;overflow:hidden"><div style="width:${p.actualPctComplete * 100}%;height:100%;background:${col}"></div></div>${todayLine}</div></div>`;
  }).join('');
  return `<div style="display:flex"><div style="width:150px;flex:none"></div><div style="position:relative;flex:1;height:18px;font-size:11px;color:#555">${head}</div></div>${rows}
    ${showNote ? `<div class="legend" style="margin-top:8px"><span><i style="background:${C.green}"></i>Completed</span><span><i style="background:${C.orange}"></i>In Progress</span><span><i style="background:${C.red}"></i>Delayed</span><span style="color:${C.red}">┆ Today</span></div>` : ''}`;
}

function ring(label, v, color) {
  const R = 40, Cc = 2 * Math.PI * R, val = v ?? 0;
  return `<div class="ring"><svg viewBox="0 0 100 100" width="100"><circle r="${R}" cx="50" cy="50" fill="none" stroke="#e6eaf2" stroke-width="9"/><circle r="${R}" cx="50" cy="50" fill="none" stroke="${color}" stroke-width="9" stroke-linecap="round" stroke-dasharray="${Cc * val / 100} ${Cc}" transform="rotate(-90 50 50)"/><text x="50" y="57" text-anchor="middle" style="font-size:22px;font-weight:bold;fill:#14203a">${v === null ? '-' : val + '%'}</text></svg>${label}</div>`;
}

function siteMap(projects) {
  const px = p => 18 + (p.Longitude - 76.6) / 4.8 * 264, py = p => 18 + (29.3 - p.Latitude) / 3.2 * 150;
  const col = h => ({ 'On Track': C.green, 'At Risk': C.orange, Delayed: C.red }[h]);
  const pins = projects.filter(p => p.Latitude != null && p.Longitude != null).map(p => `<g transform="translate(${px(p)},${py(p)})"><path d="M0 0C-9-10-9-22 0-22S9-10 0 0z" fill="${col(p.health)}" stroke="#fff" stroke-width="1.5"/><circle cy="-14" r="3" fill="#fff"/><title>${esc(p.ProjectName)} - ${esc(p.Location)} (${p.health})</title></g>`).join('');
  return `<div style="display:flex;gap:12px;align-items:center"><svg viewBox="0 0 300 190" style="flex:1;min-width:0;background:#eef2f6;border-radius:10px"><path d="M0 120C60 100 90 140 150 110S250 90 300 100" stroke="#d5dde8" stroke-width="10" fill="none"/><path d="M40 0C60 60 100 90 120 190" stroke="#fff" stroke-width="5" fill="none"/><path d="M170 0C190 70 230 110 300 140" stroke="#fff" stroke-width="5" fill="none"/><path d="M0 40C80 50 160 30 300 50" stroke="#fff" stroke-width="3" fill="none"/>${pins}</svg>
    <div style="font-size:13px;line-height:2"><div><i style="display:inline-block;width:11px;height:11px;border-radius:50%;background:${C.green};margin-right:6px"></i>On Track</div><div><i style="display:inline-block;width:11px;height:11px;border-radius:50%;background:${C.orange};margin-right:6px"></i>At Risk</div><div><i style="display:inline-block;width:11px;height:11px;border-radius:50%;background:${C.red};margin-right:6px"></i>Delayed</div></div></div>`;
}

const icon = {
  total: `<svg viewBox="0 0 40 40" width="38"><g fill="none" stroke="#fff" stroke-width="2.4"><rect x="9" y="10" width="14" height="22"/><rect x="23" y="18" width="9" height="14"/><path d="M13 15h6M13 20h6M13 25h6M26 23h3M26 28h3"/></g></svg>`,
  done: `<svg viewBox="0 0 40 40" width="36"><path d="M10 21l7 7 14-15" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/></svg>`,
  prog: `<svg viewBox="0 0 40 40" width="36"><circle cx="20" cy="20" r="14" fill="#fff" opacity=".35"/><path d="M20 20V6a14 14 0 0 1 12 21z" fill="#fff"/></svg>`,
  warn: `<svg viewBox="0 0 40 40" width="38"><path d="M20 5L37 34H3z" fill="#fff"/><path d="M20 15v9" stroke="${C.red}" stroke-width="3.4"/><circle cx="20" cy="29" r="2" fill="${C.red}"/></svg>`
};
const kpi = (cls, bg, ic, label, value, sub) => `<div class="kpi ${cls}"><div class="ic" style="background:${bg}">${ic}</div><div><div class="l">${label}</div><div class="v">${value}</div></div><div class="s">${sub}</div></div>`;
const cardIcon = c => `<svg viewBox="0 0 24 24" width="22"><rect x="3" y="12" width="4" height="9" fill="${c}"/><rect x="10" y="6" width="4" height="15" fill="${c}"/><rect x="17" y="3" width="4" height="18" fill="${c}"/></svg>`;

// ---------- views ----------
const views = {};

views.overview = async el => {
  const [ps, projects, sc, phases, delayed, contractors, res, ins] = await Promise.all([
    api('project-status?' + q()), api('projects'), api('scurve?' + q()), api('budget-by-phase?' + q()),
    api('delayed-tasks?' + q()), api('contractors?' + q()), api('resources?' + q()), api('insights?' + q())]);
  const sel = projects.filter(p => state.project === 'all' || p.ProjectID === state.project);
  const share = n => ps.total ? Math.round(n / ps.total * 100) + '% of projects' : '';
  el.innerHTML = `
  <div class="kpis">
    ${kpi('', '#1e88e5', icon.total, 'Total Projects', ps.total, state.project === 'all' ? 'All Projects' : 'Selected')}
    ${kpi('green', C.green, icon.done, 'Completed', ps.completed, share(ps.completed))}
    ${kpi('amber', C.orange, icon.prog, 'In Progress', ps.inProgress, share(ps.inProgress))}
    ${kpi('red', C.red, icon.warn, 'Delayed', ps.delayed, share(ps.delayed))}
  </div>
  <div class="grid g3">
    <div class="card"><h3>${cardIcon(C.blue)} Budget vs Actual Cost</h3><div id="cBudget"></div></div>
    <div class="card"><h3>${cardIcon(C.blue)} Project Progress – S Curve</h3><div id="cScurve"></div></div>
    <div class="card"><h3>▦ Project Status</h3><div id="cDonut"></div></div>
  </div>
  <div class="grid g3b">
    <div class="card"><h3><span style="color:${C.red}">▲</span> Delayed Tasks <span class="tag">● ${delayed.length} Tasks</span></h3><div class="tablewrap"><table class="compact">
      <tr><th>Task</th><th>Project</th><th class="n">Delay (Days)</th><th>Status</th></tr>
      ${delayed.slice(0, 4).map(t => `<tr><td>${esc(t.TaskName)}</td><td>${esc(t.ProjectName)}</td><td class="n">${t.delayDays}</td><td>${pill(t.delayDays >= 10 ? 'Overdue' : 'At Risk')}</td></tr>`).join('') || '<tr><td colspan="4">No delayed tasks</td></tr>'}</table></div></div>
    <div class="card"><h3><span style="color:${C.orange}">🏆︎</span> Contractor Performance</h3>${[...contractors].sort((a, b) => b.score - a.score).slice(0, 5).map(c => `<div class="hb"><div class="nm">${esc(c.ContractorName)}</div><div class="tr"><i style="width:${c.score * 100}%"></i></div><b>${Math.round(c.score * 100)}%</b></div>`).join('')}</div>
    <div class="card"><h3>▤ Project Timeline</h3>${gantt(sel.filter(p => p.status !== 'Completed').slice(0, 4), false)}</div>
  </div>
  <div class="grid g3c">
    <div class="card"><h3>⚇ Resource Utilization</h3><div class="rings">${ring('Labour', res.labour, '#17a2a8')}${ring('Equipment', res.equipment, '#1e88e5')}${ring('Machines', res.machines, '#8a94ab')}</div></div>
    <div class="card"><h3><svg viewBox="0 0 24 24" width="20"><path d="M12 22C6 14 5 11 5 8.5a7 7 0 0 1 14 0C19 11 18 14 12 22z" fill="${C.blue}"/><circle cx="12" cy="9" r="2.6" fill="#fff"/></svg> Site Locations</h3>${siteMap(sel)}</div>
    <div class="card insights"><h3>💡 Key Insights</h3><ul>${ins.map(i => `<li><b class="${i.ok ? 'ok' : 'bad'}">${i.ok ? '✔' : '✖'}</b><span>${esc(i.text)}</span></li>`).join('')}</ul></div>
  </div>`;
  if (state.project === 'all') barChart($('cBudget'), sel.map(p => p.ProjectName), [{ name: 'Planned Cost', color: C.blue, values: sel.map(p => p.plannedCost) }, { name: 'Actual Cost', color: C.orange, values: sel.map(p => p.actualCost) }], cr);
  else barChart($('cBudget'), phases.map(p => p.phase), [{ name: 'Planned Cost', color: C.blue, values: phases.map(p => p.planned) }, { name: 'Actual Cost', color: C.orange, values: phases.map(p => p.actual) }], cr);
  lineChart($('cScurve'), sc);
  donut($('cDonut'), [{ label: 'Completed', value: ps.completed, color: C.green }, { label: 'In Progress', value: ps.inProgress, color: C.orange }, { label: 'Delayed', value: ps.delayed, color: C.red }], ps.total);
};

views.projects = async el => {
  const all = await api('projects');
  const list = all.filter(p => state.project === 'all' || p.ProjectID === state.project);
  el.innerHTML = `<div class="card"><h3>▤ Projects</h3><div class="tablewrap"><table><tr><th>Project</th><th>Location</th><th>Manager</th><th>Start</th><th>End</th><th class="n">Budget</th><th class="n">Actual cost</th><th class="n">CPI</th><th>Progress</th><th class="n">Delayed tasks</th><th>Status</th></tr>
  ${list.map(p => `<tr><td>${esc(p.ProjectName)}</td><td>${esc(p.Location)}</td><td>${esc(p.ProjectManager)}</td><td>${p.StartDate}</td><td>${p.EndDate}</td><td class="n">${inr(p.TotalBudget)}</td><td class="n">${inr(p.actualCost)}</td><td class="n ${p.cpi < 1 ? 'neg' : 'pos'}">${p.cpi.toFixed(2)}</td><td><div class="bar"><i style="width:${p.actualPctComplete * 100}%"></i></div></td><td class="n">${p.delayedTasks}</td><td>${pill(p.status)}</td></tr>`).join('')}</table></div></div>`;
};

views.timeline = async el => {
  const all = await api('projects');
  const list = all.filter(p => state.project === 'all' || p.ProjectID === state.project).sort((a, b) => a.StartDate.localeCompare(b.StartDate));
  el.innerHTML = `<div class="card"><h3>▤ Timeline (Gantt)</h3>${gantt(list)}<p class="note">Light bar = planned duration, solid fill = actual % complete.</p></div>`;
};

views.budget = async el => {
  const [phases, projects] = await Promise.all([api('budget-by-phase?' + q()), api('projects')]);
  const list = projects.filter(p => state.project === 'all' || p.ProjectID === state.project);
  el.innerHTML = `<div class="grid" style="grid-template-columns:1fr 1fr"><div class="card"><h3>${cardIcon(C.blue)} Planned vs Actual by phase</h3><div id="cPhase"></div></div>
    <div class="card"><h3>${cardIcon(C.blue)} Planned vs Actual by project</h3><div id="cProj"></div></div></div>
    <div class="card"><h3>₹ Cost summary by project</h3><div class="tablewrap"><table><tr><th>Project</th><th class="n">Budget</th><th class="n">Planned cost</th><th class="n">Actual cost</th><th class="n">Earned value</th><th class="n">Cost variance</th><th class="n">CPI</th><th class="n">Budget used</th></tr>
    ${list.map(p => `<tr><td>${esc(p.ProjectName)}</td><td class="n">${inr(p.TotalBudget)}</td><td class="n">${inr(p.plannedCost)}</td><td class="n">${inr(p.actualCost)}</td><td class="n">${inr(p.earnedValue)}</td><td class="n ${p.costVariance < 0 ? 'neg' : 'pos'}">${p.costVariance < 0 ? '-' : ''}${inr(p.costVariance)}</td><td class="n ${p.cpi < 1 ? 'neg' : 'pos'}">${p.cpi.toFixed(2)}</td><td class="n">${pct(p.budgetUsedPct)}</td></tr>`).join('')}</table></div>
    <p class="note">Cost variance = earned value − actual cost (negative = over cost for the work done). CPI = earned value / actual cost.</p></div>`;
  barChart($('cPhase'), phases.map(p => p.phase), [{ name: 'Planned', color: C.blue, values: phases.map(p => p.planned) }, { name: 'Actual', color: C.orange, values: phases.map(p => p.actual) }], cr);
  barChart($('cProj'), list.map(p => p.ProjectName), [{ name: 'Planned', color: C.blue, values: list.map(p => p.plannedCost) }, { name: 'Actual', color: C.orange, values: list.map(p => p.actualCost) }], cr);
};

views.site = async el => {
  const [sc, rows] = await Promise.all([api('scurve?' + q()), api('tasks?' + q())]);
  if (rows.error) throw new Error(rows.error);
  el.innerHTML = `<div class="card"><h3>${cardIcon(C.blue)} Project Progress – S Curve</h3><div id="cS"></div></div>
  <div class="card"><h3>▲ Update site progress</h3><p class="note">Change % complete or actual cost, then press <b>Save</b> (or Enter). The result shows in the row and KPIs are recalculated.</p><div class="tablewrap"><table>
  <tr><th>ID</th><th>Task</th><th>Project</th><th>Contractor</th><th>Status</th><th>% complete</th><th>Actual cost (Rs)</th><th></th></tr>
  ${rows.map(t => `<tr><td>${t.TaskID}</td><td>${esc(t.TaskName)}</td><td>${esc(t.ProjectName)}</td><td>${esc(t.ContractorName)}</td><td id="st_${t.TaskID}">${pill(t.Status)}</td>
  <td><input type="number" min="0" max="100" step="1" id="p_${t.TaskID}" value="${Math.round(t.PercentComplete * 100)}"></td>
  <td><input type="number" min="0" step="1000" id="c_${t.TaskID}" value="${t.ActualCost}"></td>
  <td><button class="save" data-id="${t.TaskID}">Save</button><div id="m_${t.TaskID}" class="note" style="font-size:12px;margin:4px 0 0"></div></td></tr>`).join('')}</table></div></div>`;
  lineChart($('cS'), sc, true);
};

// Save one task row. Shows the result inside the row and as a toast.
async function saveRow(id) {
  const msg = $('m_' + id), pEl = $('p_' + id), cEl = $('c_' + id);
  if (!pEl || !cEl) return;
  const showMsg = (text, bad) => { if (msg) { msg.textContent = text; msg.style.color = bad ? '#e04848' : '#2e9e6a'; } };
  const pc = Number(pEl.value), cost = Number(cEl.value);
  if (pEl.value === '' || !isFinite(pc) || pc < 0 || pc > 100) return showMsg('% complete must be between 0 and 100', true);
  if (cEl.value === '' || !isFinite(cost) || cost < 0) return showMsg('Actual cost must be a number, 0 or more', true);
  showMsg('Saving…', false);
  const r = await api('tasks/' + id, { method: 'PUT', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ PercentComplete: pc / 100, ActualCost: cost }) });
  if (r.error) { showMsg('✖ ' + r.error, true); return toast(r.error); }
  toast(`${id} saved → ${r.Status}`);
  const y = window.scrollY; await render(); window.scrollTo(0, y);
  const m2 = $('m_' + id); if (m2) { m2.textContent = '✔ Saved'; m2.style.color = '#2e9e6a'; }
}

// One-time delegated listeners (survive re-renders, no duplicates)
$('view').addEventListener('click', e => { const id = e.target.dataset && e.target.dataset.id; if (e.target.classList.contains('save') && id) saveRow(id); });
$('view').addEventListener('keydown', e => { if (e.key === 'Enter' && e.target.id && /^[pc]_/.test(e.target.id)) saveRow(e.target.id.slice(2)); });

views.resources = async el => {
  const r = await api('resources?' + q());
  el.innerHTML = `<div class="card big"><h3>⚇ Resource Utilization</h3><div class="rings">${ring('Labour', r.labour, '#17a2a8')}${ring('Equipment', r.equipment, '#1e88e5')}${ring('Machines', r.machines, '#8a94ab')}</div>
  <p class="note" style="text-align:center">Average across ${r.projects} active project${r.projects === 1 ? '' : 's'} (completed projects are excluded).</p></div>`;
};

views.contractors = async el => {
  const rows = (await api('contractors?' + q())).sort((a, b) => b.score - a.score);
  el.innerHTML = `<div class="card"><h3>🏆︎ Contractor Performance</h3>${rows.map(c => `<div class="hb"><div class="nm">${esc(c.ContractorName)}</div><div class="tr"><i style="width:${c.score * 100}%"></i></div><b>${Math.round(c.score * 100)}%</b></div>`).join('')}</div>
  <div class="card"><h3>Contractor-wise details</h3><div class="tablewrap"><table><tr><th>Contractor</th><th>Trade</th><th class="n">Tasks</th><th class="n">Delayed</th><th class="n">Delay days</th><th class="n">CPI</th><th class="n">On-time %</th><th class="n">Quality</th><th class="n">Score</th></tr>
  ${rows.map(c => `<tr><td>${esc(c.ContractorName)}</td><td>${c.Trade}</td><td class="n">${c.tasks}</td><td class="n">${c.delayedTasks}</td><td class="n">${c.delayDays}</td><td class="n ${c.cpi < 1 ? 'neg' : 'pos'}">${c.cpi.toFixed(2)}</td><td class="n">${pct(c.onTimePct, 0)}</td><td class="n">${c.QualityRating}</td><td class="n"><b>${Math.round(c.score * 100)}</b></td></tr>`).join('')}</table></div>
  <p class="note">Score = 40% cost efficiency (CPI, max 1) + 30% schedule (1 − delayed %) + 30% quality rating / 5.</p></div>`;
};

views.reports = async el => {
  const delayed = await api('delayed-tasks?' + q());
  el.innerHTML = `<div class="card"><h3>▣ Reports</h3><p class="note" style="font-size:14px;color:#14203a">Export data for the selected project filter, or print the current dashboard.</p>
  <div class="actions"><a href="/api/export/tasks.csv?${q()}"><button class="btn">Download all tasks (CSV)</button></a>
  <a href="/api/export/delayed.csv?${q()}"><button class="btn danger">Download delayed tasks (CSV) · ${delayed.length}</button></a>
  <button class="btn alt" onclick="window.print()">Print / Save as PDF</button></div></div>`;
};

views.settings = async el => {
  el.innerHTML = `<div class="card"><h3>⚙ Settings</h3><p style="font-size:14px">Status date (reporting date): <b>${window.__status}</b></p>
  <p class="note">Data is stored in <code>data/data.json</code>.</p></div>
  <div class="card"><h3>⇪ Import tasks (MS Project / Excel → CSV)</h3>
  <p class="note" style="font-size:13px;color:#14203a;line-height:1.6">In MS Project use <b>File → Export → CSV</b> (or in Excel <b>Save As → CSV</b>). Required columns: <b>Project</b> (ProjectID or ProjectName), <b>Task Name</b>, <b>Start</b>, <b>Finish</b>, <b>Cost</b>. Optional: Contractor (or Resource Names), Phase, Actual Start/Finish, % Complete, Actual Cost. Contractor and project must already exist. Status is recalculated automatically.</p>
  <div class="actions" style="align-items:center"><input type="file" id="csvFile" accept=".csv,text/csv">
  <select id="importMode"><option value="replace">Replace all tasks</option><option value="append">Append to existing tasks</option></select>
  <button class="btn alt" id="doImport">Import CSV</button>
  <a href="/api/export/tasks.csv?project=all"><button class="btn">Download template (current tasks)</button></a></div>
  <pre id="importMsg" class="note" style="white-space:pre-wrap"></pre></div>
  <div class="card"><h3>Reset</h3><div class="actions"><button class="btn danger" id="reset">Reset to sample data</button></div></div>`;
  $('doImport').onclick = async () => {
    const f = $('csvFile').files[0]; if (!f) return toast('Choose a CSV file first');
    const r = await api('import/tasks?mode=' + $('importMode').value, { method: 'POST', headers: { 'Content-Type': 'text/csv' }, body: await f.text() });
    $('importMsg').textContent = r.error ? '✖ ' + r.error + '\n' + (r.details || []).join('\n') : `✔ Imported ${r.imported} tasks (${r.mode}). Total tasks: ${r.totalTasks}`;
    if (!r.error) toast('Import successful');
  };
  $('reset').onclick = async () => { if (!confirm('Discard all edits and restore the sample data?')) return; await api('reset', { method: 'POST' }); toast('Sample data restored'); init(); };
};


// ---------- Add Data (create project / contractor / task) ----------
const fv = id => $(id).value.trim();
function requireFields(pairs) {
  const missing = pairs.filter(([id]) => !fv(id)).map(([, label]) => label);
  return missing.length ? 'Please fill in: ' + missing.join(', ') : null;
}
async function submitNew(path, payload, msgId, okText) {
  const m = $(msgId); m.textContent = 'Saving…'; m.style.color = '';
  const r = await api(path, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(payload) });
  if (r.error) { m.textContent = '✖ ' + r.error; m.style.color = '#e04848'; return; }
  toast(okText(r.created));
  await init();   // refreshes project filter, dropdowns and the current view
}

views.entry = async el => {
  const [projects, contractors] = await Promise.all([api('projects'), api('contractor-list')]);
  const pOpts = projects.map(p => `<option value="${esc(p.ProjectID)}">${esc(p.ProjectName)}</option>`).join('');
  const cOpts = contractors.map(c => `<option value="${esc(c.ContractorID)}">${esc(c.ContractorName)} (${esc(c.Trade)})</option>`).join('');
  el.innerHTML = `
  <div class="card"><h3>＋ Add project</h3><p class="note">After creating a project, you can add tasks to it.</p>
    <div class="formgrid">
      <label>Project name *<input id="f_pn"></label>
      <label>Location<input id="f_pl"></label>
      <label>Project manager<input id="f_pm"></label>
      <label>Total budget (Rs) *<input id="f_pb" type="number" min="1" step="100000"></label>
      <label>Start date *<input id="f_ps" type="date"></label>
      <label>End date *<input id="f_pe" type="date"></label>
    </div>
    <div class="actions"><button class="btn" id="btnP">Add project</button></div><p class="note" id="m_P"></p></div>

  <div class="card"><h3>＋ Add contractor</h3>
    <div class="formgrid">
      <label>Contractor name *<input id="f_cn"></label>
      <label>Trade *<select id="f_ct"><option>Civil</option><option>Electrical</option><option>Plumbing</option><option>Structural</option><option>Finishing</option><option>Other</option></select></label>
      <label>Quality rating (0–5)<input id="f_cr" type="number" min="0" max="5" step="0.1" placeholder="3"></label>
    </div>
    <div class="actions"><button class="btn" id="btnC">Add contractor</button></div><p class="note" id="m_C"></p></div>

  <div class="card"><h3>＋ Add task</h3><p class="note">Once added, the task appears on the Site Progress, Gantt, Budget and Contractor pages.</p>
    <div class="formgrid">
      <label>Project *<select id="f_tp"><option value="">-- select --</option>${pOpts}</select></label>
      <label>Task name *<input id="f_tn"></label>
      <label>Phase<input id="f_tph" placeholder="General"></label>
      <label>Contractor *<select id="f_tc"><option value="">-- select --</option>${cOpts}</select></label>
      <label>Planned start *<input id="f_ts" type="date"></label>
      <label>Planned finish *<input id="f_tf" type="date"></label>
      <label>Planned cost (Rs) *<input id="f_tpc" type="number" min="0" step="1000"></label>
      <label>Actual cost so far (Rs)<input id="f_tac" type="number" min="0" step="1000" placeholder="0"></label>
      <label>% complete (0–100)<input id="f_tpt" type="number" min="0" max="100" step="1" placeholder="0"></label>
    </div>
    <div class="actions"><button class="btn" id="btnT">Add task</button></div><p class="note" id="m_T"></p></div>`;

  $('btnP').onclick = () => {
    const err = requireFields([['f_pn','Project name'],['f_pb','Budget'],['f_ps','Start date'],['f_pe','End date']]);
    if (err) { $('m_P').textContent = '✖ ' + err; $('m_P').style.color = '#e04848'; return; }
    submitNew('projects', { ProjectName: fv('f_pn'), Location: fv('f_pl'), ProjectManager: fv('f_pm'), TotalBudget: fv('f_pb'), StartDate: fv('f_ps'), EndDate: fv('f_pe') },
      'm_P', c => `Project "${c.ProjectName}" added (${c.ProjectID})`);
  };
  $('btnC').onclick = () => {
    const err = requireFields([['f_cn','Contractor name']]);
    if (err) { $('m_C').textContent = '✖ ' + err; $('m_C').style.color = '#e04848'; return; }
    submitNew('contractors', { ContractorName: fv('f_cn'), Trade: $('f_ct').value, QualityRating: fv('f_cr') },
      'm_C', c => `Contractor "${c.ContractorName}" added (${c.ContractorID})`);
  };
  $('btnT').onclick = () => {
    const err = requireFields([['f_tp','Project'],['f_tn','Task name'],['f_tc','Contractor'],['f_ts','Planned start'],['f_tf','Planned finish'],['f_tpc','Planned cost']]);
    if (err) { $('m_T').textContent = '✖ ' + err; $('m_T').style.color = '#e04848'; return; }
    submitNew('tasks', { ProjectID: fv('f_tp'), TaskName: fv('f_tn'), Phase: fv('f_tph'), ContractorID: fv('f_tc'),
      PlannedStart: fv('f_ts'), PlannedFinish: fv('f_tf'), PlannedCost: fv('f_tpc'), ActualCost: fv('f_tac'), PercentComplete: fv('f_tpt') },
      'm_T', t => `Task "${t.TaskName}" added (${t.TaskID})`);
  };
};

// ---------- app shell ----------
async function render() { const el = $('view'); try { await views[state.view](el); } catch (e) { console.error(e); el.innerHTML = '<div class="card">Could not load data. Is the server running?</div>'; } }
$('nav').addEventListener('click', e => {
  const b = e.target.closest('button'); if (!b) return;
  state.view = b.dataset.view;
  document.querySelectorAll('#nav button').forEach(x => x.classList.toggle('active', x === b));
  render();
});
$('projectFilter').addEventListener('change', e => { state.project = e.target.value; render(); });

async function init() {
  const [meta, projects] = await Promise.all([api('meta'), api('projects')]);
  window.__status = meta.statusDate;
  const d = D(meta.statusDate);
  $('statusDate').textContent = `${d.getUTCDate()} ${MON[d.getUTCMonth()]} ${d.getUTCFullYear()}`;
  const s = new Date(Math.min(...projects.map(p => D(p.StartDate)))), e = new Date(Math.max(...projects.map(p => D(p.EndDate))));
  $('range').textContent = `${MON[s.getUTCMonth()]} ${s.getUTCFullYear()} – ${MON[e.getUTCMonth()]} ${e.getUTCFullYear()}`;
  $('projectFilter').innerHTML = '<option value="all">All Projects</option>' + projects.map(p => `<option value="${p.ProjectID}">${esc(p.ProjectName)}</option>`).join('');
  $('projectFilter').value = state.project;
  render();
}
init();
