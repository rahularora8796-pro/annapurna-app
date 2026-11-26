# Annapurna – restaurant app

Pure veg family restaurant & cafe, Metro Tower, Vijay Nagar, Indore.

## Links
- Guest menu (table QR): `https://rahularora8796-pro.github.io/annapurna-app/?table=4` (table number badlo)
- Staff login (kitchen, floor, owner): `https://rahularora8796-pro.github.io/annapurna-app/#staff`

## Kaise kaam karta hai
- **Frontend:** `index.html` + `app.js` (GitHub Pages pe free hosting).
- **Backend:** Supabase project `annapurna` (Mumbai). Saari tables, security rules aur server functions `supabase/migrations/` mein hain.
- Guest bina login ke order karta hai. Price hamesha database se liya jaata hai, guest badal nahi sakta.
- Staff (owner, manager, kitchen, waiter) email-password se login karte hain. Har role ko sirf apni screen dikhti hai.
- Kitchen, floor aur owner screens live update hoti hain (Supabase Realtime).

## Pehli baar setup
1. `#staff` link kholo, apne email se **Create account** karo, confirmation email ka link dabao.
2. Login karke **Make me the owner** dabao. Pehla account hi owner banta hai.
3. Owner → Staff mein kitchen/waiter ke email jodo (wo pehle khud account banayein).
4. UPI QR ke liye `app.js` mein `upiId` mein apna UPI ID daalo.
5. Supabase Dashboard → Authentication → URL Configuration mein **Site URL** ko GitHub Pages link pe set karo, taaki confirmation email sahi page pe le jaaye.

## Table QR codes
Har table ke liye `?table=1` se `?table=10` wale link ka QR banao aur table pe lagao.
