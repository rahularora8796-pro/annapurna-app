{
/* ---------- config ---------- */
const CFG={url:"https://rndhuavcicbchteshmgz.supabase.co",key:"eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InJuZGh1YXZjaWNiY2h0ZXNobWd6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTU3MTIzNjgsImV4cCI6MjExMTI4ODM2OH0.552MhxJ8e8yn_wK7Xz61NPr6OL9Z6MQ0fFQGK5nEVWw",
  upiId:"",            /* apna UPI ID yahan daalo, jaise annapurna@okaxis. Khaali ho to UPI QR nahi dikhega */
  upiName:"Annapurna",
  reviewUrl:"https://www.google.com/maps/search/?api=1&query=Annapurna+Metro+Tower+Vijay+Nagar+Indore"};
const sb=window.supabase.createClient(CFG.url,CFG.key);

/* ---------- text ---------- */
const I={
 en:{sub:"Pure veg family restaurant & cafe · Metro Tower, Vijay Nagar",lang:"Hindi",tbl:"Table",modes:{kitchen:"Kitchen",floor:"Floor",owner:"Owner"},search:"Search dishes",jainOnly:"Jain only",jainAv:"Jain available",jain:"Jain",combo:"Combo deal",deal:"Deal",add:"Add",noDish:"No dishes match. Try another search or filter.",all:"All",how:"How should we make it?",regular:"Regular",jainDesc:"Jain: no onion, garlic, potato or ginger",added:n=>n+" added",dealQ:(a,b,p)=>`${a} added. Add ${b} for just ${p}?`,yes:"Yes, add",cart:"Your order",empty:"Add something. Your order goes straight to the kitchen.",subt:"Subtotal",gst:"GST 5%",total:"Total",place:"Send order to kitchen",placeMore:n=>`Add to my order (round ${n})`,moreNote:"These items join your table's bill. You pay once at the end.",sending:"Sending…",waiter:"Call waiter",water:"Water",bill:"Bill",status:"Order status",round:"Round",steps:["Sent","Cooking","Ready","Served"],more:b=>`Want something more? Tap Add on any dish in the menu, then "Add to my order". Bill so far ${b}.`,cartEmpty:"Your cart is empty",items:n=>n+(n>1?" items":" item"),view:"View order",running:"Order in progress",tSent:"Order sent to the kitchen",tWater:"Water is on the way",tWaiter:"A waiter is on the way",tReady:"Your food is ready",phone:"Mobile number (for points, optional)",pts:p=>`You earn ${p} Annapurna points on this bill. 100 points = ₹100 off.`,upi:"Pay by UPI",cash:"Pay at counter (cash / card)",openUpi:"Open UPI app",scan:"Scan with any UPI app",noUpi:"UPI payment is being set up. Please pay at the counter.",paid:"I have paid",thanks:"Thank you!",upiWait:"Staff is confirming your UPI payment.",cashWait:"Staff is bringing your bill.",ptsLater:"Points will be added to your number once payment is confirmed.",howFood:"How was the food?",revHelp:"Your review helps new guests find us.",review:"Review us on Google",fbPh:"Or tell us directly: what you liked, what we can improve",fbBtn:"Send feedback",fbOk:"Thanks for the feedback",badPhone:"Enter a valid 10-digit mobile number",badName:"Please enter your name",who:"Your name and mobile number",whoNote:"We need these for your order and bill. Points are added to this number.",yourName:"Your name",yourPhone:"Mobile number",offers:"Send me offers on WhatsApp",privacy:"We use your number only for your order, bill and points. We do not share it.",cont:"Continue and send order",asWho:(n,p)=>`Ordering as ${n} · ${p}`,change:"Change",ptsTo:p=>`Points will be added to ${p}.`,pickTable:"Select your table",pickNote:"The QR code on your table opens this page with your table already selected.",loading:"Loading…",err:"Something went wrong. Please try again.",
  staffLogin:"Staff login",email:"Email",password:"Password",signIn:"Log in",signUp:"Create account",logout:"Log out",checkEmail:"Account created. Open the confirmation email, then log in here.",notStaff:e=>`${e} is not added as staff yet. Ask the owner to add this email.`,claim:"Make me the owner",claimNote:"No owner is set up yet. The first person to claim becomes the owner.",guestLink:"Open guest menu",
  kTitle:"Kitchen board",kNote:"Orders older than 10 minutes turn red",orders:"orders",start:"Start cooking",ready:"Ready",noOrders:"No orders right now",fTitle:"Floor & waiters",calls:"Table calls",serve:"To serve",free:"Free",toServe:"Serve now",callN:{waiter:"Needs a waiter",paani:"Water",bill:"Bill / cash",upi:"Confirm UPI"},call:"call",ago:"ago",upiOk:"UPI received",cashOk:"Cash received",done:"Done",noCalls:"No calls",served:"Served",noReady:"Nothing ready from the kitchen",got:(t,a)=>`${a} received from ${t}`,cancel:"Cancel",
  oTabs:{dash:"Today",cust:"Customers",menu:"Menu",stock:"Stock",staff:"Staff",fb:"Feedback"},custH:n=>`${n} customers`,csv:"Download list (CSV)",lastVisit:"Last visit",offersCol:"Offers OK",noCust:"No customers yet",today:"Today",head:(s,h)=>`${s} in sales today. Busiest around ${h}.`,headNone:"No sales yet today.",bills:"Paid bills",avg:"Average bill",live:"Running on tables",members:"Loyalty members",hourly:"Sales by hour",top:"Best sellers",sold:"sold",mix:"How payments came in",cashCard:"Cash / card",comm:(s,c)=>`If this ${s} had come through Zomato/Swiggy, about ${c} would have gone in commission (at 25%).`,noBills:"No bills yet",loyal:"Top loyalty customers",visits:"visits",
  avail:"Available",price:"Price",save:"Save",saved:"Saved",stock:"Stock",qty:"Quantity",lowAt:"Alert below",unit:"Unit",item:"Item",addItem:"Add item",low:"Low",stockNote:"Update quantities after every delivery and at closing.",staffList:"Your staff",role:"Role",roles:{owner:"Owner",manager:"Manager",kitchen:"Kitchen",waiter:"Waiter"},addStaff:"Add staff",name:"Name",staffNote:"The person first creates an account on the staff login page with their email. Then add that email here.",notFound:"No account with this email yet. Ask them to create one on the staff login page first.",remove:"Remove",noFb:"No feedback yet"},
 hi:{sub:"शुद्ध शाकाहारी फैमिली रेस्टोरेंट और कैफ़े · मेट्रो टावर, विजय नगर",lang:"English",tbl:"टेबल",modes:{kitchen:"किचन",floor:"फ़्लोर",owner:"मालिक"},search:"डिश खोजें",jainOnly:"सिर्फ़ जैन",jainAv:"जैन उपलब्ध",jain:"जैन",combo:"कॉम्बो डील",deal:"डील",add:"जोड़ें",noDish:"कोई डिश नहीं मिली। दूसरा फ़िल्टर आज़माएँ।",all:"सब",how:"कैसे बनाएँ?",regular:"सामान्य",jainDesc:"जैन: बिना प्याज़, लहसुन, आलू, अदरक",added:n=>n+" जोड़ा गया",dealQ:(a,b,p)=>`${a} जोड़ा गया। ${b} सिर्फ़ ${p} में जोड़ें?`,yes:"हाँ, जोड़ें",cart:"आपका ऑर्डर",empty:"कुछ जोड़िए। ऑर्डर सीधा किचन जाएगा।",subt:"सबटोटल",gst:"जीएसटी 5%",total:"कुल",place:"ऑर्डर किचन भेजें",placeMore:n=>`मेरे ऑर्डर में जोड़ें (राउंड ${n})`,moreNote:"ये आइटम आपकी टेबल के बिल में जुड़ेंगे। पेमेंट आख़िर में एक बार।",sending:"भेज रहे हैं…",waiter:"वेटर बुलाएँ",water:"पानी",bill:"बिल",status:"ऑर्डर स्टेटस",round:"राउंड",steps:["भेजा","बन रहा है","तैयार","परोसा"],more:b=>`और कुछ चाहिए? मेन्यू में किसी भी डिश पर "जोड़ें" दबाएँ, फिर "मेरे ऑर्डर में जोड़ें"। अब तक का बिल ${b}।`,cartEmpty:"कार्ट खाली है",items:n=>n+" आइटम",view:"ऑर्डर देखें",running:"ऑर्डर चल रहा है",tSent:"ऑर्डर किचन पहुँच गया",tWater:"पानी आ रहा है",tWaiter:"वेटर आ रहा है",tReady:"आपका खाना तैयार है",phone:"मोबाइल नंबर (पॉइंट्स के लिए, ज़रूरी नहीं)",pts:p=>`इस बिल पर ${p} अन्नपूर्णा पॉइंट्स मिलेंगे। 100 पॉइंट्स = ₹100 की छूट।`,upi:"UPI से पे करें",cash:"काउंटर पर पे करें (कैश / कार्ड)",openUpi:"UPI ऐप खोलें",scan:"किसी भी UPI ऐप से स्कैन करें",noUpi:"UPI पेमेंट अभी सेट हो रहा है। कृपया काउंटर पर पे करें।",paid:"मैंने पे कर दिया",thanks:"धन्यवाद!",upiWait:"स्टाफ़ आपका UPI पेमेंट कन्फ़र्म कर रहा है।",cashWait:"स्टाफ़ बिल ला रहा है।",ptsLater:"पेमेंट कन्फ़र्म होते ही पॉइंट्स आपके नंबर पर जुड़ जाएँगे।",howFood:"खाना कैसा लगा?",revHelp:"आपका रिव्यू नए मेहमानों की मदद करता है।",review:"Google पर रिव्यू दें",fbPh:"या सीधे बताइए: क्या अच्छा लगा, क्या सुधारें",fbBtn:"फ़ीडबैक भेजें",fbOk:"फ़ीडबैक के लिए धन्यवाद",badPhone:"सही 10 अंकों का मोबाइल नंबर डालें",badName:"कृपया अपना नाम डालें",who:"आपका नाम और मोबाइल नंबर",whoNote:"ऑर्डर और बिल के लिए ये ज़रूरी है। पॉइंट्स इसी नंबर पर जुड़ेंगे।",yourName:"आपका नाम",yourPhone:"मोबाइल नंबर",offers:"मुझे WhatsApp पर ऑफ़र भेजें",privacy:"आपका नंबर सिर्फ़ ऑर्डर, बिल और पॉइंट्स के लिए है। हम इसे किसी से शेयर नहीं करते।",cont:"आगे बढ़ें और ऑर्डर भेजें",asWho:(n,p)=>`${n} · ${p} के नाम से ऑर्डर`,change:"बदलें",ptsTo:p=>`पॉइंट्स ${p} पर जुड़ेंगे।`,pickTable:"अपनी टेबल चुनें",pickNote:"आपकी टेबल का QR कोड यह पेज आपकी टेबल के साथ खोलता है।",loading:"लोड हो रहा है…",err:"कुछ गड़बड़ हुई। दोबारा कोशिश करें।",
  staffLogin:"स्टाफ़ लॉगिन",email:"ईमेल",password:"पासवर्ड",signIn:"लॉगिन",signUp:"अकाउंट बनाएँ",logout:"लॉगआउट",checkEmail:"अकाउंट बन गया। कन्फ़र्मेशन ईमेल खोलें, फिर यहाँ लॉगिन करें।",notStaff:e=>`${e} अभी स्टाफ़ में नहीं जुड़ा है। मालिक से यह ईमेल जुड़वाएँ।`,claim:"मुझे मालिक बनाएँ",claimNote:"अभी कोई मालिक सेट नहीं है। पहला व्यक्ति मालिक बनेगा।",guestLink:"गेस्ट मेन्यू खोलें",
  kTitle:"किचन बोर्ड",kNote:"10 मिनट से पुराना ऑर्डर लाल हो जाता है",orders:"ऑर्डर",start:"बनाना शुरू",ready:"तैयार",noOrders:"अभी कोई ऑर्डर नहीं",fTitle:"फ़्लोर और वेटर",calls:"टेबल कॉल",serve:"परोसना है",free:"खाली",toServe:"परोसें",callN:{waiter:"वेटर चाहिए",paani:"पानी",bill:"बिल / कैश",upi:"UPI कन्फ़र्म करें"},call:"कॉल",ago:"पहले",upiOk:"UPI मिल गया",cashOk:"कैश मिला",done:"हो गया",noCalls:"कोई कॉल नहीं",served:"परोस दिया",noReady:"किचन से कुछ तैयार नहीं",got:(t,a)=>`${t} से ${a} मिल गया`,cancel:"कैंसल",
  oTabs:{dash:"आज",cust:"ग्राहक",menu:"मेन्यू",stock:"स्टॉक",staff:"स्टाफ़",fb:"फ़ीडबैक"},custH:n=>`${n} ग्राहक`,csv:"लिस्ट डाउनलोड करें (CSV)",lastVisit:"आख़िरी विज़िट",offersCol:"ऑफ़र मंज़ूर",noCust:"अभी कोई ग्राहक नहीं",today:"आज",head:(s,h)=>`आज ${s} की बिक्री। सबसे ज़्यादा ${h} के आसपास।`,headNone:"आज अभी कोई बिक्री नहीं।",bills:"पेड बिल",avg:"औसत बिल",live:"टेबल पर चल रहा",members:"लॉयल्टी मेंबर",hourly:"घंटे के हिसाब से बिक्री",top:"सबसे ज़्यादा बिकने वाले",sold:"बिके",mix:"पेमेंट कैसे आया",cashCard:"कैश / कार्ड",comm:(s,c)=>`ये ${s} अगर Zomato/Swiggy से आता, तो 25% कमीशन के हिसाब से लगभग ${c} जाता।`,noBills:"अभी कोई बिल नहीं",loyal:"टॉप लॉयल्टी ग्राहक",visits:"विज़िट",
  avail:"उपलब्ध",price:"दाम",save:"सेव",saved:"सेव हो गया",stock:"स्टॉक",qty:"मात्रा",lowAt:"इससे कम पर अलर्ट",unit:"यूनिट",item:"आइटम",addItem:"आइटम जोड़ें",low:"कम",stockNote:"हर डिलीवरी के बाद और बंद करते समय मात्रा अपडेट करें।",staffList:"आपका स्टाफ़",role:"रोल",roles:{owner:"मालिक",manager:"मैनेजर",kitchen:"किचन",waiter:"वेटर"},addStaff:"स्टाफ़ जोड़ें",name:"नाम",staffNote:"व्यक्ति पहले स्टाफ़ लॉगिन पेज पर अपने ईमेल से अकाउंट बनाए। फिर वो ईमेल यहाँ जोड़ें।",notFound:"इस ईमेल का अकाउंट नहीं मिला। पहले स्टाफ़ लॉगिन पेज पर अकाउंट बनवाएँ।",remove:"हटाएँ",noFb:"अभी कोई फ़ीडबैक नहीं"}};

/* ---------- helpers ---------- */
const $=s=>document.querySelector(s);
const esc=v=>String(v??"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const rs=n=>"₹"+Math.round(n).toLocaleString("en-IN");
let CUST=null;try{CUST=JSON.parse(localStorage.getItem("annapurna-cust")||"null")}catch(e){}
const maskP=p=>p?p.slice(0,5)+" ••"+p.slice(-3):"";
const ui={lang:"en",mode:"guest",view:"kitchen",otab:"dash",table:"",cat:"all",q:"",jainOnly:false,cart:[],phone:"",status:{orders:[],pay_pending:false}};
try{const l=localStorage.getItem("annapurna-lang");if(l==="hi"||l==="en")ui.lang=l}catch(e){}
const t=()=>I[ui.lang];
let CATS=[],MENU=[],TABLES=[];const byId=id=>MENU.find(m=>m.id===id);
const nm=m=>m?(ui.lang==="hi"?m.name_hi:m.name_en):"";
const sum=items=>items.reduce((s,i)=>s+i.price*i.qty,0);
const mm=ms=>{const s=Math.max(0,Math.floor(ms/1000));return Math.floor(s/60)+":"+String(s%60).padStart(2,"0")};
const toastEl=$("#toast");let tt=0;
function toast(msg,act){toastEl.innerHTML=esc(msg)+(act?' <button type="button" id="tAct">'+esc(act.label)+'</button>':"");toastEl.classList.add("on");clearTimeout(tt);tt=setTimeout(()=>toastEl.classList.remove("on"),act?6000:2800);if(act)$("#tAct").onclick=()=>{act.fn();toastEl.classList.remove("on")}}
const fail=e=>{console.error(e);toast((e&&e.message)?e.message:t().err)};
const sheet=$("#sheet");
const openSheet=h=>{$("#sheetBox").innerHTML=h;sheet.classList.add("on")};
const closeSheet=()=>sheet.classList.remove("on");
sheet.addEventListener("click",e=>{if(e.target===sheet)closeSheet()});
document.addEventListener("keydown",e=>{if(e.key==="Escape")closeSheet()});
async function rpc(fn,args){const {data,error}=await sb.rpc(fn,args);if(error)throw error;return data}

/* ---------- guest ---------- */
function renderMenu(){const L=t(),hi=ui.lang==="hi";const avail=MENU.filter(m=>m.available);
  $("#chips").innerHTML=[["all",L.all,L.all]].concat(CATS.map(c=>[c.id,c.name_en,c.name_hi])).map(c=>`<button type="button" data-c="${esc(c[0])}" aria-pressed="${ui.cat===c[0]}">${esc(hi?c[2]:c[1])}</button>`).join("");
  const q=ui.q.trim().toLowerCase();
  const list=avail.filter(m=>(ui.cat==="all"||m.category_id===ui.cat)&&(!ui.jainOnly||m.jain>0)&&(!q||(m.name_en+" "+m.name_hi).toLowerCase().includes(q)));
  const cats=CATS.filter(c=>list.some(m=>m.category_id===c.id));
  $("#menu").innerHTML=cats.length?cats.map(c=>`<div class="sec"><h2>${esc(hi?c.name_hi:c.name_en)}</h2><div class="grid">${list.filter(m=>m.category_id===c.id).map(m=>`
    <article class="dish"><h3><span class="veg" title="Veg"></span>${esc(nm(m))}</h3>
    <div><div class="price">${rs(m.price)}</div><button class="add" type="button" data-add="${esc(m.id)}">${L.add}</button></div>
    <div class="tags">${m.jain===1?`<span class="tag j">${L.jainAv}</span>`:""}${m.pair_item_id?`<span class="tag">${L.combo}</span>`:""}</div></article>`).join("")}</div></div>`).join(""):`<p class="empty">${MENU.length?L.noDish:L.loading}</p>`}
function addToCart(id,jain,dealFrom){const m=byId(id),L=t();if(!m)return;const src=dealFrom?byId(dealFrom):null;const price=src?src.pair_price:m.price;
  const key=id+(jain?"-j":"")+(src?"-d":"");const ex=ui.cart.find(c=>c.key===key);if(ex)ex.qty++;else ui.cart.push({key,id,qty:1,price,jain:!!jain,dealFrom:src?src.id:null});renderCart();
  if(m.pair_item_id&&!src){const pm=byId(m.pair_item_id);if(pm&&pm.available){toast(L.dealQ(nm(m),nm(pm),rs(m.pair_price)),{label:L.yes,fn:()=>addToCart(pm.id,false,m.id)});return}}
  toast(L.added(nm(m)))}
function askAdd(id){const m=byId(id),L=t();if(!m)return;if(m.jain!==1)return addToCart(id,false);
  openSheet(`<h2>${esc(nm(m))}</h2><p class="note">${L.how}</p><label class="opt"><input type="radio" name="jv" value="0" checked> ${L.regular}</label><label class="opt"><input type="radio" name="jv" value="1"> <span class="jain">${L.jainDesc}</span></label><button class="big" type="button" id="jvOk">${L.add} · ${rs(m.price)}</button>`);
  $("#jvOk").onclick=()=>{const j=document.querySelector('input[name=jv]:checked').value==="1";closeSheet();addToCart(id,j)}}
const SI={new:0,cooking:1,ready:2,served:3};
function renderCart(){const L=t(),sub=sum(ui.cart),cnt=ui.cart.reduce((s,i)=>s+i.qty,0),mine=ui.status.orders,billSub=mine.reduce((s,o)=>s+o.subtotal,0);
  let h=`<div class="panel"><h2>${L.cart} · ${esc(ui.table)}</h2>${CUST?`<p class="note" style="margin:-4px 0 8px">${esc(L.asWho(CUST.name,maskP(CUST.phone)))} · <button type="button" id="whoBtn" style="border:0;background:none;color:var(--maroon);text-decoration:underline;padding:0;min-height:0;font-size:13px">${L.change}</button></p>`:""}`;
  h+=ui.cart.length?ui.cart.map((c,i)=>`<div class="line"><div>${esc(nm(byId(c.id)))}${c.jain?` <span class="jain">${L.jain}</span>`:""}${c.dealFrom?` <span class="tag">${L.deal}</span>`:""}</div>
    <div class="qty"><button type="button" data-dec="${i}" aria-label="−">−</button><span>${c.qty}</span><button type="button" data-inc="${i}" aria-label="+">+</button></div><div class="num">${rs(c.price*c.qty)}</div></div>`).join("")+
    `<div class="sum"><b>${L.total}</b><b class="num">${rs(sub)}</b></div><button class="big" type="button" id="placeBtn">${mine.length?L.placeMore(mine.length+1):L.place}</button>${mine.length?`<p class="note" style="margin:6px 0 0">${L.moreNote}</p>`:""}`:`<p class="empty">${L.empty}</p>`;
  h+=`<div class="quick"><button class="ghost" type="button" data-call="waiter">${L.waiter}</button><button class="ghost" type="button" data-call="paani">${L.water}</button><button class="ghost" type="button" id="billBtn"${mine.length?"":" disabled"}>${L.bill}</button></div>`;
  if(mine.length)h+=`<h3 style="font-size:16px">${L.status}</h3>`+mine.map(o=>`<div class="round"><div style="display:flex;justify-content:space-between"><b>${L.round} ${o.round}</b><span class="note">#${o.id}</span></div>
    <div class="note">${(o.items||[]).map(i=>esc(i.qty+"× "+nm(byId(i.item_id)))).join(", ")}</div><div class="steps">${L.steps.map((s,k)=>`<span class="${k<=SI[o.status]?"on":""}"></span>`).join("")}</div>
    <div class="stlab"><span>${L.steps[SI[o.status]]}</span><span>${rs(o.subtotal)}</span></div></div>`).join("")+`<p class="note" style="margin-top:10px">${L.more(rs(billSub))}</p>`;
  $("#cartcol").innerHTML=h+`</div>`;
  $("#cbL").textContent=cnt?`${L.items(cnt)} · ${rs(sub)}`:mine.length?`${L.running} · ${L.steps[SI[mine[mine.length-1].status]]}`:L.cartEmpty;
  $("#cbR").textContent=cnt||mine.length?L.view:""}
let lastReady=new Set();
async function loadStatus(){if(!ui.table)return;try{const s=await rpc("guest_table_status",{p_table:ui.table});
  const ready=new Set(s.orders.filter(o=>o.status==="ready").map(o=>o.id));for(const id of ready)if(!lastReady.has(id)){toast(t().tReady);break}lastReady=ready;
  ui.status=s;renderCart()}catch(e){console.error(e)}}
function whoSheet(then){const L=t();openSheet(`<h2>${L.who}</h2><p class="note">${L.whoNote}</p>
  <div style="display:grid;gap:8px;margin-top:8px"><label class="note" for="wName">${L.yourName}</label><input class="field" id="wName" autocomplete="name" maxlength="60" value="${esc(CUST?.name||"")}">
  <label class="note" for="wPhone">${L.yourPhone}</label><input class="field" id="wPhone" type="tel" inputmode="numeric" autocomplete="tel" maxlength="14" placeholder="98260 12345" value="${esc(CUST?.phone||"")}">
  <label class="opt" style="margin:4px 0"><input type="checkbox" id="wOffers" ${CUST?.offers?"checked":""}> ${L.offers}</label>
  <p class="note" style="margin:0">${L.privacy}</p><button class="big" type="button" id="wOk">${then?L.cont:L.save}</button></div>`);
  $("#wOk").onclick=()=>{const n=$("#wName").value.trim(),p=$("#wPhone").value.replace(/\D/g,"").replace(/^91(?=\d{10}$)/,"");
    if(n.length<2)return toast(L.badName);if(!/^[6-9]\d{9}$/.test(p))return toast(L.badPhone);
    CUST={name:n,phone:p,offers:$("#wOffers").checked};try{localStorage.setItem("annapurna-cust",JSON.stringify(CUST))}catch(e){}closeSheet();renderCart();if(then)then()}}
async function placeOrder(){if(!ui.cart.length)return;if(!CUST)return whoSheet(placeOrder);const b=$("#placeBtn");if(b){b.disabled=true;b.textContent=t().sending}
  try{await rpc("place_order",{p_table:ui.table,p_items:ui.cart.map(c=>({item_id:c.id,qty:c.qty,jain:c.jain,deal_from:c.dealFrom})),p_name:CUST.name,p_phone:CUST.phone,p_offers:!!CUST.offers});ui.cart=[];toast(t().tSent);await loadStatus()}
  catch(e){fail(e);renderCart()}}
async function call(kind){try{await rpc("guest_call",{p_table:ui.table,p_kind:kind});toast(kind==="paani"?t().tWater:t().tWaiter)}catch(e){fail(e)}}
function billSheet(){const L=t(),mine=ui.status.orders,sub=mine.reduce((s,o)=>s+o.subtotal,0),tot=Math.round(sub),pts=Math.floor(tot/100)*5;
  openSheet(`<h2>${L.bill} · ${esc(ui.table)}</h2>${mine.map(o=>(o.items||[]).map(i=>`<div class="line" style="grid-template-columns:1fr auto"><span>${esc(i.qty+"× "+nm(byId(i.item_id)))}${i.jain?` <span class="jain">${L.jain}</span>`:""}</span><span class="num">${rs(i.price*i.qty)}</span></div>`).join("")).join("")}
  <div class="sum"><b>${L.total}</b><b class="num">${rs(tot)}</b></div>
  <p class="note">${L.pts(pts)} ${CUST?esc(L.ptsTo(maskP(CUST.phone))):""}</p><div id="payArea" style="display:grid;gap:8px"><button class="big" type="button" id="upiBtn">${L.upi} · ${rs(tot)}</button><button class="ghost" type="button" id="cashBtn">${L.cash}</button></div>`);
  const getPh=()=>CUST?CUST.phone:"";
  $("#upiBtn").onclick=()=>{const ph=getPh();if(ph===null)return;
    if(!CFG.upiId){$("#payArea").innerHTML=`<p>${L.noUpi}</p><button class="big" type="button" id="cashBtn2">${L.cash}</button>`;$("#cashBtn2").onclick=()=>requestPay("cash",ph);return}
    const link=`upi://pay?pa=${encodeURIComponent(CFG.upiId)}&pn=${encodeURIComponent(CFG.upiName)}&am=${tot.toFixed(2)}&cu=INR&tn=${encodeURIComponent("Annapurna "+ui.table)}`;
    let svg="";try{const q=qrcode(0,"M");q.addData(link);q.make();svg=q.createSvgTag({cellSize:5,margin:2})}catch(e){}
    $("#payArea").innerHTML=`<div class="qr">${svg}</div><p style="text-align:center;margin:0"><b>${rs(tot)}</b> · ${esc(CFG.upiId)}</p><p class="note" style="text-align:center">${L.scan}</p><a class="ghost" style="text-align:center;text-decoration:none;display:block" href="${esc(link)}">${L.openUpi}</a><button class="big" type="button" id="paidBtn">${L.paid}</button>`;
    $("#paidBtn").onclick=()=>requestPay("upi",ph)};
  $("#cashBtn").onclick=()=>{const ph=getPh();if(ph!==null)requestPay("cash",ph)}}
async function requestPay(method,ph){const L=t();try{await rpc("request_payment",{p_table:ui.table,p_method:method,p_phone:ph||""})}catch(e){return fail(e)}
  openSheet(`<h2>${L.thanks}</h2><p>${method==="upi"?L.upiWait:L.cashWait} ${ph?L.ptsLater:""}</p><h3 style="font-size:18px;margin-top:14px">${L.howFood}</h3><p class="note">${L.revHelp}</p>
  <a class="big" style="display:block;text-align:center;text-decoration:none;font-family:var(--h)" href="${esc(CFG.reviewUrl)}" target="_blank" rel="noopener">${L.review}</a>
  <textarea class="field" id="fb" rows="3" style="margin-top:10px" placeholder="${esc(L.fbPh)}"></textarea><button class="ghost" type="button" id="fbBtn" style="margin-top:8px;width:100%">${L.fbBtn}</button>`);
  $("#fbBtn").onclick=async()=>{const m=$("#fb").value.trim();closeSheet();if(m){try{await rpc("submit_feedback",{p_table:ui.table,p_message:m});toast(L.fbOk)}catch(e){fail(e)}}}}
function renderPick(){const L=t();$("#cartcol").innerHTML="";$("#menu").innerHTML="";$("#chips").innerHTML="";
  $("#pick").innerHTML=`<div class="panel"><h2>${L.pickTable}</h2><p class="note">${L.pickNote}</p><div class="floor">${TABLES.map(x=>`<button class="tbl" type="button" data-pick="${esc(x)}"><b>${esc(x)}</b></button>`).join("")}</div></div>`}

/* ---------- staff ---------- */
const S={user:null,role:null,name:"",orders:[],calls:[],pays:[],staff:[],stock:[],fb:[],cust:[]};
const VIEWS={owner:["kitchen","floor","owner"],manager:["kitchen","floor","owner"],kitchen:["kitchen"],waiter:["floor"]};
async function loadStaffData(){if(!S.role)return;const day=new Date();day.setHours(0,0,0,0);
  const [o,c,p]=await Promise.all([
    sb.from("orders").select("id,table_no,round,status,paid,subtotal,created_at,customer_name,order_items(id,item_id,name_en,name_hi,qty,price,jain,is_deal,station,done)").eq("paid",false).neq("status","cancelled").order("id"),
    sb.from("calls").select("*").is("resolved_at",null).order("id"),
    sb.from("payments").select("*").gte("created_at",day.toISOString()).order("id")]);
  for(const r of [o,c,p])if(r.error)throw r.error;S.orders=o.data;S.calls=c.data;S.pays=p.data;
  if(["owner","manager"].includes(S.role)){const [st,sk,fb,cu]=await Promise.all([sb.from("staff").select("*").order("created_at"),sb.from("stock_items").select("*").order("id"),sb.from("feedback").select("*").order("id",{ascending:false}).limit(30),sb.from("customers").select("*").order("last_visit",{ascending:false,nullsFirst:false}).order("created_at",{ascending:false}).limit(2000)]);
    S.staff=st.data||[];S.stock=sk.data||[];S.fb=fb.data||[];S.cust=cu.data||[]}}
let refreshT=0;const refresh=()=>{clearTimeout(refreshT);refreshT=setTimeout(async()=>{try{await loadStaffData();renderStaff()}catch(e){fail(e)}},300)};
let channel=null;
function subscribe(){if(channel)return;channel=sb.channel("annapurna-live");["orders","order_items","calls","payments"].forEach(tb=>channel.on("postgres_changes",{event:"*",schema:"public",table:tb},refresh));channel.subscribe()}
const iname=i=>ui.lang==="hi"?i.name_hi:i.name_en;
function renderKitchen(){const L=t(),hi=ui.lang==="hi",STN={hot:["Hot kitchen","हॉट किचन"],sp:["Sandwich & pizza","सैंडविच और पिज़्ज़ा"],bev:["Beverage counter","बेवरेज काउंटर"]};
  const live=S.orders.filter(o=>o.status==="new"||o.status==="cooking");
  $("#kboard").innerHTML=Object.keys(STN).map(st=>{const tk=live.filter(o=>o.order_items.some(i=>i.station===st&&!i.done));
    return `<div class="kcol"><h2>${STN[st][hi?1:0]}<span class="note">${tk.length} ${L.orders}</span></h2>${tk.length?tk.map(o=>{const its=o.order_items.filter(i=>i.station===st&&!i.done),t0=new Date(o.created_at).getTime(),age=Date.now()-t0;
      return `<div class="ticket ${o.status==="cooking"?"cook":""} ${age>6e5?"late":""}"><header><span>${esc(o.table_no)} · ${L.round} ${o.round}${o.customer_name?" · "+esc(o.customer_name):""}</span><span class="timer" data-t="${t0}">${mm(age)}</span></header>
      <ul>${its.map(i=>`<li><b>${i.qty}×</b> ${esc(iname(i))}${i.jain?` <span class="jain">${L.jain.toUpperCase()}</span>`:""}</li>`).join("")}</ul>
      ${o.status==="new"?`<button class="ghost" type="button" data-start="${o.id}">${L.start}</button>`:`<button class="big" type="button" data-ready="${o.id}" data-st="${st}">${L.ready}</button>`}</div>`}).join(""):`<p class="empty">${L.noOrders}</p>`}</div>`}).join("")}
function renderFloor(){const L=t();
  $("#floorMap").innerHTML=TABLES.map(tb=>{const os=S.orders.filter(o=>o.table_no===tb),cl=S.calls.filter(c=>c.table_no===tb);
    const cls=cl.some(c=>c.kind==="bill"||c.kind==="upi")?"bill":os.some(o=>o.status==="ready")?"ready":os.length?"busy":"";
    const lab=cls==="bill"?L.bill:cls==="ready"?L.toServe:os.length?rs(os.reduce((s,o)=>s+o.subtotal,0)):L.free;
    const who=os.find(o=>o.customer_name)?.customer_name;return `<div class="tbl ${cls}"><b>${esc(tb)}</b>${who?`<div class="note">${esc(who)}</div>`:""}<span class="note">${lab}</span>${cl.length?`<div class="note">${cl.length} ${L.call}</div>`:""}</div>`}).join("");
  $("#callList").innerHTML=S.calls.length?S.calls.map(c=>{const t0=new Date(c.created_at).getTime();return `<div class="item"><span><b>${esc(c.table_no)}</b> · ${L.callN[c.kind]}${c.amount?" · "+rs(c.amount):""} <span class="note"><span class="timer" data-t="${t0}">${mm(Date.now()-t0)}</span> ${L.ago}</span></span>
    <span style="display:flex;gap:6px;flex-wrap:wrap">${c.kind==="upi"||c.kind==="bill"?`<button class="big" style="width:auto" type="button" data-settle="${esc(c.table_no)}" data-m="upi">${L.upiOk}</button><button class="big" style="width:auto" type="button" data-settle="${esc(c.table_no)}" data-m="cash">${L.cashOk}</button>`:`<button class="ghost" type="button" data-done="${c.id}">${L.done}</button>`}</span></div>`}).join(""):`<p class="empty">${L.noCalls}</p>`;
  const rd=S.orders.filter(o=>o.status==="ready");
  $("#serveList").innerHTML=rd.length?rd.map(o=>`<div class="item"><span><b>${esc(o.table_no)}</b> · ${o.order_items.map(i=>esc(i.qty+"× "+iname(i))).join(", ")}</span><button class="ghost" type="button" data-serve="${o.id}">${L.served}</button></div>`).join(""):`<p class="empty">${L.noReady}</p>`}
function renderOwner(){const L=t(),hi=ui.lang==="hi";
  const tabs=Object.entries(L.oTabs).map(([k,v])=>`<button type="button" data-otab="${k}" aria-pressed="${ui.otab===k}">${v}</button>`).join("");
  let h=`<div class="chips" style="padding-top:0">${tabs}</div>`;
  if(ui.otab==="dash"){const P=S.pays,sales=P.reduce((s,p)=>s+p.total,0),n=P.length,avg=n?sales/n:0,upi=P.filter(p=>p.method==="upi").reduce((s,p)=>s+p.total,0),qty={};
    P.forEach(p=>(p.items||[]).forEach(i=>qty[i.item_id]=(qty[i.item_id]||0)+i.qty));
    const top=Object.entries(qty).sort((a,b)=>b[1]-a[1]).slice(0,6),tmax=top.length?top[0][1]:1,hrs=[];
    for(let x=0;x<24;x++)hrs.push([x,P.filter(p=>new Date(p.created_at).getHours()===x).reduce((s,p)=>s+p.total,0)]);
    const busy=hrs.filter(x=>x[1]),hmax=Math.max(1,...hrs.map(x=>x[1])),peak=hrs.reduce((a,b)=>b[1]>a[1]?b:a,[0,0]);
    const live=S.orders.reduce((s,o)=>s+o.subtotal,0),hl=x=>x===0?"12 am":x<12?x+" am":x===12?"12 pm":(x-12)+" pm";
    h+=`<div class="hero"><span class="note">${L.today}, ${new Date().toLocaleDateString(hi?"hi-IN":"en-IN",{day:"numeric",month:"long"})}</span><h2>${n?L.head(rs(sales),hl(peak[0])):L.headNone}</h2>
    <div class="kpis"><div class="kpi"><span>${L.bills}</span><b>${n}</b></div><div class="kpi"><span>${L.avg}</span><b>${rs(avg)}</b></div><div class="kpi"><span>${L.live}</span><b>${rs(live)}</b></div><div class="kpi"><span>${L.members}</span><b>${S.cust.length}</b></div></div></div>
    <div class="two"><div class="panel"><h2>${L.hourly}</h2><div class="rows">${busy.map(([x,v])=>`<div class="row"><span>${hl(x)}</span><div class="track"><div class="fill m" style="width:${v/hmax*100}%"></div></div><span class="num">${rs(v)}</span></div>`).join("")||`<p class="empty">${L.noBills}</p>`}</div></div>
    <div class="panel"><h2>${L.top}</h2><div class="rows">${top.map(([id,q])=>`<div class="row"><span>${esc(nm(byId(id))||id)}</span><div class="track"><div class="fill" style="width:${q/tmax*100}%"></div></div><span class="num">${q} ${L.sold}</span></div>`).join("")||`<p class="empty">${L.noBills}</p>`}</div>
    <h2 style="margin-top:18px">${L.mix}</h2><div class="split"><div style="width:${sales?upi/sales*100:0}%;background:var(--maroon)"></div><div style="flex:1;background:var(--marigold)"></div></div>
    <div class="stlab"><span>UPI ${rs(upi)}</span><span>${L.cashCard} ${rs(sales-upi)}</span></div>${sales?`<p class="note">${L.comm(rs(sales),rs(sales*.25))}</p>`:""}</div></div>
    <div class="two"><div class="panel"><h2>${L.loyal}</h2>${[...S.cust].sort((a,b)=>b.points-a.points).slice(0,8).map(c=>`<div class="item"><span>${esc(c.name||"")} <span class="note">${esc(maskP(c.phone))}</span></span><span class="note">${c.visits} ${L.visits} · <b>${c.points} pts</b></span></div>`).join("")||`<p class="empty">–</p>`}</div>
    <div class="panel"><h2>${L.stock}</h2>${S.stock.filter(s=>Number(s.qty)<=Number(s.low_at)&&Number(s.low_at)>0).map(s=>`<div class="item"><span>${esc(hi?s.name_hi:s.name_en)}</span><span class="tag" style="background:#fde2e2;color:#a11">${L.low}: ${esc(s.qty)} ${esc(s.unit)}</span></div>`).join("")||`<p class="empty">✓</p>`}</div></div>`}
  else if(ui.otab==="cust"){h+=`<div class="panel"><div class="vtitle" style="margin-bottom:8px"><h2>${L.custH(S.cust.length)}</h2><button class="ghost" type="button" id="csvBtn"${S.cust.length?"":" disabled"}>${L.csv}</button></div>
    <div class="scroll"><table style="width:100%;border-collapse:collapse;font-size:14px" class="stack"><thead><tr style="text-align:left"><th>${L.name}</th><th>${L.yourPhone}</th><th>${L.visits}</th><th>Points</th><th>${L.lastVisit}</th><th>${L.offersCol}</th></tr></thead><tbody>
    ${S.cust.map(c=>`<tr style="border-top:1px solid var(--line)"><td style="padding:8px 4px">${esc(c.name||"–")}</td><td><a href="tel:+91${esc(c.phone)}">${esc(c.phone)}</a></td><td class="num">${c.visits}</td><td class="num">${c.points}</td><td>${c.last_visit?new Date(c.last_visit).toLocaleDateString("en-IN"):"–"}</td><td>${c.offers_ok?"✓":"–"}</td></tr>`).join("")||`<tr><td colspan="6" class="empty">${L.noCust}</td></tr>`}</tbody></table></div></div>`}
  else if(ui.otab==="menu"){h+=CATS.map(c=>`<div class="panel" style="margin-bottom:12px"><h2>${esc(hi?c.name_hi:c.name_en)}</h2>${MENU.filter(m=>m.category_id===c.id).map(m=>`<div class="item"><label style="display:flex;gap:8px;align-items:center"><input type="checkbox" data-av="${esc(m.id)}" ${m.available?"checked":""} style="width:20px;height:20px;accent-color:var(--maroon)"> ${esc(nm(m))}</label>
    <span style="display:flex;gap:6px;align-items:center">₹<input class="field" style="width:90px;min-height:40px" type="number" min="1" value="${m.price}" data-pr="${esc(m.id)}" aria-label="${L.price}"></span></div>`).join("")}</div>`).join("")}
  else if(ui.otab==="stock"){h+=`<div class="panel"><h2>${L.stock}</h2><p class="note">${L.stockNote}</p>${S.stock.map(s=>`<div class="item"><span style="flex:1 1 140px">${esc(hi?s.name_hi:s.name_en)} <span class="note">(${esc(s.unit)})</span>${Number(s.low_at)>0&&Number(s.qty)<=Number(s.low_at)?` <span class="tag" style="background:#fde2e2;color:#a11">${L.low}</span>`:""}</span>
    <label class="note">${L.qty} <input class="field" style="width:90px;min-height:40px" type="number" step="0.1" min="0" value="${esc(s.qty)}" data-sq="${s.id}"></label><label class="note">${L.lowAt} <input class="field" style="width:90px;min-height:40px" type="number" step="0.1" min="0" value="${esc(s.low_at)}" data-sl="${s.id}"></label><button class="ghost" type="button" data-ssave="${s.id}">${L.save}</button></div>`).join("")}
    <h3 style="font-size:16px;margin-top:14px">${L.addItem}</h3><div class="tools" style="margin-top:8px"><input class="field" id="niName" placeholder="${L.item}" style="flex:2 1 160px"><input class="field" id="niUnit" placeholder="${L.unit} (kg, L, pcs)" style="flex:1 1 100px"><button class="big" style="width:auto" type="button" id="niAdd">${L.addItem}</button></div></div>`}
  else if(ui.otab==="staff"){h+=`<div class="two" style="margin-top:0"><div class="panel"><h2>${L.staffList}</h2>${S.staff.map(s=>`<div class="item"><span>${esc(s.name)} <span class="note">· ${L.roles[s.role]}</span></span>${s.role!=="owner"&&S.role==="owner"?`<button class="ghost" type="button" data-rm="${esc(s.user_id)}">${L.remove}</button>`:""}</div>`).join("")}</div>
    ${S.role==="owner"?`<div class="panel"><h2>${L.addStaff}</h2><p class="note">${L.staffNote}</p><div style="display:grid;gap:8px"><input class="field" id="sfEmail" type="email" placeholder="${L.email}"><input class="field" id="sfName" placeholder="${L.name}"><select class="field" id="sfRole">${["manager","kitchen","waiter"].map(r=>`<option value="${r}">${L.roles[r]}</option>`).join("")}</select><button class="big" type="button" id="sfAdd">${L.addStaff}</button></div></div>`:""}</div>`}
  else{h+=`<div class="panel"><h2>${L.oTabs.fb}</h2>${S.fb.map(f=>`<div class="item" style="display:block"><div>${esc(f.message)}</div><div class="note">${esc(f.table_no||"")} · ${new Date(f.created_at).toLocaleString("en-IN")}</div></div>`).join("")||`<p class="empty">${L.noFb}</p>`}</div>`}
  $("#ownerBox").innerHTML=h}
function renderLogin(msg){const L=t();$("#loginBox").innerHTML=`<div class="panel" style="max-width:420px;margin:24px auto"><h2>${L.staffLogin}</h2>${msg?`<p>${esc(msg)}</p>`:""}
  ${S.user?(S.claimable?`<p class="note">${L.claimNote}</p><input class="field" id="ownName" placeholder="${L.name}" style="margin-bottom:8px"><button class="big" type="button" id="claimBtn">${L.claim}</button>`:"")+`<button class="ghost" type="button" id="logoutBtn2" style="margin-top:8px;width:100%">${L.logout}</button>`:
  `<form id="loginForm" style="display:grid;gap:8px"><input class="field" id="lgEmail" type="email" autocomplete="username" placeholder="${L.email}" required><input class="field" id="lgPass" type="password" autocomplete="current-password" placeholder="${L.password}" required minlength="6">
  <button class="big" type="submit">${L.signIn}</button><button class="ghost" type="button" id="signUpBtn">${L.signUp}</button></form>`}
  <p class="note" style="margin-top:12px"><a href="./">${L.guestLink}</a></p></div>`}
async function afterAuth(){const {data:{session}}=await sb.auth.getSession();S.user=session?.user||null;S.role=null;
  if(!S.user)return renderStaff();
  try{S.role=await rpc("my_role")}catch(e){S.role=null}
  if(!S.role){if(S.claimable!==false)S.claimable=true; /* claim_owner itself refuses once an owner exists */
    renderStaff(t().notStaff(S.user.email));return}
  if(!VIEWS[S.role].includes(ui.view))ui.view=VIEWS[S.role][0];
  try{await loadStaffData()}catch(e){fail(e)}subscribe();renderStaff()}
function renderStaff(msg){const L=t();const logged=S.user&&S.role;
  $("#staffTabs").innerHTML=logged?VIEWS[S.role].map(v=>`<button role="tab" data-v="${v}" aria-selected="${ui.view===v}">${L.modes[v]}</button>`).join("")+`<button type="button" id="logoutBtn" style="margin-left:auto">${L.logout}</button>`:"";
  $("#loginBox").style.display=logged?"none":"";if(!logged)renderLogin(msg);
  ["kitchen","floor","owner"].forEach(v=>$("#v-"+v).classList.toggle("on",!!logged&&ui.view===v));
  if(!logged)return;
  $("#kTitle").textContent=L.kTitle;$("#kNote").textContent=L.kNote;$("#fTitle").textContent=L.fTitle;$("#callsH").textContent=L.calls;$("#serveH").textContent=L.serve;
  if(ui.view==="kitchen")renderKitchen();else if(ui.view==="floor")renderFloor();else renderOwner()}

/* ---------- shell ---------- */
function render(){const L=t();document.documentElement.lang=ui.lang;$("#sub").textContent=L.sub;$("#langBtn").textContent=L.lang;
  $("#guestBox").style.display=ui.mode==="guest"?"":"none";$("#staffBox").style.display=ui.mode==="staff"?"":"none";$("#tableTag").style.display=ui.mode==="guest"&&ui.table?"":"none";
  if(ui.mode==="guest"){$("#tLab").textContent=L.tbl+" "+ui.table.replace("T","");$("#q").placeholder=L.search;$("#jainLab").textContent=L.jainOnly;
    $("#guestMain").style.display=ui.table?"":"none";$("#pick").style.display=ui.table?"none":"";if(ui.table){renderMenu();renderCart()}else renderPick()}
  else renderStaff()}
$("#langBtn").onclick=()=>{ui.lang=ui.lang==="en"?"hi":"en";try{localStorage.setItem("annapurna-lang",ui.lang)}catch(e){}render()};
$("#q").oninput=e=>{ui.q=e.target.value;renderMenu()};
$("#jainOnly").onchange=e=>{ui.jainOnly=e.target.checked;renderMenu()};
$("#cartbar").onclick=()=>$("#cartcol").scrollIntoView({behavior:"smooth"});
document.addEventListener("submit",async e=>{if(e.target.id!=="loginForm")return;e.preventDefault();
  const {error}=await sb.auth.signInWithPassword({email:$("#lgEmail").value.trim(),password:$("#lgPass").value});if(error)return fail(error)});
document.addEventListener("change",async e=>{const d=e.target.dataset;
  try{if(d.av){const v=e.target.checked;const {error}=await sb.from("menu_items").update({available:v}).eq("id",d.av);if(error)throw error;byId(d.av).available=v;toast(t().saved)}
  else if(d.pr){const v=Math.round(Number(e.target.value));if(!(v>0))return;const {error}=await sb.from("menu_items").update({price:v}).eq("id",d.pr);if(error)throw error;byId(d.pr).price=v;toast(t().saved)}}catch(err){fail(err)}});
document.addEventListener("click",async e=>{const b=e.target.closest("button");if(!b)return;const d=b.dataset;
  try{
  if(d.c){ui.cat=d.c;renderMenu()}else if(d.add)askAdd(d.add)
  else if(d.inc){ui.cart[+d.inc].qty++;renderCart()}
  else if(d.dec){const c=ui.cart[+d.dec];c.qty--;if(c.qty<1)ui.cart.splice(+d.dec,1);renderCart()}
  else if(d.call)await call(d.call);else if(b.id==="placeBtn")await placeOrder();else if(b.id==="billBtn")billSheet()
  else if(b.id==="whoBtn")whoSheet()
  else if(b.id==="csvBtn"){const rows=[["Name","Mobile","Visits","Points","Last visit","Offers OK","First seen"]].concat(S.cust.map(c=>[c.name||"",c.phone,c.visits,c.points,c.last_visit||"",c.offers_ok?"yes":"no",c.created_at]));const csv=rows.map(r=>r.map(v=>`"${String(v).replace(/"/g,'""')}"`).join(",")).join("\n");const a=document.createElement("a");a.href=URL.createObjectURL(new Blob(["\ufeff"+csv],{type:"text/csv"}));a.download="annapurna-customers.csv";document.body.appendChild(a);a.click();a.remove()}
  else if(d.pick){ui.table=d.pick;history.replaceState(null,"","?table="+encodeURIComponent(d.pick));render();loadStatus()}
  else if(d.v){ui.view=d.v;history.replaceState(null,"",location.pathname+location.search+"#"+d.v);renderStaff()}
  else if(d.otab){ui.otab=d.otab;renderOwner()}
  else if(d.start){await rpc("kitchen_start",{p_order:+d.start});refresh()}
  else if(d.ready){await rpc("kitchen_ready",{p_order:+d.ready,p_station:d.st});refresh()}
  else if(d.done){await rpc("resolve_call",{p_call:+d.done});refresh()}
  else if(d.serve){await rpc("serve_order",{p_order:+d.serve});refresh()}
  else if(d.settle){b.disabled=true;const tot=await rpc("settle_table",{p_table:d.settle,p_method:d.m});toast(t().got(d.settle,rs(tot)));refresh()}
  else if(d.ssave){const id=+d.ssave;const q=Number($(`[data-sq="${id}"]`).value),l=Number($(`[data-sl="${id}"]`).value);const {error}=await sb.from("stock_items").update({qty:q,low_at:l,updated_at:new Date().toISOString()}).eq("id",id);if(error)throw error;toast(t().saved);await loadStaffData();renderOwner()}
  else if(b.id==="niAdd"){const n=$("#niName").value.trim(),u=$("#niUnit").value.trim();if(!n||!u)return;const {error}=await sb.from("stock_items").insert({name_en:n,name_hi:n,unit:u});if(error)throw error;await loadStaffData();renderOwner()}
  else if(b.id==="sfAdd"){const r=await rpc("add_staff",{p_email:$("#sfEmail").value,p_name:$("#sfName").value,p_role:$("#sfRole").value});toast(r==="ok"?t().saved:t().notFound);await loadStaffData();renderOwner()}
  else if(d.rm){await rpc("remove_staff",{p_user:d.rm});await loadStaffData();renderOwner()}
  else if(b.id==="signUpBtn"){const email=$("#lgEmail").value.trim(),password=$("#lgPass").value;if(!email||password.length<6)return toast(t().password+" ≥ 6");
    const {data,error}=await sb.auth.signUp({email,password,options:{emailRedirectTo:location.origin+location.pathname+"#staff"}});if(error)throw error;if(data.session)afterAuth();else renderLogin(t().checkEmail)}
  else if(b.id==="claimBtn"){const ok=await rpc("claim_owner",{p_name:$("#ownName").value});if(ok)afterAuth();else{S.claimable=false;renderStaff(t().notStaff(S.user.email))}}
  else if(b.id==="logoutBtn"||b.id==="logoutBtn2"){await sb.auth.signOut();if(channel){sb.removeChannel(channel);channel=null}S.user=null;S.role=null;renderStaff()}
  }catch(err){fail(err);b.disabled=false}});
setInterval(()=>document.querySelectorAll(".timer").forEach(el=>el.textContent=mm(Date.now()-(+el.dataset.t))),1000);

async function boot(){const p=new URLSearchParams(location.search),h=location.hash.slice(1);
  ui.mode=["staff","kitchen","floor","owner"].includes(h)||p.has("staff")?"staff":"guest";if(["kitchen","floor","owner"].includes(h))ui.view=h;
  const tq=(p.get("table")||"").toUpperCase();
  try{const [c,m,tb]=await Promise.all([sb.from("categories").select("*").order("sort"),sb.from("menu_items").select("*").order("sort"),sb.from("restaurant_tables").select("*").order("sort")]);
    for(const r of [c,m,tb])if(r.error)throw r.error;CATS=c.data;MENU=m.data;TABLES=tb.data.map(x=>x.table_no)}catch(e){fail(e)}
  const tn=/^\d+$/.test(tq)?"T"+tq:tq;ui.table=TABLES.includes(tn)?tn:"";
  render();
  if(ui.mode==="guest"){loadStatus();setInterval(loadStatus,5000)}
  else{sb.auth.onAuthStateChange(ev=>{if(ev==="SIGNED_IN"||ev==="SIGNED_OUT")afterAuth()});afterAuth();setInterval(()=>{if(S.role)refresh()},20000)}}
boot();
}
