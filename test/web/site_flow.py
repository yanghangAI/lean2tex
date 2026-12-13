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
    time.sleep(2)
    # an example's results show on the page; your own file opens the web editor, so make it your own
    pg.fill("#code", pg.input_value("#code") + "\n-- your own copy\n")
    pg.click("#go")   # your own file: the web editor runs on the page, in an iframe
    ed = pg
    print("editor url length:", len(pg.get_attribute("#editor", "src")))
    time.sleep(10)
    try:
        ed.get_by_text("Don't show this again").click(timeout=3000)
    except Exception:
        pass
    # unfold "All Messages" as soon as it shows, then wait for the #paper results
    t0 = time.time()
    info = ""
    unfolded = False
    while time.time() - t0 < max_wait:
        frs = [f for f in ed.frames if f.url == "about:blank"]
        info = frs[0].evaluate("() => document.body.innerText") if frs else ""
        if frs and not unfolded and "All Messages" in info:
            try:
                frs[0].get_by_text("All Messages").first.click(timeout=5000)
                unfolded = True
            except Exception:
                pass
        if info.count("Same theorem?") >= 3 or "No connection" in info:
            break
        time.sleep(5)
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
    print("theorems:", info.count("Same theorem?"), " not translated:", info.count("Not translated:"),
          " errors:", len(re.findall(r"\berror\b", info)))
    b.close()
