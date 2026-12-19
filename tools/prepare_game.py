#!/usr/bin/env python3
"""Download the Tearwell web game and remove the Base44 hosting extras.

Usage:
    python3 tools/prepare_game.py [output_path]

Default output: game/tearwell_game.html

The game code itself (the three game <script> blocks) is kept byte-for-byte
unchanged. Only Base44 tracking / consent / demo banner scripts, their meta
tags, the external favicon link and a duplicate closing tag are removed, and
small mobile WebView styles are added.
"""
import re
import sys
import urllib.request
from pathlib import Path

SOURCE_URL = "https://sparkling-web-to-apk.base44.app/api/game-download"
ROOT = Path(__file__).resolve().parent.parent
DEFAULT_OUT = ROOT / "game" / "tearwell_game.html"

HEAD_STYLE = (
    '<meta name="theme-color" content="#0c090d"/>\n'
    "<style>html,body{overscroll-behavior:none;-webkit-touch-callout:none;"
    "-webkit-tap-highlight-color:transparent;background:#0c090d}\n"
)


def remove_scripts_with(html: str, marker: str) -> str:
    """Remove every <script ...>...</script> block whose opening tag or first
    part of its body contains `marker`."""
    out = []
    pos = 0
    for m in re.finditer(r"<script\b[^>]*>", html):
        if m.start() < pos:
            continue
        end = html.find("</script>", m.end())
        if end == -1:
            break
        end += len("</script>")
        body = html[m.start():end]
        if marker in body[:400]:
            out.append(html[pos:m.start()])
            pos = end
    out.append(html[pos:])
    return "".join(out)


def clean(html: str) -> str:
    # 1. Base44 auth / storage shim, demo banner, consent and tracking scripts.
    html = remove_scripts_with(html, "base44_access_token")
    html = remove_scripts_with(html, "b44_demo_banner_closed")
    html = remove_scripts_with(html, 'id="b44-consent-listener"')
    html = remove_scripts_with(html, 'id="b44-visitor-tracking"')

    # 2. Base44 meta tags and external favicon.
    html = re.sub(r'<meta[^>]*name="base44-[^"]*"[^>]*>', "", html)
    html = re.sub(r'<link[^>]*href="https://media\.base44\.com/[^"]*"[^>]*>', "", html)

    # 3. Mobile WebView styles, added inside the game's own <style> block.
    if 'name="theme-color"' not in html:
        if "<style>" not in html:
            raise SystemExit("Could not find the game <style> block.")
        html = html.replace("<style>", HEAD_STYLE, 1)

    # 4. Remove the duplicate closing tags at the end of the page.
    html = re.sub(r"</body></html>\s*</body></html>\s*$", "</body></html>\n", html)
    return html


def main() -> None:
    out_path = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_OUT
    print(f"Downloading {SOURCE_URL} ...")
    req = urllib.request.Request(SOURCE_URL, headers={"User-Agent": "Tearwell-build"})
    with urllib.request.urlopen(req, timeout=120) as resp:
        raw = resp.read().decode("utf-8")
    cleaned = clean(raw)
    if "base44" in cleaned.lower() or "b44" in cleaned:
        raise SystemExit("Clean-up failed: Base44 code is still present.")
    for needed in ("window.__tearwellReady", "GRAPHICS_MODES", "bossPoses"):
        if needed not in cleaned:
            raise SystemExit(f"Clean-up failed: game code missing ({needed}).")
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(cleaned, encoding="utf-8", newline="")
    print(f"Wrote {out_path} ({out_path.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
