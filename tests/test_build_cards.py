"""Offline tests for tools/build_cards.py. Run: python3 -m unittest discover tests"""
import json
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import build_cards as bc  # noqa: E402

FIX = ROOT / "tests" / "fixtures"


class FeedTest(unittest.TestCase):
    def setUp(self):
        self.eps = bc.parse_feed((FIX / "feed.xml").read_text("utf-8"))

    def test_episodes_sorted_newest_first(self):
        self.assertEqual([e["date"] for e in self.eps], ["2026-10-13", "2026-10-12"])

    def test_chapter_lines_are_not_headlines(self):
        self.assertEqual(self.eps[1]["headlines"], ["Microsoft unveils Maia 300 inference chip", "Nvidia contributes Vera Rubin rack designs"])

    def test_title_date_prefix_removed_and_duration(self):
        self.assertTrue(self.eps[0]["title"].startswith("Anthropic"))
        self.assertEqual(self.eps[0]["duration_s"], 265)
        self.assertEqual(self.eps[1]["duration_s"], 309)


class PageTest(unittest.TestCase):
    def setUp(self):
        self.stories = bc.parse_page((FIX / "2026-10-12.html").read_text("utf-8"))

    def test_stories_topics_and_summary_first_sentence(self):
        self.assertEqual(len(self.stories), 2)
        s = self.stories[0]
        self.assertEqual(s["topic"], "Chips")
        self.assertEqual(s["summary"], "Microsoft showed a new chip for running models.")

    def test_sources_only_outside_links_under_sources(self):
        self.assertEqual(self.stories[0]["sources"], ["https://blogs.microsoft.com/blog/maia-300/"])
        self.assertEqual(self.stories[1]["sources"], ["https://about.fb.com/news/muse/"])


class BuildTest(unittest.TestCase):
    def run_main(self, *args):
        with tempfile.TemporaryDirectory() as d:
            out = Path(d) / "cards.json"
            rc = bc.main(["--feed-file", str(FIX / "feed.xml"), "--page-dir", str(FIX), "--out", str(out), *args])
            return rc, (json.loads(out.read_text()) if out.exists() else None)

    def test_page_and_feed_fallback(self):
        rc, data = self.run_main("--days", "2", "--today", "2026-10-12")
        self.assertEqual(rc, 0)
        # 2026-10-13 has no page fixture: 2 headline-only cards. 2026-10-12 page: 2 cards.
        self.assertEqual(len(data["cards"]), 4)
        self.assertEqual(data["episode_of_the_day"]["date"], "2026-10-12")
        maia = next(c for c in data["cards"] if "Maia" in c["headline"])
        self.assertEqual(maia["kind"], "chip")
        fallback = [c for c in data["cards"] if c["date"] == "2026-10-13"]
        self.assertTrue(all(c["summary"] == "" and c["sources"] == [] for c in fallback))

    def test_newest_episode_when_none_today(self):
        rc, data = self.run_main("--days", "1", "--today", "2026-12-15")
        self.assertEqual(data["episode_of_the_day"]["date"], "2026-10-13")

    def test_zero_cards_is_a_failure(self):
        with tempfile.TemporaryDirectory() as d:
            empty = Path(d) / "feed.xml"
            empty.write_text("<rss><channel></channel></rss>")
            out = Path(d) / "cards.json"
            self.assertEqual(bc.main(["--feed-file", str(empty), "--out", str(out)]), 1)
            self.assertFalse(out.exists())

    def test_sample_data_respects_content_rule(self):
        data = json.loads((ROOT / "data" / "cards.json").read_text())
        self.assertGreater(len(data["cards"]), 0)
        for c in data["cards"]:
            self.assertLessEqual(len(c["summary"]), bc.SUMMARY_MAX, c["id"])
            self.assertNotIn("<img", json.dumps(c))
            self.assertIn(c["kind"], ("ai", "chip"))


if __name__ == "__main__":
    unittest.main()
