"""The translator page's path for your own code, in a real browser:
type code, press Check, wait for the web editor, copy the export block, paste it back.

  python test/web/translator_flow.py PAGE_URL OUT_PREFIX [MAX_WAIT_S]
"""
import sys, time
from playwright.sync_api import sync_playwright

page_url, out = sys.argv[1], sys.argv[2]
max_wait = int(sys.argv[3]) if len(sys.argv) > 3 else 900
CODE = """import Mathlib

theorem half_le (n : ℕ) : n / 2 ≤ n := sorry

theorem sq_pos (x : ℝ) (h : x ≠ 0) : 0 < x ^ 2 := sorry
"""
with sync_playwright() as p:
    b = p.chromium.launch()
    ctx = b.new_context(viewport={"width": 1400, "height": 950})
    pg = ctx.new_page()
    pg.goto(page_url); time.sleep(3)
    pg.fill("#code", CODE)
    pg.click("#go")   # your own file: the web editor runs on the page, in an iframe
    ed = pg
    time.sleep(10)
    try:
        ed.get_by_text("Don't show this again").click(timeout=3000)
    except Exception:
        pass
    t0, block, unfolded = time.time(), None, False
    while time.time() - t0 < max_wait:
        frs = [f for f in ed.frames if f.url == "about:blank"]
        if frs:
            info = frs[0].evaluate("() => document.body.innerText")
            if not unfolded and "All Messages" in info:
                try:
                    frs[0].get_by_text("All Messages").first.click(timeout=5000); unfolded = True
                except Exception:
                    pass
            # what a person copies: the text of the code block under "For the translator page"
            block = frs[0].evaluate("""() => { for (const c of document.querySelectorAll('pre, code'))
                if (c.innerText.trim().startsWith('{"lean2tex"')) return c.innerText; return null; }""")
            if block:
                break
        time.sleep(5)
    print("waited", round(time.time() - t0), "s; export block found:", bool(block))
    ed.screenshot(path=f"{out}-editor.png")
    if block:
        pg.bring_to_front()
        pg.click(".wait summary")   # the paste box is optional, folded
        pg.fill("#paste", block)
        time.sleep(1)
        print("cards:", pg.evaluate("document.querySelectorAll('.card').length"),
              "checked by Lean:", pg.evaluate("document.querySelectorAll('.says:not(.bad)').length"),
              "checklists:", pg.evaluate("document.querySelectorAll('.check').length"),
              "typeset:", pg.evaluate("document.querySelectorAll('#results .math .katex').length"))
        pg.screenshot(path=f"{out}-page.png")
    b.close()
