"""The real user path: open the site, press the button, and wait in the web editor
tab it opens until the #paper results show. Usage:
    python site_flow.py SITE_URL OUTPREFIX [max_wait_s]
SITE_URL is the Pages site, or http://localhost:PORT/ serving docs/."""
import re
import sys
import time

from playwright.sync_api import sync_playwright

site, out = sys.argv[1], sys.argv[2]
max_wait = float(sys.argv[3]) if len(sys.argv) > 3 else 900

with sync_playwright() as p:
    b = p.chromium.launch()
    ctx = b.new_context(viewport={"width": 1700, "height": 1000})
    pg = ctx.new_page()
    pg.goto(site)
    with ctx.expect_page(timeout=60000) as popup:
        pg.click("#go")
    ed = popup.value
    print("editor url length:", len(ed.url))
    time.sleep(10)
    try:
        ed.get_by_text("Don't show this again").click(timeout=3000)
    except Exception:
        pass
    t0 = time.time()
    info = ""
    while time.time() - t0 < max_wait:
        try:
            n = ed.evaluate("""() => { const ed = window.monaco?.editor?.getEditors?.()[0];
                if (!ed) return -1; const m = ed.getModel(); const L = m.getLineCount();
                let k = L; while (k > 1 && !m.getLineContent(k).startsWith('#paper')) k--;
                ed.setPosition({lineNumber: k, column: 1}); ed.revealLineInCenter(k); ed.focus(); return k; }""")
        except Exception:
            n = -2
        frs = [f for f in ed.frames if f.url == "about:blank"]
        info = frs[0].evaluate("() => document.body.innerText") if frs else ""
        if ("checked by Lean" in info or "NOT verified" in info) and "busy" not in info.lower():
            break
        time.sleep(10)
    elapsed = time.time() - t0
    time.sleep(15)
    frs = [f for f in ed.frames if f.url == "about:blank"]
    info = frs[0].evaluate("() => document.body.innerText") if frs else ""
    nmath = frs[0].evaluate("() => document.querySelectorAll('mjx-container').length") if frs else -1
    ed.screenshot(path=f"{out}-editor.png")
    if frs:
        ed.screenshot(path=f"{out}-info.png", clip=frs[0].frame_element().bounding_box())
    open(f"{out}-info.txt", "w").write(info)
    print("waited", round(elapsed), "s; typeset formulas:", nmath)
    print("✓:", info.count("checked by Lean"), " ✗:", info.count("NOT verified"),
          " errors:", len(re.findall(r"\berror\b", info)))
    b.close()
