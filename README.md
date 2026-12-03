# Annapurna – restaurant app

Pure veg family restaurant & cafe, Metro Tower, Vijay Nagar, Indore.

## Links
- Home / ads landing page (menu, table booking, call, WhatsApp, directions, install app): `https://rahularora8796-pro.github.io/annapurna-app/`
- Direct booking link (bio, ads, WhatsApp): `https://rahularora8796-pro.github.io/annapurna-app/?book=1`
- Table QR: Owner → Tables & QR → Print QR cards. Har table ka QR alag aur secret hai (`?t=…`). Purana `?table=4` link ab order nahi leta, taaki koi ghar baithe galat table pe order na kar sake.
- **Staff / Owner app (alag app, customers ko nahi dikhta):** `https://rahularora8796-pro.github.io/annapurna-app/staff/` — sirf code se login, phone pe "Annapurna Staff" naam se install hota hai.

## Ads ke links (performance marketing)
Har ad / post ke link mein source aur campaign daalo, taaki Owner → Marketing mein dikhe kaun customer kahan se aaya:
- Meta: `…/annapurna-app/?book=1&utm_source=facebook&utm_campaign=diwali_offer`
- Google: `…/annapurna-app/?utm_source=google&utm_campaign=search_cafe_vijaynagar`
- Instagram bio: `…/annapurna-app/?utm_source=instagram&utm_campaign=bio`
fbclid / gclid aaye toh source apne aap facebook / google ho jaata hai. Pehla source hi save hota hai (first touch).

## Kaise kaam karta hai
- **Frontend:** `index.html` + `app.js` (GitHub Pages pe free hosting). `sw.js` + `manifest.json` se phone pe install hota hai.
- **Backend:** Supabase project `annapurna` (Mumbai). Saari tables, security rules aur server functions `supabase/migrations/` mein hain.
- Guest bina login ke order / booking karta hai, par naam + mobile zaroori hai. Price, offer discount aur points hamesha database calculate karta hai.
- Staff (owner, manager, kitchen, waiter) email-password se login karte hain. Har role ko sirf apni screen dikhti hai.
- Kitchen, floor, bookings aur owner screens live update hoti hain (Supabase Realtime).

## Owner screens
- **Today:** sales, ghante ke hisaab se sales, best sellers, UPI vs cash, di gayi chhoot, top customers, low stock.
- **Bookings:** confirm / seated / no-show / cancel, WhatsApp confirmation, call.
- **Customers:** poori list + CSV.
- **Marketing:** groups (new, regulars, 15–45 din se nahi aaye, 45+ din, birthday, top spenders, booking ki par aaye nahi), WhatsApp message with {name} {code}, Meta custom audience CSV, Google Customer Match CSV, source report. Sirf "Send me offers" tick wale customers.
- **Offers:** codes banao (₹ ya % off, minimum bill, max discount, expiry, ek baar per customer). Guest bill pe code daalta hai.
- **Menu, Stock, Staff, Feedback.**
- **Settings:** timing, booking mein max log, phone, WhatsApp, UPI ID, Meta Pixel ID, GA4 ID, address.

## Online order (apni app se, Zomato/Swiggy nahi)
- Home pe **Order delivery** aur **Takeaway**. Direct link: `…/annapurna-app/?order=delivery` ya `?order=takeaway` (ads/bio ke liye, utm ke saath).
- Delivery sirf Metro Tower se **3 km** tak (Settings mein badlo). Customer "Use my current location" dabata hai; door ho toh order nahi hota aur takeaway ka option aata hai. Server pe bhi check hota hai.
- Minimum order ₹199, delivery ₹30, ₹499 se upar free (Settings mein badlo). Payment: UPI ya cash on delivery / counter.
- Customer ko tracking page milta hai: placed → accepted → cooking → ready → out for delivery → delivered, expected time ke saath.
- Staff → **Online orders**: naye order pe ghanti; time chun ke Accept ya Reject; kitchen board pe "🛵 Delivery #12"; Send out (rider ka naam); Delivered & paid (UPI/cash). Maps, call, WhatsApp button.
- Owner/Manager rush mein **Pause** kar sakte hain.
- Har online order usi hisaab mein: sales (Delivery / Takeaway alag dikhte hain), points, customer list. Rider ka kharcha "Delivery / rider" expense mein daalo.

## Menu editor (Owner + Manager)
- Owner → **Menu & photos**: **+ Add dish** (naam English/Hindi, category, daam, Jain), **+ Add category** (kaunse kitchen station pe jaaye), har dish pe **Edit** (naam, category, daam, Jain), **Remove from menu** (purane bill ke liye data rehta hai) aur neeche **Bring back**.

## Recipe se stock apne aap (Owner + Manager)
- Har dish pe **Recipe**: ek plate mein kaunsa maal kitna (stock ki unit mein, jaise 0.03 kg cheese, 1 packet Maggi).
- Jab bhi bill ya online order pay hota hai, utna stock apne aap ghatta hai (Stock → History mein "Sale").
- Owner ko har dish ki plate cost aur food cost % dikhti hai.

## Salary (sirf Owner)
- Owner → **Salary**: har staff ki pagar set karo (mahina / roz / ghanta) aur mahine ki paid chhuttiyan.
- Attendance se apne aap: kaam ke din, chhutti, kate din, bani hui salary, advance, diya, baaki.
- Bina haaziri aur bina mark wale din kate gine jaate hain (Attendance mein weekly off / chhutti mark karo).
- **Give advance**, **Pay salary** (ya bonus) → Profit & loss mein "Salary" kharcha apne aap. **Salary slip** WhatsApp pe.

## Notifications (free push)
- Customer order/booking ke baad **Turn on notifications** dabata hai (Android Chrome; iPhone pe pehle Add to Home Screen).
- Apne aap jaati hain: khaana ready, online order confirm, rider nikla, takeaway ready, table booking confirm.
- Owner → Marketing → **Send a notification**: sabko, chune hue group ko, ya test ke liye ek number pe. Link: home / delivery / takeaway / booking.
- Server: Supabase Edge Function `push` (key server khud banata hai, `app_secrets` table mein chhupi).

## Attendance (haaziri)
- Manager, kitchen, waiter: dashboard ke upar **Clock in / Clock out**. Clock in sirf restaurant ke 200 m andar se (location), time server ka. Din mein 2 shift bhi chal jaati hain (lunch + dinner).
- **Attendance** tab: apne din, ghante, average; **Ask for leave** (leave / sick / half day).
- Owner + Manager: team table (kaam ke din, ghante, avg/din, leave, half day, weekly off, absent, abhi kaun duty pe), leave approve/reject, naam dabake har din ki list, **Mark a day** (leave / sick / half day / weekly off / absent). CSV.
- Sirf Owner: clock out bhoolne pe time sudharna, chhooti shift jodna ya hatana (kisne badla, likha rehta hai).
- Distance Settings mein badlo.

## Profit & loss (sirf Owner)
- Owner → **Profit & loss**: Aaj / Kal / 7 din / Is mahine / Pichhle mahine / apni tareekh.
- Hisaab: menu price pe sales − offer chhoot − points = asli sales; − dealer bills = gross profit; − kharche (rent, salary, bijli, gas, ads…) = **net profit**. Food cost % aur profit margin % bhi.
- **Galla (cash counter):** cash sales − cash kharcha − dealers ko cash = counter mein kitna hona chahiye. UPI alag.
- Din-wise table, 12 mahine ka chart, top dishes, kharchon ki list. CSV download aur Print/PDF.
- **+ Add expense:** rent, salary, bijli, gas, paani, internet, marketing, repair, packaging, safai, commission, tax, other.
- Manager, kitchen, waiter ko koi sales, profit, kharcha, dealer hisaab, khareed rate ya stock ki keemat nahi dikhti. Ye database mein band hai.

## Dealers & purchases (sirf Owner)
- **Add dealer:** naam, phone, kya supply karta hai.
- **+ New bill:** dealer, bill no., date, items (maal, quantity, rate). Amount aur total apne aap. "Paid now" mein jitna abhi diya. Save karte hi stock apne aap badh jaata hai.
- **Pay:** baad mein diya paisa (cash / UPI / bank / cheque). Dealer ka baaki apne aap ghatta hai.
- **Hisaab:** dealer ki date-wise list (bill, payment, running balance), CSV, aur WhatsApp pe hisaab bhejna.
- Upar: dealers ka kul baaki, is mahine ki khareed, is mahine diya, stock ki keemat. Neeche is mahine kaunsa maal kitna aur kis average rate pe aaya.
- Galat entry sirf Owner cancel kar sakta hai; delete nahi hoti, "Cancelled" likha rehta hai.
- **Stock tab:** Used, Wastage (₹ mein nuksaan), Count (closing ginti, farq apne aap). Har badlaav naam aur time ke saath History mein.

## Loyalty
Har ₹100 pe 5 points. 100 points = ₹100 chhoot (100 ke multiple mein), bill pe "Use my points".

## Pehli baar setup
1. **Owner:** staff app kholo `…/annapurna-app/staff/` → apna owner code daalo → Log in. Phone pe "Install" / "Add to Home Screen" dabao.
2. **Staff:** Owner → Staff → naam aur role → **Make joining code** → WhatsApp pe bhejo. Wo staff app kholke code daalte hain, bas. Wahi code unka login hai (naye phone pe bhi).
   - Code kho jaaye / phone badle: Owner → Staff → **New login code** (purana band).
   - Staff chhod de: **Remove** (login band, attendance/salary history bachi rehti hai).
   - Koi email ya password nahi; Supabase mein "Confirm email" switch chhedne ki zaroorat nahi.
3. Owner → Settings mein phone, WhatsApp, UPI ID daalo. Ads shuru karte waqt Meta Pixel ID aur GA4 ID bhi.
4. `index.html` badalne ke baad `python3 tools/make_staff_page.py` chalao (staff app ka page usi se banta hai).

## Customer login (Google / Gmail)
1. Google Cloud Console → APIs & Services → Credentials → **Create OAuth client ID** (Web application).
   - Authorized JavaScript origins: `https://rahularora8796-pro.github.io`
   - Authorized redirect URI: `https://rndhuavcicbchteshmgz.supabase.co/auth/v1/callback`
2. Client ID aur Client secret copy karo → Supabase → Authentication → Sign In / Providers → **Google** → Enable → paste → Save.
3. App mein Owner → Settings → **Customer sign-in**: Optional ya Required.
   - Required: order / online order / booking se pehle Google sign-in zaroori (server pe bhi lagu).
   - Pehli baar customer apna mobile number ek baar jodta hai; phir naam/number apne aap, aur "My account" mein points, bills, chal rahe orders.

## Table QR codes
Owner → **Tables & QR** → Print QR cards (A4 pe 2 per row). Har card table pe chipkao. Nayi table: "Add table". Koi QR kho jaaye ya copy ho jaaye: "New QR" (purana band ho jaata hai).

## Kaun kya dekh sakta hai
| | Owner | Manager | Kitchen | Waiter |
|---|---|---|---|---|
| Kitchen board, sold-out items | ✓ | ✓ | ✓ | – |
| Floor: tables, calls, serving, payment | ✓ | ✓ | – | ✓ |
| Online orders: accept, send, payment (pause sirf owner/manager) | ✓ | ✓ | – | ✓ |
| Bookings | ✓ | ✓ | – | ✓ |
| Menu prices & photos, stock quantity, offers, QR print | ✓ | ✓ | – | – |
| Sales, profit & loss, expenses, dealer hisaab, purchase rates, stock value | ✓ | – | – | – |
| Customer list, marketing, audience CSVs | ✓ | – | – | – |
| Staff, settings, new table QR | ✓ | – | – | – |

Customer login nahi karta: table QR scan → menu → naam + mobile ek baar.
Ye rules database mein lagaye gaye hain, sirf screen pe nahi.

## Menu photos
Owner/Manager → Menu & photos → har dish pe "Add photo" (phone camera ya gallery). Photo phone pe hi chhoti (WebP) ho kar upload hoti hai, menu fast khulta hai.

### Menu management (owner + manager, staff app → Owner → Menu & photos)
- Edit dish: photo (add / change / remove), name and description in English and Hindi, section, price, Jain, tags (Bestseller, New, Spicy, Chef's special), available now, move up / down.
- Edit section: name in English and Hindi, kitchen station (moves its dishes too), move up / down, hide an empty section, show it again.
- Customers see the description and tags on the menu card and the photo view.
- Database: migration 016 (desc_en, desc_hi, tags, categories.archived, reorder_menu, set_category_hidden).

### Auto Hindi (type English only)
- Dish and section names are written in Hindi letters as they sound ("Paneer Tikka Sandwich" -> "पनीर टिक्का सैंडविच"), from a food word list plus what the current menu already uses. It updates as you type and again when the English changes.
- Descriptions and offer titles are translated when you save, by the `translate` edge function (MyMemory, free; owner/manager only; results cached in `translations`). Optional secret `MYMEMORY_EMAIL` raises the free daily limit.
- The Hindi fields sit in a closed box in the edit sheet; open it only to correct something. A field you edit by hand is never overwritten.
- Migration 017: translations table, offers.title_hi, bill preview returns offer_title_hi.
