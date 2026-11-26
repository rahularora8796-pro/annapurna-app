{
/* ---------- config ---------- */
const CFG={url:"https://rndhuavcicbchteshmgz.supabase.co",key:"eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InJuZGh1YXZjaWNiY2h0ZXNobWd6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTU3MTIzNjgsImV4cCI6MjExMTI4ODM2OH0.552MhxJ8e8yn_wK7Xz61NPr6OL9Z6MQ0fFQGK5nEVWw",
  reviewUrl:"https://www.google.com/maps/search/?api=1&query=Annapurna+Metro+Tower+Vijay+Nagar+Indore",
  mapsUrl:"https://www.google.com/maps/search/?api=1&query=Metro+Tower+Vijay+Nagar+Indore"};
const sb=window.supabase.createClient(CFG.url,CFG.key);

/* ---------- text ---------- */
const I={
 en:{sub:"Pure veg family restaurant & cafe · Metro Tower, Vijay Nagar",lang:"Hindi",tbl:"Table",modes:{kitchen:"Kitchen",floor:"Floor",owner:"Dashboard"},
  heroT:"Pure veg cafe & family restaurant",heroS:"Sandwiches, pizza, Maggi, shakes and cold coffee at Metro Tower, Vijay Nagar.",book:"Book a table",seeMenu:"See menu",directions:"Directions",callUs:"Call",waUs:"WhatsApp",install:"Install app",iosInstall:"To install: tap Share, then Add to Home Screen.",hours:(a,b)=>`Open ${a} – ${b}`,atTable:"Already at Annapurna? Scan the QR code on your table to order from your phone.",browseNote:"To order, scan the QR code on your table.",
  search:"Search dishes",jainOnly:"Jain only",jainAv:"Jain available",jain:"Jain",combo:"Combo deal",deal:"Deal",add:"Add",noDish:"No dishes match. Try another search or filter.",all:"All",how:"How should we make it?",regular:"Regular",jainDesc:"Jain: no onion, garlic, potato or ginger",added:n=>n+" added",dealQ:(a,b,p)=>`${a} added. Add ${b} for just ${p}?`,yes:"Yes, add",cart:"Your order",empty:"Add something. Your order goes straight to the kitchen.",total:"Total",place:"Send order to kitchen",placeMore:n=>`Add to my order (round ${n})`,moreNote:"These items join your table's bill. You pay once at the end.",sending:"Sending…",waiter:"Call waiter",water:"Water",bill:"Bill",status:"Order status",round:"Round",steps:["Sent","Cooking","Ready","Served"],more:b=>`Want something more? Tap Add on any dish, then "Add to my order". Bill so far ${b}.`,cartEmpty:"Your cart is empty",items:n=>n+(n>1?" items":" item"),view:"View order",running:"Order in progress",tSent:"Order sent to the kitchen",tWater:"Water is on the way",tWaiter:"A waiter is on the way",tReady:"Your food is ready",
  who:"Your name and mobile number",whoNote:"We need these for your order and bill. Points are added to this number.",yourName:"Your name",yourPhone:"Mobile number",bday:"Birthday (optional, for a birthday treat)",day:"Day",month:"Month",privacy:"By continuing, you agree that Annapurna can message you on WhatsApp or SMS about your orders, bookings and offers. Reply STOP any time to stop offers. We never share your number.",cont:"Continue and send order",save:"Save",asWho:(n,p)=>`Ordering as ${n} · ${p}`,change:"Change",badPhone:"Enter a valid 10-digit mobile number",badName:"Please enter your name",
  subt:"Subtotal",offerCode:"Offer code",apply:"Apply",offerOk:t=>`Offer applied: ${t}`,offerErr:{invalid:"This code is not valid",expired:"This offer has expired",min_bill:"Bill is below the minimum for this offer",used:"You have already used this offer"},minBill:m=>`Valid on bills of ${m} or more`,usePts:p=>`Use my points (${p} available)`,ptsLine:"Points",discLine:"Offer",pts:p=>`You earn ${p} Annapurna points on this bill. 100 points = ₹100 off.`,upi:"Pay by UPI",cash:"Pay at counter (cash / card)",openUpi:"Open UPI app",scan:"Scan with any UPI app",noUpi:"UPI payment is being set up. Please pay at the counter.",paid:"I have paid",thanks:"Thank you!",upiWait:"Staff is confirming your UPI payment.",cashWait:"Staff is bringing your bill.",howFood:"How was the food?",revHelp:"Your review helps new guests find us.",review:"Review us on Google",fbPh:"Or tell us directly: what you liked, what we can improve",fbBtn:"Send feedback",fbOk:"Thanks for the feedback",
  bkTitle:"Book a table",bkDate:"Date",bkTime:"Time",bkGuests:"Guests",bkNote:"Anything we should know? (optional)",bkSend:"Request booking",bkNoSlots:"No slots left today. Please pick another date.",bkDone:"Booking request received",bkDoneNote:(d,tm,g)=>`${g} guests on ${d} at ${tm}. We will confirm on WhatsApp or call shortly.`,
  loading:"Loading…",err:"Something went wrong. Please try again.",
  staffLogin:"Staff login",email:"Email",password:"Password",signIn:"Log in",signUp:"Create account",logout:"Log out",checkEmail:"Account created. Open the confirmation email, then log in here.",notStaff:e=>`${e} is not added as staff yet. Ask the owner to add this email.`,claim:"Make me the owner",claimNote:"No owner is set up yet. The first person to claim becomes the owner.",guestLink:"Open guest page",
  kTitle:"Kitchen board",kNote:"Orders older than 10 minutes turn red",orders:"orders",start:"Start cooking",ready:"Ready",noOrders:"No orders right now",fTitle:"Floor & waiters",calls:"Table calls",serve:"To serve",free:"Free",toServe:"Serve now",callN:{waiter:"Needs a waiter",paani:"Water",bill:"Bill / cash",upi:"Confirm UPI"},call:"call",ago:"ago",upiOk:"UPI received",cashOk:"Cash received",done:"Done",noCalls:"No calls",served:"Served",noReady:"Nothing ready from the kitchen",got:(t,a)=>`${a} received from ${t}`,nextBk:"Bookings in the next 3 hours",noBk:"No bookings",
  oTabs:{dash:"Today",book:"Bookings",cust:"Customers",mkt:"Marketing",offers:"Offers",menu:"Menu & photos",qr:"Tables & QR",stock:"Stock",staff:"Staff",fb:"Feedback",set:"Settings"},
  today:"Today",head:(s,h)=>`${s} in sales today. Busiest around ${h}.`,headNone:"No sales yet today.",bills:"Paid bills",avg:"Average bill",live:"Running on tables",members:"Customers",hourly:"Sales by hour",top:"Best sellers",sold:"sold",mix:"How payments came in",cashCard:"Cash / card",discToday:d=>`Discounts and points given today: ${d}`,noBills:"No bills yet",loyal:"Top customers by spend",visits:"visits",
  bkFilter:{today:"Today",up:"Upcoming",past:"Past"},bkSt:{pending:"Pending",confirmed:"Confirmed",seated:"Seated",cancelled:"Cancelled",no_show:"No-show"},confirm:"Confirm",seat:"Seated",noshow:"No-show",cancel:"Cancel",waConfirm:"WhatsApp",bkMsg:(n,g,d,tm)=>`Hi ${n}, your table for ${g} at Annapurna on ${d} at ${tm} is confirmed. See you soon! – Annapurna, Metro Tower, Vijay Nagar`,
  custH:n=>`${n} customers`,csv:"Download list (CSV)",lastVisit:"Last visit",spent:"Spent",source:"Came from",offersCol:"Opted out",noCust:"No customers yet",
  segs:{all:"All customers",new:"New (1 visit)",regular:"Regulars (3+ visits)",lapsed:"Not seen 15–45 days",lost:"Not seen 45+ days",bday:"Birthday in next 7 days",top:"Top spenders",booked:"Booked, not visited yet"},segPick:"Pick a group",withConsent:"can get offers",msg:"Message",msgHelp:"Use {name} and {code}. Customers marked 'opted out' in Customers are left out.",offerPick:"Offer code",none:"None",openWa:"Send",metaCsv:"Meta custom audience (CSV)",googleCsv:"Google Customer Match (CSV)",srcTitle:"Where customers came from",srcNote:"From ad links with utm_source, or fbclid / gclid.",direct:"Direct / QR",
  tmpl:{all:"Hi {name}, a little treat from Annapurna! Use code {code} on your next visit. Metro Tower, Vijay Nagar.",new:"Hi {name}, thanks for visiting Annapurna! Come back this week and use code {code}.",regular:"Hi {name}, thank you for being a regular at Annapurna. Here is a special treat: code {code}.",lapsed:"Hi {name}, we miss you at Annapurna! Code {code} is waiting for you.",lost:"Hi {name}, it's been a while! Visit Annapurna this week and use code {code}.",bday:"Happy birthday {name}! Your birthday treat at Annapurna: code {code}.",top:"Hi {name}, you are one of our favourite guests. Enjoy code {code} on your next visit to Annapurna.",booked:"Hi {name}, we are waiting to host you at Annapurna! Use code {code} on your first visit."},
  offH:"Offer codes",offNew:"New offer",offCode:"Code (A–Z, 0–9)",offTitle:"Title (customers see this)",offKind:"Type",flat:"₹ off",percent:"% off",offValue:"Value",offMin:"Minimum bill ₹",offMax:"Max discount ₹ (optional)",offTo:"Valid until (optional)",offOnce:"Once per customer",offAdd:"Create offer",uses:"uses",active:"Active",noOff:"No offers yet",
  avail:"Available",price:"Price",saved:"Saved",stock:"Stock",qty:"Quantity",lowAt:"Alert below",unit:"Unit",item:"Item",addItem:"Add item",low:"Low",stockNote:"Update quantities after every delivery and at closing.",staffList:"Your staff",roles:{owner:"Owner",manager:"Manager",kitchen:"Kitchen",waiter:"Waiter"},addStaff:"Add staff",name:"Name",staffNote:"The person first creates an account on the staff login page with their email. Then add that email here.",notFound:"No account with this email yet. Ask them to create one on the staff login page first.",remove:"Remove",noFb:"No feedback yet",
  setH:"Restaurant settings",open:"Opens at",close:"Closes at",maxParty:"Max guests per online booking",phone:"Restaurant phone",wa:"WhatsApp number",upiId:"UPI ID (for the bill QR)",pixel:"Meta Pixel ID",ga4:"Google Analytics 4 ID (G-…)",address:"Address",setNote:"Pixel and Analytics IDs switch on ad tracking on the guest pages.",badQr:"This QR code no longer works. Please scan the QR code on your table.",goes:"Goes well with",soldTag:"Sold out",tapPhoto:"Tap a photo to see it bigger",roleDash:{owner:"Owner dashboard",manager:"Manager dashboard",kitchen:"Kitchen dashboard",waiter:"Waiter dashboard"},loginNote:"Only for staff: owner, manager, kitchen and waiter. Your role decides which dashboard opens. Customers never log in: they scan the QR code on their table.",soldOut:"Sold out items",soldNote:"Untick a dish when it runs out. It disappears from the customer menu straight away.",qrH:"Table QR codes",qrNote:"Print these and stick each card on its table. Scanning opens the menu with that table already selected; customers cannot pick or change the table.",print:"Print QR cards",addTable:"Add table",tableNo:"Table number",newQr:"New QR",newQrQ:x=>`Make a new QR code for ${x}? The QR card already printed for ${x} will stop working, so print and stick the new one.`,scanOrder:"Scan to see the menu & order",photo:"Photo",addPhoto:"Add photo",changePhoto:"Change photo",uploading:"Uploading photo…",photoNote:"Real photos of your own dishes sell best. Shoot in daylight, top or 45° angle, one dish per photo.",optOut:"Opted out of offers",accessH:"Who can see what",accessCols:["","Owner","Manager","Kitchen","Waiter"],accessRows:[["Kitchen board, sold-out items","✓","✓","✓","–"],["Floor: tables, calls, serving, taking payment","✓","✓","–","✓"],["Bookings","✓","✓","–","✓"],["Sales report, menu prices & photos, stock, offers, print table QR","✓","✓","–","–"],["Customer list, marketing, audience CSVs","✓","–","–","–"],["Staff, settings, new table QR","✓","–","–","–"]]},
 hi:{sub:"शुद्ध शाकाहारी फैमिली रेस्टोरेंट और कैफ़े · मेट्रो टावर, विजय नगर",lang:"English",tbl:"टेबल",modes:{kitchen:"किचन",floor:"फ़्लोर",owner:"डैशबोर्ड"},
  heroT:"शुद्ध शाकाहारी कैफ़े और फैमिली रेस्टोरेंट",heroS:"मेट्रो टावर, विजय नगर में सैंडविच, पिज़्ज़ा, मैगी, शेक और कोल्ड कॉफ़ी।",book:"टेबल बुक करें",seeMenu:"मेन्यू देखें",directions:"रास्ता",callUs:"कॉल",waUs:"WhatsApp",install:"ऐप इंस्टॉल करें",iosInstall:"इंस्टॉल करने के लिए: Share दबाएँ, फिर Add to Home Screen।",hours:(a,b)=>`खुला ${a} – ${b}`,atTable:"अन्नपूर्णा में हैं? अपनी टेबल का QR स्कैन करके फ़ोन से ऑर्डर करें।",browseNote:"ऑर्डर के लिए अपनी टेबल का QR स्कैन करें।",
  search:"डिश खोजें",jainOnly:"सिर्फ़ जैन",jainAv:"जैन उपलब्ध",jain:"जैन",combo:"कॉम्बो डील",deal:"डील",add:"जोड़ें",noDish:"कोई डिश नहीं मिली। दूसरा फ़िल्टर आज़माएँ।",all:"सब",how:"कैसे बनाएँ?",regular:"सामान्य",jainDesc:"जैन: बिना प्याज़, लहसुन, आलू, अदरक",added:n=>n+" जोड़ा गया",dealQ:(a,b,p)=>`${a} जोड़ा गया। ${b} सिर्फ़ ${p} में जोड़ें?`,yes:"हाँ, जोड़ें",cart:"आपका ऑर्डर",empty:"कुछ जोड़िए। ऑर्डर सीधा किचन जाएगा।",total:"कुल",place:"ऑर्डर किचन भेजें",placeMore:n=>`मेरे ऑर्डर में जोड़ें (राउंड ${n})`,moreNote:"ये आइटम आपकी टेबल के बिल में जुड़ेंगे। पेमेंट आख़िर में एक बार।",sending:"भेज रहे हैं…",waiter:"वेटर बुलाएँ",water:"पानी",bill:"बिल",status:"ऑर्डर स्टेटस",round:"राउंड",steps:["भेजा","बन रहा है","तैयार","परोसा"],more:b=>`और कुछ चाहिए? किसी भी डिश पर "जोड़ें" दबाएँ, फिर "मेरे ऑर्डर में जोड़ें"। अब तक का बिल ${b}।`,cartEmpty:"कार्ट खाली है",items:n=>n+" आइटम",view:"ऑर्डर देखें",running:"ऑर्डर चल रहा है",tSent:"ऑर्डर किचन पहुँच गया",tWater:"पानी आ रहा है",tWaiter:"वेटर आ रहा है",tReady:"आपका खाना तैयार है",
  who:"आपका नाम और मोबाइल नंबर",whoNote:"ऑर्डर और बिल के लिए ये ज़रूरी है। पॉइंट्स इसी नंबर पर जुड़ेंगे।",yourName:"आपका नाम",yourPhone:"मोबाइल नंबर",bday:"जन्मदिन (ज़रूरी नहीं, बर्थडे ट्रीट के लिए)",day:"दिन",month:"महीना",privacy:"आगे बढ़ने पर आप सहमत हैं कि अन्नपूर्णा आपको ऑर्डर, बुकिंग और ऑफ़र के बारे में WhatsApp या SMS कर सकता है। ऑफ़र बंद करने के लिए कभी भी STOP लिखें। हम आपका नंबर किसी से शेयर नहीं करते।",cont:"आगे बढ़ें और ऑर्डर भेजें",save:"सेव",asWho:(n,p)=>`${n} · ${p} के नाम से ऑर्डर`,change:"बदलें",badPhone:"सही 10 अंकों का मोबाइल नंबर डालें",badName:"कृपया अपना नाम डालें",
  subt:"सबटोटल",offerCode:"ऑफ़र कोड",apply:"लगाएँ",offerOk:t=>`ऑफ़र लगा: ${t}`,offerErr:{invalid:"यह कोड सही नहीं है",expired:"यह ऑफ़र ख़त्म हो गया",min_bill:"इस ऑफ़र के लिए बिल कम है",used:"आप यह ऑफ़र पहले इस्तेमाल कर चुके हैं"},minBill:m=>`${m} या ज़्यादा के बिल पर`,usePts:p=>`मेरे पॉइंट्स इस्तेमाल करें (${p} उपलब्ध)`,ptsLine:"पॉइंट्स",discLine:"ऑफ़र",pts:p=>`इस बिल पर ${p} अन्नपूर्णा पॉइंट्स मिलेंगे। 100 पॉइंट्स = ₹100 की छूट।`,upi:"UPI से पे करें",cash:"काउंटर पर पे करें (कैश / कार्ड)",openUpi:"UPI ऐप खोलें",scan:"किसी भी UPI ऐप से स्कैन करें",noUpi:"UPI पेमेंट अभी सेट हो रहा है। कृपया काउंटर पर पे करें।",paid:"मैंने पे कर दिया",thanks:"धन्यवाद!",upiWait:"स्टाफ़ आपका UPI पेमेंट कन्फ़र्म कर रहा है।",cashWait:"स्टाफ़ बिल ला रहा है।",howFood:"खाना कैसा लगा?",revHelp:"आपका रिव्यू नए मेहमानों की मदद करता है।",review:"Google पर रिव्यू दें",fbPh:"या सीधे बताइए: क्या अच्छा लगा, क्या सुधारें",fbBtn:"फ़ीडबैक भेजें",fbOk:"फ़ीडबैक के लिए धन्यवाद",
  bkTitle:"टेबल बुक करें",bkDate:"तारीख़",bkTime:"समय",bkGuests:"कितने लोग",bkNote:"कुछ बताना है? (ज़रूरी नहीं)",bkSend:"बुकिंग भेजें",bkNoSlots:"आज कोई स्लॉट नहीं बचा। दूसरी तारीख़ चुनें।",bkDone:"बुकिंग रिक्वेस्ट मिल गई",bkDoneNote:(d,tm,g)=>`${d} को ${tm} बजे ${g} लोग। हम जल्द WhatsApp या कॉल पर कन्फ़र्म करेंगे।`,
  loading:"लोड हो रहा है…",err:"कुछ गड़बड़ हुई। दोबारा कोशिश करें।",
  staffLogin:"स्टाफ़ लॉगिन",email:"ईमेल",password:"पासवर्ड",signIn:"लॉगिन",signUp:"अकाउंट बनाएँ",logout:"लॉगआउट",checkEmail:"अकाउंट बन गया। कन्फ़र्मेशन ईमेल खोलें, फिर यहाँ लॉगिन करें।",notStaff:e=>`${e} अभी स्टाफ़ में नहीं जुड़ा है। मालिक से यह ईमेल जुड़वाएँ।`,claim:"मुझे मालिक बनाएँ",claimNote:"अभी कोई मालिक सेट नहीं है। पहला व्यक्ति मालिक बनेगा।",guestLink:"गेस्ट पेज खोलें",
  kTitle:"किचन बोर्ड",kNote:"10 मिनट से पुराना ऑर्डर लाल हो जाता है",orders:"ऑर्डर",start:"बनाना शुरू",ready:"तैयार",noOrders:"अभी कोई ऑर्डर नहीं",fTitle:"फ़्लोर और वेटर",calls:"टेबल कॉल",serve:"परोसना है",free:"खाली",toServe:"परोसें",callN:{waiter:"वेटर चाहिए",paani:"पानी",bill:"बिल / कैश",upi:"UPI कन्फ़र्म करें"},call:"कॉल",ago:"पहले",upiOk:"UPI मिल गया",cashOk:"कैश मिला",done:"हो गया",noCalls:"कोई कॉल नहीं",served:"परोस दिया",noReady:"किचन से कुछ तैयार नहीं",got:(t,a)=>`${t} से ${a} मिल गया`,nextBk:"अगले 3 घंटे की बुकिंग",noBk:"कोई बुकिंग नहीं",
  oTabs:{dash:"आज",book:"बुकिंग",cust:"ग्राहक",mkt:"मार्केटिंग",offers:"ऑफ़र",menu:"मेन्यू और फ़ोटो",qr:"टेबल और QR",stock:"स्टॉक",staff:"स्टाफ़",fb:"फ़ीडबैक",set:"सेटिंग्स"},
  today:"आज",head:(s,h)=>`आज ${s} की बिक्री। सबसे ज़्यादा ${h} के आसपास।`,headNone:"आज अभी कोई बिक्री नहीं।",bills:"पेड बिल",avg:"औसत बिल",live:"टेबल पर चल रहा",members:"ग्राहक",hourly:"घंटे के हिसाब से बिक्री",top:"सबसे ज़्यादा बिकने वाले",sold:"बिके",mix:"पेमेंट कैसे आया",cashCard:"कैश / कार्ड",discToday:d=>`आज दी गई छूट और पॉइंट्स: ${d}`,noBills:"अभी कोई बिल नहीं",loyal:"सबसे ज़्यादा ख़र्च करने वाले",visits:"विज़िट",
  bkFilter:{today:"आज",up:"आने वाली",past:"पुरानी"},bkSt:{pending:"बाक़ी",confirmed:"कन्फ़र्म",seated:"बैठ गए",cancelled:"कैंसल",no_show:"नहीं आए"},confirm:"कन्फ़र्म",seat:"बैठ गए",noshow:"नहीं आए",cancel:"कैंसल",waConfirm:"WhatsApp",bkMsg:(n,g,d,tm)=>`नमस्ते ${n}, अन्नपूर्णा में ${d} को ${tm} बजे ${g} लोगों की आपकी टेबल कन्फ़र्म है। जल्द मिलते हैं! – अन्नपूर्णा, मेट्रो टावर, विजय नगर`,
  custH:n=>`${n} ग्राहक`,csv:"लिस्ट डाउनलोड करें (CSV)",lastVisit:"आख़िरी विज़िट",spent:"ख़र्च",source:"कहाँ से आए",offersCol:"ऑफ़र नहीं चाहिए",noCust:"अभी कोई ग्राहक नहीं",
  segs:{all:"सभी ग्राहक",new:"नए (1 विज़िट)",regular:"रेगुलर (3+ विज़िट)",lapsed:"15–45 दिन से नहीं आए",lost:"45+ दिन से नहीं आए",bday:"अगले 7 दिन में जन्मदिन",top:"सबसे ज़्यादा ख़र्च वाले",booked:"बुकिंग की, अभी आए नहीं"},segPick:"ग्रुप चुनें",withConsent:"ऑफ़र भेज सकते हैं",msg:"मैसेज",msgHelp:"{name} और {code} इस्तेमाल करें। ग्राहक टैब में 'ऑफ़र नहीं चाहिए' वाले ग्राहक नहीं दिखते।",offerPick:"ऑफ़र कोड",none:"कोई नहीं",openWa:"भेजें",metaCsv:"Meta कस्टम ऑडियंस (CSV)",googleCsv:"Google Customer Match (CSV)",srcTitle:"ग्राहक कहाँ से आए",srcNote:"utm_source वाले ऐड लिंक, या fbclid / gclid से।",direct:"सीधे / QR",
  tmpl:{all:"नमस्ते {name}, अन्नपूर्णा की तरफ़ से एक छोटा तोहफ़ा! अगली बार कोड {code} इस्तेमाल करें। मेट्रो टावर, विजय नगर।",new:"नमस्ते {name}, अन्नपूर्णा आने के लिए धन्यवाद! इस हफ़्ते फिर आइए और कोड {code} इस्तेमाल करें।",regular:"नमस्ते {name}, अन्नपूर्णा के रेगुलर मेहमान बनने के लिए धन्यवाद। आपके लिए ख़ास: कोड {code}।",lapsed:"नमस्ते {name}, अन्नपूर्णा में आपकी याद आ रही है! कोड {code} आपका इंतज़ार कर रहा है।",lost:"नमस्ते {name}, बहुत दिन हो गए! इस हफ़्ते अन्नपूर्णा आइए और कोड {code} इस्तेमाल करें।",bday:"जन्मदिन मुबारक {name}! अन्नपूर्णा में आपकी बर्थडे ट्रीट: कोड {code}।",top:"नमस्ते {name}, आप हमारे पसंदीदा मेहमानों में से हैं। अगली बार अन्नपूर्णा में कोड {code} का मज़ा लें।",booked:"नमस्ते {name}, अन्नपूर्णा में आपका इंतज़ार है! पहली विज़िट पर कोड {code} इस्तेमाल करें।"},
  offH:"ऑफ़र कोड",offNew:"नया ऑफ़र",offCode:"कोड (A–Z, 0–9)",offTitle:"टाइटल (ग्राहक को दिखेगा)",offKind:"टाइप",flat:"₹ छूट",percent:"% छूट",offValue:"वैल्यू",offMin:"कम से कम बिल ₹",offMax:"ज़्यादा से ज़्यादा छूट ₹ (ज़रूरी नहीं)",offTo:"कब तक (ज़रूरी नहीं)",offOnce:"हर ग्राहक एक बार",offAdd:"ऑफ़र बनाएँ",uses:"बार इस्तेमाल",active:"चालू",noOff:"अभी कोई ऑफ़र नहीं",
  avail:"उपलब्ध",price:"दाम",saved:"सेव हो गया",stock:"स्टॉक",qty:"मात्रा",lowAt:"इससे कम पर अलर्ट",unit:"यूनिट",item:"आइटम",addItem:"आइटम जोड़ें",low:"कम",stockNote:"हर डिलीवरी के बाद और बंद करते समय मात्रा अपडेट करें।",staffList:"आपका स्टाफ़",roles:{owner:"मालिक",manager:"मैनेजर",kitchen:"किचन",waiter:"वेटर"},addStaff:"स्टाफ़ जोड़ें",name:"नाम",staffNote:"व्यक्ति पहले स्टाफ़ लॉगिन पेज पर अपने ईमेल से अकाउंट बनाए। फिर वो ईमेल यहाँ जोड़ें।",notFound:"इस ईमेल का अकाउंट नहीं मिला। पहले स्टाफ़ लॉगिन पेज पर अकाउंट बनवाएँ।",remove:"हटाएँ",noFb:"अभी कोई फ़ीडबैक नहीं",
  setH:"रेस्टोरेंट सेटिंग्स",open:"खुलने का समय",close:"बंद होने का समय",maxParty:"ऑनलाइन बुकिंग में ज़्यादा से ज़्यादा लोग",phone:"रेस्टोरेंट फ़ोन",wa:"WhatsApp नंबर",upiId:"UPI ID (बिल QR के लिए)",pixel:"Meta Pixel ID",ga4:"Google Analytics 4 ID (G-…)",address:"पता",setNote:"Pixel और Analytics ID डालने से गेस्ट पेज पर ऐड ट्रैकिंग चालू हो जाती है।",badQr:"यह QR कोड अब काम नहीं करता। कृपया अपनी टेबल का QR कोड स्कैन करें।",goes:"इसके साथ खूब जमता है",soldTag:"ख़त्म",tapPhoto:"बड़ी फ़ोटो के लिए फ़ोटो दबाएँ",roleDash:{owner:"मालिक डैशबोर्ड",manager:"मैनेजर डैशबोर्ड",kitchen:"किचन डैशबोर्ड",waiter:"वेटर डैशबोर्ड"},loginNote:"सिर्फ़ स्टाफ़ के लिए: मालिक, मैनेजर, किचन और वेटर। आपके रोल से तय होता है कौन सा डैशबोर्ड खुलेगा। ग्राहक लॉगिन नहीं करते: वे अपनी टेबल का QR स्कैन करते हैं।",soldOut:"ख़त्म हुए आइटम",soldNote:"डिश ख़त्म होने पर टिक हटाएँ। वो तुरंत ग्राहक मेन्यू से हट जाएगी।",qrH:"टेबल QR कोड",qrNote:"इन्हें प्रिंट करके हर कार्ड उसकी टेबल पर लगाएँ। स्कैन करते ही वही टेबल चुनी हुई मेन्यू खुलेगी; ग्राहक टेबल बदल नहीं सकता।",print:"QR कार्ड प्रिंट करें",addTable:"टेबल जोड़ें",tableNo:"टेबल नंबर",newQr:"नया QR",newQrQ:x=>`${x} के लिए नया QR बनाएँ? ${x} का पुराना प्रिंट किया QR काम करना बंद कर देगा, इसलिए नया प्रिंट करके लगाएँ।`,scanOrder:"मेन्यू देखने और ऑर्डर के लिए स्कैन करें",photo:"फ़ोटो",addPhoto:"फ़ोटो जोड़ें",changePhoto:"फ़ोटो बदलें",uploading:"फ़ोटो अपलोड हो रही है…",photoNote:"अपनी असली डिश की फ़ोटो सबसे ज़्यादा बिकवाती है। दिन की रोशनी में, ऊपर से या 45° से, एक फ़ोटो में एक डिश।",optOut:"ऑफ़र नहीं चाहिए",accessH:"कौन क्या देख सकता है",accessCols:["","मालिक","मैनेजर","किचन","वेटर"],accessRows:[["किचन बोर्ड, ख़त्म हुए आइटम","✓","✓","✓","–"],["फ़्लोर: टेबल, कॉल, परोसना, पेमेंट लेना","✓","✓","–","✓"],["बुकिंग","✓","✓","–","✓"],["सेल्स रिपोर्ट, मेन्यू दाम और फ़ोटो, स्टॉक, ऑफ़र, टेबल QR प्रिंट","✓","✓","–","–"],["ग्राहक लिस्ट, मार्केटिंग, ऑडियंस CSV","✓","–","–","–"],["स्टाफ़, सेटिंग्स, नया टेबल QR","✓","–","–","–"]]}};

/* ---------- helpers ---------- */
const $=s=>document.querySelector(s);
const esc=v=>String(v??"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const rs=n=>"₹"+Math.round(n).toLocaleString("en-IN");
const ui={tok:"",badQr:false,lang:"en",mode:"guest",view:"",otab:"dash",bkf:"today",seg:"lapsed",table:"",cat:"all",q:"",jainOnly:false,cart:[],status:{orders:[],pay_pending:false},bill:{code:"",usePts:false}};
try{const l=localStorage.getItem("annapurna-lang");if(l==="hi"||l==="en")ui.lang=l}catch(e){}
const t=()=>I[ui.lang];
let CATS=[],MENU=[],TABLES=[],SET={},PAIRS={};const byId=id=>MENU.find(m=>m.id===id);
let CUST=null;try{CUST=JSON.parse(localStorage.getItem("annapurna-cust")||"null")}catch(e){}
const saveCust=()=>{try{localStorage.setItem("annapurna-cust",JSON.stringify(CUST))}catch(e){}};
const maskP=p=>p?p.slice(0,5)+" ••"+p.slice(-3):"";
const nm=m=>m?(ui.lang==="hi"?m.name_hi:m.name_en):"";
const sum=items=>items.reduce((s,i)=>s+i.price*i.qty,0);
const mm=ms=>{const s=Math.max(0,Math.floor(ms/1000));return Math.floor(s/60)+":"+String(s%60).padStart(2,"0")};
const tm12=hm=>{if(!hm)return"";const [h,m]=hm.split(":").map(Number);return `${(h%12)||12}:${String(m).padStart(2,"0")} ${h<12?"AM":"PM"}`};
const fmtD=d=>new Date(d).toLocaleDateString(ui.lang==="hi"?"hi-IN":"en-IN",{weekday:"short",day:"numeric",month:"short",timeZone:"Asia/Kolkata"});
const fmtT=d=>new Date(d).toLocaleTimeString("en-IN",{hour:"numeric",minute:"2-digit",timeZone:"Asia/Kolkata"});
const toastEl=$("#toast");let tt=0;
function toast(msg,act){toastEl.innerHTML=esc(msg)+(act?' <button type="button" id="tAct">'+esc(act.label)+'</button>':"");toastEl.classList.add("on");clearTimeout(tt);tt=setTimeout(()=>toastEl.classList.remove("on"),act?6000:3000);if(act)$("#tAct").onclick=()=>{act.fn();toastEl.classList.remove("on")}}
const fail=e=>{console.error(e);toast((e&&e.message)?e.message:t().err)};
const sheet=$("#sheet");
const openSheet=h=>{$("#sheetBox").innerHTML=h;sheet.classList.add("on")};
const closeSheet=()=>sheet.classList.remove("on");
sheet.addEventListener("click",e=>{if(e.target===sheet)closeSheet()});
document.addEventListener("keydown",e=>{if(e.key==="Escape")closeSheet()});
async function rpc(fn,args){const {data,error}=await sb.rpc(fn,args);if(error)throw error;return data}
function download(name,rows){const csv=rows.map(r=>r.map(v=>`"${String(v??"").replace(/"/g,'""')}"`).join(",")).join("\n");const a=document.createElement("a");a.href=URL.createObjectURL(new Blob(["﻿"+csv],{type:"text/csv"}));a.download=name;document.body.appendChild(a);a.click();a.remove()}

/* ---------- ad attribution + tracking ---------- */
let ATTR={};try{ATTR=JSON.parse(localStorage.getItem("annapurna-attr")||"{}")}catch(e){}
(function captureAttr(){const p=new URLSearchParams(location.search);let src=p.get("utm_source"),camp=p.get("utm_campaign");
  if(!src&&p.get("fbclid"))src="facebook";if(!src&&p.get("gclid"))src="google";
  if(src&&!ATTR.source){ATTR={source:src.toLowerCase().slice(0,60),campaign:(camp||"").slice(0,100)};try{localStorage.setItem("annapurna-attr",JSON.stringify(ATTR))}catch(e){}}})();
function loadTracking(){if(SET.meta_pixel_id&&/^\d{6,20}$/.test(SET.meta_pixel_id)){
    !function(f,b,e,v,n,tg,s){if(f.fbq)return;n=f.fbq=function(){n.callMethod?n.callMethod.apply(n,arguments):n.queue.push(arguments)};if(!f._fbq)f._fbq=n;n.push=n;n.loaded=!0;n.version="2.0";n.queue=[];tg=b.createElement(e);tg.async=!0;tg.src=v;s=b.getElementsByTagName(e)[0];s.parentNode.insertBefore(tg,s)}(window,document,"script","https://connect.facebook.net/en_US/fbevents.js");
    fbq("init",SET.meta_pixel_id);fbq("track","PageView")}
  if(SET.ga4_id&&/^G-[A-Z0-9]{4,15}$/.test(SET.ga4_id)){const s=document.createElement("script");s.async=true;s.src="https://www.googletagmanager.com/gtag/js?id="+SET.ga4_id;document.head.appendChild(s);
    window.dataLayer=window.dataLayer||[];window.gtag=function(){dataLayer.push(arguments)};gtag("js",new Date());gtag("config",SET.ga4_id)}}
const GA={ViewContent:"view_item_list",AddToCart:"add_to_cart",Purchase:"purchase",Schedule:"generate_lead",Contact:"contact"};
function track(ev,p={}){try{if(window.fbq)fbq("track",ev,p)}catch(e){}try{if(window.gtag)gtag("event",GA[ev]||ev,p.value!=null?{value:p.value,currency:"INR"}:{})}catch(e){}}

/* ---------- guest: landing ---------- */
let installEvt=null;window.addEventListener("beforeinstallprompt",e=>{e.preventDefault();installEvt=e;if(ui.mode==="guest"&&!ui.table)renderHome()});
const isIOS=/iphone|ipad|ipod/i.test(navigator.userAgent)&&!window.matchMedia("(display-mode: standalone)").matches;
function renderHome(){const L=t();const wa=(SET.whatsapp||"").replace(/\D/g,""),ph=(SET.phone||"").replace(/[^\d+]/g,"");
  $("#home").innerHTML=(ui.badQr?`<div class="panel" style="margin-bottom:12px;border:2px solid var(--marigold)"><b>${L.badQr}</b></div>`:"")+`<section class="hero" style="margin-bottom:16px"><h2 style="font-size:clamp(26px,4vw,38px)">${L.heroT}</h2><p style="margin:0">${L.heroS}</p>
  <p class="note" style="margin:0">${esc(SET.address||"")}${SET.open_time?" · "+L.hours(tm12(SET.open_time),tm12(SET.close_time)):""}</p>
  <div class="tools"><button class="pill" type="button" id="bookBtn" style="background:var(--marigold);color:var(--ink);min-height:48px;padding:0 20px;font-size:16px">${L.book}</button>
  <a class="pill" href="#menu" style="text-decoration:none;min-height:48px;padding:0 18px">${L.seeMenu}</a>
  <a class="pill" href="${CFG.mapsUrl}" target="_blank" rel="noopener" style="text-decoration:none;min-height:48px;padding:0 18px" data-track="Contact">${L.directions}</a>
  ${ph?`<a class="pill" href="tel:${esc(ph)}" style="text-decoration:none;min-height:48px;padding:0 18px" data-track="Contact">${L.callUs} ${esc(SET.phone)}</a>`:""}
  ${wa?`<a class="pill" href="https://wa.me/${esc(wa.length===10?"91"+wa:wa)}" target="_blank" rel="noopener" style="text-decoration:none;min-height:48px;padding:0 18px" data-track="Contact">${L.waUs}</a>`:""}
  ${installEvt?`<button class="pill" type="button" id="installBtn" style="min-height:48px;padding:0 18px">${L.install}</button>`:""}</div>
  ${isIOS?`<p class="note" style="margin:0">${L.iosInstall}</p>`:""}</section>
  <p class="note">${L.atTable}</p>`}

/* ---------- guest: menu + cart ---------- */
function renderMenu(){const L=t(),hi=ui.lang==="hi",browse=!ui.table;const avail=MENU.filter(m=>m.available);
  $("#chips").innerHTML=[["all",L.all,L.all]].concat(CATS.map(c=>[c.id,c.name_en,c.name_hi])).map(c=>`<button type="button" data-c="${esc(c[0])}" aria-pressed="${ui.cat===c[0]}">${esc(hi?c[2]:c[1])}</button>`).join("");
  const q=ui.q.trim().toLowerCase();
  const list=avail.filter(m=>(ui.cat==="all"||m.category_id===ui.cat)&&(!ui.jainOnly||m.jain>0)&&(!q||(m.name_en+" "+m.name_hi).toLowerCase().includes(q)));
  const cats=CATS.filter(c=>list.some(m=>m.category_id===c.id));
  $("#menu").innerHTML=(browse?`<p class="note">${L.browseNote}</p>`:"")+(cats.length?cats.map(c=>`<div class="sec"><h2>${esc(hi?c.name_hi:c.name_en)}</h2><div class="grid">${list.filter(m=>m.category_id===c.id).map(m=>dishCard(m,browse)).join("")}</div></div>`).join(""):`<p class="empty">${MENU.length?L.noDish:L.loading}</p>`)}
function dishCard(m,browse){const L=t();const inner=`<h3><span class="veg" title="Veg"></span>${esc(nm(m))}</h3>
    <div><div class="price">${rs(m.price)}</div>${browse?"":`<button class="add" type="button" data-add="${esc(m.id)}">${L.add}</button>`}</div>
    <div class="tags">${m.jain===1?`<span class="tag j">${L.jainAv}</span>`:""}${m.pair_item_id?`<span class="tag">${L.combo}</span>`:""}</div>`;
  return m.image_url?`<article class="dish ph"><button class="img" type="button" data-zoom="${esc(m.id)}" aria-label="${esc(nm(m))}"><img src="${esc(m.image_url)}" alt="${esc(nm(m))}" loading="lazy" decoding="async" width="400" height="300"></button><div class="dbody">${inner}</div></article>`:`<article class="dish">${inner}</article>`}
function zoomSheet(id){const m=byId(id),L=t();if(!m)return;openSheet(`<div class="zoom"><img src="${esc(m.image_url)}" alt="${esc(nm(m))}"></div><h2>${esc(nm(m))}</h2><p class="price" style="text-align:left;font-size:20px;margin:4px 0 12px">${rs(m.price)}</p>${m.jain===1?`<p><span class="tag j">${L.jainAv}</span></p>`:""}${ui.table?`<button class="big" type="button" id="zAdd">${L.add} · ${rs(m.price)}</button>`:`<p class="note">${L.browseNote}</p>`}`);
  if($("#zAdd"))$("#zAdd").onclick=()=>{closeSheet();askAdd(id)};track("ViewContent",{content_ids:[id],content_type:"product",value:m.price,currency:"INR"})}
/* smart add-ons: what people actually order together, else simple pairing rules */
const BEV=["cold","shakes","mocktail","icetea","hotbev"],FOOD=["sandwich","pizza","bread","maggi","fries","chinese"];
function suggestions(){if(!ui.cart.length)return[];const inCart=new Set(ui.cart.map(c=>c.id)),cats=new Set(ui.cart.map(c=>byId(c.id)?.category_id));const out=[],add=id=>{const m=byId(id);if(m&&m.available&&!inCart.has(id)&&!out.includes(id))out.push(id)};
  ui.cart.forEach(c=>(PAIRS[c.id]||[]).forEach(add));
  const best=cat=>MENU.filter(m=>m.category_id===cat&&m.available).sort((a,b)=>(b.image_url?1:0)-(a.image_url?1:0)||a.sort-b.sort)[0]?.id;
  const hasBev=[...cats].some(c=>BEV.includes(c)),hasFood=[...cats].some(c=>FOOD.includes(c));
  if(hasFood&&!hasBev)["cold","shakes","mocktail"].forEach(c=>add(best(c)));
  if(hasBev&&!hasFood)["fries","bread","sandwich"].forEach(c=>add(best(c)));
  if(hasFood&&hasBev&&!cats.has("dessert"))add(best("dessert"));
  if(cats.has("maggi")||cats.has("sandwich"))add(best("fries"));
  return out.slice(0,3)}
function addToCart(id,jain,dealFrom){const m=byId(id),L=t();if(!m)return;const src=dealFrom?byId(dealFrom):null;const price=src?src.pair_price:m.price;
  const key=id+(jain?"-j":"")+(src?"-d":"");const ex=ui.cart.find(c=>c.key===key);if(ex)ex.qty++;else ui.cart.push({key,id,qty:1,price,jain:!!jain,dealFrom:src?src.id:null});renderCart();
  track("AddToCart",{content_ids:[id],content_type:"product",value:price,currency:"INR"});
  if(m.pair_item_id&&!src){const pm=byId(m.pair_item_id);if(pm&&pm.available){toast(L.dealQ(nm(m),nm(pm),rs(m.pair_price)),{label:L.yes,fn:()=>addToCart(pm.id,false,m.id)});return}}
  toast(L.added(nm(m)))}
function askAdd(id){const m=byId(id),L=t();if(!m)return;if(m.jain!==1)return addToCart(id,false);
  openSheet(`<h2>${esc(nm(m))}</h2><p class="note">${L.how}</p><label class="opt"><input type="radio" name="jv" value="0" checked> ${L.regular}</label><label class="opt"><input type="radio" name="jv" value="1"> <span class="jain">${L.jainDesc}</span></label><button class="big" type="button" id="jvOk">${L.add} · ${rs(m.price)}</button>`);
  $("#jvOk").onclick=()=>{const j=document.querySelector('input[name=jv]:checked').value==="1";closeSheet();addToCart(id,j)}}
const SI={new:0,cooking:1,ready:2,served:3};
function renderCart(){if(!ui.table){$("#cartcol").innerHTML="";$("#cartbar").style.display="none";return}$("#cartbar").style.display="";
  const L=t(),sub=sum(ui.cart),cnt=ui.cart.reduce((s,i)=>s+i.qty,0),mine=ui.status.orders,billSub=mine.reduce((s,o)=>s+o.subtotal,0);
  let h=`<div class="panel"><h2>${L.cart} · ${esc(ui.table)}</h2>${CUST?`<p class="note" style="margin:-4px 0 8px">${esc(L.asWho(CUST.name,maskP(CUST.phone)))} · <button type="button" id="whoBtn" class="link">${L.change}</button></p>`:""}`;
  h+=ui.cart.length?ui.cart.map((c,i)=>`<div class="line"><div>${esc(nm(byId(c.id)))}${c.jain?` <span class="jain">${L.jain}</span>`:""}${c.dealFrom?` <span class="tag">${L.deal}</span>`:""}</div>
    <div class="qty"><button type="button" data-dec="${i}" aria-label="−">−</button><span>${c.qty}</span><button type="button" data-inc="${i}" aria-label="+">+</button></div><div class="num">${rs(c.price*c.qty)}</div></div>`).join("")+
    (()=>{const sg=suggestions();return sg.length?`<h3 style="font-size:15px;margin-top:12px">${L.goes}</h3><div class="sugg">${sg.map(id=>{const m=byId(id);return `<button class="sg" type="button" data-add="${esc(id)}">${m.image_url?`<img src="${esc(m.image_url)}" alt="" loading="lazy">`:`<span class="noimg">${esc(nm(m).slice(0,1))}</span>`}<div>${esc(nm(m))}<b>+ ${rs(m.price)}</b></div></button>`}).join("")}</div>`:""})()+
    `<div class="sum"><b>${L.total}</b><b class="num">${rs(sub)}</b></div><button class="big" type="button" id="placeBtn">${mine.length?L.placeMore(mine.length+1):L.place}</button>${mine.length?`<p class="note" style="margin:6px 0 0">${L.moreNote}</p>`:""}`:`<p class="empty">${L.empty}</p>`;
  h+=`<div class="quick"><button class="ghost" type="button" data-call="waiter">${L.waiter}</button><button class="ghost" type="button" data-call="paani">${L.water}</button><button class="ghost" type="button" id="billBtn"${mine.length?"":" disabled"}>${L.bill}</button></div>`;
  if(mine.length)h+=`<h3 style="font-size:16px">${L.status}</h3>`+mine.map(o=>`<div class="round"><div style="display:flex;justify-content:space-between"><b>${L.round} ${o.round}</b><span class="note">#${o.id}</span></div>
    <div class="note">${(o.items||[]).map(i=>esc(i.qty+"× "+nm(byId(i.item_id)))).join(", ")}</div><div class="steps">${L.steps.map((s,k)=>`<span class="${k<=SI[o.status]?"on":""}"></span>`).join("")}</div>
    <div class="stlab"><span>${L.steps[SI[o.status]]}</span><span>${rs(o.subtotal)}</span></div></div>`).join("")+`<p class="note" style="margin-top:10px">${L.more(rs(billSub))}</p>`;
  $("#cartcol").innerHTML=h+`</div>`;
  $("#cbL").textContent=cnt?`${L.items(cnt)} · ${rs(sub)}`:mine.length?`${L.running} · ${L.steps[SI[mine[mine.length-1].status]]}`:L.cartEmpty;
  $("#cbR").textContent=cnt||mine.length?L.view:""}
let lastReady=new Set();
async function loadStatus(){if(!ui.table)return;try{const s=await rpc("guest_table_status",{p_table:ui.tok});
  const ready=new Set(s.orders.filter(o=>o.status==="ready").map(o=>o.id));for(const id of ready)if(!lastReady.has(id)){toast(t().tReady);break}lastReady=ready;
  ui.status=s;renderCart()}catch(e){console.error(e)}}

/* customer details (shared by order and booking) */
function custFields(){const L=t(),c=CUST||{};const days=Array.from({length:31},(_,i)=>i+1),months=Array.from({length:12},(_,i)=>new Date(2000,i,1).toLocaleDateString(ui.lang==="hi"?"hi-IN":"en-IN",{month:"short"}));
  return `<label class="note" for="cName">${L.yourName}</label><input class="field" id="cName" autocomplete="name" maxlength="60" value="${esc(c.name||"")}">
  <label class="note" for="cPhone">${L.yourPhone}</label><input class="field" id="cPhone" type="tel" inputmode="numeric" autocomplete="tel" maxlength="14" placeholder="98260 12345" value="${esc(c.phone||"")}">
  <span class="note">${L.bday}</span><div class="tools"><select class="field" id="cDay" style="flex:1" aria-label="${L.day}"><option value="">${L.day}</option>${days.map(d=>`<option value="${d}" ${c.bd==d?"selected":""}>${d}</option>`).join("")}</select>
  <select class="field" id="cMonth" style="flex:1" aria-label="${L.month}"><option value="">${L.month}</option>${months.map((m,i)=>`<option value="${i+1}" ${c.bm==i+1?"selected":""}>${m}</option>`).join("")}</select></div>
  <p class="note" style="margin:4px 0 0">${L.privacy}</p>`}
function readCust(){const L=t(),n=$("#cName").value.trim(),p=$("#cPhone").value.replace(/\D/g,"").replace(/^91(?=\d{10}$)/,"");
  if(n.length<2){toast(L.badName);return null}if(!/^[6-9]\d{9}$/.test(p)){toast(L.badPhone);return null}
  const bd=+$("#cDay").value||null,bm=+$("#cMonth").value||null;CUST={name:n,phone:p,offers:true,bd:bd&&bm?bd:null,bm:bd&&bm?bm:null};saveCust();return CUST}
const custArgs=()=>({p_name:CUST.name,p_phone:CUST.phone,p_offers:true,p_bday_day:CUST.bd||null,p_bday_month:CUST.bm||null,p_source:ATTR.source||null,p_campaign:ATTR.campaign||null});
function whoSheet(then){const L=t();openSheet(`<h2>${L.who}</h2><p class="note">${L.whoNote}</p><div style="display:grid;gap:8px;margin-top:8px">${custFields()}<button class="big" type="button" id="wOk">${then?L.cont:L.save}</button></div>`);
  $("#wOk").onclick=()=>{if(!readCust())return;closeSheet();renderCart();if(then)then()}}
async function placeOrder(){if(!ui.cart.length)return;if(!CUST)return whoSheet(placeOrder);const b=$("#placeBtn");if(b){b.disabled=true;b.textContent=t().sending}
  const value=sum(ui.cart);
  try{await rpc("place_order",{p_table:ui.tok,p_items:ui.cart.map(c=>({item_id:c.id,qty:c.qty,jain:c.jain,deal_from:c.dealFrom})),...custArgs()});
    track("Purchase",{value,currency:"INR",content_ids:ui.cart.map(c=>c.id),content_type:"product"});ui.cart=[];toast(t().tSent);await loadStatus()}
  catch(e){fail(e);renderCart()}}
async function call(kind){try{await rpc("guest_call",{p_table:ui.tok,p_kind:kind});toast(kind==="paani"?t().tWater:t().tWaiter)}catch(e){fail(e)}}

/* bill with offers + points */
async function billSheet(){const L=t();openSheet(`<h2>${L.bill} · ${esc(ui.table)}</h2><div id="billBody"><p class="empty">${L.loading}</p></div>`);await renderBill()}
async function renderBill(){const L=t();let b;try{b=await rpc("guest_bill_preview",{p_table:ui.tok,p_phone:CUST?.phone||"",p_code:ui.bill.code,p_use_points:ui.bill.usePts})}catch(e){return fail(e)}
  const mine=ui.status.orders,err=b.offer_error;
  $("#billBody").innerHTML=`${mine.map(o=>(o.items||[]).map(i=>`<div class="line" style="grid-template-columns:1fr auto"><span>${esc(i.qty+"× "+nm(byId(i.item_id)))}${i.jain?` <span class="jain">${L.jain}</span>`:""}</span><span class="num">${rs(i.price*i.qty)}</span></div>`).join("")).join("")}
  <div class="tools" style="margin-top:10px"><input class="field" id="offCode" placeholder="${L.offerCode}" style="flex:1;text-transform:uppercase" value="${esc(ui.bill.code)}" maxlength="20"><button class="ghost" type="button" id="offApply">${L.apply}</button></div>
  ${err?`<p class="note" style="color:#a11;margin:4px 0">${L.offerErr[err]||err}${b.min_bill?" · "+L.minBill(rs(b.min_bill)):""}</p>`:b.offer_title?`<p class="note" style="color:var(--veg);margin:4px 0">${esc(L.offerOk(b.offer_title))}</p>`:""}
  ${b.points>=100?`<label class="opt"><input type="checkbox" id="usePts" ${ui.bill.usePts?"checked":""}> ${L.usePts(b.points)}</label>`:""}
  <div class="sum"><span>${L.subt}</span><span class="num">${rs(b.subtotal)}</span>${b.discount?`<span>${L.discLine}</span><span class="num">−${rs(b.discount)}</span>`:""}${b.points_used?`<span>${L.ptsLine}</span><span class="num">−${rs(b.points_used)}</span>`:""}<b>${L.total}</b><b class="num">${rs(b.total)}</b></div>
  <p class="note">${L.pts(Math.floor(b.total/100)*5)}${CUST?" "+esc(maskP(CUST.phone)):""}</p>
  <div id="payArea" style="display:grid;gap:8px"><button class="big" type="button" id="upiBtn">${L.upi} · ${rs(b.total)}</button><button class="ghost" type="button" id="cashBtn">${L.cash}</button></div>`;
  $("#offApply").onclick=()=>{ui.bill.code=$("#offCode").value.trim().toUpperCase();renderBill()};
  if($("#usePts"))$("#usePts").onchange=e=>{ui.bill.usePts=e.target.checked;renderBill()};
  $("#upiBtn").onclick=()=>{if(!SET.upi_id){$("#payArea").innerHTML=`<p>${L.noUpi}</p><button class="big" type="button" id="cashBtn2">${L.cash}</button>`;$("#cashBtn2").onclick=()=>requestPay("cash");return}
    const link=`upi://pay?pa=${encodeURIComponent(SET.upi_id)}&pn=${encodeURIComponent("Annapurna")}&am=${Number(b.total).toFixed(2)}&cu=INR&tn=${encodeURIComponent("Annapurna "+ui.table)}`;
    let svg="";try{const q=qrcode(0,"M");q.addData(link);q.make();svg=q.createSvgTag({cellSize:5,margin:2})}catch(e){}
    $("#payArea").innerHTML=`<div class="qr">${svg}</div><p style="text-align:center;margin:0"><b>${rs(b.total)}</b> · ${esc(SET.upi_id)}</p><p class="note" style="text-align:center">${L.scan}</p><a class="ghost" style="text-align:center;text-decoration:none;display:block" href="${esc(link)}">${L.openUpi}</a><button class="big" type="button" id="paidBtn">${L.paid}</button>`;
    $("#paidBtn").onclick=()=>requestPay("upi")};
  $("#cashBtn").onclick=()=>requestPay("cash")}
async function requestPay(method){const L=t();try{await rpc("request_payment",{p_table:ui.tok,p_method:method,p_phone:CUST?.phone||"",p_code:ui.bill.code||null,p_use_points:ui.bill.usePts})}catch(e){return fail(e)}
  openSheet(`<h2>${L.thanks}</h2><p>${method==="upi"?L.upiWait:L.cashWait}</p><h3 style="font-size:18px;margin-top:14px">${L.howFood}</h3><p class="note">${L.revHelp}</p>
  <a class="big" style="display:block;text-align:center;text-decoration:none;font-family:var(--h)" href="${esc(CFG.reviewUrl)}" target="_blank" rel="noopener">${L.review}</a>
  <textarea class="field" id="fb" rows="3" style="margin-top:10px" placeholder="${esc(L.fbPh)}"></textarea><button class="ghost" type="button" id="fbBtn" style="margin-top:8px;width:100%">${L.fbBtn}</button>`);
  $("#fbBtn").onclick=async()=>{const m=$("#fb").value.trim();closeSheet();if(m){try{await rpc("submit_feedback",{p_table:ui.tok,p_message:m});toast(L.fbOk)}catch(e){fail(e)}}}}

/* table booking */
function slotsFor(dateStr){const [oh,om]=(SET.open_time||"09:00").split(":").map(Number),[ch,cm]=(SET.close_time||"23:00").split(":").map(Number);const out=[];
  const startMin=oh*60+om,endMin=ch*60+cm-30,minAt=Date.now()+20*60000;
  for(let x=Math.ceil(startMin/30)*30;x<=endMin;x+=30){const hh=String(Math.floor(x/60)).padStart(2,"0"),mi=String(x%60).padStart(2,"0");const at=new Date(`${dateStr}T${hh}:${mi}:00+05:30`);if(at.getTime()>minAt)out.push(`${hh}:${mi}`)}return out}
const istDate=(off=0)=>new Date(Date.now()+off*864e5+5.5*36e5).toISOString().slice(0,10);
function bookSheet(){const L=t(),max=SET.max_party||20;const d0=slotsFor(istDate()).length?istDate():istDate(1);
  openSheet(`<h2>${L.bkTitle}</h2><div style="display:grid;gap:8px;margin-top:8px">
  <div class="tools"><label class="note" style="flex:1">${L.bkDate}<input class="field" id="bkDate" type="date" min="${istDate()}" max="${istDate(30)}" value="${d0}"></label>
  <label class="note" style="flex:1">${L.bkTime}<select class="field" id="bkTime"></select></label>
  <label class="note" style="flex:1">${L.bkGuests}<select class="field" id="bkGuests">${Array.from({length:max},(_,i)=>`<option value="${i+1}" ${i===1?"selected":""}>${i+1}</option>`).join("")}</select></label></div>
  ${custFields()}<label class="note" for="bkNote">${L.bkNote}</label><input class="field" id="bkNote" maxlength="300">
  <button class="big" type="button" id="bkSend">${L.bkSend}</button></div>`);
  const fill=()=>{const s=slotsFor($("#bkDate").value);$("#bkTime").innerHTML=s.length?s.map(x=>`<option value="${x}" ${x==="20:00"?"selected":""}>${tm12(x)}</option>`).join(""):`<option value="">${L.bkNoSlots}</option>`};fill();$("#bkDate").onchange=fill;
  $("#bkSend").onclick=async()=>{const d=$("#bkDate").value,tmv=$("#bkTime").value,g=+$("#bkGuests").value;if(!d||!tmv)return toast(L.bkNoSlots);if(!readCust())return;
    const b=$("#bkSend");b.disabled=true;
    try{await rpc("create_booking",{p_guests:g,p_when:new Date(`${d}T${tmv}:00+05:30`).toISOString(),p_note:$("#bkNote").value,...custArgs()});track("Schedule",{value:g});
      openSheet(`<h2>${L.bkDone}</h2><p>${esc(L.bkDoneNote(fmtD(`${d}T${tmv}:00+05:30`),tm12(tmv),g))}</p><button class="big" type="button" id="okClose">OK</button>`);$("#okClose").onclick=closeSheet}
    catch(e){b.disabled=false;fail(e)}}}

/* ---------- staff ---------- */
const S={user:null,role:null,orders:[],calls:[],pays:[],staff:[],stock:[],fb:[],cust:[],books:[],offers:[],redeem:[],qr:[]};
const VIEWS={owner:["owner","kitchen","floor"],manager:["owner","kitchen","floor"],kitchen:["kitchen"],waiter:["floor"]};
const OT={owner:["dash","book","cust","mkt","offers","menu","qr","stock","staff","fb","set"],manager:["dash","book","offers","menu","qr","stock","fb"]};
async function loadStaffData(){if(!S.role)return;const day=new Date();day.setHours(0,0,0,0);const from=new Date(Date.now()-3*864e5).toISOString();
  const [o,c,p,b]=await Promise.all([
    sb.from("orders").select("id,table_no,round,status,paid,subtotal,created_at,customer_name,order_items(id,item_id,name_en,name_hi,qty,price,jain,is_deal,station,done)").eq("paid",false).neq("status","cancelled").order("id"),
    sb.from("calls").select("*").is("resolved_at",null).order("id"),
    sb.from("payments").select("*").gte("created_at",day.toISOString()).order("id"),
    sb.from("bookings").select("*").gte("booking_at",from).order("booking_at").limit(500)]);
  for(const r of [o,c,p,b])if(r.error)throw r.error;S.orders=o.data;S.calls=c.data;S.pays=p.data;S.books=b.data;
  if(["owner","manager"].includes(S.role)){const [st,sk,fb,cu,of,rd]=await Promise.all([sb.from("staff").select("*").order("created_at"),sb.from("stock_items").select("*").order("id"),sb.from("feedback").select("*").order("id",{ascending:false}).limit(50),
      sb.from("customers").select("*").order("last_visit",{ascending:false,nullsFirst:false}).order("created_at",{ascending:false}).limit(5000),sb.from("offers").select("*").order("id",{ascending:false}),sb.from("offer_redemptions").select("offer_id")]);
    S.staff=st.data||[];S.stock=sk.data||[];S.fb=fb.data||[];S.cust=cu.data||[];S.offers=of.data||[];S.redeem=rd.data||[];try{S.qr=await rpc("table_qr_list")||[]}catch(e){S.qr=[]}}}
let refreshT=0;const refresh=()=>{clearTimeout(refreshT);refreshT=setTimeout(async()=>{try{await loadStaffData();renderStaff()}catch(e){fail(e)}},300)};
let channel=null;
function subscribe(){if(channel)return;channel=sb.channel("annapurna-live");["orders","order_items","calls","payments","bookings"].forEach(tb=>channel.on("postgres_changes",{event:"*",schema:"public",table:tb},refresh));channel.subscribe()}
const iname=i=>ui.lang==="hi"?i.name_hi:i.name_en;
function renderKitchen(){const L=t(),hi=ui.lang==="hi",STN={hot:["Hot kitchen","हॉट किचन"],sp:["Sandwich & pizza","सैंडविच और पिज़्ज़ा"],bev:["Beverage counter","बेवरेज काउंटर"]};
  const live=S.orders.filter(o=>o.status==="new"||o.status==="cooking");
  $("#kboard").innerHTML=Object.keys(STN).map(st=>{const tk=live.filter(o=>o.order_items.some(i=>i.station===st&&!i.done));
    return `<div class="kcol"><h2>${STN[st][hi?1:0]}<span class="note">${tk.length} ${L.orders}</span></h2>${tk.length?tk.map(o=>{const its=o.order_items.filter(i=>i.station===st&&!i.done),t0=new Date(o.created_at).getTime(),age=Date.now()-t0;
      return `<div class="ticket ${o.status==="cooking"?"cook":""} ${age>6e5?"late":""}"><header><span>${esc(o.table_no)} · ${L.round} ${o.round}${o.customer_name?" · "+esc(o.customer_name):""}</span><span class="timer" data-t="${t0}">${mm(age)}</span></header>
      <ul>${its.map(i=>`<li><b>${i.qty}×</b> ${esc(iname(i))}${i.jain?` <span class="jain">${L.jain.toUpperCase()}</span>`:""}</li>`).join("")}</ul>
      ${o.status==="new"?`<button class="ghost" type="button" data-start="${o.id}">${L.start}</button>`:`<button class="big" type="button" data-ready="${o.id}" data-st="${st}">${L.ready}</button>`}</div>`}).join(""):`<p class="empty">${L.noOrders}</p>`}</div>`}).join("")}
function bookRow(b,full){const L=t();const at=new Date(b.booking_at);const msg=L.bkMsg(b.name,b.guests,fmtD(at),fmtT(at));
  return `<div class="item"><span style="flex:1 1 220px"><b>${fmtT(at)}</b>${full?` · ${fmtD(at)}`:""} · ${esc(b.name)} · ${b.guests} 👤 <span class="tag" style="${b.status==="confirmed"?"background:#e8f5ec;color:#16632b":b.status==="pending"?"":"background:#eee;color:#555"}">${L.bkSt[b.status]}</span>${b.note?`<div class="note">${esc(b.note)}</div>`:""}${full&&b.source?`<div class="note">${L.source}: ${esc(b.source)}${b.campaign?" / "+esc(b.campaign):""}</div>`:""}</span>
  <span style="display:flex;gap:6px;flex-wrap:wrap">${b.status==="pending"?`<button class="big" style="width:auto" type="button" data-bk="${b.id}" data-s="confirmed">${L.confirm}</button>`:""}${["pending","confirmed"].includes(b.status)?`<button class="ghost" type="button" data-bk="${b.id}" data-s="seated">${L.seat}</button>`:""}
  <a class="ghost" style="text-decoration:none;display:inline-flex;align-items:center" target="_blank" rel="noopener" href="https://wa.me/91${esc(b.phone)}?text=${encodeURIComponent(msg)}">${L.waConfirm}</a><a class="ghost" style="text-decoration:none;display:inline-flex;align-items:center" href="tel:+91${esc(b.phone)}">${esc(b.phone)}</a>
  ${full&&["pending","confirmed"].includes(b.status)?`<button class="ghost" type="button" data-bk="${b.id}" data-s="no_show">${L.noshow}</button><button class="ghost" type="button" data-bk="${b.id}" data-s="cancelled">${L.cancel}</button>`:""}</span></div>`}
function renderFloor(){const L=t();
  $("#floorMap").innerHTML=TABLES.map(tb=>{const os=S.orders.filter(o=>o.table_no===tb),cl=S.calls.filter(c=>c.table_no===tb);
    const cls=cl.some(c=>c.kind==="bill"||c.kind==="upi")?"bill":os.some(o=>o.status==="ready")?"ready":os.length?"busy":"";
    const lab=cls==="bill"?L.bill:cls==="ready"?L.toServe:os.length?rs(os.reduce((s,o)=>s+o.subtotal,0)):L.free;
    const who=os.find(o=>o.customer_name)?.customer_name;return `<div class="tbl ${cls}"><b>${esc(tb)}</b>${who?`<div class="note">${esc(who)}</div>`:""}<span class="note">${lab}</span>${cl.length?`<div class="note">${cl.length} ${L.call}</div>`:""}</div>`}).join("");
  $("#callList").innerHTML=S.calls.length?S.calls.map(c=>{const t0=new Date(c.created_at).getTime();return `<div class="item"><span><b>${esc(c.table_no)}</b> · ${L.callN[c.kind]}${c.amount?" · "+rs(c.amount):""}${c.offer_code?" · "+esc(c.offer_code):""} <span class="note"><span class="timer" data-t="${t0}">${mm(Date.now()-t0)}</span> ${L.ago}</span></span>
    <span style="display:flex;gap:6px;flex-wrap:wrap">${c.kind==="upi"||c.kind==="bill"?`<button class="big" style="width:auto" type="button" data-settle="${esc(c.table_no)}" data-m="upi">${L.upiOk}</button><button class="big" style="width:auto" type="button" data-settle="${esc(c.table_no)}" data-m="cash">${L.cashOk}</button>`:`<button class="ghost" type="button" data-done="${c.id}">${L.done}</button>`}</span></div>`}).join(""):`<p class="empty">${L.noCalls}</p>`;
  const rd=S.orders.filter(o=>o.status==="ready");
  const soon=S.books.filter(b=>["pending","confirmed"].includes(b.status)&&new Date(b.booking_at)-Date.now()<3*36e5&&new Date(b.booking_at)-Date.now()>-36e5);
  $("#serveList").innerHTML=(rd.length?rd.map(o=>`<div class="item"><span><b>${esc(o.table_no)}</b> · ${o.order_items.map(i=>esc(i.qty+"× "+iname(i))).join(", ")}</span><button class="ghost" type="button" data-serve="${o.id}">${L.served}</button></div>`).join(""):`<p class="empty">${L.noReady}</p>`)+
    `<h2 style="margin-top:16px">${L.nextBk}</h2>`+(soon.length?soon.map(b=>bookRow(b,false)).join(""):`<p class="empty">${L.noBk}</p>`)}

/* owner */
const daysAgo=d=>d?(Date.now()-new Date(d))/864e5:Infinity;
function bdaySoon(c){if(!c.birthday_day||!c.birthday_month)return false;const n=new Date();for(let i=0;i<=7;i++){const d=new Date(n.getTime()+i*864e5);if(d.getDate()===c.birthday_day&&d.getMonth()+1===c.birthday_month)return true}return false}
function segment(key){const C=S.cust;const sp=[...C].map(c=>c.total_spent).sort((a,b)=>b-a);const cut=sp.length?Math.max(1,sp[Math.floor(sp.length*0.2)]||sp[0]):1;
  const f={all:()=>true,new:c=>c.visits===1,regular:c=>c.visits>=3,lapsed:c=>c.visits>0&&daysAgo(c.last_visit)>=15&&daysAgo(c.last_visit)<45,lost:c=>c.visits>0&&daysAgo(c.last_visit)>=45,bday:bdaySoon,top:c=>c.total_spent>0&&c.total_spent>=cut,booked:c=>c.visits===0}[key];return C.filter(f)}
function renderOwner(){const L=t(),hi=ui.lang==="hi";
  const allowed=OT[S.role]||[];if(!allowed.includes(ui.otab))ui.otab=allowed[0];
  let h=`<div class="chips" style="padding-top:0">${Object.entries(L.oTabs).filter(([k])=>allowed.includes(k)).map(([k,v])=>`<button type="button" data-otab="${k}" aria-pressed="${ui.otab===k}">${v}</button>`).join("")}</div>`;
  if(ui.otab==="dash"){const P=S.pays,sales=P.reduce((s,p)=>s+p.total,0),n=P.length,avg=n?sales/n:0,upi=P.filter(p=>p.method==="upi").reduce((s,p)=>s+p.total,0),disc=P.reduce((s,p)=>s+(p.discount||0)+(p.points_used||0),0),qty={};
    P.forEach(p=>(p.items||[]).forEach(i=>qty[i.item_id]=(qty[i.item_id]||0)+i.qty));
    const top=Object.entries(qty).sort((a,b)=>b[1]-a[1]).slice(0,6),tmax=top.length?top[0][1]:1,hrs=[];
    for(let x=0;x<24;x++)hrs.push([x,P.filter(p=>new Date(p.created_at).getHours()===x).reduce((s,p)=>s+p.total,0)]);
    const busy=hrs.filter(x=>x[1]),hmax=Math.max(1,...hrs.map(x=>x[1])),peak=hrs.reduce((a,b)=>b[1]>a[1]?b:a,[0,0]);
    const live=S.orders.reduce((s,o)=>s+o.subtotal,0),hl=x=>x===0?"12 am":x<12?x+" am":x===12?"12 pm":(x-12)+" pm";
    h+=`<div class="hero"><span class="note">${L.today}, ${new Date().toLocaleDateString(hi?"hi-IN":"en-IN",{day:"numeric",month:"long"})}</span><h2>${n?L.head(rs(sales),hl(peak[0])):L.headNone}</h2>
    <div class="kpis"><div class="kpi"><span>${L.bills}</span><b>${n}</b></div><div class="kpi"><span>${L.avg}</span><b>${rs(avg)}</b></div><div class="kpi"><span>${L.live}</span><b>${rs(live)}</b></div>${S.role==="owner"?`<div class="kpi"><span>${L.members}</span><b>${S.cust.length}</b></div>`:""}</div></div>
    <div class="two"><div class="panel"><h2>${L.hourly}</h2><div class="rows">${busy.map(([x,v])=>`<div class="row"><span>${hl(x)}</span><div class="track"><div class="fill m" style="width:${v/hmax*100}%"></div></div><span class="num">${rs(v)}</span></div>`).join("")||`<p class="empty">${L.noBills}</p>`}</div></div>
    <div class="panel"><h2>${L.top}</h2><div class="rows">${top.map(([id,q])=>`<div class="row"><span>${esc(nm(byId(id))||id)}</span><div class="track"><div class="fill" style="width:${q/tmax*100}%"></div></div><span class="num">${q} ${L.sold}</span></div>`).join("")||`<p class="empty">${L.noBills}</p>`}</div>
    <h2 style="margin-top:18px">${L.mix}</h2><div class="split"><div style="width:${sales?upi/sales*100:0}%;background:var(--maroon)"></div><div style="flex:1;background:var(--marigold)"></div></div>
    <div class="stlab"><span>UPI ${rs(upi)}</span><span>${L.cashCard} ${rs(sales-upi)}</span></div>${disc?`<p class="note">${L.discToday(rs(disc))}</p>`:""}</div></div>
    <div class="two">${S.role!=="owner"?"":`<div class="panel"><h2>${L.loyal}</h2>${[...S.cust].sort((a,b)=>b.total_spent-a.total_spent).slice(0,8).map(c=>`<div class="item"><span>${esc(c.name||"")} <span class="note">${esc(maskP(c.phone))}</span></span><span class="note">${c.visits} ${L.visits} · <b>${rs(c.total_spent)}</b></span></div>`).join("")||`<p class="empty">–</p>`}</div>`}
    <div class="panel"><h2>${L.stock}</h2>${S.stock.filter(s=>Number(s.qty)<=Number(s.low_at)&&Number(s.low_at)>0).map(s=>`<div class="item"><span>${esc(hi?s.name_hi:s.name_en)}</span><span class="tag" style="background:#fde2e2;color:#a11">${L.low}: ${esc(s.qty)} ${esc(s.unit)}</span></div>`).join("")||`<p class="empty">✓</p>`}</div></div>`}
  else if(ui.otab==="book"){const now=new Date(),d0=new Date();d0.setHours(0,0,0,0);const d1=new Date(d0.getTime()+864e5);
    const list=S.books.filter(b=>{const at=new Date(b.booking_at);return ui.bkf==="today"?at>=d0&&at<d1:ui.bkf==="up"?at>=d1:at<now});
    h+=`<div class="panel"><div class="chips" style="padding-top:0">${Object.entries(L.bkFilter).map(([k,v])=>`<button type="button" data-bkf="${k}" aria-pressed="${ui.bkf===k}">${v}</button>`).join("")}</div>${list.length?list.map(b=>bookRow(b,true)).join(""):`<p class="empty">${L.noBk}</p>`}</div>`}
  else if(ui.otab==="cust"){h+=`<div class="panel"><div class="vtitle" style="margin-bottom:8px"><h2>${L.custH(S.cust.length)}</h2><button class="ghost" type="button" id="csvBtn"${S.cust.length?"":" disabled"}>${L.csv}</button></div>
    <div class="scroll"><table class="stack" style="width:100%;border-collapse:collapse;font-size:14px"><thead><tr style="text-align:left"><th>${L.name}</th><th>${L.yourPhone}</th><th>${L.visits}</th><th>${L.spent}</th><th>${L.lastVisit}</th><th>${L.source}</th><th>${L.offersCol}</th></tr></thead><tbody>
    ${S.cust.map(c=>`<tr style="border-top:1px solid var(--line)"><td style="padding:8px 4px">${esc(c.name||"–")}${c.birthday_day?` <span class="note">🎂 ${c.birthday_day}/${c.birthday_month}</span>`:""}</td><td><a href="tel:+91${esc(c.phone)}">${esc(c.phone)}</a></td><td class="num">${c.visits}</td><td class="num">${rs(c.total_spent)}</td><td>${c.last_visit?new Date(c.last_visit).toLocaleDateString("en-IN"):"–"}</td><td>${esc(c.first_source||L.direct)}</td><td><input type="checkbox" data-optout="${esc(c.phone)}" ${c.offers_ok?"":"checked"} aria-label="${L.optOut}" style="width:20px;height:20px;accent-color:var(--maroon)"></td></tr>`).join("")||`<tr><td colspan="7" class="empty">${L.noCust}</td></tr>`}</tbody></table></div></div>`}
  else if(ui.otab==="mkt"){const segs=Object.keys(L.segs);const list=segment(ui.seg),ok=list.filter(c=>c.offers_ok);const offs=S.offers.filter(o=>o.active);
    const msgT=($("#mktMsg")&&$("#mktMsg").dataset.forseg===ui.seg)?$("#mktMsg").value:L.tmpl[ui.seg];const code=$("#mktCode")?.value||(offs[0]?.code||"");
    const src={};S.cust.forEach(c=>{const k=c.first_source||L.direct;src[k]=src[k]||{n:0,spent:0};src[k].n++;src[k].spent+=c.total_spent});
    h+=`<div class="panel"><h2>${L.segPick}</h2><div class="chips" style="padding-top:0;flex-wrap:wrap">${segs.map(k=>{const all=segment(k),c=all.filter(x=>x.offers_ok).length;return `<button type="button" data-seg="${k}" aria-pressed="${ui.seg===k}">${L.segs[k]} · ${c}/${all.length}</button>`}).join("")}</div>
    <p class="note">${ok.length} ${L.withConsent} / ${list.length}</p>
    <div class="tools"><label class="note">${L.offerPick} <select class="field" id="mktCode"><option value="">${L.none}</option>${offs.map(o=>`<option value="${esc(o.code)}" ${o.code===code?"selected":""}>${esc(o.code)} – ${esc(o.title)}</option>`).join("")}</select></label>
    <button class="ghost" type="button" id="metaCsv"${ok.length?"":" disabled"}>${L.metaCsv}</button><button class="ghost" type="button" id="googleCsv"${ok.length?"":" disabled"}>${L.googleCsv}</button></div>
    <label class="note" for="mktMsg">${L.msg}</label><textarea class="field" id="mktMsg" data-forseg="${ui.seg}" rows="3">${esc(msgT)}</textarea><p class="note">${L.msgHelp}</p>
    <div id="waList">${ok.map(c=>{const text=msgT.replace(/\{name\}/g,(c.name||"").split(" ")[0]).replace(/\{code\}/g,code);return `<div class="item"><span>${esc(c.name||"")} <span class="note">${esc(c.phone)}</span></span><a class="big" style="width:auto;text-decoration:none;padding:8px 16px" target="_blank" rel="noopener" href="https://wa.me/91${esc(c.phone)}?text=${encodeURIComponent(text)}">${L.openWa}</a></div>`}).join("")}</div></div>
    <div class="panel" style="margin-top:16px"><h2>${L.srcTitle}</h2><p class="note">${L.srcNote}</p>${Object.entries(src).sort((a,b)=>b[1].n-a[1].n).map(([k,v])=>`<div class="item"><span>${esc(k)}</span><span class="note">${v.n} · ${rs(v.spent)}</span></div>`).join("")||`<p class="empty">–</p>`}</div>`}
  else if(ui.otab==="offers"){const uses={};S.redeem.forEach(r=>uses[r.offer_id]=(uses[r.offer_id]||0)+1);
    h+=`<div class="two" style="margin-top:0"><div class="panel"><h2>${L.offH}</h2>${S.offers.map(o=>`<div class="item"><span><b>${esc(o.code)}</b> · ${esc(o.title)}<div class="note">${o.kind==="flat"?rs(o.value):o.value+"%"}${o.min_bill?" · ≥ "+rs(o.min_bill):""}${o.valid_to?" · → "+esc(o.valid_to):""} · ${uses[o.id]||0} ${L.uses}</div></span>
    <label style="display:flex;gap:6px;align-items:center"><input type="checkbox" data-offact="${o.id}" ${o.active?"checked":""} style="width:20px;height:20px;accent-color:var(--maroon)"> ${L.active}</label></div>`).join("")||`<p class="empty">${L.noOff}</p>`}</div>
    <div class="panel"><h2>${L.offNew}</h2><div style="display:grid;gap:8px"><input class="field" id="ofCode" placeholder="${L.offCode}" maxlength="20" style="text-transform:uppercase"><input class="field" id="ofTitle" placeholder="${L.offTitle}" maxlength="60">
    <div class="tools"><select class="field" id="ofKind" style="flex:1" aria-label="${L.offKind}"><option value="flat">${L.flat}</option><option value="percent">${L.percent}</option></select><input class="field" id="ofValue" type="number" min="1" placeholder="${L.offValue}" style="flex:1"></div>
    <input class="field" id="ofMin" type="number" min="0" placeholder="${L.offMin}"><input class="field" id="ofMax" type="number" min="1" placeholder="${L.offMax}">
    <label class="note">${L.offTo}<input class="field" id="ofTo" type="date"></label><label class="opt"><input type="checkbox" id="ofOnce" checked> ${L.offOnce}</label><button class="big" type="button" id="ofAdd">${L.offAdd}</button></div></div></div>`}
  else if(ui.otab==="menu"){const withPh=MENU.filter(m=>m.image_url).length;h+=`<p class="note">${L.photoNote} (${withPh}/${MENU.length})</p>`+CATS.map(c=>`<div class="panel" style="margin-bottom:12px"><h2>${esc(hi?c.name_hi:c.name_en)}</h2>${MENU.filter(m=>m.category_id===c.id).map(m=>`<div class="item"><label style="display:flex;gap:8px;align-items:center;flex:1 1 200px"><input type="checkbox" data-av="${esc(m.id)}" ${m.available?"checked":""} style="width:20px;height:20px;accent-color:var(--maroon)" aria-label="${L.avail}">${m.image_url?`<img class="thumb" src="${esc(m.image_url)}" alt="" loading="lazy">`:`<span class="thumb"></span>`} ${esc(nm(m))}</label>
    <span style="display:flex;gap:6px;align-items:center"><button class="ghost" type="button" data-photo="${esc(m.id)}">${m.image_url?L.changePhoto:L.addPhoto}</button>₹<input class="field" style="width:90px;min-height:40px" type="number" min="1" value="${m.price}" data-pr="${esc(m.id)}" aria-label="${L.price}"></span></div>`).join("")}</div>`).join("")}
  else if(ui.otab==="qr"){const base=location.origin+location.pathname;
    h+=`<div class="panel"><div class="vtitle noprint" style="margin-bottom:8px"><h2>${L.qrH}</h2><button class="big" style="width:auto" type="button" id="printQr">${L.print}</button></div><p class="note noprint">${L.qrNote}</p>
    ${S.role==="owner"?`<div class="tools noprint" style="margin:8px 0 14px"><input class="field" id="newTable" type="number" min="1" max="200" placeholder="${L.tableNo}" style="max-width:160px"><button class="ghost" type="button" id="addTableBtn">${L.addTable}</button></div>`:""}
    <div class="qrcards">${S.qr.map(x=>{let svg="";try{const q=qrcode(0,"M");q.addData(base+"?t="+x.qr_token);q.make();svg=q.createSvgTag({cellSize:4,margin:1})}catch(e){}
      return `<div class="qrcard"><div style="font-family:var(--h);font-weight:700;font-size:20px;color:var(--maroon)">Annapurna</div><h3>${L.tbl} ${esc(x.table_no.replace("T",""))}</h3>${svg}<p class="note" style="margin:6px 0 0">${L.scanOrder}</p>${S.role==="owner"?`<button class="ghost noprint" type="button" style="margin-top:8px" data-rotate="${esc(x.table_no)}">${L.newQr}</button>`:""}</div>`}).join("")}</div></div>`}
  else if(ui.otab==="stock"){h+=`<div class="panel"><h2>${L.stock}</h2><p class="note">${L.stockNote}</p>${S.stock.map(s=>`<div class="item"><span style="flex:1 1 140px">${esc(hi?s.name_hi:s.name_en)} <span class="note">(${esc(s.unit)})</span>${Number(s.low_at)>0&&Number(s.qty)<=Number(s.low_at)?` <span class="tag" style="background:#fde2e2;color:#a11">${L.low}</span>`:""}</span>
    <label class="note">${L.qty} <input class="field" style="width:90px;min-height:40px" type="number" step="0.1" min="0" value="${esc(s.qty)}" data-sq="${s.id}"></label><label class="note">${L.lowAt} <input class="field" style="width:90px;min-height:40px" type="number" step="0.1" min="0" value="${esc(s.low_at)}" data-sl="${s.id}"></label><button class="ghost" type="button" data-ssave="${s.id}">${L.save}</button></div>`).join("")}
    <h3 style="font-size:16px;margin-top:14px">${L.addItem}</h3><div class="tools" style="margin-top:8px"><input class="field" id="niName" placeholder="${L.item}" style="flex:2 1 160px"><input class="field" id="niUnit" placeholder="${L.unit} (kg, L, pcs)" style="flex:1 1 100px"><button class="big" style="width:auto" type="button" id="niAdd">${L.addItem}</button></div></div>`}
  else if(ui.otab==="staff"){h+=`<div class="two" style="margin-top:0"><div class="panel"><h2>${L.staffList}</h2>${S.staff.map(s=>`<div class="item"><span>${esc(s.name)} <span class="note">· ${L.roles[s.role]}</span></span>${s.role!=="owner"&&S.role==="owner"?`<button class="ghost" type="button" data-rm="${esc(s.user_id)}">${L.remove}</button>`:""}</div>`).join("")}</div>
    ${S.role==="owner"?`<div class="panel"><h2>${L.addStaff}</h2><p class="note">${L.staffNote}</p><div style="display:grid;gap:8px"><input class="field" id="sfEmail" type="email" placeholder="${L.email}"><input class="field" id="sfName" placeholder="${L.name}"><select class="field" id="sfRole">${["manager","kitchen","waiter"].map(r=>`<option value="${r}">${L.roles[r]}</option>`).join("")}</select><button class="big" type="button" id="sfAdd">${L.addStaff}</button></div></div>`:""}</div>`;h+=`<div class="panel" style="margin-top:16px"><h2>${L.accessH}</h2><div class="scroll"><table class="access"><thead><tr>${L.accessCols.map(c=>`<th>${c}</th>`).join("")}</tr></thead><tbody>${L.accessRows.map(r=>`<tr>${r.map((c,i)=>`<td${i?' style="text-align:center"':""}>${c}</td>`).join("")}</tr>`).join("")}</tbody></table></div><p class="note">${L.loginNote}</p></div>`;}
  else if(ui.otab==="fb"){h+=`<div class="panel"><h2>${L.oTabs.fb}</h2>${S.fb.map(f=>`<div class="item" style="display:block"><div>${esc(f.message)}</div><div class="note">${esc(f.table_no||"")} · ${new Date(f.created_at).toLocaleString("en-IN")}</div></div>`).join("")||`<p class="empty">${L.noFb}</p>`}</div>`}
  else{const s=SET;h+=`<div class="panel" style="max-width:640px"><h2>${L.setH}</h2><div style="display:grid;gap:8px">
    <div class="tools"><label class="note" style="flex:1">${L.open}<input class="field" id="stOpen" type="time" value="${esc((s.open_time||"").slice(0,5))}"></label><label class="note" style="flex:1">${L.close}<input class="field" id="stClose" type="time" value="${esc((s.close_time||"").slice(0,5))}"></label></div>
    <label class="note">${L.maxParty}<input class="field" id="stMax" type="number" min="1" max="100" value="${esc(s.max_party)}"></label>
    <label class="note">${L.phone}<input class="field" id="stPhone" type="tel" value="${esc(s.phone||"")}"></label><label class="note">${L.wa}<input class="field" id="stWa" type="tel" value="${esc(s.whatsapp||"")}"></label>
    <label class="note">${L.upiId}<input class="field" id="stUpi" value="${esc(s.upi_id||"")}" placeholder="annapurna@okaxis"></label>
    <label class="note">${L.pixel}<input class="field" id="stPixel" inputmode="numeric" value="${esc(s.meta_pixel_id||"")}"></label><label class="note">${L.ga4}<input class="field" id="stGa" value="${esc(s.ga4_id||"")}" placeholder="G-XXXXXXXXXX"></label>
    <label class="note">${L.address}<input class="field" id="stAddr" value="${esc(s.address||"")}"></label><p class="note">${L.setNote}</p><button class="big" type="button" id="stSave">${L.save}</button></div></div>`}
  $("#ownerBox").innerHTML=h}
function renderLogin(msg){const L=t();$("#loginBox").innerHTML=`<div class="panel" style="max-width:420px;margin:24px auto"><h2>${L.staffLogin}</h2><p class="note">${L.loginNote}</p>${msg?`<p>${esc(msg)}</p>`:""}
  ${S.user?(S.claimable?`<p class="note">${L.claimNote}</p><input class="field" id="ownName" placeholder="${L.name}" style="margin-bottom:8px"><button class="big" type="button" id="claimBtn">${L.claim}</button>`:"")+`<button class="ghost" type="button" id="logoutBtn2" style="margin-top:8px;width:100%">${L.logout}</button>`:
  `<form id="loginForm" style="display:grid;gap:8px"><input class="field" id="lgEmail" type="email" autocomplete="username" placeholder="${L.email}" required><input class="field" id="lgPass" type="password" autocomplete="current-password" placeholder="${L.password}" required minlength="6">
  <button class="big" type="submit">${L.signIn}</button><button class="ghost" type="button" id="signUpBtn">${L.signUp}</button></form>`}
  <p class="note" style="margin-top:12px"><a href="./">${L.guestLink}</a></p></div>`}
async function afterAuth(){const {data:{session}}=await sb.auth.getSession();S.user=session?.user||null;S.role=null;
  if(!S.user)return renderStaff();
  try{S.role=await rpc("my_role")}catch(e){S.role=null}
  if(!S.role){if(S.claimable!==false)S.claimable=true;renderStaff(t().notStaff(S.user.email));return}
  if(!VIEWS[S.role].includes(ui.view))ui.view=VIEWS[S.role][0];
  try{await loadStaffData()}catch(e){fail(e)}subscribe();renderStaff()}
function renderStaff(msg){const L=t();const logged=S.user&&S.role;
  $("#staffTabs").innerHTML=logged?VIEWS[S.role].map(v=>`<button role="tab" data-v="${v}" aria-selected="${ui.view===v}">${L.modes[v]}</button>`).join("")+`<span class="roleb" style="margin-left:auto">${L.roleDash[S.role]}</span><button type="button" id="logoutBtn">${L.logout}</button>`:"";
  $("#loginBox").style.display=logged?"none":"";if(!logged)renderLogin(msg);
  ["kitchen","floor","owner"].forEach(v=>$("#v-"+v).classList.toggle("on",!!logged&&ui.view===v));
  if(!logged)return;
  $("#kTitle").textContent=L.kTitle;$("#kNote").innerHTML=esc(L.kNote)+` <button class="ghost" type="button" id="soldBtn" style="margin-left:8px">${L.soldOut}</button>`;$("#fTitle").textContent=L.fTitle;$("#callsH").textContent=L.calls;$("#serveH").textContent=L.serve;
  if(ui.view==="kitchen")renderKitchen();else if(ui.view==="floor")renderFloor();else renderOwner()}

/* photo: shrink on the phone before upload (fast menu, small storage) */
async function shrink(file){let src;try{src=await createImageBitmap(file,{imageOrientation:"from-image"})}catch(e){src=await new Promise((ok,no)=>{const im=new Image();im.onload=()=>ok(im);im.onerror=no;im.src=URL.createObjectURL(file)})}
  const max=900,k=Math.min(1,max/Math.max(src.width,src.height)),c=document.createElement("canvas");c.width=Math.round(src.width*k);c.height=Math.round(src.height*k);c.getContext("2d").drawImage(src,0,0,c.width,c.height);
  let b=await new Promise(r=>c.toBlob(r,"image/webp",0.8));if(!b||b.type!=="image/webp")b=await new Promise(r=>c.toBlob(r,"image/jpeg",0.82));return b}
function pickPhoto(id){const inp=document.createElement("input");inp.type="file";inp.accept="image/*";inp.onchange=async()=>{const f=inp.files[0];if(!f)return;toast(t().uploading);
  try{const b=await shrink(f),ext=b.type==="image/webp"?"webp":"jpg",path=`${id}-${Date.now()}.${ext}`;
    const up=await sb.storage.from("menu").upload(path,b,{contentType:b.type,cacheControl:"31536000"});if(up.error)throw up.error;
    const url=sb.storage.from("menu").getPublicUrl(path).data.publicUrl;const {error}=await sb.from("menu_items").update({image_url:url}).eq("id",id);if(error)throw error;
    byId(id).image_url=url;toast(t().saved);renderOwner()}catch(e){fail(e)}};inp.click()}
function soldSheet(){const L=t();openSheet(`<h2>${L.soldOut}</h2><p class="note">${L.soldNote}</p><input class="field" id="soldQ" type="search" placeholder="${L.search}" style="margin:8px 0"><div id="soldList"></div>`);renderSold()}
function renderSold(){const q=($("#soldQ")?.value||"").toLowerCase();const list=MENU.filter(m=>!q||(m.name_en+" "+m.name_hi).toLowerCase().includes(q));
  list.sort((a,b)=>(a.available?1:0)-(b.available?1:0)||a.sort-b.sort);
  $("#soldList").innerHTML=list.map(m=>`<label class="opt" style="margin:6px 0"><input type="checkbox" data-sold="${esc(m.id)}" ${m.available?"checked":""} style="width:22px;height:22px;accent-color:var(--maroon)"> ${esc(nm(m))}${m.available?"":` <span class="tag" style="background:#fde2e2;color:#a11">${t().soldTag}</span>`}</label>`).join("")}
/* ---------- shell ---------- */
function render(){const L=t();document.documentElement.lang=ui.lang;$("#sub").textContent=L.sub;$("#langBtn").textContent=L.lang;
  $("#guestBox").style.display=ui.mode==="guest"?"":"none";$("#staffBox").style.display=ui.mode==="staff"?"":"none";$("#tableTag").style.display=ui.mode==="guest"&&ui.table?"":"none";
  if(ui.mode==="guest"){$("#tLab").textContent=L.tbl+" "+ui.table.replace("T","");$("#q").placeholder=L.search;$("#jainLab").textContent=L.jainOnly;
    $("#home").style.display=ui.table?"none":"";if(!ui.table)renderHome();renderMenu();renderCart()}
  else renderStaff()}
$("#langBtn").onclick=()=>{ui.lang=ui.lang==="en"?"hi":"en";try{localStorage.setItem("annapurna-lang",ui.lang)}catch(e){}render()};
$("#q").oninput=e=>{ui.q=e.target.value;renderMenu()};
$("#jainOnly").onchange=e=>{ui.jainOnly=e.target.checked;renderMenu()};
$("#cartbar").onclick=()=>$("#cartcol").scrollIntoView({behavior:"smooth"});
document.addEventListener("submit",async e=>{if(e.target.id!=="loginForm")return;e.preventDefault();
  const {error}=await sb.auth.signInWithPassword({email:$("#lgEmail").value.trim(),password:$("#lgPass").value});if(error)return fail(error)});
document.addEventListener("input",e=>{if(e.target.id==="soldQ")return renderSold();if(e.target.id==="mktMsg"){const code=$("#mktCode")?.value||"";const ok=segment(ui.seg).filter(c=>c.offers_ok);const L=t();
  $("#waList").innerHTML=ok.map(c=>{const text=e.target.value.replace(/\{name\}/g,(c.name||"").split(" ")[0]).replace(/\{code\}/g,code);return `<div class="item"><span>${esc(c.name||"")} <span class="note">${esc(c.phone)}</span></span><a class="big" style="width:auto;text-decoration:none;padding:8px 16px" target="_blank" rel="noopener" href="https://wa.me/91${esc(c.phone)}?text=${encodeURIComponent(text)}">${L.openWa}</a></div>`}).join("")}});
document.addEventListener("change",async e=>{const d=e.target.dataset;
  try{if(d.av){const v=e.target.checked;const {error}=await sb.from("menu_items").update({available:v}).eq("id",d.av);if(error)throw error;byId(d.av).available=v;toast(t().saved)}
  else if(d.pr){const v=Math.round(Number(e.target.value));if(!(v>0))return;const {error}=await sb.from("menu_items").update({price:v}).eq("id",d.pr);if(error)throw error;byId(d.pr).price=v;toast(t().saved)}
  else if(d.offact){const {error}=await sb.from("offers").update({active:e.target.checked}).eq("id",+d.offact);if(error)throw error;toast(t().saved);await loadStaffData()}
  else if(d.sold){const v=e.target.checked;await rpc("set_item_available",{p_id:d.sold,p_available:v});byId(d.sold).available=v;toast(t().saved);renderSold()}
  else if(d.optout){const {error}=await sb.from("customers").update({offers_ok:!e.target.checked}).eq("phone",d.optout);if(error)throw error;const c=S.cust.find(x=>x.phone===d.optout);if(c)c.offers_ok=!e.target.checked;toast(t().saved)}
  else if(e.target.id==="mktCode")renderOwner()}catch(err){fail(err)}});
document.addEventListener("click",async e=>{const a=e.target.closest("a[data-track]");if(a)track(a.dataset.track);
  const b=e.target.closest("button");if(!b)return;const d=b.dataset;
  try{
  if(d.c){ui.cat=d.c;renderMenu()}else if(d.add)askAdd(d.add);else if(d.zoom)zoomSheet(d.zoom)
  else if(d.inc){ui.cart[+d.inc].qty++;renderCart()}
  else if(d.dec){const c=ui.cart[+d.dec];c.qty--;if(c.qty<1)ui.cart.splice(+d.dec,1);renderCart()}
  else if(d.call)await call(d.call);else if(b.id==="placeBtn")await placeOrder();else if(b.id==="billBtn")await billSheet()
  else if(b.id==="whoBtn")whoSheet();else if(b.id==="bookBtn")bookSheet()
  else if(b.id==="installBtn"&&installEvt){installEvt.prompt();installEvt=null;renderHome()}
  else if(d.v){ui.view=d.v;history.replaceState(null,"",location.pathname+location.search+"#"+d.v);renderStaff()}
  else if(d.otab){ui.otab=d.otab;renderOwner()}
  else if(d.photo)pickPhoto(d.photo);else if(b.id==="soldBtn")soldSheet();else if(b.id==="printQr")window.print()
  else if(b.id==="addTableBtn"){const n=+$("#newTable").value;if(!(n>0))return;await rpc("add_table",{p_no:n});await loadStaffData();TABLES=S.qr.map(x=>x.table_no);renderOwner();toast(t().saved)}
  else if(d.rotate){const L=t(),tb=d.rotate;openSheet(`<h2>${L.newQr} · ${esc(tb)}</h2><p>${esc(L.newQrQ(tb))}</p><div style="display:grid;gap:8px"><button class="big" type="button" id="rotOk" data-tb="${esc(tb)}">${L.newQr}</button><button class="ghost" type="button" id="rotNo">${L.cancel}</button></div>`)}
  else if(b.id==="rotNo")closeSheet()
  else if(b.id==="rotOk"){await rpc("rotate_table_qr",{p_table:d.tb});closeSheet();await loadStaffData();renderOwner();toast(t().saved)}else if(d.bkf){ui.bkf=d.bkf;renderOwner()}else if(d.seg){ui.seg=d.seg;renderOwner()}
  else if(d.start){await rpc("kitchen_start",{p_order:+d.start});refresh()}
  else if(d.ready){await rpc("kitchen_ready",{p_order:+d.ready,p_station:d.st});refresh()}
  else if(d.done){await rpc("resolve_call",{p_call:+d.done});refresh()}
  else if(d.serve){await rpc("serve_order",{p_order:+d.serve});refresh()}
  else if(d.bk){await rpc("set_booking_status",{p_id:+d.bk,p_status:d.s});refresh()}
  else if(d.settle){b.disabled=true;const tot=await rpc("settle_table",{p_table:d.settle,p_method:d.m});toast(t().got(d.settle,rs(tot)));refresh()}
  else if(d.ssave){const id=+d.ssave;const q=Number($(`[data-sq="${id}"]`).value),l=Number($(`[data-sl="${id}"]`).value);const {error}=await sb.from("stock_items").update({qty:q,low_at:l,updated_at:new Date().toISOString()}).eq("id",id);if(error)throw error;toast(t().saved);await loadStaffData();renderOwner()}
  else if(b.id==="niAdd"){const n=$("#niName").value.trim(),u=$("#niUnit").value.trim();if(!n||!u)return;const {error}=await sb.from("stock_items").insert({name_en:n,name_hi:n,unit:u});if(error)throw error;await loadStaffData();renderOwner()}
  else if(b.id==="ofAdd"){const code=$("#ofCode").value.trim().toUpperCase(),title=$("#ofTitle").value.trim(),val=+$("#ofValue").value;if(!/^[A-Z0-9]{3,20}$/.test(code)||!title||!(val>0))return toast(t().offCode+" / "+t().offTitle+" / "+t().offValue);
    const {error}=await sb.from("offers").insert({code,title,kind:$("#ofKind").value,value:val,min_bill:+$("#ofMin").value||0,max_discount:+$("#ofMax").value||null,valid_to:$("#ofTo").value||null,once_per_customer:$("#ofOnce").checked});if(error)throw error;toast(t().saved);await loadStaffData();renderOwner()}
  else if(b.id==="stSave"){const up={open_time:$("#stOpen").value||"09:00",close_time:$("#stClose").value||"23:00",max_party:+$("#stMax").value||20,phone:$("#stPhone").value.trim()||null,whatsapp:$("#stWa").value.trim()||null,upi_id:$("#stUpi").value.trim()||null,meta_pixel_id:$("#stPixel").value.trim()||null,ga4_id:$("#stGa").value.trim().toUpperCase()||null,address:$("#stAddr").value.trim()||SET.address};
    const {error}=await sb.from("settings").update(up).eq("id",1);if(error)throw error;Object.assign(SET,up);toast(t().saved)}
  else if(b.id==="csvBtn")download("annapurna-customers.csv",[["Name","Mobile","Visits","Spent","Points","Last visit","Birthday","Came from","Campaign","Offers OK","First seen"]].concat(S.cust.map(c=>[c.name,c.phone,c.visits,c.total_spent,c.points,c.last_visit||"",c.birthday_day?`${c.birthday_day}/${c.birthday_month}`:"",c.first_source||"",c.first_campaign||"",c.offers_ok?"yes":"no",c.created_at])))
  else if(b.id==="metaCsv"){const ok=segment(ui.seg).filter(c=>c.offers_ok);download(`annapurna-meta-${ui.seg}.csv`,[["phone","fn","ct","st","country"]].concat(ok.map(c=>["91"+c.phone,(c.name||"").split(" ")[0].toLowerCase(),"indore","mp","in"])))}
  else if(b.id==="googleCsv"){const ok=segment(ui.seg).filter(c=>c.offers_ok);download(`annapurna-google-${ui.seg}.csv`,[["Phone","First Name","Country"]].concat(ok.map(c=>["+91"+c.phone,(c.name||"").split(" ")[0],"IN"])))}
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
  const tok=(p.get("t")||"").replace(/[^a-z0-9]/gi,"").slice(0,40);
  try{const [c,m,tb,st]=await Promise.all([sb.from("categories").select("*").order("sort"),sb.from("menu_items").select("*").order("sort"),sb.from("restaurant_tables").select("table_no,sort").order("sort"),sb.from("settings").select("*").eq("id",1).maybeSingle()]);
    for(const r of [c,m,tb,st])if(r.error)throw r.error;CATS=c.data;MENU=m.data;TABLES=tb.data.map(x=>x.table_no);SET=st.data||{}}catch(e){fail(e)}
  ui.table="";if(tok){try{ui.table=await rpc("guest_table",{p_token:tok});ui.tok=tok}catch(e){ui.badQr=true}}
  else if(p.has("table"))ui.badQr=true;
  if(ui.mode==="guest")rpc("popular_pairs").then(x=>{PAIRS=x||{};renderCart()}).catch(()=>{});
  render();
  if(ui.mode==="guest"){loadTracking();track("ViewContent",{content_type:"product_group"});if(ui.table){loadStatus();setInterval(loadStatus,5000)}if(p.has("book"))bookSheet()}
  else{sb.auth.onAuthStateChange(ev=>{if(ev==="SIGNED_IN"||ev==="SIGNED_OUT")afterAuth()});afterAuth();setInterval(()=>{if(S.role)refresh()},20000)}
  if(navigator.serviceWorker)navigator.serviceWorker.register("sw.js").catch(()=>{})}
boot();
}
