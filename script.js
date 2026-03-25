// ── Data Store ──────────────────────────────────────────
const books   = [];
const members = [];
const issues  = [];
let issueCounter = 1;

// ── Helpers ──────────────────────────────────────────────
function fmtDate(d) { return d.toISOString().split('T')[0]; }
function today()    { return fmtDate(new Date()); }

function showMsg(id, type, text) {
  const el = document.getElementById(id);
  el.textContent = text;
  el.className   = 'msg ' + type;
  el.style.display = 'block';
  setTimeout(() => el.style.display = 'none', 3500);
}

function daysOverdue(dueDate) {
  return Math.max(0, Math.floor((new Date() - new Date(dueDate)) / 86400000));
}

// ── Navigation ────────────────────────────────────────────
function showTab(name, btn) {
  document.querySelectorAll('.tab').forEach(t => t.classList.remove('active'));
  document.querySelectorAll('nav button').forEach(b => b.classList.remove('active'));
  document.getElementById('tab-' + name).classList.add('active');
  btn.classList.add('active');
  refreshAll();
}

// ── Books ─────────────────────────────────────────────────
function addBook() {
  const id     = +document.getElementById('b-id').value;
  const title  = document.getElementById('b-title').value.trim();
  const author = document.getElementById('b-author').value.trim();
  const pub    = document.getElementById('b-pub').value.trim();
  const year   = +document.getElementById('b-year').value;
  const copies = +document.getElementById('b-copies').value || 1;

  if (!id || !title) { showMsg('b-msg','error','Book ID and Title are required.'); return; }
  if (books.find(b => b.id === id)) { showMsg('b-msg','error','Book ID already exists.'); return; }

  books.push({ id, title, author, publisher: pub, year, copies, total: copies });
  showMsg('b-msg','success',`"${title}" added.`);
  ['b-id','b-title','b-author','b-pub','b-year'].forEach(x => document.getElementById(x).value = '');
  document.getElementById('b-copies').value = '1';
  refreshAll();
}

function renderBooks() {
  const tb = document.getElementById('book-table');
  if (!books.length) {
    tb.innerHTML = '<tr><td colspan="6" style="color:#999;text-align:center;padding:18px">No books added yet.</td></tr>';
    return;
  }
  tb.innerHTML = books.map(b => `
    <tr>
      <td>${b.id}</td>
      <td><strong>${b.title}</strong></td>
      <td>${b.author || '—'}</td>
      <td>${b.publisher || '—'}</td>
      <td>${b.year || '—'}</td>
      <td><span class="badge ${b.copies > 0 ? 'ok' : 'ov'}">${b.copies}/${b.total}</span></td>
    </tr>`).join('');
}

// ── Members ───────────────────────────────────────────────
function addMember() {
  const id    = +document.getElementById('m-id').value;
  const name  = document.getElementById('m-name').value.trim();
  const email = document.getElementById('m-email').value.trim();
  const phone = document.getElementById('m-phone').value.trim();

  if (!id || !name) { showMsg('m-msg','error','Member ID and Name are required.'); return; }
  if (members.find(m => m.id === id)) { showMsg('m-msg','error','Member ID already exists.'); return; }

  members.push({ id, name, email, phone, joined: today() });
  showMsg('m-msg','success',`${name} registered.`);
  ['m-id','m-name','m-email','m-phone'].forEach(x => document.getElementById(x).value = '');
  refreshAll();
}

function renderMembers() {
  const tb = document.getElementById('member-table');
  if (!members.length) {
    tb.innerHTML = '<tr><td colspan="6" style="color:#999;text-align:center;padding:18px">No members registered.</td></tr>';
    return;
  }
  tb.innerHTML = members.map(m => {
    const count = issues.filter(i => i.memberId === m.id).length;
    return `
    <tr>
      <td>${m.id}</td>
      <td><strong>${m.name}</strong></td>
      <td>${m.email}</td>
      <td>${m.phone}</td>
      <td>${m.joined}</td>
      <td>${count}</td>
    </tr>`;
  }).join('');
}

// ── Issue / Return ────────────────────────────────────────
function issueBook() {
  const bookId   = +document.getElementById('i-book').value;
  const memberId = +document.getElementById('i-member').value;
  const libId    = +document.getElementById('i-lib').value || 1;
  const dueDate  = document.getElementById('i-due').value;

  if (!bookId || !memberId || !dueDate) { showMsg('i-msg','error','Please fill all fields.'); return; }

  const book = books.find(b => b.id === bookId);
  if (!book || book.copies < 1) { showMsg('i-msg','error','No copies available.'); return; }

  book.copies--;
  issues.push({ id: issueCounter++, bookId, memberId, libId, issueDate: today(), dueDate, returnDate: null });
  showMsg('i-msg','success','Book issued successfully.');
  refreshAll();
}

function returnBook(issueId) {
  const iss = issues.find(i => i.id === issueId);
  if (!iss || iss.returnDate) return;
  iss.returnDate = today();
  const book = books.find(b => b.id === iss.bookId);
  if (book) book.copies++;
  refreshAll();
}

function issueStatus(iss) {
  if (iss.returnDate) return { label: 'Returned', cls: 'ret' };
  if (new Date(iss.dueDate) < new Date()) return { label: 'Overdue', cls: 'ov' };
  return { label: 'Active', cls: 'ok' };
}

function renderIssues() {
  const tb = document.getElementById('issue-table');
  if (!issues.length) {
    tb.innerHTML = '<tr><td colspan="7" style="color:#999;text-align:center;padding:18px">No issues recorded.</td></tr>';
    return;
  }
  tb.innerHTML = [...issues].reverse().map(iss => {
    const book   = books.find(b => b.id === iss.bookId);
    const member = members.find(m => m.id === iss.memberId);
    const st     = issueStatus(iss);
    const action = iss.returnDate
      ? '—'
      : `<button class="btn small ${st.cls === 'ov' ? 'danger' : ''}" onclick="returnBook(${iss.id})">Return</button>`;
    return `
    <tr>
      <td>${iss.id}</td>
      <td>${book   ? book.title   : '—'}</td>
      <td>${member ? member.name  : '—'}</td>
      <td>${iss.issueDate}</td>
      <td>${iss.dueDate}</td>
      <td><span class="badge ${st.cls}">${st.label}</span></td>
      <td>${action}</td>
    </tr>`;
  }).join('');
}

// ── Fines ─────────────────────────────────────────────────
function renderFines() {
  const tb      = document.getElementById('fine-table');
  const overdue = issues.filter(i => !i.returnDate && new Date(i.dueDate) < new Date());
  if (!overdue.length) {
    tb.innerHTML = '<tr><td colspan="6" style="color:#999;text-align:center;padding:18px">No overdue books.</td></tr>';
    return;
  }
  tb.innerHTML = overdue.map(iss => {
    const book   = books.find(b => b.id === iss.bookId);
    const member = members.find(m => m.id === iss.memberId);
    const days   = daysOverdue(iss.dueDate);
    return `
    <tr>
      <td>${iss.id}</td>
      <td>${book   ? book.title  : '—'}</td>
      <td>${member ? member.name : '—'}</td>
      <td>${iss.dueDate}</td>
      <td>${days}</td>
      <td class="fine-amt">&#8377;${days * 5}</td>
    </tr>`;
  }).join('');
}

// ── Dashboard ─────────────────────────────────────────────
function renderDashboard() {
  const active  = issues.filter(i => !i.returnDate);
  const overdue = active.filter(i => new Date(i.dueDate) < new Date());

  document.getElementById('st-books').textContent   = books.reduce((a,b) => a + b.total, 0);
  document.getElementById('st-members').textContent = members.length;
  document.getElementById('st-issued').textContent  = active.length;
  document.getElementById('st-overdue').textContent = overdue.length;

  const tb    = document.getElementById('dash-table');
  const recent = [...issues].reverse().slice(0, 5);
  if (!recent.length) {
    tb.innerHTML = '<tr><td colspan="5" style="color:#999;text-align:center;padding:18px">No records yet.</td></tr>';
    return;
  }
  tb.innerHTML = recent.map(iss => {
    const book   = books.find(b => b.id === iss.bookId);
    const member = members.find(m => m.id === iss.memberId);
    const st     = issueStatus(iss);
    return `
    <tr>
      <td>${iss.id}</td>
      <td>${book   ? book.title  : '—'}</td>
      <td>${member ? member.name : '—'}</td>
      <td>${iss.dueDate}</td>
      <td><span class="badge ${st.cls}">${st.label}</span></td>
    </tr>`;
  }).join('');
}

// ── Selects ───────────────────────────────────────────────
function populateSelects() {
  const bSel = document.getElementById('i-book');
  const mSel = document.getElementById('i-member');
  const bv = bSel.value, mv = mSel.value;

  bSel.innerHTML = '<option value="">-- Select Book --</option>' +
    books.filter(b => b.copies > 0)
         .map(b => `<option value="${b.id}">${b.title} (${b.copies} left)</option>`)
         .join('');
  mSel.innerHTML = '<option value="">-- Select Member --</option>' +
    members.map(m => `<option value="${m.id}">${m.name}</option>`).join('');

  bSel.value = bv; mSel.value = mv;
}

// ── Refresh all ───────────────────────────────────────────
function refreshAll() {
  renderBooks();
  renderMembers();
  renderIssues();
  renderFines();
  renderDashboard();
  populateSelects();
}

// ── Seed data ─────────────────────────────────────────────
function seed() {
  books.push({ id:1, title:'Clean Code',             author:'Robert Martin', publisher:'Prentice Hall', year:2008, copies:5, total:5 });
  books.push({ id:2, title:'DBMS Concepts',          author:'Silberschatz',  publisher:'McGraw Hill',   year:2019, copies:3, total:3 });
  books.push({ id:3, title:'The Pragmatic Programmer',author:'Hunt',         publisher:'Addison',        year:1999, copies:4, total:4 });

  members.push({ id:1, name:'Aarav Shah',  email:'aarav@mail.com',  phone:'9876543210', joined: today() });
  members.push({ id:2, name:'Priya Nair',  email:'priya@mail.com',  phone:'9123456780', joined: today() });

  // Pre-seed one overdue issue
  const overDue = fmtDate(new Date(Date.now() - 8 * 86400000));
  issues.push({ id: issueCounter++, bookId:2, memberId:2, libId:1,
    issueDate: fmtDate(new Date(Date.now() - 22 * 86400000)),
    dueDate: overDue, returnDate: null });
  books[1].copies--;

  refreshAll();
}

// ── Init ──────────────────────────────────────────────────
document.addEventListener('DOMContentLoaded', () => {
  // Default due date = today + 14
  const dd = new Date(); dd.setDate(dd.getDate() + 14);
  document.getElementById('i-due').value = fmtDate(dd);

  // Clock
  setInterval(() => {
    document.getElementById('clock').textContent = new Date().toLocaleTimeString();
  }, 1000);

  seed();
});
