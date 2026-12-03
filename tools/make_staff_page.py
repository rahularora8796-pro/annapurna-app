"""Rebuild staff/index.html from index.html (run after changing index.html).
The staff app is the same page and app.js, opened in staff mode with its own manifest and icon."""
import re, pathlib
root = pathlib.Path(__file__).resolve().parent.parent
s = (root / "index.html").read_text()
s = s.replace('<meta name="theme-color" content="#8a4521">', '<meta name="theme-color" content="#2b1d14">\n<meta name="robots" content="noindex, nofollow">\n<meta name="apple-mobile-web-app-title" content="AP Staff">')
s = s.replace('<title>Annapurna</title>', '<title>Annapurna Staff</title>')
s = s.replace('<script src="vendor/supabase.js"></script>', '<script>window.ANNAPURNA_STAFF=true;window.APP_BASE="../";</script>\n<script src="../vendor/supabase.js"></script>')
s = s.replace('<script src="vendor/qrcode.js"></script>', '<script src="../vendor/qrcode.js"></script>')
s = re.sub(r'<script src="app.js(\?v=\d+)"></script>', r'<script src="../app.js\1"></script>', s)
(root / "staff" / "index.html").write_text(s)
print("staff/index.html rebuilt")
assert 'noindex' in open(OUT if 'OUT' in dir() else 'staff/index.html').read(), 'staff page lost noindex'
