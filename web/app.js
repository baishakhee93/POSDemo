'use strict';
const page = document.body.dataset.page;
const role = page === 'pos' ? 'vendor' : page;
const root = document.querySelector('#app');
const notice = document.querySelector('#notice');
let state;
let tab = '';
let selected = '';
let query = '';
let category = '';
let busy = false;
let requestKey = '';
let cart = {};
let cartStorage = '';

const esc = value => String(value ?? '').replace(/[&<>"']/g, c => ({
  '&':'&amp;', '<':'&lt;', '>':'&gt;', '"':'&quot;', "'":'&#39;'
})[c]);
const money = value => new Intl.NumberFormat('en-IN', {
  style:'currency', currency:'INR'
}).format(value / 100);
const date = value => new Date(value * 1000).toLocaleString('en-IN');
const pill = value => `<span class="pill">${esc(value)}</span>`;
const panel = (title, content) => `<section class="panel"><h2>${esc(title)}</h2>${content}</section>`;
const input = (label, name, type='text', extra='') =>
  `<label>${label}<input name="${name}" type="${type}" ${extra}></label>`;
const form = (action, content, label, extra='') =>
  `<form data-action="${action}" ${extra}>${content}<button>${label}</button></form>`;
const button = (action, label, value='') =>
  `<button type="button" class="secondary" data-click="${action}" data-value="${esc(value)}">${esc(label)}</button>`;
const hidden = (name, value) => `<input type="hidden" name="${name}" value="${esc(value)}">`;
const empty = text => `<p class="muted">${esc(text)}</p>`;

async function api(action) {
  return window.marketDemo.run(action);
}

async function refresh() {
  state = await api();
  const nextKey = state.me?.role === role ? `ipy:${page}:${state.me.id}` : '';
  if (cartStorage !== nextKey) {
    cartStorage = nextKey;
    try { cart = JSON.parse(localStorage.getItem(nextKey) || '{}'); } catch { cart = {}; }
    requestKey = '';
  }
  render();
}

function auth() {
  const title = {admin:'Super Admin',vendor:'Vendor',user:'User'}[role];
  const demo = state.demo ? empty({
    admin:'Demo: admin@example.test / AdminDemo123!',
    vendor:'Demo: vendor@example.test / VendorDemo123!',
    user:'Demo: user@example.test / UserDemo123!'
  }[role]) : '';
  const login = panel(`${title} sign in`, demo + form('login',
    input('Email','email','email','required autocomplete="username"') +
    input('Password','password','password','required autocomplete="current-password"'), 'Sign in'));
  const register = role === 'admin' ? '' : panel('Create account', form('register',
    input(role === 'vendor' ? 'Store name' : 'Full name','name','text','required maxlength="150"') +
    input('Email','email','email','required') + input('Phone','phone','tel','required maxlength="30"') +
    input('Password (12 characters or more)','password','password','required minlength="12" maxlength="128"') +
    (role === 'vendor' ? '<label>Business address and details<textarea name="details" required maxlength="500"></textarea></label>' : ''),
    'Submit for approval'));
  const catalog = role === 'user' ? storefrontHero() + '<div id="grocery-products">' + panel('Browse products', products(state.catalog, false)) + '</div>' : '';
  return `<h1>${title} portal</h1><div class="grid">${login}${register}</div>${catalog}`;
}

function nav(tabs) {
  if (!tabs.includes(tab)) tab = tabs[0];
  return `<nav aria-label="Portal">${tabs.map(t =>
    `<button type="button" class="secondary" data-click="tab" data-value="${t}" aria-current="${t===tab}">${t}</button>`
  ).join('')}</nav>`;
}

function render() {
  const me = state.me;
  const mine = me?.role === role;
  document.querySelector('#account').innerHTML = me ?
    `<span>${esc(me.name)}</span>${button('logout','Sign out')}` : '';
  if (!mine) {
    root.innerHTML = (me ? empty('Sign out to switch accounts.') : '') + auth();
  } else if (me.status !== 'Approved') {
    root.innerHTML = '<h1>Application status</h1>' + panel('Your account',
      pill(me.status) + (me.reason ? empty(me.reason) : '') + '<p>Check here for the Super Admin’s decision.</p>' +
      button('refresh','Check status'));
  } else {
    root.innerHTML = ({admin:adminView,vendor:vendorView,user:userView,pos:posView})[page]();
  }
}

function adminView() {
  const navigation = nav(['Overview','Vendors','Users','Activity Log','Orders']);
  const accounts = state.accounts;
  const group = r => accounts.filter(a => a.role === r);
  const pending = r => group(r).filter(a => a.status === 'Pending').length;
  const cards = panel('Total vendors',`<strong class="metric">${group('vendor').length}</strong>`) +
    panel('Total users',`<strong class="metric">${group('user').length}</strong>`) +
    panel('Pending approvals',`<strong class="metric">${pending('vendor')+pending('user')}</strong>`) +
    panel('Activity events',`<strong class="metric">${state.events.length}</strong>`);
  const events = state.events.map(e => `<div class="line"><strong>${esc(e.kind)}</strong>
    <div>${esc(e.detail || e.target)}</div><small>${esc(e.actor)} · ${date(e.at)}</small></div>`).join('');
  const accountsList = list => list.map(a => {
    const options = {Pending:['Approved','Rejected'],Rejected:['Approved'],
      Approved:['Suspended'],Suspended:['Approved']}[a.status];
    const decisions = form('decision',hidden('id',a.id) +
      `<label>Decision<select name="status">${options.map(s=>`<option>${s}</option>`).join('')}</select></label>` +
      input('Reason (required for rejection or suspension)','reason','text','maxlength="500"'),'Save decision');
    return `<details class="line"><summary><strong>${esc(a.name)}</strong> · ${esc(a.email)} · ${pill(a.status)}</summary>
      <p>${esc(a.phone)} · ${date(a.created)}</p><p>${esc(a.details)}</p>${a.reason?empty(a.reason):''}${decisions}</details>`;
  }).join('') || empty('No matching accounts.');
  let body = `<div class="grid">${cards}</div>` +
    '<div class="dashboard-pair">' +
    panel('Vendor approvals',accountsList(group('vendor').filter(a=>a.status==='Pending'))) +
    panel('User approvals',accountsList(group('user').filter(a=>a.status==='Pending'))) + '</div>' +
    panel('Recent activity',events || empty('No activity yet.'));
  if (tab === 'Vendors' || tab === 'Users') body = panel(tab,accountsList(group(tab==='Vendors'?'vendor':'user')));
  if (tab === 'Activity Log') body = panel(tab,events || empty('No activity yet.'));
  if (tab === 'Orders') body = orders(state.orders);
  return `<div class="dashboard">${navigation}<div><h1>Super Admin Dashboard</h1>${body}</div></div>`;
}

function orders(list, editable=false) {
  return list.map(o => {
    const statuses = Object.values(o.fulfillment);
    const current = statuses[0];
    const next = {Placed:'Packed',Packed:'Shipped',Shipped:'Delivered'}[current];
    return panel(`Order ${o.id.slice(0,8)}`,`<div class="row">${statuses.map(pill).join('')}</div>
      <p>${date(o.created)} · ${money(o.total)}</p><p>${esc(o.address)}</p>
      ${o.lines.map(l=>`<div class="line">${esc(l.name)} × ${l.qty} · ${money(l.price*l.qty)}</div>`).join('')}
      ${Object.values(o.tracking || {}).filter(Boolean).map(t=>`<p>Tracking: ${esc(t)}</p>`).join('')}
      ${page==='user' && statuses.every(s=>s==='Placed') ? form('cancel_order',hidden('id',o.id),'Cancel order') : ''}
      ${editable && next ? form('fulfill',hidden('id',o.id)+hidden('status',next)+
        (next==='Shipped'?input('Tracking reference (optional)','tracking','text','maxlength="120"'):''),`Mark ${next.toLowerCase()}`) : ''}`);
  }).join('') || empty('No orders yet.');
}

function vendorView() {
  const navigation = nav(['Dashboard','Products','Inventory','Orders','Payouts','Reports']);
  const list = state.products;
  const salesTotal = state.orders.reduce((n,o)=>n+o.total,0);
  const pending = state.orders.filter(o=>Object.values(o.fulfillment).includes('Placed'));
  const low = list.filter(p=>p.stock<5);
  let content = '<div class="grid">' +
    panel('Total orders',`<strong class="metric">${state.orders.length}</strong>`) +
    panel('Order value',`<strong class="metric">${money(salesTotal)}</strong>`) +
    panel('Active products',`<strong class="metric">${list.filter(p=>p.active).length}</strong>`) +
    panel('Low stock',`<strong class="metric">${low.length}</strong>`) + '</div><div class="dashboard-pair">' +
    panel('Low stock', low.map(p=>`<div class="line row between"><b>${esc(p.name)}</b>${pill(p.stock+' remaining')}</div>`).join('') +
      button('tab','Manage inventory','Inventory')) +
    panel('Orders to pack',pending.map(o=>`<div class="line row between"><b>#${esc(o.id.slice(0,8))}</b>${money(o.total)}</div>`).join('')+
      button('tab','View orders','Orders')) + '</div>';
  if (tab === 'Payouts') content = panel('Payouts', '<p>No payouts are issued in the browser demo.</p>' +
    `<p>Sample order value ${money(salesTotal)}</p>`);
  if (tab === 'Products') {
    const p = list.find(p=>p.id===selected);
    const editor = form('product',hidden('id',p?.id || '') +
      input('Product name','name','text',`required value="${esc(p?.name)}"`) +
      input('Category','category','text',`required value="${esc(p?.category)}"`) +
      input('Barcode','barcode','text',`value="${esc(p?.barcode)}"`) +
      input('Price (₹)','price','number',`required min="0.01" step="0.01" value="${p ? p.price/100 : ''}"`) +
      (!p ? input('Opening stock','stock','number','required min="0" value="0"') : '') +
      `<label>Description<textarea name="description" maxlength="500">${esc(p?.description)}</textarea></label>
      <label class="check"><input type="checkbox" name="active" ${p?.active===false?'':'checked'}> Published</label>`, 'Save product');
    content = `<div class="split">${panel('Catalog',list.map(p=>`<div class="line row between">
      <span>${esc(p.name)} · ${money(p.price)} · ${p.active?'Published':'Draft'}</span>${button('select','Edit',p.id)}</div>`).join('') || empty('Add your first product.'))}
      ${panel(p?'Edit product':'New product', (p?button('select','New product'):'')+editor)}</div>`;
  }
  if (tab === 'Inventory') content = panel('Stock levels',list.map(p=>`<details class="line">
    <summary>${esc(p.name)} · ${p.stock} units</summary>
    ${form('stock',hidden('id',p.id)+input('Stock change (positive or negative)','change','number','required')+
      input('Reason','reason','text','required'),'Update stock')}</details>`).join('') || empty('No products.')) +
    panel('Stock history',state.movements.map(m=>`<div class="line">${esc(m.name)} · ${m.change>0?'+':''}${m.change}
      · ${esc(m.reference)} · ${date(m.at)}</div>`).join('') || empty('No stock movements.'));
  if (tab === 'Orders') content = orders(state.orders,true);
  if (tab === 'Reports') {
    const gross = state.sales.reduce((n,s)=>n+s.total,0);
    const refunds = state.sales.flatMap(s=>s.refunds).reduce((n,r)=>n+r.amount,0);
    content = panel('POS sales report',`<p>Gross ${money(gross)} · Returns ${money(refunds)} · Net ${money(gross-refunds)}</p>
      <p>${state.sales.length} sales · ${state.shifts.filter(s=>s.closed).length} closed shifts</p>`) +
      panel('Marketplace order totals',money(state.orders.filter(o=>Object.values(o.fulfillment).some(s=>s!=='Cancelled')).reduce((n,o)=>n+o.total,0)));
  }
  return `<div class="dashboard">${navigation}<div><div class="row between"><div><h1>Seller Dashboard</h1>
    <p>${esc(state.me.name)}</p></div><a class="button" href="pos.html">Open IpyPOS</a></div>${content}</div></div>`;
}

function productArt(p) {
  const name = p.name.toLowerCase();
  const style = ['rice','milk','tea','sugar'].find(term => name.includes(term));
  return style ? `<span class="grocery-asset grocery-${style}"></span>` : esc(p.image);
}

function storefrontHero() {
  return `<section class="store-hero"><div><h1>Your Everyday Grocery Store</h1>
    <p>Groceries, dairy and tea from your local store.</p>
    <a class="button" href="#grocery-products">Shop groceries →</a></div>
    <div class="hero-art" role="img" aria-label="Red rice, milk and tea"></div></section>`;
}

function products(list, add=true) {
  const filtered = list.filter(p => (!category || p.category===category) &&
    [p.name,p.barcode,p.category].some(v => (v || '').toLowerCase().includes(query.toLowerCase())));
  return '<div class="grid catalog">' + (filtered.map(p=>`<article class="product">
    <div class="art" aria-hidden="true">${productArt(p)}</div><h3>${esc(p.name)}</h3>
    <div class="muted">${esc(p.store || p.category)} · ${p.stock} available</div>
    ${p.description ? `<p>${esc(p.description)}</p>` : ''}<strong>${money(p.price)}</strong>
    <div>${add && p.stock ? button('add','Add to cart',p.id) : ''}</div></article>`).join('') || empty('No products found.'))+'</div>';
}
function filters(list) {
  const categories = [...new Set(list.map(p=>p.category))].sort();
  return form('filter',input('Search product or barcode','query','search',`value="${esc(query)}"`) +
    `<label>Category<select name="category"><option value="">All categories</option>${categories.map(c=>
      `<option ${c===category?'selected':''}>${esc(c)}</option>`).join('')}</select></label>`,'Search');
}
function productList() {
  return page==='pos' ? state.products.filter(p=>p.active) : state.catalog;
}
function cartItems() {
  return Object.entries(cart).map(([id,qty]) => ({id,qty,p:productList().find(p=>p.id===id)}));
}
function cartBox(pos=false) {
  const items = cartItems();
  if (!items.length) return panel('Cart',empty('Your cart is empty.'));
  const valid = items.every(i=>i.p && i.qty<=i.p.stock);
  const amount = items.reduce((n,i)=>n+(i.p?.price || 0)*i.qty,0);
  const controls = items.map(i=>`<div class="line"><strong>${esc(i.p?.name || 'Unavailable product')}</strong>
    <div class="row between"><span>${i.qty} × ${i.p?money(i.p.price):'Unavailable'}</span><span class="row">
    ${button('minus','−',i.id)}${button('add','+',i.id)}${button('drop','Remove',i.id)}</span></div></div>`).join('');
  let checkout = empty('Update or remove items that are unavailable.');
  if (valid && pos) checkout = form('sale',`<label>Payment<select name="method"><option>Cash</option>
    ${state.demo?'<option>Demo UPI</option><option>Demo Card</option>':''}</select></label>` +
    input('Cash received (₹)','received','number',`min="0" step="0.01" value="${amount/100}"`),'Complete sale');
  if (valid && !pos) checkout = form('order',
    '<label>Delivery address<textarea name="address" required maxlength="500"></textarea></label><p>Payment: Cash on delivery</p>','Place order');
  return '<div id="cart-summary">' + panel('Cart',controls+`<p><strong>Total ${money(amount)}</strong></p>`+checkout) + '</div>';
}

function userView() {
  const navigation = nav(['Shop','Cart','My Orders','Account']);
  const body = tab==='My Orders' ? orders(state.orders) : tab==='Cart' ? cartBox() :
    tab==='Account' ? panel('Your account',`<p>${esc(state.me.name)} · ${esc(state.me.email)}</p>`+pill(state.me.status)) :
    storefrontHero() + `<div class="split" id="grocery-products"><section>${filters(state.catalog)}
      <h2>Grocery essentials</h2>${products(state.catalog)}</section>${cartBox()}</div>`;
  return '<div class="shop-shell">' + navigation + body + '</div>';
}

function posView() {
  const navigation = nav(['Register','Sales History','Shifts']);
  const shift = state.shifts.find(s=>!s.closed);
  const start = panel('Open shift',form('open',
    input('Opening cash (₹)','opening','number','required min="0" step="0.01" value="0"') +
    input('Notes','note','text','maxlength="255"'),'Open shift'));
  let body = shift ? `<div class="split"><section>${filters(productList())}${products(productList())}</section>${cartBox(true)}</div>
    ${cartItems().length ? '<a class="button mobile-cart" href="#cart-summary">View cart</a>' : ''}` : start;
  if (tab==='Sales History') {
    const sales = state.sales.map(s=>`<div class="line row between"><div>${date(s.created)} · ${money(s.total)} · ${esc(s.method)}</div>
      ${button('select','Open receipt',s.id)}</div>`).join('');
    const s = state.sales.find(s=>s.id===selected);
    body = panel('Sales',sales || empty('No sales yet.'));
    if (s) body += `<section class="panel receipt"><h2>Receipt ${esc(s.id.slice(0,8))}</h2><p>${date(s.created)}</p>
      ${s.lines.map(l=>`<div class="line">${esc(l.name)} × ${l.qty} · ${money(l.price*l.qty)}</div>`).join('')}
      <p>Total ${money(s.total)} · ${esc(s.method)} · Change ${money(s.change)}</p>
      ${s.refunds.map(r=>`<div class="line">Refund ${money(r.amount)} · ${esc(r.item)} × ${r.qty} · ${esc(r.reason)}</div>`).join('')}
      ${button('print','Print or save PDF')}</section>`;
    if (s && shift) body += panel('Return items',s.lines.filter(l=>l.qty>l.returned).map(l=>
      form('return',hidden('id',s.id)+hidden('item',l.id)+
        input(`Quantity for ${esc(l.name)}`,'qty','number',`required min="1" max="${l.qty-l.returned}" value="1"`) +
        input('Reason','reason','text','required')+'<label class="check"><input type="checkbox" name="restock" checked> Return to stock</label>',
      'Record return')).join('') || empty('All items returned.'));
  }
  if (tab==='Shifts') {
    if (shift) {
      const cash = state.sales.filter(s=>s.method==='Cash');
      const expected = shift.opening + cash.filter(s=>s.shift===shift.id).reduce((n,s)=>n+s.total,0) -
        cash.flatMap(s=>s.refunds).filter(r=>r.shift===shift.id).reduce((n,r)=>n+r.amount,0);
      body = panel('Close current shift',`<p>Expected cash ${money(expected)}</p>`+
        form('close',input('Counted cash (₹)','counted','number','required min="0" step="0.01"'),'Close shift'));
    }
    body += panel('Shift history',state.shifts.filter(s=>s.closed).map(s=>`<div class="line">
      ${date(s.closed)} · Expected ${money(s.expected)} · Counted ${money(s.counted)} · Difference ${money(s.difference)}</div>`).join('') || empty('No closed shifts.'));
  }
  return '<div class="row between"><h1>BaishakheeMarket POS Register</h1><a class="button secondary" href="vendor.html">Seller Center</a></div>'+navigation+body;
}

function setCart(id, change) {
  if (!cartStorage) return;
  const p = productList().find(p=>p.id===id);
  const qty = Math.max(0,(cart[id] || 0)+change);
  if (change>0 && (!p || qty>p.stock)) {
    notice.textContent = 'No more stock is available for this product.';
    return;
  }
  if (qty) cart[id]=qty;
  else delete cart[id];
  requestKey='';
  localStorage.setItem(cartStorage,JSON.stringify(cart));
  render();
}

document.addEventListener('click', async event => {
  const b = event.target.closest('[data-click]');
  if (!b || busy) return;
  const {click,value}=b.dataset;
  notice.textContent='';
  if (click==='tab') {
    tab=value; selected='';
    try { await refresh(); } catch(e) { notice.textContent=e.message; }
    window.scrollTo(0,0);
  }
  if (click==='select') { selected=value; render(); }
  if (click==='add') setCart(value,1);
  if (click==='minus') setCart(value,-1);
  if (click==='drop') setCart(value,-(cart[value] || 0));
  if (click==='print') { document.body.classList.add('printing'); window.print(); document.body.classList.remove('printing'); }
  if (click==='logout' || click==='refresh') {
    busy=true;
    try {
      if (click==='logout') { await api({action:'logout'}); tab=''; selected=''; }
      await refresh();
    } catch(e) { notice.textContent=e.message; }
    finally { busy=false; }
  }
});

document.addEventListener('submit', async event => {
  const node=event.target;
  const action=node.dataset.action;
  if (!action) return;
  event.preventDefault();
  if (busy) return;
  notice.textContent='';
  const data=Object.fromEntries(new FormData(node));
  if (action==='filter') {
    query=data.query.trim(); category=data.category; render(); return;
  }
  if (['login','register'].includes(action)) data.role=role;
  for (const key of ['price','opening','counted','received']) if (key in data) data[key]=Math.round(Number(data[key])*100);
  for (const key of ['stock','change','qty']) if (key in data) data[key]=Number(data[key]);
  for (const key of ['active','restock']) data[key]=data[key]==='on';
  if (['sale','order'].includes(action)) {
    data.items=Object.entries(cart).map(([id,qty])=>({id,qty}));
    requestKey ||= Array.from(crypto.getRandomValues(new Uint32Array(4)),n=>n.toString(16)).join('-');
    data.request=requestKey;
  }
  busy=true;
  const submit=node.querySelector('button');
  submit.disabled=true;
  try {
    const id=await api({...data,action});
    if (['sale','order'].includes(action)) {
      cart={}; localStorage.removeItem(cartStorage); requestKey='';
      tab=action==='sale'?'Sales History':'My Orders';
      selected=id;
    }
    if (action==='product') selected='';
    if (action==='return') selected=id;
    await refresh();
    notice.textContent=action==='register'?'Application received. Sign in to check its status.':
      action==='login'?'Signed in.':'Saved.';
  } catch(error) { notice.textContent=error.message; }
  finally { busy=false; submit.disabled=false; }
});
refresh().catch(e=>{notice.textContent=e.message;root.innerHTML='<p>Start the project server and reload this page.</p>';});
