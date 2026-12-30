"""Builds the crawlable menu page (menu/index.html), robots.txt and sitemap.xml for search engines.

The live app draws its menu with JavaScript. This page gives Google the full menu as plain HTML,
with Restaurant + Menu structured data, so dish searches ("thali in Vijay Nagar", "cold coffee Indore")
can find Annapurna. Re-run after menu or price changes:

    python3 tools/make_seo_menu.py /path/to/menu_items.json

menu_items.json = rows of: cat_name, name_en, price, descr, img (from Supabase, available items only).
"""
import json, sys, html, datetime
from collections import OrderedDict

SITE = "https://annapurnaindore.com"
NAME = "Annapurna Cafe and Restaurant"  # as on the FSSAI registration
PHONE = "+91-92432-09595"
REVIEW = "https://g.page/r/CRI79wqG7nbwEBM/review"
INSTA = "https://www.instagram.com/annapurna_indore/"
MAPS = "https://maps.google.com/?cid=17327298875831565074"  # the Google Business Profile
EMBED = "https://www.google.com/maps?q=Annapurna+Cafe+and+Restaurant,+Metro+Tower,+Vijay+Nagar,+Indore&output=embed"
HOURS = [  # same as Google Business Profile, WhatsApp and Zomato
    (["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"], "09:00", "23:30"),
    (["Sunday"], "12:00", "23:30"),
]
ADDRESS = {"@type": "PostalAddress", "streetAddress": "H-3-A, Metro Tower, Scheme No. 54, PU-4, Vijay Nagar",
           "addressLocality": "Indore", "addressRegion": "Madhya Pradesh", "postalCode": "452010", "addressCountry": "IN"}
GEO = {"@type": "GeoCoordinates", "latitude": 22.753495, "longitude": 75.897054}
CUISINE = ["Vegetarian", "North Indian", "Indian", "Cafe", "Chinese", "Italian"]


def restaurant(menu_url=None, menu=None):
    d = {"@context": "https://schema.org", "@type": "Restaurant", "@id": SITE + "/#restaurant", "name": NAME,
         "alternateName": ["Annapurna", "Annapurna Pure Veg Cafe", "Annapurna Cafe Indore", "Annapurna Vijay Nagar"],
         "description": "Pure veg cafe and restaurant at Metro Tower, Vijay Nagar, Indore. Chai, coffee, thalis, "
                        "North Indian meals, sandwiches, pizza and shakes, made fresh for every order.",
         "slogan": "Pure veg, perfected.", "url": SITE + "/", "image": [SITE + "/og-image.png", SITE + "/ig/google-cover-thali.jpg"],
         "logo": SITE + "/ig/google-logo.png", "servesCuisine": CUISINE, "priceRange": "₹100–₹300",
         "telephone": PHONE, "email": "hello.annapurnaindore@gmail.com", "currenciesAccepted": "INR", "acceptsReservations": True, "hasMap": MAPS, "address": ADDRESS, "geo": GEO,
         "sameAs": [INSTA, MAPS],
         "openingHoursSpecification": [{"@type": "OpeningHoursSpecification", "dayOfWeek": d_, "opens": o, "closes": c}
                                       for d_, o, c in HOURS],
         "hasMenu": menu if menu else (menu_url or SITE + "/menu/")}
    return d


def main(path):
    rows = json.load(open(path))
    cats = OrderedDict()
    for r in rows:
        cats.setdefault(r["cat_name"], []).append(r)
    import re
    slug = lambda s: re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")
    esc = html.escape

    menu_ld = {"@type": "Menu", "name": "Annapurna menu", "url": SITE + "/menu/", "inLanguage": "en", "hasMenuSection": [
        {"@type": "MenuSection", "name": c, "hasMenuItem": [
            {"@type": "MenuItem", "name": i["name_en"], **({"description": i["descr"]} if i["descr"] else {}),
             "suitableForDiet": "https://schema.org/VegetarianDiet",
             "offers": {"@type": "Offer", "price": str(i["price"]), "priceCurrency": "INR"}} for i in items]}
        for c, items in cats.items()]}
    ld = restaurant(menu=menu_ld)

    chips = "".join(f'<a href="#{slug(c)}">{esc(c)}</a>' for c in cats)
    secs = []
    for c, items in cats.items():
        lis = []
        for i in items:
            img = (f'<img src="{esc(i["img"])}" alt="{esc(i["name_en"])} at Annapurna, Vijay Nagar Indore" '
                   f'loading="lazy" width="72" height="72">') if i.get("img") else ""
            d = f'<p>{esc(i["descr"])}</p>' if i["descr"] else ""
            lis.append(f'<li>{img}<div class="t"><h3>{esc(i["name_en"])}</h3>{d}</div><b>₹{i["price"]}</b></li>')
        secs.append(f'<section id="{slug(c)}"><h2>{esc(c)}</h2><ul>{"".join(lis)}</ul></section>')

    hrs = "".join(f"<li><span>{', '.join(d[:3] for d in days)}</span><span>{o} – {c}</span></li>" for days, o, c in HOURS)
    n = len(rows)
    page = f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Menu · {NAME}, Vijay Nagar, Indore</title>
<meta name="description" content="Full menu of Annapurna, a pure veg cafe and restaurant at Metro Tower, Vijay Nagar, Indore. Thali from ₹99, chai, coffee, North Indian meals, paneer, sandwiches, pizza, shakes and more. {n} dishes, made fresh.">
<link rel="canonical" href="{SITE}/menu/">
<meta name="theme-color" content="#8A4521">
<meta property="og:type" content="restaurant.menu">
<meta property="og:site_name" content="Annapurna">
<meta property="og:title" content="Menu · {NAME}, Indore">
<meta property="og:description" content="Thali from ₹99, chai, coffee, North Indian, sandwiches, pizza and shakes. Metro Tower, Vijay Nagar.">
<meta property="og:url" content="{SITE}/menu/">
<meta property="og:image" content="{SITE}/og-image.png">
<meta property="og:locale" content="en_IN">
<meta name="twitter:card" content="summary_large_image">
<link rel="icon" href="/icon.svg">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Poppins:wght@500;600;700&family=Hind:wght@400;500&display=swap" rel="stylesheet">
<script type="application/ld+json">{json.dumps(ld, ensure_ascii=False)}</script>
<style>
:root{{--cog:#8A4521;--cream:#F7F0E6;--card:#FFFDF9;--line:#E6D7C4;--ink:#33190C;--soft:#6E4A33}}
*{{box-sizing:border-box}}html{{scroll-behavior:smooth}}
body{{margin:0;background:var(--cream);color:var(--ink);font:16px/1.55 Hind,system-ui,sans-serif}}
h1,h2,h3,b,.btn,nav a,header a{{font-family:Poppins,system-ui,sans-serif}}
header{{background:var(--cog);color:var(--cream);padding:18px 20px 22px;text-align:center}}
header a.home{{color:var(--cream);text-decoration:none;font-weight:600;letter-spacing:.14em;font-size:13px}}
header h1{{margin:10px 0 4px;font-size:clamp(26px,6vw,40px);line-height:1.2}}
header p{{margin:0 auto;max-width:640px;font-size:16px}}
.btn{{display:inline-block;margin-top:14px;background:var(--cream);color:var(--cog);text-decoration:none;font-weight:600;padding:11px 20px;border-radius:999px;min-height:44px}}
nav{{position:sticky;top:0;z-index:2;background:var(--card);border-bottom:1px solid var(--line);display:flex;gap:8px;overflow-x:auto;padding:10px 14px;-webkit-overflow-scrolling:touch}}
nav a{{flex:0 0 auto;color:var(--cog);border:1px solid var(--cog);border-radius:999px;padding:7px 14px;font-size:14px;text-decoration:none;font-weight:500;min-height:36px}}
main{{max-width:760px;margin:0 auto;padding:8px 16px 40px}}
section{{scroll-margin-top:64px}}
h2{{color:var(--cog);font-size:22px;margin:28px 0 10px}}
ul{{list-style:none;margin:0;padding:0;background:var(--card);border:1px solid var(--line);border-radius:14px}}
li{{display:flex;align-items:center;gap:12px;padding:12px 14px;border-top:1px solid var(--line)}}li:first-child{{border-top:0}}
li img{{width:72px;height:72px;border-radius:10px;object-fit:cover;flex:0 0 72px;background:var(--line)}}
.t{{flex:1;min-width:0}}h3{{margin:0;font-size:16px;font-weight:600}}.t p{{margin:2px 0 0;color:var(--soft);font-size:14px}}
li b{{color:var(--cog);font-size:16px;white-space:nowrap}}
.info{{margin-top:32px;background:var(--card);border:1px solid var(--line);border-radius:14px;padding:16px 18px}}
.info h2{{margin-top:0}}.info ul{{border:0;background:none}}.info li{{padding:6px 0;justify-content:space-between;border-top:0}}
.info a{{color:var(--cog);font-weight:600}}
footer{{text-align:center;color:var(--soft);font-size:14px;padding:0 16px 30px}}
</style>
</head>
<body>
<header>
<a class="home" href="/">ANNAPURNA CAFE AND RESTAURANT · PURE VEG</a>
<h1>Our menu</h1>
<p>Pure veg, perfected. Chai and coffee, thalis, North Indian meals, sandwiches, pizza and shakes at Metro Tower, Vijay Nagar, Indore. Every order is made fresh.</p>
<a class="btn" href="/?utm_source=menu_page">Order from your table</a>
</header>
<nav aria-label="Menu sections">{chips}</nav>
<main>
{"".join(secs)}
<div class="info">
<h2>Visit Annapurna</h2>
<p>H-3-A, Metro Tower, Scheme No. 54, PU-4, Vijay Nagar, Indore, Madhya Pradesh 452010.<br>FSSAI Reg. No. 21426850014963<br>
At the table, scan the QR code to see the menu and order. Pay when you are done.</p>
<ul>{hrs}</ul>
<p><a href="tel:+919243209595">Call +91 92432 09595</a> · <a href="https://wa.me/919243209595">WhatsApp</a> · <a href="mailto:hello.annapurnaindore@gmail.com">hello.annapurnaindore@gmail.com</a> · <a href="{MAPS}">Get directions</a> · <a href="{INSTA}">Instagram</a> · <a href="{REVIEW}">Review us on Google</a></p>
<iframe title="Annapurna on Google Maps" src="{EMBED}" loading="lazy" referrerpolicy="no-referrer-when-downgrade" style="width:100%;height:260px;border:0;border-radius:12px;margin-top:8px"></iframe>
<p>Looking for lunch? See our <a href="/thali/">thalis in Vijay Nagar</a>.</p>
</div>
</main>
<footer>Prices in Indian rupees. Menu updated {datetime.date.today().strftime('%d %b %Y')}.</footer>
</body>
</html>
"""
    open("menu/index.html", "w").write(page)

    open("robots.txt", "w").write(
        "User-agent: *\nAllow: /\nDisallow: /staff/\nDisallow: /photo-inbox/\nDisallow: /invoice/\nDisallow: /review/\n\n"
        f"Sitemap: {SITE}/sitemap.xml\n")
    today = datetime.date.today().isoformat()
    open("sitemap.xml", "w").write(
        '<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
        f"  <url><loc>{SITE}/</loc><lastmod>{today}</lastmod><priority>1.0</priority></url>\n"
        f"  <url><loc>{SITE}/menu/</loc><lastmod>{today}</lastmod><priority>0.9</priority></url>\n"
        f"  <url><loc>{SITE}/thali/</loc><lastmod>{today}</lastmod><priority>0.8</priority></url>\n</urlset>\n")
    thali_page(rows, page)
    print("menu items", n, "sections", len(cats))
    return restaurant()


def thali_page(rows, menu_html):
    """Landing page for 'thali in Vijay Nagar' searches, built from the live thali rows."""
    import re
    esc = html.escape
    th = [r for r in rows if r.get("cat") == "thali"]
    cards = []
    for r in th:
        sun = f'<span class="sun">₹{r["sun_price"]} on Sundays</span>' if r.get("sun_price") else ""
        img = f'<img src="{esc(r["img"])}" alt="{esc(r["name_en"])} at Annapurna, Vijay Nagar, Indore" loading="lazy" width="640" height="360">' if r.get("img") else ""
        cards.append(f'<article>{img}<div><h2>{esc(r["name_en"])}</h2><p>{esc(r["descr"])}</p><b>₹{r["price"]}</b>{sun}</div></article>')
    items_ld = [{"@type": "MenuItem", "name": r["name_en"], "description": r["descr"], **({"image": r["img"]} if r.get("img") else {}),
                 "suitableForDiet": "https://schema.org/VegetarianDiet",
                 "offers": {"@type": "Offer", "price": str(r["price"]), "priceCurrency": "INR"}} for r in th]
    ld = restaurant(menu={"@type": "Menu", "name": "Thalis at Annapurna", "url": SITE + "/thali/",
                          "hasMenuSection": [{"@type": "MenuSection", "name": "Thalis & Lunch Combos", "hasMenuItem": items_ld}]})
    hrs = "".join(f"<li><span>{', '.join(d[:3] for d in days)}</span><span>{o} – {c}</span></li>" for days, o, c in HOURS)
    style = re.search(r"<style>(.*?)</style>", menu_html, re.S).group(1)
    special = next((r for r in th if r["id"] == "thali1"), None)
    regular = next((r for r in th if r["id"] == "thali0"), None)
    lead = (f"Regular Thali ₹{regular['price']}" if regular else "") + (f", Special Thali ₹{special['price']}" if special else "")
    page = f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Thali in Vijay Nagar, Indore · {NAME}</title>
<meta name="description" content="Pure veg thali at Metro Tower, Vijay Nagar, Indore. {lead}. Butter rotis, dal, rice and fresh sabzi, made fresh every day at Annapurna Cafe and Restaurant.">
<link rel="canonical" href="{SITE}/thali/">
<meta name="theme-color" content="#8A4521">
<meta property="og:type" content="website">
<meta property="og:site_name" content="Annapurna">
<meta property="og:title" content="Thali in Vijay Nagar, Indore · Annapurna">
<meta property="og:description" content="{lead}. Pure veg, made fresh. Metro Tower, Vijay Nagar.">
<meta property="og:url" content="{SITE}/thali/">
<meta property="og:image" content="{SITE}/ig/google-cover-thali.jpg">
<meta property="og:locale" content="en_IN">
<meta name="twitter:card" content="summary_large_image">
<link rel="icon" href="/icon.svg">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Poppins:wght@500;600;700&family=Hind:wght@400;500&display=swap" rel="stylesheet">
<script type="application/ld+json">{json.dumps(ld, ensure_ascii=False)}</script>
<style>{style}
.cards{{display:grid;gap:14px;margin-top:20px}}
article{{background:var(--card);border:1px solid var(--line);border-radius:14px;overflow:hidden}}
article img{{width:100%;height:auto;aspect-ratio:16/9;object-fit:cover;display:block}}
article div{{padding:14px 16px}}article h2{{margin:0 0 4px}}article p{{margin:0 0 8px;color:var(--soft)}}
article b{{color:var(--cog);font-family:Poppins,system-ui,sans-serif;font-size:20px}}
.sun{{margin-left:10px;font-size:14px;color:var(--soft)}}
.why li{{display:block}}
</style>
</head>
<body>
<header>
<a class="home" href="/">ANNAPURNA CAFE AND RESTAURANT · PURE VEG</a>
<h1>Thali in Vijay Nagar, Indore</h1>
<p>A full pure veg meal on one plate, made fresh every day at Metro Tower, Vijay Nagar. Butter rotis, dal, rice and fresh sabzi, with paneer, raita and papad in the Special Thali.</p>
<a class="btn" href="/?utm_source=thali_page">Order from your table</a>
</header>
<main>
<div class="cards">{"".join(cards)}</div>
<div class="info why">
<h2>Why people come back</h2>
<ul>
<li>100% vegetarian kitchen. Pure veg, perfected.</li>
<li>Rotis are made fresh on the tawa and served hot with butter.</li>
<li>Order from your table: scan the QR, pick your thali and pay when you are done.</li>
<li>Easy to reach at Metro Tower, Scheme No. 54, Vijay Nagar, near Vijay Nagar Square.</li>
</ul>
</div>
<div class="info">
<h2>Visit Annapurna</h2>
<p>H-3-A, Metro Tower, Scheme No. 54, PU-4, Vijay Nagar, Indore, Madhya Pradesh 452010.</p>
<ul>{hrs}</ul>
<p><a href="tel:+919243209595">Call +91 92432 09595</a> · <a href="https://wa.me/919243209595">WhatsApp</a> · <a href="{MAPS}">Get directions</a> · <a href="/menu/">Full menu</a> · <a href="{REVIEW}">Review us on Google</a></p>
<iframe title="Annapurna on Google Maps" src="{EMBED}" loading="lazy" referrerpolicy="no-referrer-when-downgrade" style="width:100%;height:260px;border:0;border-radius:12px;margin-top:8px"></iframe>
</div>
</main>
<footer>Prices in Indian rupees. Updated {datetime.date.today().strftime('%d %b %Y')}.</footer>
</body>
</html>
"""
    import os
    os.makedirs("thali", exist_ok=True)
    open("thali/index.html", "w").write(page)
    print("thali page", len(th), "items")


if __name__ == "__main__":
    import os
    os.makedirs("menu", exist_ok=True)
    ld = main(sys.argv[1])
    json.dump(ld, open("/tmp/home_ld.json", "w"), ensure_ascii=False)
