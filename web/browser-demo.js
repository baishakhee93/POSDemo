'use strict';

// Standalone design preview. Do not use this store for real accounts or payments.
window.marketDemo = (() => {
  const key = 'baishakhee.web.preview.v1';
  const session = 'baishakhee.web.preview.session';
  const now = () => Math.floor(Date.now() / 1000);
  const id = () => Array.from(crypto.getRandomValues(new Uint32Array(3)), n => n.toString(16)).join('');
  const seedAccounts = [
    {id:'admin', role:'admin', name:'Super Admin', email:'admin@example.test', status:'Approved'},
    {id:'vendor', role:'vendor', name:'Lakshmi Grocery', email:'vendor@example.test', status:'Approved'},
    {id:'user', role:'user', name:'Priya Menon', email:'user@example.test', status:'Approved'},
    {id:'pending-v', role:'vendor', name:'Sharma Kirana Store', email:'sharma@example.test', status:'Pending', details:'Noida, Uttar Pradesh'},
    {id:'pending-u', role:'user', name:'Aarav Singh', email:'aarav@example.test', status:'Pending', details:'Delhi'},
  ].map(a => ({...a, created:now(), phone:'', reason:''}));
  const seededProducts = [
    ['rice','Red Rice (Kerala Matta)','Grocery',9800,'🌾',34],
    ['milk','Fresh Cow Milk','Dairy',5600,'🥛',4],
    ['tea','Assam Tea','Tea & Beverages',11800,'🍵',18],
    ['sugar','Fine Sugar','Grocery',4200,'🍚',22],
    ['atta','Whole Wheat Atta','Atta & Rice',29900,'🌾',3],
  ].map(([id,name,category,price,image,stock],i)=>({
    id,name,category,price,image,stock,vendor:'vendor',barcode:String(10001+i),active:true,description:''
  }));
  const read = () => JSON.parse(localStorage.getItem(key) || 'null') || {
    accounts:seedAccounts.map(a=>({...a})), products:seededProducts.map(p=>({...p})), sales:[], shifts:[], movements:[],
    orders:[{id:'LM1067', buyer:'user', address:'Chennai, Tamil Nadu', created:now(), total:15400,
      fulfillment:{vendor:'Placed'}, lines:seededProducts.slice(0,2).map(p=>({...p,qty:1}))}],
    events:[{at:now(),actor:'Sample data',kind:'Vendor application submitted',detail:'Sharma Kirana Store'}],
  };
  const publicAccount = a => a ? Object.fromEntries(Object.entries(a).filter(([k])=>k!=='proof')) : null;
  const sum = lines => lines.reduce((n,l)=>n+l.price*l.qty,0);
  const catalog = s => s.products.filter(p=>p.active && s.accounts.some(a=>a.id===p.vendor && a.status==='Approved'))
    .map(p=>({...p,store:s.accounts.find(a=>a.id===p.vendor).name}));
  const log = (s,a,kind,detail) => s.events.unshift({at:now(),actor:a.email,kind,detail});
  const demand = (condition,message) => { if(!condition) throw Error(message); };
  const proof = async (email,password) => {
    if(crypto.subtle){
      const bytes=await crypto.subtle.digest('SHA-256',new TextEncoder().encode(email+'\n'+password));
      return [...new Uint8Array(bytes)].map(n=>n.toString(16).padStart(2,'0')).join('');
    }
    throw Error('Registration requires localhost or HTTPS.');
  };
  const stock = (s,p,change,reference) => {
    demand(p && Number.isSafeInteger(change) && p.stock+change>=0,'Insufficient stock.');
    p.stock+=change;
    s.movements.unshift({vendor:p.vendor,name:p.name,change,reference,at:now()});
  };
  async function run(d) {
    const s=read();
    let a=s.accounts.find(x=>x.id===sessionStorage.getItem(session));
    if(!d){
      const data={me:publicAccount(a),catalog:catalog(s),demo:true};
      if(a?.status!=='Approved') return data;
      if(a.role==='admin') return {...data,accounts:s.accounts.filter(x=>x.role!=='admin').map(publicAccount),events:s.events,orders:s.orders};
      if(a.role==='user') return {...data,orders:s.orders.filter(o=>o.buyer===a.id)};
      return {...data,products:s.products.filter(p=>p.vendor===a.id),
        orders:s.orders.filter(o=>a.id in o.fulfillment).map(o=>{
          const lines=o.lines.filter(l=>l.vendor===a.id);
          return {...o,lines,total:sum(lines),fulfillment:{[a.id]:o.fulfillment[a.id]},tracking:{[a.id]:o.tracking?.[a.id]}};
        }),sales:s.sales.filter(x=>x.vendor===a.id),shifts:s.shifts.filter(x=>x.vendor===a.id),
        movements:s.movements.filter(x=>x.vendor===a.id)};
    }
    const requireRole = role => demand(a?.role===role && a.status==='Approved','Sign in with an approved account.');
    const save = value => {localStorage.setItem(key,JSON.stringify(s));return value;};
    if(d.action==='register'){
      const email=d.email.toLowerCase().trim();
      demand(['vendor','user'].includes(d.role) && !s.accounts.some(x=>x.email===email),'Choose a new email.');
      demand(d.password.length>=12,'Use a password with at least 12 characters.');
      const hashed=await proof(email,d.password);
      const latest=read();
      demand(!latest.accounts.some(x=>x.email===email),'Choose a new email.');
      latest.accounts.push({id:id(),role:d.role,email,name:d.name,phone:d.phone,details:d.details,
        status:'Pending',created:now(),reason:'',proof:hashed});
      localStorage.setItem(key,JSON.stringify(latest));
      return;
    }
    if(d.action==='login'){
      a=s.accounts.find(x=>x.role===d.role && x.email===d.email.toLowerCase().trim());
      const passwords={admin:'AdminDemo123!',vendor:'VendorDemo123!',user:'UserDemo123!'};
      demand(a && (a.proof ? a.proof===await proof(a.email,d.password) : passwords[a.id]===d.password),'Incorrect credentials for this portal.');
      sessionStorage.setItem(session,a.id);return;
    }
    if(d.action==='logout'){sessionStorage.removeItem(session);return;}
    if(d.action==='decision'){
      requireRole('admin');
      const account=s.accounts.find(x=>x.id===d.id && x.role!=='admin');
      const actions={Pending:['Approved','Rejected'],Rejected:['Approved'],Suspended:['Approved'],Approved:['Suspended']};
      demand(account && actions[account.status]?.includes(d.status),'Invalid status change.');
      demand(!['Rejected','Suspended'].includes(d.status)||d.reason.trim(),'Enter a reason.');
      Object.assign(account,{status:d.status,reason:d.reason});log(s,a,d.status,account.name);return save(account.id);
    }
    if(d.action==='order' || d.action==='sale'){
      const online=d.action==='order';requireRole(online?'user':'vendor');
      const list=online?s.orders:s.sales;
      const previous=list.find(o=>o.request===d.request && (online?o.buyer:o.vendor)===a.id);
      if(previous)return previous.id;
      const shift=s.shifts.find(x=>x.vendor===a.id && !x.closed);
      demand(online||shift,'Open a shift first.');
      const available=online?catalog(s):s.products.filter(p=>p.vendor===a.id&&p.active);
      demand(d.items.length>0,'Add items first.');
      const lines=d.items.map(item=>{
        const p=available.find(x=>x.id===item.id);
        demand(p && Number.isSafeInteger(item.qty) && item.qty>0 && item.qty<=p.stock,'An item is unavailable.');
        return {id:p.id,name:p.name,price:p.price,vendor:p.vendor,qty:item.qty,returned:0};
      });
      const sale={id:id(),lines,total:sum(lines),created:now(),request:d.request};
      if(online) Object.assign(sale,{buyer:a.id,address:d.address,
        fulfillment:Object.fromEntries(lines.map(l=>[l.vendor,'Placed']))});
      else {
        const received=d.method==='Cash'?d.received:sale.total;
        demand(Number.isSafeInteger(received)&&received>=sale.total,'Enter enough cash to cover the sale.');
        Object.assign(sale,{vendor:a.id,shift:shift.id,method:d.method,received,change:received-sale.total,refunds:[]});
      }
      for(const l of lines)stock(s,s.products.find(p=>p.id===l.id),-l.qty,sale.id);
      list.unshift(sale);log(s,a,online?'Order placed':'POS sale recorded',sale.id);return save(sale.id);
    }
    if(d.action==='cancel_order'){
      requireRole('user');
      const order=s.orders.find(o=>o.id===d.id&&o.buyer===a.id);
      demand(order && Object.values(order.fulfillment).every(x=>x==='Placed'),'This order cannot be cancelled.');
      for(const line of order.lines)stock(s,s.products.find(p=>p.id===line.id),line.qty,order.id);
      for(const vendor of Object.keys(order.fulfillment))order.fulfillment[vendor]='Cancelled';
      return save(order.id);
    }
    requireRole('vendor');
    const shift=s.shifts.find(x=>x.vendor===a.id && !x.closed);
    if(d.action==='product'){
      const p=d.id?s.products.find(x=>x.id===d.id && x.vendor===a.id):null;
      demand((!d.id || p) && Number.isSafeInteger(d.price) && d.price>0,'Enter valid product details.');
      const fields={name:d.name,category:d.category,price:d.price,barcode:d.barcode,active:d.active,description:d.description};
      if(p)Object.assign(p,fields);
      else s.products.push({...fields,id:id(),vendor:a.id,stock:d.stock,image:'📦'});
      return save();
    }
    if(d.action==='stock'){
      stock(s,s.products.find(p=>p.id===d.id&&p.vendor===a.id),d.change,d.reason);
      return save();
    }
    if(d.action==='fulfill'){
      const o=s.orders.find(x=>x.id===d.id && a.id in x.fulfillment);
      const steps={Placed:'Packed',Packed:'Shipped',Shipped:'Delivered'};
      demand(o && steps[o.fulfillment[a.id]]===d.status,'Invalid order status.');
      o.fulfillment[a.id]=d.status;
      if(d.status==='Shipped') (o.tracking??={})[a.id]=d.tracking;
      return save(o.id);
    }
    if(d.action==='open'){
      demand(!shift && Number.isSafeInteger(d.opening)&&d.opening>=0,'Enter valid opening cash.');
      s.shifts.unshift({id:id(),vendor:a.id,opening:d.opening,opened:now(),closed:null});
      return save();
    }
    if(d.action==='return'){
      const sale=s.sales.find(x=>x.vendor===a.id && x.id===d.id);
      const l=sale?.lines.find(x=>x.id===d.item);
      demand(shift && l && Number.isSafeInteger(d.qty) && d.qty>0 && d.qty<=l.qty-l.returned,'Invalid return.');
      l.returned+=d.qty;
      sale.refunds.push({item:l.name,qty:d.qty,amount:d.qty*l.price,shift:shift.id,reason:d.reason});
      if(d.restock)stock(s,s.products.find(p=>p.id===l.id),d.qty,sale.id);
      log(s,a,'POS return recorded',sale.id);
      return save(sale.id);
    }
    if(d.action==='close'){
      demand(shift && Number.isSafeInteger(d.counted)&&d.counted>=0,'Enter valid counted cash.');
      const cash=s.sales.filter(x=>x.vendor===a.id && x.method==='Cash');
      const expected=shift.opening+cash.filter(x=>x.shift===shift.id).reduce((n,x)=>n+x.total,0)-
        cash.flatMap(x=>x.refunds).filter(r=>r.shift===shift.id).reduce((n,r)=>n+r.amount,0);
      Object.assign(shift,{closed:now(),expected,counted:d.counted,difference:d.counted-expected});
      return save(shift.id);
    }
    throw Error('Unknown action.');
  }
  return {run};
})();
