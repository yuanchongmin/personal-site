"""Static checks for the portfolio: local links, images, duplicate ids, metadata."""
from __future__ import annotations

import re
import sys
from pathlib import Path
from urllib.parse import unquote, urlsplit

from lxml import html

ROOT = Path(__file__).resolve().parent.parent
PAGES = sorted(ROOT.rglob("*.html"))
SKIP_DIRS = {".git", ".tmp-edge", "node_modules", "_site"}


def local_target(page: Path, url: str) -> Path | None:
    if not url or url.startswith(("#", "mailto:", "tel:", "javascript:", "data:")):
        return None
    parts = urlsplit(url)
    if parts.scheme or parts.netloc:
        return None
    path = unquote(parts.path)
    if not path:
        return None
    return (page.parent / path).resolve()


def main() -> int:
    errors: list[str] = []
    warnings: list[str] = []
    link_count = 0

    for page in PAGES:
        if any(part in SKIP_DIRS for part in page.parts):
            continue
        rel = page.relative_to(ROOT)
        try:
            tree = html.fromstring(page.read_text(encoding="utf-8"))
        except Exception as exc:  # noqa: BLE001
            errors.append(f"{rel}: parse error: {exc}")
            continue

        if not tree.xpath("//title/text()"):
            errors.append(f"{rel}: missing <title>")
        if not tree.xpath('//meta[@name="description"]'):
            warnings.append(f"{rel}: missing meta description")
        if not tree.xpath("//html/@lang"):
            errors.append(f"{rel}: missing html lang")

        ids = tree.xpath("//*[@id]/@id")
        duplicates = {item for item in ids if ids.count(item) > 1}
        if duplicates:
            errors.append(f"{rel}: duplicate ids: {sorted(duplicates)}")

        for tag, attr in (("a", "href"), ("link", "href"), ("script", "src"), ("img", "src")):
            for element in tree.xpath(f"//{tag}[@{attr}]"):
                url = element.get(attr)
                link_count += 1
                target = local_target(page, url)
                if target and not target.exists():
                    errors.append(f"{rel}: missing {tag} target {url!r}")
                if tag == "img" and not (element.get("alt") or "").strip():
                    warnings.append(f"{rel}: image without alt: {url}")

        for img in tree.xpath("//img[@src]"):
            src = img.get("src")
            if not re.search(r'width="\d+"', html.tostring(img, encoding="unicode")):
                warnings.append(f"{rel}: image without width: {src}")

    for js in (ROOT / "js").glob("*.js"):
        text = js.read_text(encoding="utf-8")
        if text.count("{") != text.count("}"):
            errors.append(f"{js.relative_to(ROOT)}: unbalanced braces")

    css = (ROOT / "css" / "style.css").read_text(encoding="utf-8")
    if css.count("{") != css.count("}"):
        errors.append("css/style.css: unbalanced braces")

    placeholders = 0
    for page in PAGES:
        if any(part in SKIP_DIRS for part in page.parts):
            continue
        text = page.read_text(encoding="utf-8")
        placeholders += text.count("your@email.com")
        placeholders += text.count("your-username")
        if "\ufffd" in text or "锟斤拷" in text:
            errors.append(f"{page.relative_to(ROOT)}: mojibake or replacement character")

    print(f"pages: {len([p for p in PAGES if not any(d in p.parts for d in SKIP_DIRS)])}")
    print(f"local/external links checked: {link_count}")
    print(f"contact placeholders: {placeholders}")
    for warning in warnings:
        print(f"WARN {warning}")
    for error in errors:
        print(f"ERROR {error}")
    print("OK" if not errors else f"FAILED ({len(errors)} errors)")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
