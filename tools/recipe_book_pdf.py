import json, html, asyncio, base64
from playwright.async_api import async_playwright

D = json.load(open('/home/claude/recipepdf/data.json'))
FD = '/home/claude/shots/node_modules/@fontsource/'
def font(fam, file, w, rng=None):
    b = base64.b64encode(open(FD + fam + '/files/' + file, 'rb').read()).decode()
    return f"@font-face{{font-family:'{fam.title()}';src:url(data:font/woff2;base64,{b}) format('woff2');font-weight:{w};{('unicode-range:'+rng+';') if rng else ''}}}"
DEV = 'U+0900-097F,U+1CD0-1CF9,U+200C-200D,U+20A8,U+20B9,U+25CC,U+A830-A839,U+A8E0-A8FF'
FONTS = ''.join([font('poppins', f'poppins-latin-{w}-normal.woff2', w) for w in (400, 500, 600, 700)] +
                [font('hind', f'hind-devanagari-{w}-normal.woff2', w, DEV) for w in (400, 500, 600, 700)])

ST = {'hot': ('Hot kitchen', 'हॉट किचन'), 'sp': ('Sandwich & pizza', 'सैंडविच और पिज़्ज़ा'), 'bev': ('Beverage counter', 'बेवरेज काउंटर')}
e = lambda s: html.escape(str(s or ''))

def num(x, d=1):
    s = f"{x:.{d}f}"
    if '.' in s: s = s.rstrip('0').rstrip('.')
    return s if s else '0'

def qty(r):
    q, u, en = float(r['q']), r['u'], r['en'].lower()
    if u == 'kg':
        g = q * 1000
        if g >= 1000: return num(q, 2) + ' kg'
        return (num(g, 0) if g >= 10 else num(g, 1)) + ' g'
    if u == 'L':
        ml = q * 1000
        if ml >= 1000: return num(q, 2) + ' L'
        return (num(ml, 0) if ml >= 10 else num(ml, 1)) + ' ml'
    if u == 'packet' and '18' in en and 'slice' in en:
        return num(q * 18, 1) + ' slice'
    if u == 'packet':
        return num(q, 2) + ' packet'
    return num(q, 2) + ' pcs'

def card(m):
    st = ST.get(m['st'], ('', ''))
    rows = ''.join(f"<tr><td><span class='hi'>{e(r['hi'])}</span><span class='en'>{e(r['en'])}</span></td><td class='q'>{e(qty(r))}</td></tr>" for r in (m['r'] or []))
    off = "" if m['av'] else "<span class='off'>अभी बंद · off now</span>"
    return f"""<div class='card'><div class='ch'><div><div class='dn'>{e(m['en'])}</div><div class='dh'>{e(m['hi'])}</div></div><div class='pr'>₹{m['price']}</div></div>
<div class='meta'>{e(st[1])} · {e(st[0])}{off}</div><table>{rows}</table></div>"""


GRAVY=[('टमाटर','Tomato','kg',0.5),('प्याज़','Onion','kg',0.4),('रिफ़ाइंड तेल','Refined oil','L',0.06),('काजू','Kaju (cashew)','kg',0.025),('लहसुन','Garlic','kg',0.02),('अदरक','Ginger','kg',0.02),('नमक','Salt','kg',0.014),('लाल मिर्च पाउडर','Red chilli powder','kg',0.01),('धनिया पाउडर','Dhaniya powder','kg',0.01),('हरी मिर्च','Green chilli','kg',0.008),('गरम मसाला','Garam masala','kg',0.005),('हल्दी','Haldi (turmeric)','kg',0.004),('जीरा','Jeera (cumin)','kg',0.004)]
STEPS=[('काजू 15 मिनट गरम पानी में भिगो दें।','Soak the kaju in hot water for 15 minutes.'),
('कढ़ाई में तेल गरम करें, जीरा डालें।','Heat the oil in a kadhai and add the jeera.'),
('मोटा कटा प्याज़ डालकर हल्का सुनहरा होने तक भूनें (8–10 मिनट)।','Add roughly cut onion and fry till light golden (8–10 min).'),
('अदरक, लहसुन और हरी मिर्च डालकर 2 मिनट भूनें।','Add ginger, garlic and green chilli; fry 2 minutes.'),
('कटे टमाटर, भीगे काजू और नमक डालें; ढककर 10–12 मिनट पकाएँ, टमाटर पूरा गल जाए।','Add chopped tomato, soaked kaju and salt; cover and cook 10–12 min till the tomato is soft.'),
('गैस बंद करें, ठंडा करें और मिक्सर में चिकना पेस्ट बनाएँ (ज़रूरत हो तो थोड़ा पानी)।','Switch off, cool, and grind to a smooth paste (a little water if needed).'),
('पेस्ट वापस कढ़ाई में डालें; हल्दी, लाल मिर्च, धनिया पाउडर डालकर तेल छोड़ने तक 8–10 मिनट पकाएँ। आख़िर में गरम मसाला।','Back in the kadhai with haldi, red chilli and dhaniya powder; cook 8–10 min till the oil separates. Add garam masala at the end.'),
('पूरा ठंडा करके बंद स्टील के डिब्बे में फ्रिज में रखें। 3 दिन के अंदर इस्तेमाल करें; हर बार साफ़, सूखे चम्मच से निकालें।','Cool fully, keep in a closed steel box in the fridge, use within 3 days; always take it out with a clean, dry spoon.'),
('ऐप में "ग्रेवी बनी" दबाकर किलो डालें — सामान स्टॉक से कटेगा और ग्रेवी स्टॉक में जुड़ेगी।','In the app press "Gravy made" and enter the kg: the raw items leave stock and the gravy is added.')]
def gq(q,u,k):
    return qty({'q':q*k,'u':u,'en':''})
def gravy_page(nd):
    rows=''.join(f"<tr><td><span class='hi'>{h}</span><span class='en'>{en}</span></td><td class='q'>{gq(q,u,1)}</td><td class='q'>{gq(q,u,1.5)}</td><td class='q'>{gq(q,u,3)}</td></tr>" for h,en,u,q in GRAVY)
    st=''.join(f"<li><span class='hi'>{h}</span><br><span class='en'>{en}</span></li>" for h,en in STEPS)
    return f"""<section class='gp'><h2><span>बेस ग्रेवी</span> Base gravy (all-purpose)</h2>
<p class='gnote'><b class='hi'>एक ही ग्रेवी सब सब्ज़ियों, पनीर, दाल और थाली में।</b> One gravy for all {nd} gravy dishes. Each dish card says how much gravy goes in; the dish's own extras (paneer, cream, butter, kaju, kasuri methi) are added while finishing.<br>
<b class='hi'>कितनी बनाएँ:</b> 16–19 Dec की बिक्री पर रोज़ लगभग 300 g लगती है, इसलिए <b>हर 3 दिन में 1.5 kg</b> बनाएँ। बिक्री बढ़े तो ऐप का "ग्रेवी बनी" बॉक्स नया अंदाज़ा बताएगा।</p>
<div class='g2'><table class='gt'><tr><th>सामान · Item</th><th>1 kg</th><th>1.5 kg</th><th>3 kg</th></tr>{rows}</table>
<ol class='steps'>{st}</ol></div></section>"""

secs, toc = [], []
for c in D:
    items = c['items'] or []
    if not items: continue
    toc.append(f"<li><span>{e(c['name_hi'])} · {e(c['name_en'])}</span><b>{len(items)}</b></li>")
    secs.append(f"<section><h2><span>{e(c['name_hi'])}</span> {e(c['name_en'])}</h2><div class='grid'>{''.join(card(m) for m in items)}</div></section>")
ndish = sum(len(c['items'] or []) for c in D)
ngr = sum(1 for c in D for m in c['items'] or [] if any(r['en'].startswith('Base gravy') for r in m['r'] or []))

H = f"""<!doctype html><html><head><meta charset='utf-8'><style>{FONTS}
@page{{size:A4;margin:14mm 12mm 16mm}}
*{{box-sizing:border-box}}
body{{margin:0;font-family:Poppins,Hind,sans-serif;color:#3A1D0E;background:#fff;font-size:10.5pt}}
.hi,.dh,h2 span,.off,.cover .hi1,.note b.hi,.gnote b{{font-family:Hind,Poppins,sans-serif}}
.cover{{height:265mm;display:flex;flex-direction:column;justify-content:center;align-items:center;text-align:center;background:#F7F0E6;border:3px solid #8A4521;border-radius:10px;padding:20mm;page-break-after:always}}
.cover .br{{font-size:40pt;font-weight:700;letter-spacing:6px;color:#8A4521;margin:0}}
.cover .tag{{font-size:12pt;letter-spacing:5px;color:#6E3618;margin:4px 0 26px;font-weight:600}}
.cover .t1{{font-size:24pt;font-weight:600;margin:0}}
.cover .hi1{{font-size:20pt;font-weight:600;margin:6px 0 20px;color:#6E3618}}
.cover .sub{{font-size:11pt;color:#5C2E16;max-width:140mm;line-height:1.6}}
.cover ul{{list-style:none;padding:0;margin:22px 0 0;width:130mm;text-align:left;columns:2;column-gap:10mm}}
.cover li{{display:flex;justify-content:space-between;border-bottom:1px solid #E3CDB6;padding:4px 0;font-size:9.5pt;break-inside:avoid}}
.note{{background:#fff;border:1px solid #E3CDB6;border-radius:8px;padding:10px 14px;margin-top:20px;font-size:9.5pt;line-height:1.6;text-align:left;max-width:150mm}}
h2{{background:#8A4521;color:#F7F0E6;font-size:14pt;font-weight:600;margin:0 0 8px;padding:7px 12px;border-radius:6px;break-after:avoid}}
h2 span{{font-weight:600;margin-right:6px}}
section{{margin-bottom:10px}}
.grid{{display:grid;grid-template-columns:1fr 1fr;gap:8px}}
.card{{border:1px solid #E3CDB6;border-radius:8px;padding:8px 10px;break-inside:avoid;background:#fff}}
.ch{{display:flex;justify-content:space-between;align-items:flex-start;gap:8px;border-bottom:2px solid #8A4521;padding-bottom:4px}}
.dn{{font-weight:600;font-size:11pt;line-height:1.25}}
.dh{{font-size:11pt;color:#6E3618;font-weight:500}}
.pr{{font-weight:700;color:#8A4521;font-size:11pt;white-space:nowrap}}
.meta{{font-size:8.5pt;color:#7A5A44;margin:4px 0 2px}}
.off{{background:#F7F0E6;color:#8A4521;border:1px solid #8A4521;border-radius:10px;padding:0 6px;margin-left:6px;font-size:8pt}}
table{{width:100%;border-collapse:collapse}}
td{{padding:3px 0;border-bottom:1px dotted #E3CDB6;vertical-align:top}}
tr:last-child td{{border-bottom:0}}
td .hi{{font-size:10.5pt;font-weight:500;margin-right:6px}}
td .en{{font-size:8.5pt;color:#7A5A44}}
th{{text-align:left;font-size:9pt;color:#7A5A44;font-weight:600;padding:4px 0;border-bottom:2px solid #8A4521}}.gt th:not(:first-child){{text-align:right}}.gt td.q{{padding-left:14px}}
.gp{{page-break-after:always}}.gnote{{background:#F7F0E6;border-radius:8px;padding:10px 14px;font-size:9.5pt;line-height:1.6;margin:0 0 10px}}.g2{{display:grid;grid-template-columns:1fr 1fr;gap:14px}}.steps{{margin:0;padding-left:20px;font-size:9.5pt;line-height:1.45}}.steps li{{margin-bottom:6px}}.steps .hi{{font-size:10.5pt;font-weight:500}}.steps .en,.gt .en{{font-size:8.5pt;color:#7A5A44}}.gt .hi{{margin-right:6px;font-weight:500}}
td.q{{text-align:right;font-weight:600;white-space:nowrap;padding-left:8px}}
</style></head><body>
<div class='cover'>
<p class='br'>ANNAPURNA</p><p class='tag'>PURE VEG CAFE</p>
<p class='t1'>Standard Recipe Book</p><p class='hi1'>स्टैंडर्ड रेसिपी बुक</p>
<p class='sub'>Metro Tower, Vijay Nagar, Indore · {ndish} dishes · 19 Dec 2026</p>
<div class='note'><b class='hi'>हर डिश की मात्रा 1 सर्विंग (1 प्लेट / 1 गिलास / 1 कप) के लिए है।</b><br>
Quantities are for 1 serving. g = gram, ml = millilitre, pcs = piece, slice = bread slice (18-slice packet).<br>
<b class='hi'>सब्ज़ी, पनीर, दाल और थाली एक ही बेस ग्रेवी से बनती हैं (अगला पेज)।</b> All gravy dishes use one base gravy (next page).<br><b class='hi'>यही मात्रा हर बिल पर स्टॉक से अपने आप कटती है</b> — the same amounts are taken off stock with every bill, so cook to these amounts.</div>
<ul>{''.join(toc)}</ul>
</div>
{gravy_page(ngr)}{''.join(secs)}
</body></html>"""
open('/home/claude/recipepdf/recipes.html', 'w').write(H)

async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox'])
        pg = await b.new_page()
        await pg.set_content(H, wait_until='load')
        await pg.evaluate('document.fonts.ready')
        await pg.pdf(path='/home/claude/recipepdf/Annapurna-Recipe-Book.pdf', format='A4', print_background=True,
                     margin={'top': '14mm', 'bottom': '16mm', 'left': '12mm', 'right': '12mm'},
                     display_header_footer=True, header_template='<span></span>',
                     footer_template="<div style='font-size:8px;width:100%;text-align:center;color:#8A4521;font-family:sans-serif'>Annapurna · Standard Recipe Book · <span class='pageNumber'></span>/<span class='totalPages'></span></div>")
        await b.close()
asyncio.run(main())
print('ok')
