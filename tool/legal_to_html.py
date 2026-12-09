#!/usr/bin/env python3
"""Turn the legal Markdown files into HTML for Blogger Pages.

The Markdown in assets/legal/ is the single source: the app bundles it as
the offline copy, and this script renders the same text for the web.

Usage:
  python3 tool/legal_to_html.py PRIVACY_URL TERMS_URL DELETE_URL

Writes docs/legal/blogger/{privacy,terms,delete-account}.html. Only the
small Markdown subset the legal files use is supported.
"""
import html
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCES = {
    "privacy": ROOT / "assets/legal/privacy_en.md",
    "terms": ROOT / "assets/legal/terms_en.md",
    "delete-account": ROOT / "docs/legal/account_deletion_en.md",
}


def fill_urls(text, urls):
    for key, url in urls.items():
        text = text.replace("{{%s}}" % key, url)
    return text


def inline(text):
    text = html.escape(text, quote=False)
    text = re.sub(r"`([^`]+)`", r"<code>\1</code>", text)
    text = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", text)
    text = re.sub(r"\*([^*]+)\*", r"<em>\1</em>", text)
    text = re.sub(r"(https?://[^\s<]+[^\s<.,)])", r'<a href="\1">\1</a>', text)
    return text


def to_html(md):
    out, para, lst = [], [], None

    def flush():
        nonlocal para, lst
        if para:
            out.append("<p>%s</p>" % inline(" ".join(para)))
            para = []
        if lst:
            tag, items = lst
            out.append("<%s>%s</%s>" % (tag, "".join("<li>%s</li>" % inline(i) for i in items), tag))
            lst = None

    for line in md.splitlines():
        s = line.strip()
        m_ul = re.match(r"^- (.*)", s)
        m_ol = re.match(r"^\d+\. (.*)", s)
        if not s:
            flush()
        elif s == "---":
            flush()
            out.append("<hr>")
        elif s.startswith("#"):
            flush()
            level = len(s) - len(s.lstrip("#"))
            out.append("<h%d>%s</h%d>" % (level, inline(s[level:].strip()), level))
        elif m_ul or m_ol:
            if para:
                flush()
            tag = "ul" if m_ul else "ol"
            if not lst or lst[0] != tag:
                flush()
                lst = (tag, [])
            lst[1].append((m_ul or m_ol).group(1))
        else:
            if lst:
                flush()
            para.append(s)
    flush()
    return "\n".join(out) + "\n"


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    urls = dict(zip(("PRIVACY_URL", "TERMS_URL", "DELETE_URL"), sys.argv[1:]))
    dest = ROOT / "docs/legal/blogger"
    dest.mkdir(parents=True, exist_ok=True)
    for name, src in SOURCES.items():
        body = to_html(fill_urls(src.read_text(encoding="utf-8"), urls))
        # Blogger shows the page title itself, so drop the leading <h1>.
        body = re.sub(r"^<h1>.*?</h1>\n", "", body)
        (dest / ("%s.html" % name)).write_text(body, encoding="utf-8")
        print(dest / ("%s.html" % name))


if __name__ == "__main__":
    main()
