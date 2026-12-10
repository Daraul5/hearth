#!/usr/bin/env python3
"""Writes a tiny EPUB with a title, an author and a few pages of text, for the smoke test; with a
synopsis too when one is given (its paragraphs split by blank lines).

Usage: tools/sample-epub.py OUT.epub "Title" "Author" ["Synopsis"]
Never shipped: the books only live in the throwaway profile .koreader-smoke/books/.
"""

import sys
import zipfile
from xml.sax.saxutils import escape

out, title, author = sys.argv[1], escape(sys.argv[2]), escape(sys.argv[3])
# As Calibre writes a synopsis: HTML inside dc:description, escaped once more.
synopsis = "".join(
    f"<p>{escape(part.strip())}</p>" for part in (sys.argv[4] if len(sys.argv) > 4 else "").split("\n\n")
    if part.strip()
)
description = f"<dc:description>{escape(synopsis)}</dc:description>" if synopsis else ""

PARAGRAPH = (
    "<p>The kettle sang on the stove while the rain kept time against the window. "
    "She turned the page slowly, as if the story might notice and hurry.</p>"
)
chapters = []
for n in range(1, 6):
    body = PARAGRAPH * 40
    chapters.append(
        f'<?xml version="1.0" encoding="utf-8"?>\n'
        f'<html xmlns="http://www.w3.org/1999/xhtml"><head><title>{n}</title></head>'
        f"<body><h1>Chapter {n}</h1>{body}</body></html>"
    )

manifest = "".join(
    f'<item id="c{n}" href="c{n}.xhtml" media-type="application/xhtml+xml"/>' for n in range(1, 6)
)
spine = "".join(f'<itemref idref="c{n}"/>' for n in range(1, 6))
opf = f"""<?xml version="1.0" encoding="utf-8"?>
<package xmlns="http://www.idpf.org/2007/opf" version="2.0" unique-identifier="id">
  <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
    <dc:title>{title}</dc:title><dc:creator>{author}</dc:creator>
    <dc:language>en</dc:language>{description}<dc:identifier id="id">hearth-smoke-{abs(hash(title))}</dc:identifier>
  </metadata>
  <manifest>{manifest}<item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/></manifest>
  <spine toc="ncx">{spine}</spine>
</package>"""
ncx = f"""<?xml version="1.0" encoding="utf-8"?>
<ncx xmlns="http://www.daisy.org/z3986/2005/ncx/" version="2005-1">
  <head/><docTitle><text>{title}</text></docTitle>
  <navMap><navPoint id="n1" playOrder="1"><navLabel><text>Chapter 1</text></navLabel>
  <content src="c1.xhtml"/></navPoint></navMap>
</ncx>"""
container = """<?xml version="1.0"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
  <rootfiles><rootfile full-path="content.opf" media-type="application/oebps-package+xml"/></rootfiles>
</container>"""

with zipfile.ZipFile(out, "w") as epub:
    # The mimetype entry goes first and uncompressed (EPUB OCF).
    epub.writestr("mimetype", "application/epub+zip", compress_type=zipfile.ZIP_STORED)
    epub.writestr("META-INF/container.xml", container, compress_type=zipfile.ZIP_DEFLATED)
    epub.writestr("content.opf", opf, compress_type=zipfile.ZIP_DEFLATED)
    epub.writestr("toc.ncx", ncx, compress_type=zipfile.ZIP_DEFLATED)
    for n, chapter in enumerate(chapters, 1):
        epub.writestr(f"c{n}.xhtml", chapter, compress_type=zipfile.ZIP_DEFLATED)
