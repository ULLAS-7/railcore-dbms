/**
 * RailCore 3.0 UI Controller
 * Clean, startup-grade, database-driven interface.
 */

let activeSection = 'search';
let bookingContext = null;
let lastSearchResults = [];
let adminBookingsCache = [];
let sqlHistory = JSON.parse(localStorage.getItem('rc_sql_history') || '[]');
let lastSqlResult = null;
let segmentViewMode = 'reuse'; // 'reuse' | 'conflict'

function setQuickDate(offset) {
    document.getElementById('search-date').value = tomorrowISO(offset);
    runSearch();
}

function tomorrowISO(offset = 1) {
    const d = new Date();
    d.setDate(d.getDate() + offset);
    return d.toISOString().split('T')[0];
}

function showToast(msg, type = 'info') {
    const el = document.getElementById('toast-box');
    const colors = {
        info: 'bg-slate-900 text-white border-slate-700',
        success: 'bg-emerald-700 text-white border-emerald-500',
        error: 'bg-rose-700 text-white border-rose-500'
    };
    const item = document.createElement('div');
    item.className = `px-4 py-3 rounded-xl shadow-lg border text-xs font-medium flex items-center gap-2 transition-all ${colors[type] || colors.info}`;
    item.innerHTML = `<span>${escapeHtml(msg)}</span>`;
    el.appendChild(item);
    setTimeout(() => item.remove(), 4200);
}

function escapeHtml(str) {
    return String(str ?? '').replace(/[&<>"']/g, (m) => ({
        '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;'
    }[m]));
}

function statusBadge(st) {
    const map = {
        CNF: 'bg-emerald-50 text-emerald-700 border-emerald-200',
        CONFIRMED: 'bg-emerald-50 text-emerald-700 border-emerald-200',
        RAC: 'bg-amber-50 text-amber-700 border-amber-200',
        PARTIAL: 'bg-amber-50 text-amber-700 border-amber-200',
        WL: 'bg-rose-50 text-rose-700 border-rose-200',
        WAITLISTED: 'bg-rose-50 text-rose-700 border-rose-200',
        CAN: 'bg-slate-100 text-slate-600 border-slate-300',
        CANCELLED: 'bg-slate-100 text-slate-600 border-slate-300'
    };
    return `<span class="inline-flex items-center px-2 py-0.5 rounded-md text-[11px] font-semibold border ${map[st] || 'bg-slate-100 text-slate-700'}">${escapeHtml(st)}</span>`;
}

// ---------------------------------------------------------------------------
// Navigation
// ---------------------------------------------------------------------------
function navigate(section) {
    activeSection = section;
    document.querySelectorAll('.app-section').forEach(s => s.classList.add('hidden'));
    const target = document.getElementById(`sec-${section}`);
    if (target) target.classList.remove('hidden');

    document.querySelectorAll('.nav-pill').forEach(btn => {
        const active = btn.dataset.section === section;
        btn.classList.toggle('bg-[#0b1f3a]', active);
        btn.classList.toggle('text-white', active);
        btn.classList.toggle('shadow-xs', active);
        btn.classList.toggle('text-slate-600', !active);
        btn.classList.toggle('hover:bg-white', !active);
    });

    if (section === 'search') runSearch();
    if (section === 'bookings') loadMyBookings();
    if (section === 'admin-overview' || section === 'admin-reservations' || section === 'admin-analytics') loadAdminData();
    if (section === 'admin-manage') loadRailwayManagement();
    if (section === 'sql-studio') loadSchemaExplorer();
    if (section === 'concurrency') renderSegmentVisualizer();
}

function swapStations() {
    const f = document.getElementById('search-from');
    const t = document.getElementById('search-to');
    const tmp = f.value;
    f.value = t.value;
    t.value = tmp;
    runSearch();
}

function setQuickRoute(from, to) {
    document.getElementById('search-from').value = from;
    document.getElementById('search-to').value = to;
    runSearch();
}

function switchDiagram(kind) {
    ['er', 'rel', 'arch'].forEach(k => {
        document.getElementById(`diag-view-${k}`).classList.toggle('hidden', k !== kind);
        const btn = document.getElementById(`diag-btn-${k}`);
        if (k === kind) {
            btn.className = 'px-3 py-1.5 rounded-md font-semibold bg-[#0b1f3a] text-white';
        } else {
            btn.className = 'px-3 py-1.5 rounded-md font-semibold text-slate-600 hover:text-slate-900';
        }
    });
}

// ---------------------------------------------------------------------------
// Auth & OAuth Modal
// ---------------------------------------------------------------------------
function renderAuthHeader() {
    const u = RailCoreDB.getUser();
    const box = document.getElementById('auth-header-box');
    if (!u) {
        box.innerHTML = `
            <span class="hidden sm:inline-flex items-center px-2.5 py-1 rounded-full text-[11px] font-medium bg-slate-800 text-slate-300 border border-slate-700">
                Public Read-Only
            </span>
            <button onclick="openAuthModal()" class="bg-teal-600 hover:bg-teal-500 text-white text-xs font-semibold px-3.5 py-2 rounded-lg transition shadow-xs">
                Sign In / OAuth
            </button>
        `;
    } else {
        const roleTag = u.role === 'TEACHER_ADMIN'
            ? `<span class="px-2 py-0.5 rounded text-[10px] font-bold bg-teal-500/20 text-teal-300 border border-teal-400/30">TEACHER / ADMIN</span>`
            : `<span class="px-2 py-0.5 rounded text-[10px] font-bold bg-blue-500/20 text-blue-200 border border-blue-400/30">PASSENGER</span>`;
        box.innerHTML = `
            <div class="flex items-center gap-2.5">
                <div class="text-right hidden sm:block">
                    <div class="text-xs font-semibold text-white">${escapeHtml(u.full_name)}</div>
                    <div class="flex items-center justify-end gap-1">${roleTag}</div>
                </div>
                <button onclick="doLogout()" class="text-xs font-medium text-slate-200 hover:text-white bg-slate-800 hover:bg-rose-700 border border-slate-700 px-2.5 py-1.5 rounded-lg transition">
                    Sign Out
                </button>
            </div>
        `;
    }
    updateSqlWorkspaceBadge();
}

function openAuthModal() {
    document.getElementById('auth-modal').classList.remove('hidden');
}

function closeAuthModal() {
    document.getElementById('auth-modal').classList.add('hidden');
}

function switchAuthTab(tab) {
    document.getElementById('auth-form-login').classList.toggle('hidden', tab !== 'login');
    document.getElementById('auth-form-register').classList.toggle('hidden', tab !== 'register');
    document.getElementById('auth-tab-login').className = tab === 'login' ? 'flex-1 py-2 text-xs font-bold border-b-2 border-slate-900 text-slate-900' : 'flex-1 py-2 text-xs font-medium text-slate-500';
    document.getElementById('auth-tab-register').className = tab === 'register' ? 'flex-1 py-2 text-xs font-bold border-b-2 border-slate-900 text-slate-900' : 'flex-1 py-2 text-xs font-medium text-slate-500';
}

async function handleLogin(e) {
    e.preventDefault();
    try {
        const u = await RailCoreDB.login(
            document.getElementById('login-email').value,
            document.getElementById('login-password').value
        );
        closeAuthModal();
        renderAuthHeader();
        showToast(`Signed in as ${u.full_name} (${u.role})`, 'success');
        if (activeSection === 'bookings') loadMyBookings();
    } catch (err) {
        showToast(err.message, 'error');
    }
}

async function quickLogin(email, password) {
    document.getElementById('login-email').value = email;
    document.getElementById('login-password').value = password;
    try {
        const u = await RailCoreDB.login(email, password);
        closeAuthModal();
        renderAuthHeader();
        showToast(`Signed in as ${u.full_name} (${u.role})`, 'success');
        if (activeSection === 'bookings') loadMyBookings();
    } catch (err) {
        showToast(err.message, 'error');
    }
}

async function handleOAuthDemo() {
    try {
        const u = await RailCoreDB.oauthDemo('suresh@railcore.in', 'Suresh Reddy');
        closeAuthModal();
        renderAuthHeader();
        showToast(`Google OAuth Demo: Signed in as ${u.full_name}`, 'success');
    } catch (err) {
        showToast(err.message, 'error');
    }
}

async function handleRegister(e) {
    e.preventDefault();
    try {
        const u = await RailCoreDB.register({
            full_name: document.getElementById('reg-name').value,
            email: document.getElementById('reg-email').value,
            password: document.getElementById('reg-password').value,
            phone: document.getElementById('reg-phone').value,
            dob: document.getElementById('reg-dob').value,
            gender: document.getElementById('reg-gender').value
        });
        closeAuthModal();
        renderAuthHeader();
        showToast(`Account created for ${u.full_name}`, 'success');
    } catch (err) {
        showToast(err.message, 'error');
    }
}

function doLogout() {
    RailCoreDB.logout();
    renderAuthHeader();
    showToast('Signed out to Public Read-Only mode.', 'info');
    if (activeSection === 'bookings') loadMyBookings();
}

// ---------------------------------------------------------------------------
// Passenger Portal: Search & Booking
// ---------------------------------------------------------------------------
async function populateStationSelects() {
    const stations = await RailCoreDB.getStations();
    const opts = stations.map(s => `<option value="${escapeHtml(s.station_code)}">${escapeHtml(s.station_name)} (${escapeHtml(s.station_code)})</option>`).join('');
    const fromEl = document.getElementById('search-from');
    const toEl = document.getElementById('search-to');
    const prevFrom = fromEl.value || 'MYS';
    const prevTo = toEl.value || 'MAS';
    fromEl.innerHTML = opts;
    toEl.innerHTML = opts;
    fromEl.value = stations.some(s => s.station_code === prevFrom) ? prevFrom : stations[0]?.station_code;
    toEl.value = stations.some(s => s.station_code === prevTo) ? prevTo : stations[stations.length - 1]?.station_code;
}

async function runSearch() {
    const from = document.getElementById('search-from').value;
    const to = document.getElementById('search-to').value;
    const date = document.getElementById('search-date').value;
    const cls = document.getElementById('search-class').value;
    const container = document.getElementById('search-results');

    container.innerHTML = `<div class="p-8 text-center text-xs text-slate-500">Querying relational schedule & route-leg availability...</div>`;
    try {
        const trains = await RailCoreDB.searchTrains(from, to, date, cls);
        lastSearchResults = trains;
        if (!trains.length) {
            container.innerHTML = `
                <div class="bg-white border border-slate-200 rounded-xl p-8 text-center">
                    <p class="text-sm font-semibold text-slate-800">No operating trains found for ${escapeHtml(from)} → ${escapeHtml(to)} on ${escapeHtml(date)}</p>
                    <p class="text-xs text-slate-500 mt-1">Try MYS → MAS, MAS → MYS, or SBC → NDLS using the Today / Tomorrow / +2d chips above.</p>
                </div>`;
            return;
        }
        container.innerHTML = trains.map((t, tIdx) => `
            <div class="bg-white border border-slate-200 rounded-xl p-5 shadow-xs hover:border-blue-300 transition">
                <div class="flex flex-col md:flex-row md:items-center justify-between gap-4 pb-4 border-b border-slate-100">
                    <div>
                        <div class="flex items-center gap-2.5">
                            <span class="font-mono text-sm font-bold text-slate-900 bg-slate-100 px-2 py-0.5 rounded">${t.train_number}</span>
                            <h3 class="text-base font-bold text-slate-900">${escapeHtml(t.train_name)}</h3>
                            <span class="text-[11px] font-medium text-teal-700 bg-teal-50 border border-teal-200 px-2 py-0.5 rounded">${escapeHtml(t.train_type.replace('_', ' '))}</span>
                        </div>
                        <p class="text-xs text-slate-500 mt-1">Run #${t.run_id} • ${escapeHtml(t.journey_date)} • ${t.distance_km} km • Stops ${t.from_seq} → ${t.to_seq}</p>
                    </div>
                    <div class="flex items-center gap-5 text-sm">
                        <div>
                            <div class="font-mono font-bold text-slate-900">${escapeHtml(t.departure_time || '--:--')}</div>
                            <div class="text-[11px] text-slate-500">${escapeHtml(t.from_station)}</div>
                        </div>
                        <div class="text-xs text-slate-400 font-mono">──── ${t.day_span > 0 ? `+${t.day_span}d` : 'Same Day'} ────</div>
                        <div class="text-right">
                            <div class="font-mono font-bold text-slate-900">${escapeHtml(t.arrival_time || '--:--')}</div>
                            <div class="text-[11px] text-slate-500">${escapeHtml(t.to_station)}</div>
                        </div>
                    </div>
                </div>
                <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-3 mt-4">
                    ${t.classes.map(c => `
                        <div class="border border-slate-200 rounded-lg p-3 bg-slate-50/70 hover:bg-white hover:border-blue-500 transition flex flex-col justify-between">
                            <div class="flex items-center justify-between mb-2">
                                <span class="text-xs font-bold text-slate-900">Class ${escapeHtml(c.class_code)}</span>
                                ${c.surge_pct > 0 ? `<span class="text-[10px] font-semibold bg-amber-50 text-amber-700 border border-amber-200 px-1.5 py-0.5 rounded">+${c.surge_pct}% Surge</span>` : ''}
                            </div>
                            <div class="flex items-baseline justify-between mb-2">
                                <span class="text-base font-bold font-mono text-slate-900">₹${c.fare_inr}</span>
                                <span class="text-xs font-semibold ${c.available_cnf > 0 ? 'text-emerald-700' : 'text-amber-700'}">
                                    ${c.available_cnf > 0 ? `AVL ${c.available_cnf}` : (c.rac_used < c.rac_limit ? `RAC ${c.rac_used + 1}` : `WL ${c.wl_used + 1}`)}
                                </span>
                            </div>
                            <button onclick="openBookingByIndex(${tIdx}, '${escapeHtml(c.class_code)}', ${c.fare_inr})"
                                class="w-full bg-slate-900 hover:bg-blue-700 text-white text-xs font-semibold py-1.5 rounded-md transition">
                                Book Ticket
                            </button>
                        </div>
                    `).join('')}
                </div>
            </div>
        `).join('');
    } catch (err) {
        container.innerHTML = `<div class="bg-rose-50 border border-rose-200 text-rose-800 rounded-xl p-4 text-xs font-medium">${escapeHtml(err.message)}</div>`;
    }
}

function openBookingByIndex(tIdx, classCode, fareInr) {
    const t = lastSearchResults[tIdx];
    if (!t) return;
    openBookingDrawer({ ...t, selected_class: classCode, fare_inr: fareInr });
}

function openBookingDrawer(ctx) {
    if (!RailCoreDB.getUser()) {
        openAuthModal();
        showToast('Please sign in (or click Quick Demo Passenger) to book a ticket.', 'info');
        return;
    }
    bookingContext = ctx;
    document.getElementById('book-summary').innerHTML = `
        <div class="font-bold text-slate-900">${ctx.train_number} — ${escapeHtml(ctx.train_name)}</div>
        <div class="text-xs text-slate-600 mt-0.5">${escapeHtml(ctx.from_station)} → ${escapeHtml(ctx.to_station)} • ${escapeHtml(ctx.journey_date)} • Class <strong>${escapeHtml(ctx.selected_class)}</strong> • Est. ₹${ctx.fare_inr}/pax</div>
    `;
    document.getElementById('booking-passengers-list').innerHTML = '';
    addPassengerRow();
    document.getElementById('booking-modal').classList.remove('hidden');
}

function closeBookingModal() {
    document.getElementById('booking-modal').classList.add('hidden');
}

function addPassengerRow() {
    const list = document.getElementById('booking-passengers-list');
    if (list.children.length >= 4) return showToast('Maximum 4 passengers per demo booking.', 'info');
    const idx = list.children.length + 1;
    const div = document.createElement('div');
    div.className = 'grid grid-cols-12 gap-2 items-center bg-slate-50 p-2.5 rounded-lg border border-slate-200 passenger-row';
    div.innerHTML = `
        <input type="text" placeholder="Passenger ${idx} Name" class="col-span-5 bg-white border border-slate-300 rounded px-2.5 py-1.5 text-xs pax-name" required>
        <input type="number" placeholder="Age" min="1" max="125" value="32" class="col-span-2 bg-white border border-slate-300 rounded px-2 py-1.5 text-xs pax-age" required>
        <select class="col-span-2 bg-white border border-slate-300 rounded px-2 py-1.5 text-xs pax-gender">
            <option value="Male">Male</option>
            <option value="Female">Female</option>
            <option value="Other">Other</option>
        </select>
        <select class="col-span-2 bg-white border border-slate-300 rounded px-2 py-1.5 text-xs pax-pref">
            <option value="None">Any</option>
            <option value="LB">LB</option>
            <option value="WS">WS</option>
            <option value="UB">UB</option>
        </select>
        <button type="button" onclick="this.parentElement.remove()" class="col-span-1 text-slate-400 hover:text-rose-600 text-xs font-bold">✕</button>
    `;
    list.appendChild(div);
}

async function submitBooking(e) {
    e.preventDefault();
    if (!bookingContext) return;
    const rows = Array.from(document.querySelectorAll('#booking-passengers-list .passenger-row'));
    const passengers = rows.map(r => ({
        name: r.querySelector('.pax-name').value.trim(),
        age: parseInt(r.querySelector('.pax-age').value, 10),
        gender: r.querySelector('.pax-gender').value,
        berth_preference: r.querySelector('.pax-pref').value
    })).filter(p => p.name);

    if (!passengers.length) return showToast('Enter at least one passenger name.', 'error');

    const btn = document.getElementById('btn-confirm-booking');
    btn.disabled = true;
    btn.textContent = 'Executing Transaction...';
    const idemKey = `idem-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;

    try {
        const res = await RailCoreDB.createBooking({
            run_id: bookingContext.run_id,
            from_station: bookingContext.from_station,
            to_station: bookingContext.to_station,
            class_code: bookingContext.selected_class,
            quota_type: document.getElementById('book-quota').value,
            payment_method: document.getElementById('book-payment').value,
            idempotency_key: idemKey,
            passengers
        });
        closeBookingModal();
        showToast(`Ticket Booked! PNR: ${res.pnr_number} (${res.overall_status})`, 'success');
        navigate('pnr');
        document.getElementById('pnr-search-input').value = res.pnr_number;
        await runPnrLookup();
    } catch (err) {
        showToast(err.message, 'error');
    } finally {
        btn.disabled = false;
        btn.textContent = 'Confirm Simulated Payment & Book';
    }
}

// ---------------------------------------------------------------------------
// My Bookings & PNR Status & Cancellation
// ---------------------------------------------------------------------------
async function loadMyBookings() {
    const box = document.getElementById('my-bookings-list');
    const u = RailCoreDB.getUser();
    if (!u) {
        box.innerHTML = `
            <div class="bg-white border border-slate-200 rounded-xl p-8 text-center">
                <p class="text-sm font-semibold text-slate-800">Sign in to view your persisted bookings</p>
                <button onclick="openAuthModal()" class="mt-3 bg-slate-900 text-white text-xs font-semibold px-4 py-2 rounded-lg">Sign In</button>
            </div>`;
        return;
    }
    const rows = await RailCoreDB.getMyBookings();
    if (!rows.length) {
        box.innerHTML = `<div class="bg-white border border-slate-200 rounded-xl p-8 text-center text-xs text-slate-500">No bookings found for ${escapeHtml(u.email)}.</div>`;
        return;
    }
    const grouped = {};
    for (const r of rows) {
        (grouped[r.pnr_number] = grouped[r.pnr_number] || []).push(r);
    }
    box.innerHTML = Object.entries(grouped).map(([pnr, paxes]) => {
        const h = paxes[0];
        const canCancel = h.overall_status !== 'CANCELLED';
        return `
        <div class="bg-white border border-slate-200 rounded-xl p-5 shadow-xs">
            <div class="flex flex-wrap items-center justify-between gap-3 pb-3 border-b border-slate-100">
                <div>
                    <div class="flex items-center gap-2">
                        <span class="font-mono text-sm font-bold text-slate-900">PNR ${escapeHtml(pnr)}</span>
                        ${statusBadge(h.overall_status)}
                        <span class="text-xs text-slate-500">${escapeHtml(h.journey_date)}</span>
                    </div>
                    <div class="text-xs font-semibold text-slate-700 mt-1">${h.train_number} ${escapeHtml(h.train_name)} • ${escapeHtml(h.boarding_station)} → ${escapeHtml(h.destination_station)} (${escapeHtml(h.class_code)})</div>
                </div>
                <div class="flex items-center gap-2">
                    <span class="font-mono text-sm font-bold text-slate-900">₹${h.total_fare_inr}</span>
                    <button onclick="downloadTicket('${escapeHtml(pnr)}')" class="text-xs border border-slate-200 hover:bg-slate-50 px-3 py-1.5 rounded-lg font-medium">Download Ticket</button>
                    ${canCancel ? `<button onclick="confirmCancelPNR('${escapeHtml(pnr)}')" class="text-xs bg-rose-600 hover:bg-rose-700 text-white px-3 py-1.5 rounded-lg font-semibold">Cancel Ticket</button>` : ''}
                </div>
            </div>
            <div class="mt-3 overflow-x-auto">
                <table class="w-full text-left text-xs">
                    <thead class="text-slate-500 border-b border-slate-100">
                        <tr><th class="py-1.5">Passenger</th><th>Age/Sex</th><th>Booking</th><th>Current</th><th>Coach / Berth</th></tr>
                    </thead>
                    <tbody class="divide-y divide-slate-100">
                        ${paxes.map(p => `
                        <tr>
                            <td class="py-2 font-medium text-slate-900">${escapeHtml(p.passenger_name)}</td>
                            <td class="text-slate-600">${p.age || '-'} / ${escapeHtml(p.gender)}</td>
                            <td>${statusBadge(p.booking_status)}</td>
                            <td>${statusBadge(p.current_status)} ${p.rac_or_wl_number ? `#${p.rac_or_wl_number}` : ''}</td>
                            <td class="font-mono font-semibold text-slate-800">${p.coach_designator ? `${escapeHtml(p.coach_designator)} / ${p.berth_number} (${escapeHtml(p.berth_type)})` : 'Unallocated'}</td>
                        </tr>`).join('')}
                    </tbody>
                </table>
            </div>
        </div>`;
    }).join('');
}

async function runPnrLookup() {
    const pnr = document.getElementById('pnr-search-input').value.trim();
    const out = document.getElementById('pnr-result-box');
    if (!pnr) return;
    try {
        const res = await RailCoreDB.lookupPNR(pnr);
        const rows = res.records;
        const h = rows[0];
        out.innerHTML = `
            <div class="bg-white border border-slate-200 rounded-xl p-6 shadow-xs">
                <div class="flex flex-wrap items-center justify-between gap-3 pb-4 border-b border-slate-100">
                    <div>
                        <div class="flex items-center gap-2">
                            <span class="font-mono text-lg font-bold text-slate-900">PNR: ${escapeHtml(h.pnr_number)}</span>
                            ${statusBadge(h.overall_status)}
                            ${!res.authorized ? `<span class="text-[11px] bg-slate-100 text-slate-600 px-2 py-0.5 rounded">Public Redacted View</span>` : ''}
                        </div>
                        <p class="text-xs text-slate-600 mt-1">${h.train_number} ${escapeHtml(h.train_name)} • ${escapeHtml(h.boarding_station_name)} (${escapeHtml(h.boarding_departure || '--')}) → ${escapeHtml(h.destination_station_name)} (${escapeHtml(h.destination_arrival || '--')})</p>
                    </div>
                    <div class="text-right text-xs">
                        <div class="text-slate-500">Journey Date: <strong class="text-slate-900">${escapeHtml(h.journey_date)}</strong></div>
                        <div class="text-slate-500">Payment: <strong class="text-slate-900">${escapeHtml(h.payment_status || 'SUCCESS')}</strong> ${h.refund_inr > 0 ? `(Refunded ₹${h.refund_inr})` : ''}</div>
                    </div>
                </div>
                <table class="w-full text-left text-xs mt-4">
                    <thead class="text-slate-500 border-b border-slate-200">
                        <tr><th class="py-2">Passenger</th><th>Booking</th><th>Current Status</th><th>Coach & Berth</th></tr>
                    </thead>
                    <tbody class="divide-y divide-slate-100">
                        ${rows.map(r => `
                        <tr>
                            <td class="py-2.5 font-semibold text-slate-900">${escapeHtml(r.passenger_name)}</td>
                            <td>${statusBadge(r.booking_status)}</td>
                            <td>${statusBadge(r.current_status)} ${r.rac_or_wl_number ? `#${r.rac_or_wl_number}` : ''}</td>
                            <td class="font-mono font-semibold">${r.coach_designator ? `${escapeHtml(r.coach_designator)} / Seat ${r.berth_number} (${escapeHtml(r.berth_type)})` : '—'}</td>
                        </tr>`).join('')}
                    </tbody>
                </table>
            </div>`;
    } catch (err) {
        out.innerHTML = `<div class="bg-rose-50 border border-rose-200 text-rose-800 rounded-xl p-4 text-xs">${escapeHtml(err.message)}</div>`;
    }
}

async function confirmCancelPNR(pnr) {
    if (!confirm(`Cancel PNR ${pnr}? This will release allocated route legs, credit a 90% simulated refund, and trigger automatic RAC/WL promotion.`)) return;
    try {
        const res = await RailCoreDB.cancelBooking(pnr);
        showToast(`PNR ${pnr} cancelled. ${res.audit_events.length} audit event(s) recorded.`, 'success');
        await loadMyBookings();
    } catch (err) {
        showToast(err.message, 'error');
    }
}

async function downloadTicket(pnr) {
    try {
        const res = await RailCoreDB.lookupPNR(pnr);
        const h = res.records[0];
        const w = window.open('', '_blank', 'width=720,height=540');
        w.document.write(`
            <html><head><title>RailCore E-Ticket ${pnr}</title>
            <style>body{font-family:system-ui,sans-serif;padding:28px;color:#0f172a}table{width:100%;border-collapse:collapse;margin-top:16px}th,td{border:1px solid #cbd5e1;padding:8px;font-size:13px;text-align:left}th{background:#f8fafc}.note{margin-top:18px;font-size:11px;color:#64748b}</style>
            </head><body>
            <h2>RailCore — Academic Demonstration E-Ticket</h2>
            <p><strong>PNR:</strong> ${h.pnr_number} | <strong>Status:</strong> ${h.overall_status} | <strong>Date:</strong> ${h.journey_date}</p>
            <p><strong>Train:</strong> ${h.train_number} ${h.train_name} (${h.class_code})</p>
            <p><strong>Route:</strong> ${h.boarding_station_name} (${h.boarding_departure || '--'}) → ${h.destination_station_name} (${h.destination_arrival || '--'})</p>
            <table><thead><tr><th>Passenger</th><th>Booking</th><th>Current</th><th>Coach/Berth</th><th>Fare</th></tr></thead><tbody>
            ${res.records.map(r => `<tr><td>${r.passenger_name}</td><td>${r.booking_status}</td><td>${r.current_status}</td><td>${r.coach_designator ? `${r.coach_designator}/${r.berth_number} (${r.berth_type})` : 'Unallocated'}</td><td>₹${r.passenger_fare_inr}</td></tr>`).join('')}
            </tbody></table>
            <p class="note">Academic prototype generated by RailCore DBMS. Not an official IRCTC ticket.</p>
            <script>window.print();<\/script></body></html>
        `);
        w.document.close();
    } catch (err) {
        showToast(err.message, 'error');
    }
}

// ---------------------------------------------------------------------------
// Admin Workspace
// ---------------------------------------------------------------------------
async function loadAdminData() {
    try {
        const data = await RailCoreDB.getAdminOverview();
        const m = data.metrics;
        const utilPct = m.total_berths ? Math.min(100, Math.round((m.booked_legs / (m.total_berths * 2)) * 100)) : 0;
        document.getElementById('admin-kpi-grid').innerHTML = `
            <div class="bg-white border border-slate-200 rounded-xl p-4"><div class="text-[11px] font-semibold text-slate-500 uppercase">Active Trains</div><div class="text-2xl font-bold font-mono text-slate-900 mt-1">${m.active_trains}</div></div>
            <div class="bg-white border border-slate-200 rounded-xl p-4"><div class="text-[11px] font-semibold text-slate-500 uppercase">Upcoming Runs</div><div class="text-2xl font-bold font-mono text-slate-900 mt-1">${m.upcoming_runs}</div></div>
            <div class="bg-white border border-slate-200 rounded-xl p-4"><div class="text-[11px] font-semibold text-slate-500 uppercase">Confirmed Pax</div><div class="text-2xl font-bold font-mono text-emerald-700 mt-1">${m.confirmed_passengers}</div></div>
            <div class="bg-white border border-slate-200 rounded-xl p-4"><div class="text-[11px] font-semibold text-slate-500 uppercase">RAC / Waitlist</div><div class="text-2xl font-bold font-mono text-amber-700 mt-1">${m.rac_wl_passengers}</div></div>
            <div class="bg-white border border-slate-200 rounded-xl p-4"><div class="text-[11px] font-semibold text-slate-500 uppercase">Leg Utilization</div><div class="text-2xl font-bold font-mono text-blue-700 mt-1">${utilPct}%</div></div>
            <div class="bg-white border border-slate-200 rounded-xl p-4"><div class="text-[11px] font-semibold text-slate-500 uppercase">Net Revenue (Sim)</div><div class="text-2xl font-bold font-mono text-slate-900 mt-1">₹${m.net_revenue_inr}</div></div>
        `;

        // Reservations & Audit
        adminBookingsCache = data.bookings;
        filterAdminReservations();

        document.getElementById('admin-audit-tbody').innerHTML = data.audit_logs.length
            ? data.audit_logs.map(a => `
                <tr>
                    <td class="p-2 font-mono text-slate-500">#${a.audit_id}</td>
                    <td class="p-2 text-slate-600">${escapeHtml(a.event_timestamp)}</td>
                    <td class="p-2 font-mono font-semibold">${escapeHtml(a.cancelled_pnr)}</td>
                    <td class="p-2 font-mono font-semibold text-blue-700">${escapeHtml(a.promoted_pnr || '—')}</td>
                    <td class="p-2">${statusBadge(a.previous_status)} → ${statusBadge(a.new_status)}</td>
                    <td class="p-2 font-mono">₹${(a.refund_paise / 100).toFixed(2)}</td>
                    <td class="p-2 text-slate-600">${escapeHtml(a.notes || '')}</td>
                </tr>`).join('')
            : `<tr><td colspan="7" class="p-4 text-center text-slate-400">No promotion or cancellation audit logs recorded yet. Cancel a CNF ticket to trigger live promotion.</td></tr>`;

        // Analytics
        document.getElementById('admin-analytics-tbody').innerHTML = data.analytics.map(r => `
            <tr>
                <td class="p-2.5 font-semibold text-slate-900">${r.train_number} — ${escapeHtml(r.train_name)}</td>
                <td class="p-2.5 font-mono">${escapeHtml(r.journey_date)}</td>
                <td class="p-2.5">${escapeHtml(r.run_status)}</td>
                <td class="p-2.5 font-mono">${r.cnf_count} / ${r.rac_count} / ${r.wl_count} / ${r.can_count}</td>
                <td class="p-2.5 font-mono">₹${r.gross_revenue_inr}</td>
                <td class="p-2.5 font-mono text-rose-700">₹${r.total_refunds_inr}</td>
                <td class="p-2.5 font-mono font-bold text-right text-emerald-700">₹${r.net_revenue_inr}</td>
            </tr>`).join('');
    } catch (err) {
        showToast(err.message, 'error');
    }
}

function filterAdminReservations() {
    const q = (document.getElementById('res-filter-q')?.value || '').trim().toLowerCase();
    const st = document.getElementById('res-filter-status')?.value || 'ALL';
    const filtered = adminBookingsCache.filter(b => {
        const matchQ = !q || b.pnr_number.toLowerCase().includes(q) || b.passenger_name.toLowerCase().includes(q);
        const matchSt = st === 'ALL' || b.current_status === st;
        return matchQ && matchSt;
    });
    document.getElementById('admin-reservations-tbody').innerHTML = filtered.length ? filtered.map(b => `
        <tr class="hover:bg-slate-50">
            <td class="p-2.5 font-mono font-bold text-slate-900">${escapeHtml(b.pnr_number)}</td>
            <td class="p-2.5">${b.train_number} (${escapeHtml(b.class_code)})</td>
            <td class="p-2.5">${escapeHtml(b.boarding_station)} → ${escapeHtml(b.destination_station)}</td>
            <td class="p-2.5 font-medium">${escapeHtml(b.passenger_name)}</td>
            <td class="p-2.5">${statusBadge(b.current_status)} ${b.rac_or_wl_number ? `#${b.rac_or_wl_number}` : ''}</td>
            <td class="p-2.5 font-mono">${b.coach_designator ? `${escapeHtml(b.coach_designator)}/${b.berth_number}` : '—'}</td>
            <td class="p-2.5 font-mono text-right">₹${b.passenger_fare_inr}</td>
            <td class="p-2.5 text-right">
                ${b.current_status !== 'CAN' ? `<button onclick="adminCancelPNR('${escapeHtml(b.pnr_number)}')" class="text-xs text-rose-600 hover:underline font-semibold">Cancel</button>` : '<span class="text-slate-400">—</span>'}
            </td>
        </tr>`).join('') : `<tr><td colspan="8" class="p-4 text-center text-slate-400">No reservations match the current filter.</td></tr>`;
}

async function adminCancelPNR(pnr) {
    if (!confirm(`Cancel PNR ${pnr} and trigger automatic RAC/WL promotion?`)) return;
    try {
        const res = await RailCoreDB.cancelBooking(pnr);
        showToast(`PNR ${pnr} cancelled (${res.audit_events.length} audit events).`, 'success');
        await loadAdminData();
    } catch (err) {
        showToast(err.message, 'error');
    }
}

async function loadRailwayManagement() {
    const stations = await RailCoreDB.getStations();
    document.getElementById('mgmt-stations-tbody').innerHTML = stations.map(s => `
        <tr>
            <td class="p-2.5 font-mono font-bold text-slate-900">${escapeHtml(s.station_code)}</td>
            <td class="p-2.5">${escapeHtml(s.station_name)}</td>
            <td class="p-2.5 text-slate-600">${escapeHtml(s.city)}, ${escapeHtml(s.state)}</td>
            <td class="p-2.5 font-mono">${s.num_platforms}</td>
            <td class="p-2.5 text-right">
                <button onclick="removeStation('${escapeHtml(s.station_code)}')" class="text-xs text-rose-600 hover:underline font-medium">Delete</button>
            </td>
        </tr>`).join('');

    const trains = await RailCoreDB.getTrains();
    document.getElementById('mgmt-trains-tbody').innerHTML = trains.map(t => `
        <tr>
            <td class="p-2.5 font-mono font-bold text-slate-900">${t.train_number}</td>
            <td class="p-2.5 font-medium">${escapeHtml(t.train_name)}</td>
            <td class="p-2.5 text-slate-600">${escapeHtml(t.train_type)}</td>
            <td class="p-2.5 text-right"><button onclick="removeTrain(${t.train_number})" class="text-xs text-rose-600 hover:underline font-medium">Delete</button></td>
        </tr>`).join('');

    const runTrainSel = document.getElementById('run-train-select');
    if (runTrainSel) {
        runTrainSel.innerHTML = trains.map(t => `<option value="${t.train_number}">${t.train_number} — ${escapeHtml(t.train_name)}</option>`).join('');
    }
    const runDateEl = document.getElementById('run-date-input');
    if (runDateEl && !runDateEl.value) runDateEl.value = tomorrowISO(3);

    const runs = await RailCoreDB.getTrainRuns();
    document.getElementById('mgmt-runs-tbody').innerHTML = runs.map(r => `
        <tr>
            <td class="p-2.5 font-mono">#${r.run_id}</td>
            <td class="p-2.5 font-semibold">${r.train_number} ${escapeHtml(r.train_name)}</td>
            <td class="p-2.5 font-mono">${escapeHtml(r.journey_date)}</td>
            <td class="p-2.5">${statusBadge(r.run_status === 'SCHEDULED' ? 'CNF' : 'RAC')} <span class="text-xs font-mono">${escapeHtml(r.run_status)}</span></td>
            <td class="p-2.5 text-right">
                ${r.run_status === 'SCHEDULED' ? `<button onclick="runChartPrep(${r.run_id})" class="text-xs bg-slate-900 text-white px-2.5 py-1 rounded font-medium">Prepare Chart</button>` : '<span class="text-xs text-slate-400">Finalized</span>'}
            </td>
        </tr>`).join('');

    const fares = await RailCoreDB.getFareRules();
    document.getElementById('mgmt-fares-tbody').innerHTML = fares.map(f => `
        <tr>
            <td class="p-2 font-medium">${escapeHtml(f.train_type)}</td>
            <td class="p-2 font-mono font-bold">${escapeHtml(f.class_code)}</td>
            <td class="p-2"><input id="fr-rate-${f.rule_id}" type="number" min="1" value="${f.base_rate_paise_per_km}" class="w-20 border border-slate-300 rounded px-2 py-1 font-mono text-xs"></td>
            <td class="p-2"><input id="fr-tq-${f.rule_id}" type="number" min="0" max="100" value="${f.tatkal_surcharge_pct}" class="w-16 border border-slate-300 rounded px-2 py-1 font-mono text-xs"></td>
            <td class="p-2 text-right"><button onclick="saveFareRule(${f.rule_id})" class="text-xs bg-blue-700 hover:bg-blue-800 text-white px-2.5 py-1 rounded font-semibold">Save</button></td>
        </tr>`).join('');
}

async function handleAddTrain(e) {
    e.preventDefault();
    try {
        await RailCoreDB.addTrain({
            train_number: parseInt(document.getElementById('tr-num').value, 10),
            train_name: document.getElementById('tr-name').value.trim(),
            train_type: document.getElementById('tr-type').value,
            running_days_bitmask: '1111111',
            is_dynamic_fare_enabled: 1,
            base_speed_kmph: 85.0
        });
        showToast('Train added to trains master.', 'success');
        e.target.reset();
        await loadRailwayManagement();
    } catch (err) {
        showToast(err.message, 'error');
    }
}

async function removeTrain(trainNumber) {
    try {
        await RailCoreDB.deleteTrain(trainNumber);
        showToast(`Deleted train ${trainNumber}`, 'success');
        await loadRailwayManagement();
    } catch (err) {
        showToast(err.message, 'error');
    }
}

async function handleAddTrainRun(e) {
    e.preventDefault();
    try {
        const tn = parseInt(document.getElementById('run-train-select').value, 10);
        const dt = document.getElementById('run-date-input').value;
        await RailCoreDB.addTrainRun(tn, dt);
        showToast(`Scheduled run for Train ${tn} on ${dt}`, 'success');
        await loadRailwayManagement();
    } catch (err) {
        showToast(err.message, 'error');
    }
}

async function saveFareRule(ruleId) {
    try {
        const rate = parseInt(document.getElementById(`fr-rate-${ruleId}`).value, 10);
        const tq = parseInt(document.getElementById(`fr-tq-${ruleId}`).value, 10);
        await RailCoreDB.updateFareRule(ruleId, rate, tq);
        showToast(`Fare rule #${ruleId} updated — Search & Booking will use the new rate.`, 'success');
    } catch (err) {
        showToast(err.message, 'error');
    }
}

async function handleAddStation(e) {
    e.preventDefault();
    try {
        await RailCoreDB.addStation({
            station_code: document.getElementById('st-code').value,
            station_name: document.getElementById('st-name').value,
            railway_zone: document.getElementById('st-zone').value,
            city: document.getElementById('st-city').value,
            state: document.getElementById('st-state').value,
            num_platforms: parseInt(document.getElementById('st-platforms').value, 10)
        });
        showToast('Station added to relational database.', 'success');
        e.target.reset();
        await loadRailwayManagement();
        await populateStationSelects();
    } catch (err) {
        showToast(err.message, 'error');
    }
}

async function removeStation(code) {
    try {
        await RailCoreDB.deleteStation(code);
        showToast(`Deleted station ${code}`, 'success');
        await loadRailwayManagement();
        await populateStationSelects();
    } catch (err) {
        showToast(err.message, 'error');
    }
}

async function runChartPrep(runId) {
    try {
        const res = await RailCoreDB.prepareChart(runId);
        showToast(`Chart prepared for Run #${runId}. WL auto-refunded: ${res.wl_auto_refunded}`, 'success');
        await loadRailwayManagement();
    } catch (err) {
        showToast(err.message, 'error');
    }
}

// ---------------------------------------------------------------------------
// SQL Studio (3-Panel Real SQL Workbench)
// ---------------------------------------------------------------------------
function updateSqlWorkspaceBadge() {
    const ws = document.getElementById('sql-workspace-select')?.value || 'PUBLIC_READONLY';
    const badge = document.getElementById('sql-role-indicator');
    if (!badge) return;
    const u = RailCoreDB.getUser();
    if (ws === 'PUBLIC_READONLY') {
        badge.className = 'text-[11px] font-semibold px-2.5 py-1 rounded bg-slate-100 text-slate-700 border border-slate-200';
        badge.textContent = 'Read-Only Mode (SELECT / EXPLAIN)';
    } else if (ws === 'TEACHER_DEMO') {
        const ok = u && u.role === 'TEACHER_ADMIN';
        badge.className = ok
            ? 'text-[11px] font-semibold px-2.5 py-1 rounded bg-teal-50 text-teal-700 border border-teal-200'
            : 'text-[11px] font-semibold px-2.5 py-1 rounded bg-rose-50 text-rose-700 border border-rose-200';
        badge.textContent = ok ? 'Authorized Teacher/Admin (Live Shared DB)' : 'Sign in as Teacher/Admin to mutate shared DB';
    } else {
        badge.className = 'text-[11px] font-semibold px-2.5 py-1 rounded bg-blue-50 text-blue-700 border border-blue-200';
        badge.textContent = 'Isolated Sandbox (Full DDL/DML Allowed)';
    }
}

async function loadSchemaExplorer() {
    const box = document.getElementById('sql-schema-explorer');
    try {
        const res = await RailCoreDB.executeSQL(
            "SELECT type, name FROM sqlite_master WHERE type IN ('table', 'view', 'trigger') AND name NOT LIKE 'sqlite_%' ORDER BY type, name;",
            'PUBLIC_READONLY'
        );
        const groups = { table: [], view: [], trigger: [] };
        for (const [t, n] of res.rows) if (groups[t]) groups[t].push(n);

        box.innerHTML = ['table', 'view', 'trigger'].map(g => `
            <div class="mb-3">
                <div class="text-[10px] font-bold uppercase tracking-wider text-slate-400 px-2 mb-1">${g}s (${groups[g].length})</div>
                ${groups[g].map(name => `
                    <button onclick="inspectObject('${escapeHtml(g)}', '${escapeHtml(name)}')"
                        class="w-full text-left px-2 py-1 rounded text-xs font-mono text-slate-700 hover:bg-slate-100 truncate">
                        ${g === 'table' ? '▤' : (g === 'view' ? '◫' : '⚡')} ${escapeHtml(name)}
                    </button>
                `).join('')}
            </div>
        `).join('');
    } catch (err) {
        box.innerHTML = `<div class="text-xs text-rose-600 p-2">${escapeHtml(err.message)}</div>`;
    }
}

function inspectObject(type, name) {
    const editor = document.getElementById('sql-editor');
    if (type === 'trigger') {
        editor.value = `SELECT name, sql FROM sqlite_master WHERE type = 'trigger' AND name = '${name}';`;
    } else {
        editor.value = `SELECT * FROM ${name} LIMIT 25;`;
    }
    runStudioSQL();
}

async function runStudioSQL(overrideSql = null) {
    const editor = document.getElementById('sql-editor');
    const sql = (overrideSql || editor.value).trim();
    const ws = document.getElementById('sql-workspace-select').value;
    const out = document.getElementById('sql-results-box');
    const meta = document.getElementById('sql-meta-bar');
    if (!sql) return;

    try {
        const res = await RailCoreDB.executeSQL(sql, ws);
        lastSqlResult = res;
        if (!overrideSql) {
            sqlHistory = [sql, ...sqlHistory.filter(q => q !== sql)].slice(0, 15);
            localStorage.setItem('rc_sql_history', JSON.stringify(sqlHistory));
            renderSqlHistory();
        }
        meta.innerHTML = `
            <span class="text-emerald-700 font-semibold">✓ ${res.row_count} row(s)</span>
            <span class="text-slate-400">•</span>
            <span class="font-mono text-slate-600">${res.duration_ms} ms</span>
            ${res.in_transaction ? `<span class="px-2 py-0.5 rounded bg-amber-100 text-amber-800 font-bold text-[10px]">IN TRANSACTION</span>` : ''}
        `;
        if (res.columns && res.columns.length) {
            out.innerHTML = `
                <table class="w-full text-left text-xs font-mono">
                    <thead class="bg-slate-50 border-b border-slate-200 text-slate-600 sticky top-0">
                        <tr>${res.columns.map(c => `<th class="p-2 whitespace-nowrap">${escapeHtml(c)}</th>`).join('')}</tr>
                    </thead>
                    <tbody class="divide-y divide-slate-100">
                        ${res.rows.length ? res.rows.map(r => `
                            <tr class="hover:bg-slate-50">${r.map(v => `<td class="p-2 whitespace-nowrap">${v === null ? '<span class="text-slate-300">NULL</span>' : escapeHtml(v)}</td>`).join('')}</tr>
                        `).join('') : `<tr><td colspan="${res.columns.length}" class="p-4 text-center text-slate-500">0 rows matched query criteria.</td></tr>`}
                    </tbody>
                </table>`;
        } else {
            out.innerHTML = `<div class="p-4 text-xs font-mono text-emerald-700 bg-emerald-50 border border-emerald-200 rounded-lg">${escapeHtml(res.message || 'Executed.')}</div>`;
        }
        await loadSchemaExplorer();
        await populateStationSelects();
    } catch (err) {
        meta.innerHTML = `<span class="text-rose-700 font-semibold">✕ Error</span>`;
        out.innerHTML = `<div class="p-4 text-xs font-mono text-rose-800 bg-rose-50 border border-rose-200 rounded-lg">${escapeHtml(err.message)}</div>`;
    }
}

function renderSqlHistory() {
    const sel = document.getElementById('sql-history-select');
    if (!sel) return;
    sel.innerHTML = `<option value="">Query History (${sqlHistory.length})</option>` +
        sqlHistory.map((q, i) => `<option value="${i}">${escapeHtml(q.slice(0, 65))}</option>`).join('');
}

function exportSqlCsv() {
    if (!lastSqlResult || !lastSqlResult.columns.length) return showToast('Run a SELECT query first to export CSV.', 'info');
    const lines = [
        lastSqlResult.columns.join(','),
        ...lastSqlResult.rows.map(r => r.map(v => `"${String(v ?? '').replace(/"/g, '""')}"`).join(','))
    ];
    const blob = new Blob([lines.join('\n')], { type: 'text/csv' });
    const a = document.createElement('a');
    a.href = URL.createObjectURL(blob);
    a.download = `railcore_query_${Date.now()}.csv`;
    a.click();
}

async function resetActiveWorkspace() {
    const ws = document.getElementById('sql-workspace-select').value;
    const target = ws === 'SANDBOX' ? 'SANDBOX' : 'TEACHER_DEMO';
    try {
        await RailCoreDB.resetDatabase(target);
        showToast(`Database reset (${target}).`, 'success');
        await loadSchemaExplorer();
        await populateStationSelects();
    } catch (err) {
        showToast(err.message, 'error');
    }
}

// ---------------------------------------------------------------------------
// Signature Segment Visualizer & Live Concurrency Experiment
// ---------------------------------------------------------------------------
async function renderSegmentVisualizer() {
    const box = document.getElementById('segment-matrix-box');
    try {
        const res = await RailCoreDB.executeSQL(
            `SELECT sa.leg_seq, sa.status, bp.passenger_name, b.pnr_number, b.boarding_station, b.destination_station
             FROM seat_allocations sa
             JOIN booking_passengers bp ON sa.passenger_id = bp.passenger_id
             JOIN bookings b ON bp.pnr_number = b.pnr_number
             WHERE sa.run_id = 1 AND sa.berth_id = 5 AND sa.status = 'BOOKED'
             ORDER BY sa.leg_seq`,
            'PUBLIC_READONLY'
        );
        const legs = [
            { seq: 1, label: 'Leg 1: MYS → SBC' },
            { seq: 2, label: 'Leg 2: SBC → KPD' },
            { seq: 3, label: 'Leg 3: KPD → MAS' }
        ];
        const byLeg = {};
        for (const row of res.rows) byLeg[row[0]] = { status: row[1], name: row[2], pnr: row[3], from: row[4], to: row[5] };
        box.innerHTML = `
            <div class="grid grid-cols-1 md:grid-cols-3 gap-3">
                ${legs.map(l => {
                    const hit = byLeg[l.seq];
                    return `
                    <div class="p-4 rounded-xl border ${hit ? 'bg-blue-50 border-blue-200' : 'bg-emerald-50 border-emerald-200'}">
                        <div class="text-xs font-bold text-slate-900">${l.label}</div>
                        ${hit
                            ? `<div class="mt-2 text-xs text-blue-900 font-semibold">${escapeHtml(hit.name)}</div>
                               <div class="text-[11px] font-mono text-blue-700">PNR ${escapeHtml(hit.pnr)} (${escapeHtml(hit.from)}→${escapeHtml(hit.to)})</div>`
                            : `<div class="mt-2 text-xs text-emerald-700 font-semibold">Available Leg</div>`}
                    </div>`;
                }).join('')}
            </div>`;
        await renderTriggerDemo();
    } catch (err) {
        box.innerHTML = `<div class="text-xs text-rose-600">${escapeHtml(err.message)}</div>`;
    }
}

async function renderTriggerDemo() {
    const box = document.getElementById('trigger-demo-box');
    if (!box) return;
    try {
        const res = await RailCoreDB.executeSQL(
            `SELECT pnr_number, passenger_name, booking_status, current_status, coach_designator, berth_number, rac_or_wl_number
             FROM vw_pnr_complete_status
             WHERE pnr_number IN ('2345678905', '2345678903', '2345678904')
             ORDER BY CASE pnr_number WHEN '2345678905' THEN 1 WHEN '2345678903' THEN 2 ELSE 3 END`,
            'PUBLIC_READONLY'
        );
        box.innerHTML = `
            <div class="grid grid-cols-1 md:grid-cols-3 gap-3">
                ${res.rows.map(r => `
                    <div class="p-4 rounded-xl border border-slate-200 bg-slate-50/70">
                        <div class="flex items-center justify-between mb-1.5">
                            <span class="font-mono text-xs font-bold text-slate-900">PNR ${escapeHtml(r[0])}</span>
                            ${statusBadge(r[3])} ${r[6] ? `<span class="text-[11px] font-mono font-bold">#${r[6]}</span>` : ''}
                        </div>
                        <div class="text-xs font-semibold text-slate-800">${escapeHtml(r[1])}</div>
                        <div class="text-[11px] text-slate-500 mt-1">Booked: ${escapeHtml(r[2])} • Berth: <span class="font-mono font-semibold">${r[4] ? `${escapeHtml(r[4])}/${r[5]}` : 'Unallocated'}</span></div>
                    </div>
                `).join('')}
            </div>`;
    } catch (err) {
        box.innerHTML = `<div class="text-xs text-rose-600">${escapeHtml(err.message)}</div>`;
    }
}

async function runLiveTriggerDemo() {
    try {
        const res = await RailCoreDB.cancelBooking('2345678905');
        showToast(`Trigger fired! ${res.audit_events.length} promotion/audit records written.`, 'success');
        await renderTriggerDemo();
    } catch (err) {
        showToast(err.message, 'error');
    }
}

async function runLiveConcurrencyTest(isOverlap = true) {
    const out = document.getElementById('concurrency-result-box');
    const berthId = isOverlap ? 3 : 4;
    const txBFrom = isOverlap ? 2 : 2;
    const txBTo = 4;
    const txAFrom = 1;
    const txATo = isOverlap ? 3 : 2;
    out.innerHTML = `<div class="p-4 text-xs text-slate-500">Running simultaneous transactions against uq_active_seat_leg...</div>`;
    try {
        const res = await RailCoreDB.runConcurrencyExperiment({
            run_id: 1, berth_id: berthId, tx_a_from_seq: txAFrom, tx_a_to_seq: txATo, tx_b_from_seq: txBFrom, tx_b_to_seq: txBTo
        });
        out.innerHTML = `
            <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                <div class="p-4 rounded-xl border border-slate-200 bg-white">
                    <div class="flex justify-between items-center mb-2">
                        <span class="text-xs font-bold text-slate-900">Transaction A (Legs ${txAFrom}..${txATo - 1})</span>
                        ${statusBadge(res.transaction_a.status === 'COMMITTED' ? 'CNF' : 'WL')}
                    </div>
                    <p class="text-xs text-slate-600">${escapeHtml(res.transaction_a.message)}</p>
                    <p class="text-[11px] font-mono text-slate-400 mt-1">Duration: ${res.transaction_a.duration_ms} ms</p>
                </div>
                <div class="p-4 rounded-xl border border-slate-200 bg-white">
                    <div class="flex justify-between items-center mb-2">
                        <span class="text-xs font-bold text-slate-900">Transaction B (Legs ${txBFrom}..${txBTo - 1} — ${isOverlap ? 'Overlaps Leg 2!' : 'Non-Overlapping!'})</span>
                        ${statusBadge(res.transaction_b.status === 'COMMITTED' ? 'CNF' : 'WL')}
                    </div>
                    <p class="text-xs text-slate-600">${escapeHtml(res.transaction_b.message)}</p>
                    ${res.transaction_b.error ? `<p class="text-[11px] font-mono text-rose-700 mt-1">${escapeHtml(res.transaction_b.error)}</p>` : ''}
                </div>
            </div>
            <div class="mt-3 p-3 bg-slate-50 border border-slate-200 rounded-lg text-xs font-mono">
                Final Persisted Rows on Berth #${berthId}: ${res.final_persisted_rows.length} leg row(s) — ${isOverlap ? 'zero double-booking!' : 'both non-overlapping reservations succeeded!'}
            </div>`;
    } catch (err) {
        out.innerHTML = `<div class="p-4 bg-rose-50 border border-rose-200 rounded-lg text-xs text-rose-700">${escapeHtml(err.message)}</div>`;
    }
}

// ---------------------------------------------------------------------------
// Guided Professor Demo Runner
// ---------------------------------------------------------------------------
function loadDemoQuery(sql) {
    navigate('sql-studio');
    document.getElementById('sql-editor').value = sql;
    runStudioSQL(sql);
}

// ---------------------------------------------------------------------------
// Boot
// ---------------------------------------------------------------------------
window.addEventListener('DOMContentLoaded', async () => {
    document.getElementById('search-date').value = tomorrowISO(1);
    const info = await RailCoreDB.init();
    document.getElementById('engine-status-badge').textContent = info.engine;
    renderAuthHeader();
    renderSqlHistory();
    await populateStationSelects();
    navigate('search');
});
