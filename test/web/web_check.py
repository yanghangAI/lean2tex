"""Open live.lean-lang.org with lean2tex + some theorems + `#paper`, click the
`#paper` line, wait for Lean, and report what the info pane shows.
Usage: python web_check.py USER.lean OUTPREFIX [max_wait_s]"""
import re, sys, time, urllib.parse, json
from playwright.sync_api import sync_playwright

here = __file__.rsplit("/", 3)[0]
tool = open(f"{here}/Lean2Tex.lean").read()
user = "\n".join(l for l in open(sys.argv[1]).read().splitlines() if not l.startswith("import "))
code = tool.rstrip() + "\n\n" + user.strip() + "\n"
out = sys.argv[2]
max_wait = float(sys.argv[3]) if len(sys.argv) > 3 else 600
url = "https://live.lean-lang.org/#code=" + urllib.parse.quote(code)
nlines = code.count("\n")
paper_line = max(i for i, l in enumerate(code.splitlines(), 1) if l.startswith("#paper"))
print("code chars", len(code), "url chars", len(url), "#paper at line", paper_line)

JS_INFO = """() => document.body.innerText"""
JS_MATH = """() => document.querySelectorAll('mjx-container, .MathJax, svg[role=img], .katex').length"""
with sync_playwright() as p:
    b = p.chromium.launch()
    pg = b.new_page(viewport={"width": 1700, "height": 1000})
    pg.goto(url, timeout=120000)
    time.sleep(8)
    try:
        pg.get_by_text("Don't show this again").click(timeout=3000)
    except Exception:
        pass
    # unfold "All Messages" as soon as it shows, then wait for the #paper results
    t0 = time.time()
    info = ""
    unfolded = False
    while time.time() - t0 < max_wait:
        frs = [f for f in pg.frames if f.url == "about:blank"]
        info = frs[0].evaluate(JS_INFO) if frs else ""
        if frs and not unfolded and "All Messages" in info:
            try:
                frs[0].get_by_text("All Messages").first.click(timeout=5000)
                unfolded = True
                print("unfolded at", round(time.time() - t0), "s")
            except Exception as e:
                print("could not unfold:", e)
        n_done = info.count("Faithful:") + info.count("NOT verified") + info.count("with the theorem you meant\n")
        if n_done >= (int(sys.argv[4]) if len(sys.argv) > 4 else 3) or "No connection" in info:
            break
        time.sleep(5)
    elapsed = time.time() - t0
    time.sleep(10)
    frs = [f for f in pg.frames if f.url == "about:blank"]
    info = frs[0].evaluate(JS_INFO) if frs else ""
    nmath = frs[0].evaluate(JS_MATH) if frs else -1
    # bring the first paper form into view in the message pane
    if frs:
        frs[0].evaluate("""() => { const w = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
            let n; while (n = w.nextNode()) { if (n.textContent.includes('Faithful')) {
              n.parentElement.scrollIntoView({block: 'start'}); return true; } } return false; }""")
        time.sleep(3)
    pg.screenshot(path=f"{out}-page.png")
    if frs:
        el = frs[0].frame_element()
        bb = el.bounding_box()
        pg.screenshot(path=f"{out}-info.png", clip=bb)
    open(f"{out}-info.txt", "w").write(info)
    print("waited", round(elapsed), "s; math elements:", nmath)
    print("✓ count:", info.count("Faithful:"), " ✗ count:", info.count("NOT verified"),
          " compare count:", info.count("with the theorem you meant\n"))
    b.close()
