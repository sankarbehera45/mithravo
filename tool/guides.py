"""Render reviewed Markdown to two local A4 guides. Requires Markdown, Playwright and Chrome."""
import os
from pathlib import Path
from shutil import which
import subprocess

import markdown
from playwright.sync_api import sync_playwright

root = Path(__file__).resolve().parents[1]
docs = root / 'docs'
chrome = os.environ.get('CHROME', '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome')
styles = """
@page { size: A4; margin: 16mm 17mm 18mm;
  @bottom-left { content: 'MITHRAVO    /    FOUNDATION   •   31 DEC 2026'; font: 8pt Arial; color:#486261; }
  @bottom-right { content: counter(page); font: 9pt Arial; color:#00665b; }}
body {margin:0; color:#152f30; font:10pt/1.4 Arial, sans-serif; print-color-adjust:exact}
section+section {break-before:page}
header {font: bold 10pt Arial; color:#00665b; padding-bottom:3mm; border-bottom:1.4pt solid #00665b}
header b {float:right; color:#a13f25; font-weight:normal}
h1 {font-size:21pt; margin:5mm 0; color:#103c3c; letter-spacing:-.7pt}
h2 {font-size:13pt; margin:4mm 0 1.5mm;color:#00665b}
h1,h2 {break-after:avoid}
p, ul, ol {margin:1.6mm 0 2.3mm}
li {margin-bottom:1.3mm}
ul,ol {padding-left:5mm}
table {width:100%; border-collapse:collapse; font-size:9pt; line-height:1.3}
th {text-align:left; color:white; background:#103c3c}
td,th {padding:1.7mm 2mm; vertical-align:top; overflow-wrap:anywhere}
tr {break-inside:avoid; border-bottom:.5pt solid #d5e0db}
tr:nth-child(even) {background:#f1f7f4}
td:first-child {width:25%;font-weight:bold}
.chapter6 td:first-child {width:38%}
pre {padding:2mm 3mm; background:#e2f2ea; white-space:pre-wrap}
code {font-size:8.4pt; overflow-wrap:anywhere}
a {color:#00665b}
"""
(docs / 'pdf').mkdir(exist_ok=True)
for group, slug, numbers in [
    ('Product & design', 'product-design', (1, 4, 5, 9)),
    ('Engineering handbook', 'engineering', (2, 3, 6, 7, 8, 10, 11, 12, 13)),
]:
    html = f'<!doctype html><meta charset="utf-8"><title>Mithravo | {group}</title><style>{styles}</style>'
    for number in numbers:
        source = next(docs.glob(f'{number:02d}-*.md'))
        split = {1: 'Decisions recorded before implementation', 3: 'Evolution', 4: ('Behaviour', 'Explore interactions'),
                 6: 'Private records', 7: 'Connected environments still to provision',
                 10: 'Short feedback loop'}
        text = source.read_text()
        if number in split:
            titles = split[number]
            for title in (titles,) if isinstance(titles, str) else titles:
                text = text.replace('## ' + title, '\f# ' + title)
        for part in text.split('\f'):
            article = markdown.markdown(part, extensions=['tables', 'fenced_code'])
            html += f'<section class="chapter{number}"><header>Mithravo <b>{group} / Foundation</b></header>{article}</section>'
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path=chrome)
        page = browser.new_page(java_script_enabled=False)
        page.set_content(html)
        pdf = page.pdf(prefer_css_page_size=True, print_background=True)
        browser.close()
        if which('pdftotext'):
            extracted = subprocess.check_output(
                ['pdftotext', '-layout', '-', '-'], input=pdf).decode()
            pages = [page for page in extracted.split('\f') if page.strip()]
            for index, page in enumerate(pages, start=1):
                print(index, len(page), page.splitlines()[0])
            if not all('Mithravo' in page and len(page) > 550 for page in pages):
                raise RuntimeError('Check the page breaks before publication.')
        dest = docs / 'pdf' / f'mithravo-{slug}-foundation.pdf'
        dest.write_bytes(pdf)
        print(f'Wrote {dest.name} ({len(pdf)} bytes)')
