"""Smoke-test the static playground. Build first with node tools/build_web.mjs."""

from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import json
import os
from pathlib import Path
from threading import Thread
import unittest

from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[1]
SITE = ROOT / "_build/playground"


class Handler(SimpleHTTPRequestHandler):
    def log_message(self, *_):
        pass


class PlaygroundTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.url = os.environ.get("PLAYGROUND_URL")
        if not cls.url:
            server = ThreadingHTTPServer(("127.0.0.1", 0), partial(Handler, directory=str(SITE)))
            Thread(target=server.serve_forever, daemon=True).start()
            cls.addClassCleanup(server.server_close)
            cls.addClassCleanup(server.shutdown)
            cls.url = f"http://127.0.0.1:{server.server_port}/"
        driver = sync_playwright().start()
        cls.addClassCleanup(driver.stop)
        cls.browser = driver.chromium.launch(executable_path=os.environ.get("CHROMIUM_PATH"))
        cls.addClassCleanup(cls.browser.close)

    def setUp(self):
        self.page = page = self.browser.new_page(
            locale="zh-CN", viewport={"width": 1440, "height": 1050}
        )
        self.addCleanup(page.context.close)
        self.errors = []
        page.on("pageerror", lambda error: self.errors.append(str(error)))
        page.on("console", lambda msg: self.errors.append(msg.text) if msg.type == "error" else None)
        page.set_default_timeout(8000)
        page.goto(self.url, wait_until="load")
        self.assertEqual(self.errors, [])
        self.assertGreater(page.locator("#fields button").count(), 0)
        self.requests = []
        page.on("request", lambda request: self.requests.append(request.url))

    def tearDown(self):
        self.assertEqual(self.errors, [])
        # Reading, editing, validating and exporting must not send payment data.
        self.assertEqual(self.requests, [])

    def snapshot(self, name):
        if directory := os.environ.get("PLAYGROUND_SCREENSHOTS"):
            self.page.screenshot(path=Path(directory) / (name + ".png"), full_page=True)

    def test_layouts_and_language(self):
        page = self.page
        self.assertEqual(page.inner_text("#status"), "校验通过")
        self.assertEqual(page.inner_text(".sum strong >> nth=0"), "$5,250.50")
        self.assertEqual(page.inner_text("mark"), "0000350000")
        self.snapshot("desktop")
        page.click("#fields [data-field=trace_number]")
        self.assertEqual(page.inner_text("mark"), "011000010000001")
        page.click("#lang")
        self.assertEqual(page.inner_text("#status"), "Valid")
        for case in ("returns", "international", "advice", "payroll"):
            page.click(f"[data-key={case}]")
            self.assertEqual(page.inner_text("#status"), "Valid")
            for row in page.locator("#lines button").all():
                row.click()
                self.assertGreater(page.locator("#fields button").count(), 0)
                self.assertEqual(page.inner_text("#range"), "94 bytes")

    def test_payroll_walkthrough(self):
        page = self.page
        page.click("#edit")
        page.fill("#editor", page.input_value("#editor").replace("0000350000", "0000350001", 1))
        page.click("#apply")
        self.assertEqual(page.locator("#issues button").count(), 2)
        for code, row in [("ACH027", "5"), ("ACH013", "6")]:
            page.click(f"#issues button:has-text('{code}')")
            self.assertEqual(page.locator("#lines [aria-pressed=true]").get_attribute("data-index"), row)
        page.click("#recalculate")
        self.assertEqual(page.inner_text("#status"), "校验通过")
        self.assertEqual(page.locator(".sum strong").first.inner_text(), "$5,250.51")

    def test_repair_and_error_navigation(self):
        page = self.page
        page.set_viewport_size({"width": 390, "height": 844})
        page.click("[data-key=broken]")
        self.assertEqual(page.locator("#issues button").count(), 5)
        page.click("#issues button:has-text('ACH026')")
        self.assertEqual(page.locator("#lines [aria-pressed=true]").get_attribute("data-index"), "3")
        self.assertEqual(page.inner_text("mark"), "0009999999")
        page.click("#recalculate")
        self.assertEqual(page.locator("#issues button").count(), 1)
        page.click("#issues button:has-text('ACH032')")
        self.assertEqual(page.inner_text("mark"), "02100002")
        self.assertEqual(page.inner_text("#status"), "需修正")
        self.assertLessEqual(page.evaluate("document.documentElement.scrollWidth"), 390)
        self.snapshot("mobile")
        page.click("#edit")
        self.assertTrue(page.is_disabled("#recalculate"))
        page.fill("#editor", page.input_value("#editor").replace("622021000029", "622021000021"))
        page.click("#apply")
        self.assertEqual(page.inner_text("#status"), "校验通过")
        page.click("#reset")
        self.assertEqual(page.locator("#issues button").count(), 5)

    def test_local_file_edits_and_downloads(self):
        page = self.page
        path = ROOT / "examples/return_r01.ach"
        page.set_input_files("#file", path)
        page.wait_for_selector("#notice")
        self.assertEqual(page.inner_text("#filename"), path.name)
        page.click("#json")
        data = json.loads(page.text_content("#export"))
        self.assertTrue(data["batches"])
        with page.expect_download() as event:
            page.click("#download")
        self.assertEqual(json.loads(event.value.path().read_text(encoding="utf8")), data)
        page.click("#raw")
        with page.expect_download() as event:
            page.click("#download")
        self.assertEqual(event.value.path().read_bytes(), path.read_bytes())
        page.click("#edit")
        page.fill("#editor", '<img src=x onerror="alert(1)">')
        page.click("#apply")
        self.assertTrue(page.is_disabled("#json"))
        self.assertTrue(page.is_disabled("#recalculate"))
        self.assertEqual(page.locator("#lines img").count(), 0)
        self.assertEqual(page.inner_text("#status"), "需修正")
        page.click("#reset")
        self.assertEqual(page.inner_text("#status"), "校验通过")
        page.set_input_files("#file", dict(name="large.ach", mimeType="text/plain", buffer=b"X" * 262145))
        self.assertIn("256 KiB", page.inner_text("#notice"))
        self.assertEqual(page.inner_text("#filename"), path.name)


if __name__ == "__main__":
    unittest.main()
