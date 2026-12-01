"""Render the README banner: uv run --with playwright python tool/readme/banner.py"""

from pathlib import Path

from playwright.sync_api import sync_playwright

root = Path(__file__).resolve().parents[2]
with sync_playwright() as p:
    browser = p.chromium.launch(channel="chrome")
    page = browser.new_page(viewport={"width": 1600, "height": 720})
    page.goto((root / "tool/readme/banner.html").as_uri())
    page.evaluate("document.fonts.ready")
    page.wait_for_function("[...document.images].every(i => i.complete && i.naturalWidth)")
    page.screenshot(path=root / "docs/readme/banner.jpg", quality=90)
    browser.close()
