/* Annapurna market QR poster (A4). Shared by the owner app ("Print poster") and the print-file generator.
   annaPoster({qrSvg, code, distHi, distEn}) -> full HTML document. Colours: cognac + cream (+ veg green mark). Fonts: Poppins + Hind. */
(function(){
const MARK='<svg viewBox="0 0 100 100" aria-hidden="true"><g transform="translate(0.00,0.00) scale(1.00)"><circle cx="50" cy="50" r="37.5" fill="#F7F0E6"/><circle cx="50.00" cy="12.50" r="11" fill="#F7F0E6"/><circle cx="68.75" cy="17.52" r="11" fill="#F7F0E6"/><circle cx="82.48" cy="31.25" r="11" fill="#F7F0E6"/><circle cx="87.50" cy="50.00" r="11" fill="#F7F0E6"/><circle cx="82.48" cy="68.75" r="11" fill="#F7F0E6"/><circle cx="68.75" cy="82.48" r="11" fill="#F7F0E6"/><circle cx="50.00" cy="87.50" r="11" fill="#F7F0E6"/><circle cx="31.25" cy="82.48" r="11" fill="#F7F0E6"/><circle cx="17.52" cy="68.75" r="11" fill="#F7F0E6"/><circle cx="12.50" cy="50.00" r="11" fill="#F7F0E6"/><circle cx="17.52" cy="31.25" r="11" fill="#F7F0E6"/><circle cx="31.25" cy="17.52" r="11" fill="#F7F0E6"/><circle cx="50" cy="50" r="31.2" fill="#8A4521"/><circle cx="58.08" cy="19.86" r="8.6" fill="#8A4521"/><circle cx="72.06" cy="27.94" r="8.6" fill="#8A4521"/><circle cx="80.14" cy="41.92" r="8.6" fill="#8A4521"/><circle cx="80.14" cy="58.08" r="8.6" fill="#8A4521"/><circle cx="72.06" cy="72.06" r="8.6" fill="#8A4521"/><circle cx="58.08" cy="80.14" r="8.6" fill="#8A4521"/><circle cx="41.92" cy="80.14" r="8.6" fill="#8A4521"/><circle cx="27.94" cy="72.06" r="8.6" fill="#8A4521"/><circle cx="19.86" cy="58.08" r="8.6" fill="#8A4521"/><circle cx="19.86" cy="41.92" r="8.6" fill="#8A4521"/><circle cx="27.94" cy="27.94" r="8.6" fill="#8A4521"/><circle cx="41.92" cy="19.86" r="8.6" fill="#8A4521"/><circle cx="50" cy="50" r="31.2" fill="#F7F0E6"/><circle cx="58.08" cy="19.86" r="7.3" fill="#F7F0E6"/><circle cx="72.06" cy="27.94" r="7.3" fill="#F7F0E6"/><circle cx="80.14" cy="41.92" r="7.3" fill="#F7F0E6"/><circle cx="80.14" cy="58.08" r="7.3" fill="#F7F0E6"/><circle cx="72.06" cy="72.06" r="7.3" fill="#F7F0E6"/><circle cx="58.08" cy="80.14" r="7.3" fill="#F7F0E6"/><circle cx="41.92" cy="80.14" r="7.3" fill="#F7F0E6"/><circle cx="27.94" cy="72.06" r="7.3" fill="#F7F0E6"/><circle cx="19.86" cy="58.08" r="7.3" fill="#F7F0E6"/><circle cx="19.86" cy="41.92" r="7.3" fill="#F7F0E6"/><circle cx="27.94" cy="27.94" r="7.3" fill="#F7F0E6"/><circle cx="41.92" cy="19.86" r="7.3" fill="#F7F0E6"/><circle cx="50" cy="50" r="28.4" fill="#8A4521"/><circle cx="50" cy="50" r="26.9" fill="#F7F0E6"/><path transform="translate(36.66,63.07)" d="M25.62 -23.48V-19.56H22.12V0.0H17.15V-8.12H13.40V-7.87Q13.40 -5.07 11.49 -3.32Q9.59 -1.57 5.81 -1.57Q3.25 -1.57 1.05 -2.34V-6.89Q3.29 -5.70 5.56 -5.70Q8.64 -5.70 8.64 -8.64Q8.64 -9.76 7.92 -10.43Q7.21 -11.09 5.32 -11.09H3.88V-15.22H4.97Q7.87 -15.22 7.87 -17.39Q7.87 -19.49 5.42 -19.49Q3.64 -19.49 1.75 -18.62V-23.06Q3.46 -23.73 5.81 -23.73Q9.17 -23.73 10.99 -22.20Q12.81 -20.68 12.81 -18.02Q12.81 -16.20 11.86 -14.91Q10.92 -13.61 9.17 -13.12Q10.64 -12.91 11.65 -12.11H17.15V-19.56H14.45V-23.48Z" fill="#8A4521"/></g></svg>';
const PIN='<svg viewBox="0 0 24 24" aria-hidden="true"><path fill="#F7F0E6" d="M12 2a7 7 0 0 0-7 7c0 5.2 7 13 7 13s7-7.8 7-13a7 7 0 0 0-7-7zm0 9.6A2.6 2.6 0 1 1 12 6.4a2.6 2.6 0 0 1 0 5.2z"/></svg>';
const COIN='<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="10" fill="#8A4521"/><circle cx="12" cy="12" r="7.4" fill="none" stroke="#F7F0E6" stroke-width="1.4"/><text x="12" y="12.6" text-anchor="middle" dominant-baseline="central" font-family="Poppins,sans-serif" font-weight="700" font-size="9" fill="#F7F0E6">₹</text></svg>';
const VEG='<span class="veg"><i></i></span>';
const esc=s=>String(s==null?"":s).replace(/[&<>"]/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;"}[c]));
window.annaPoster=function(o){o=o||{};
  const dist=o.distHi?`<div class="dist"><b>${esc(o.distHi)}</b><span>${esc(o.distEn||"")}</span></div>`:"";
  return `<!DOCTYPE html><html lang="hi"><head><meta charset="utf-8"><title>Annapurna poster ${esc(o.code||"")}</title>
<link href="https://fonts.googleapis.com/css2?family=Poppins:wght@500;600;700&family=Hind:wght@400;500;600&display=block" rel="stylesheet">
<style>
@page{size:A4;margin:0}
*{box-sizing:border-box;margin:0;padding:0}
html,body{background:#F7F0E6}
body{font-family:Hind,sans-serif;color:#33190C;-webkit-print-color-adjust:exact;print-color-adjust:exact}
.page{width:210mm;height:297mm;display:flex;flex-direction:column;overflow:hidden;background:#F7F0E6;margin:0 auto}
.top{background:#8A4521;color:#F7F0E6;text-align:center;padding:9mm 12mm 7.5mm}
.mark{width:24mm;height:24mm;margin:0 auto 2.6mm}.mark svg{width:100%;height:100%;display:block}
.name{font-family:Poppins,sans-serif;font-weight:600;font-size:38pt;line-height:1;letter-spacing:.2pt}
.hi{font-family:Hind,sans-serif;font-weight:600;font-size:19pt;line-height:1.25;margin-top:1.5mm}
.tag{display:inline-flex;align-items:center;gap:2.6mm;margin-top:3.4mm;background:#F7F0E6;color:#8A4521;border-radius:10mm;padding:1.6mm 5mm 1.4mm 2.4mm;font-family:Poppins,sans-serif;font-weight:600;font-size:10.5pt;letter-spacing:2.4pt}
.veg{width:5mm;height:5mm;border:.5mm solid #1F8A3B;border-radius:.8mm;display:inline-flex;align-items:center;justify-content:center;background:#F7F0E6}.veg i{width:2.4mm;height:2.4mm;border-radius:50%;background:#1F8A3B;display:block}
.mid{flex:1;display:flex;flex-direction:column;align-items:center;justify-content:space-evenly;padding:4mm 14mm 4mm;text-align:center}
.head{font-family:Poppins,sans-serif;font-weight:700;font-size:27pt;line-height:1.2;color:#33190C}
.sub{font-size:13.5pt;color:#8A4521;font-weight:500;margin-top:1.2mm}
.chips{display:flex;flex-wrap:wrap;justify-content:center;gap:2.2mm}
.chips span{border:.45mm solid #8A4521;border-radius:10mm;padding:1.1mm 4mm .9mm;font-family:Poppins,sans-serif;font-weight:600;font-size:10.5pt;color:#8A4521;background:#F7F0E6}
.chips .main{background:#8A4521;color:#F7F0E6}
.qr{background:#8A4521;border-radius:7mm;padding:5mm 5mm 3.4mm;width:104mm}
.qr .box{background:#F7F0E6;border-radius:3.5mm;padding:7mm}
.qr .box svg{width:100%;height:auto;display:block}
.qr .cta{color:#F7F0E6;font-family:Poppins,sans-serif;font-weight:700;font-size:17pt;line-height:1.2;margin-top:3mm}
.qr .cta small{display:block;font-family:Hind,sans-serif;font-weight:500;font-size:11.5pt;color:#EFE3D7;letter-spacing:.2pt;margin-top:.6mm}
.pts{display:flex;align-items:center;gap:3mm;background:#EFE3D7;border:.35mm solid #E1CDBE;border-radius:4mm;padding:2.6mm 5mm;text-align:left}
.pts svg{width:9mm;height:9mm;flex:none}
.pts b{font-family:Poppins,sans-serif;font-weight:600;font-size:12.5pt;color:#33190C;display:block;line-height:1.3}
.pts span{font-size:10.5pt;color:#8A4521;font-weight:500}
.foot{background:#8A4521;color:#F7F0E6;padding:6mm 12mm 6.5mm;display:flex;align-items:center;gap:5mm;position:relative}
.foot .pin{width:11mm;height:11mm;flex:none}.foot .pin svg{width:100%;height:100%}
.addr{flex:1;min-width:0}
.addr b{font-family:Poppins,sans-serif;font-weight:600;font-size:15pt;display:block;line-height:1.2}
.addr span{font-size:11pt;color:#EFE3D7}
.dist{background:#F7F0E6;color:#8A4521;border-radius:4mm;padding:2.4mm 4mm 2mm;text-align:center;flex:none;max-width:62mm}
.dist b{font-family:Hind,sans-serif;font-weight:600;font-size:13pt;display:block;line-height:1.2}
.dist span{font-family:Poppins,sans-serif;font-weight:500;font-size:9pt;display:block}
.code{position:absolute;right:5mm;bottom:1.4mm;color:#BC947C;font-family:Poppins,sans-serif;font-size:6.5pt;letter-spacing:.4pt}
@media screen{body{padding:8mm 0;background:#EFE3D7}.page{box-shadow:0 0 0 .3mm #E1CDBE}}
@media print{body{padding:0;background:#F7F0E6}.page{box-shadow:none}}
</style></head><body><div class="page">
<div class="top"><div class="mark">${MARK}</div><div class="name">Annapurna</div><div class="hi">अन्नपूर्णा</div><div class="tag">${VEG}PURE VEG CAFÉ</div></div>
<div class="mid">
<div class="hd"><div class="head">घर जैसा खाना, कैफ़े जैसा मज़ा</div>
<div class="sub">Home-style thalis, coffee &amp; shakes · 100% veg</div>
</div><div class="chips"><span class="main">थाली ₹99 से</span><span>Cold Coffee</span><span>Shakes</span><span>Pizza</span><span>Chinese</span><span>Paratha</span></div>
<div class="qr"><div class="box">${o.qrSvg||""}</div><div class="cta">स्कैन करें, मेन्यू देखें<small>Scan for menu, prices &amp; directions</small></div></div>
<div class="pts">${COIN}<div><b>हर ₹50 पर 5 पॉइंट्स · 5 पॉइंट्स = ₹1 की छूट</b><span>Earn points on every bill, use them next time</span></div></div>
</div>
<div class="foot"><div class="pin">${PIN}</div><div class="addr"><b>Metro Tower, Vijay Nagar</b><span>Scheme 54, Indore · मेट्रो टावर, विजय नगर</span></div>${dist}<div class="code">${esc(o.code||"")}</div></div>
</div></body></html>`};
})();
