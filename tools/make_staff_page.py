"""Rebuild staff/index.html from index.html (run after changing index.html).
The staff app is the same page and app.js, opened in staff mode with its own manifest and icon."""
import re, pathlib
root = pathlib.Path(__file__).resolve().parent.parent
s = (root / "index.html").read_text()
s, n = re.subn(r'<meta name="theme-color" content="#8a4521">', '<meta name="theme-color" content="#8A4521">\n<meta name="robots" content="noindex, nofollow">\n<meta name="apple-mobile-web-app-title" content="AP Staff">', s, count=1, flags=re.I)
assert n == 1, 'theme-color meta not found in index.html'

import re
s = re.sub(r'<title>.*?</title>', '<title>Annapurna Staff</title>', s, count=1, flags=re.S)
s = re.sub(r'<!--seo-->.*?<!--/seo-->\n?', '', s, flags=re.S)
assert '<title>Annapurna Staff</title>' in s and 'og:image' not in s
s = s.replace('<script src="vendor/supabase.js"></script>', '<script>window.ANNAPURNA_STAFF=true;window.APP_BASE="../";</script>\n<script src="../vendor/supabase.js"></script>')
s = s.replace('<script src="vendor/qrcode.js"></script>', '<script src="../vendor/qrcode.js"></script>')
s = re.sub(r'<script src="app.js(\?v=\d+)"></script>', r'<script src="../app.js\1"></script>', s)
(root / "staff" / "index.html").write_text(s)
print("staff/index.html rebuilt")
assert 'noindex' in (root / 'staff' / 'index.html').read_text(), 'staff page lost noindex'
