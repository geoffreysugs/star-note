"""tool/dashboard/server.py 的單元測試（白話翻譯、頁首總結、autopilot 說明、看門狗檢查）。

執行：python tool/dashboard/test_server.py
"""

from __future__ import annotations

import datetime as dt
import json
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import server  # noqa: E402


SAMPLE_MODULES = {
    "app": "App 主框架",
    "features/location": "地點頁",
    "features/settings": "設定與外觀",
    "ui/timeline": "時間軸與高度圖",
    "core/plan": "整晚行程排序",
    "docs/reviews": "審查紀錄",
    "docs": "專案文件",
    "tool/dashboard": "狀態網頁",
    "tool/catalog": "星表預處理工具",
    "scripts": "自動接力腳本",
}


class PathAndModuleTests(unittest.TestCase):
    def test_clean_path_strips_root_and_lane_worktree(self) -> None:
        root = Path(r"C:\Users\蘇靖飛\Desktop\STAR NOTE")
        self.assertEqual(
            server.clean_path(
                r"C:\Users\蘇靖飛\Desktop\STAR NOTE\lib\features\location\locations_page.dart",
                root=root,
            ),
            "lib/features/location/locations_page.dart",
        )
        self.assertEqual(
            server.clean_path(
                r"C:\Users\蘇靖飛\Desktop\STAR NOTE\.lanes\icon\lib\features\settings\window_chrome.dart",
                root=root,
            ),
            "lib/features/settings/window_chrome.dart",
        )
        # 當 server 本身在支線 worktree 內被載入時，也能剝除主目錄與其他支線前綴
        lane_root = Path(r"C:\Users\蘇靖飛\Desktop\STAR NOTE\.lanes\dashboard")
        self.assertEqual(
            server.clean_path(
                r"C:\Users\蘇靖飛\Desktop\STAR NOTE\lib\core\plan\night_schedule.dart",
                root=lane_root,
            ),
            "lib/core/plan/night_schedule.dart",
        )
        self.assertEqual(
            server.clean_path(
                r"D:\other_pc\star-note\.lanes\timeline\lib\ui\timeline\night_timeline.dart",
                root=lane_root,
            ),
            "lib/ui/timeline/night_timeline.dart",
        )

    def test_clean_path_handles_file_uri_and_line_anchors(self) -> None:
        root = Path(r"C:\Users\蘇靖飛\Desktop\STAR NOTE")
        uri = "file:///C:/Users/%E8%98%87%E9%9D%96%E9%A3%9B/Desktop/STAR%20NOTE/docs/TASKS.md#L49-L58"
        self.assertEqual(server.clean_path(uri, root=root), "docs/TASKS.md")

    def test_describe_file_uses_chinese_module_names(self) -> None:
        root = Path(r"C:\Users\蘇靖飛\Desktop\STAR NOTE")
        self.assertEqual(
            server.describe_file(
                r"C:\Users\蘇靖飛\Desktop\STAR NOTE\lib\features\location\locations_page.dart",
                modules=SAMPLE_MODULES,
                root=root,
            ),
            "地點頁 › locations_page.dart",
        )
        self.assertEqual(
            server.describe_file(
                r"C:\Users\蘇靖飛\Desktop\STAR NOTE\.lanes\icon\lib\app.dart",
                modules=SAMPLE_MODULES,
                root=root,
            ),
            "App 主框架 › app.dart",
        )
        self.assertEqual(
            server.describe_file(
                r"C:\Users\蘇靖飛\Desktop\STAR NOTE\test\features\location\locations_page_test.dart",
                modules=SAMPLE_MODULES,
                root=root,
            ),
            "地點頁（測試） › locations_page_test.dart",
        )
        self.assertEqual(
            server.describe_file(
                r"C:\Users\蘇靖飛\Desktop\STAR NOTE\docs\reviews\2026-12-13-f38731e.md",
                modules=SAMPLE_MODULES,
                root=root,
            ),
            "審查紀錄 › 2026-12-13-f38731e.md",
        )
        # 未登錄於 modules.json 的新模組退回乾淨的相對路徑
        self.assertEqual(
            server.describe_file(
                r"C:\Users\蘇靖飛\Desktop\STAR NOTE\lib\features\weather\forecast_page.dart",
                modules=SAMPLE_MODULES,
                root=root,
            ),
            "lib/features/weather/forecast_page.dart",
        )

    def test_load_modules_extracts_short_chinese_label_before_colon(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            p = Path(tmp) / "modules.json"
            p.write_text(
                json.dumps(
                    {
                        "_說明": "略過底線開頭的欄位",
                        "features/location": "地點頁：常用地點清單、新增／編輯、地名搜尋",
                        "core/astro": "天文計算引擎",
                    },
                    ensure_ascii=False,
                ),
                encoding="utf-8",
            )
            loaded = server.load_modules(p)
            self.assertNotIn("_說明", loaded)
            self.assertEqual(loaded["features/location"], "地點頁")
            self.assertEqual(loaded["core/astro"], "天文計算引擎")

    def test_repo_modules_json_is_valid_and_populated(self) -> None:
        loaded = server.load_modules(HERE / "modules.json")
        self.assertIn("features/location", loaded)
        self.assertIn("tool/dashboard", loaded)
        self.assertNotIn("_說明", loaded)


class LiveEventTranslationTests(unittest.TestCase):
    def setUp(self) -> None:
        self.root = Path(r"C:\Users\蘇靖飛\Desktop\STAR NOTE")

    def _tr(self, kind: str, text: str) -> str:
        return server.translate_live_event(kind, text, modules=SAMPLE_MODULES, root=self.root)

    def test_file_tools_translated_to_plain_chinese(self) -> None:
        self.assertEqual(
            self._tr(
                "tool",
                r"read_file Path=C:\Users\蘇靖飛\Desktop\STAR NOTE\lib\features\location\locations_page.dart",
            ),
            "正在看：地點頁 › locations_page.dart",
        )
        self.assertEqual(
            self._tr(
                "tool",
                r"edit_file Path=C:\Users\蘇靖飛\Desktop\STAR NOTE\.lanes\dashboard\tool\dashboard\server.py",
            ),
            "正在修改：狀態網頁 › server.py",
        )
        self.assertEqual(
            self._tr(
                "tool",
                r"write_file Path=C:\Users\蘇靖飛\Desktop\STAR NOTE\tool\dashboard\test_server.py",
            ),
            "正在寫入：狀態網頁 › test_server.py",
        )

    def test_common_commands_translated_to_plain_chinese(self) -> None:
        self.assertEqual(self._tr("tool", "run_command flutter test"), "正在跑測試（flutter test）")
        self.assertEqual(
            self._tr("tool", "run_command flutter test test/core/plan/night_schedule_test.dart"),
            "正在跑測試（flutter test：night_schedule_test.dart）",
        )
        self.assertEqual(self._tr("tool", "run_command flutter analyze"), "正在檢查程式（flutter analyze）")
        self.assertEqual(
            self._tr("tool", "run_command flutter build windows --debug"),
            "正在建置 Windows 版",
        )
        self.assertEqual(
            self._tr("tool", "run_command python tool/dashboard/test_server.py"),
            "正在跑測試（test_server.py）",
        )
        self.assertEqual(
            self._tr("tool", r"run_command tool\.venv\Scripts\python tool\catalog\build_catalog.py"),
            "正在執行工具：星表預處理工具 › build_catalog.py",
        )

    def test_git_commit_and_chained_commands(self) -> None:
        self.assertEqual(
            self._tr("tool", 'run_command git commit -m "Add plain-language dashboard status" -m "Details"'),
            "提交了 commit：Add plain-language dashboard status",
        )
        # 被 live.log 160 字截斷而沒有右引號時仍能取出訊息
        self.assertEqual(
            self._tr("tool", 'run_command git commit -m "Resolve unknown saved time zones…'),
            "提交了 commit：Resolve unknown saved time zones…",
        )
        self.assertEqual(
            self._tr("tool", 'run_command git add tool/dashboard; git commit -m "Finish TD.1"'),
            "準備提交修改的檔案（git add） → 提交了 commit：Finish TD.1",
        )

    def test_permission_denied_and_tool_errors(self) -> None:
        err = (
            'run_command git stash show -p stash@{0} — permission check failed for unsandboxed '
            '"git stash show -p stash@{0}": user denied permission to run command:'
        )
        self.assertEqual(self._tr("error", err), "被權限擋下：git stash show -p stash@{0}")

        write_err = (
            r"write_file Path=C:\Users\蘇靖飛\Desktop\STAR NOTE\scripts\autopilot.ps1 — "
            "permission check failed: denied by settings"
        )
        self.assertEqual(self._tr("error", write_err), "被權限擋下：自動接力腳本 › autopilot.ps1")

        mismatch_err = (
            r"edit_file Path=C:\Users\蘇靖飛\Desktop\STAR NOTE\docs\CONTEXT.md — "
            "target content not found in the file"
        )
        self.assertEqual(
            self._tr("error", mismatch_err),
            "修改時找不到對應段落（會重讀再改）：專案文件 › CONTEXT.md",
        )

    def test_say_and_unknown_events_are_preserved_verbatim(self) -> None:
        say_msg = r"已完成 read_file Path=C:\foo 與測試，準備更新 DEVLOG。"
        self.assertEqual(self._tr("say", say_msg), say_msg)

        unknown_tool = "brand_new_tool Param=123"
        self.assertEqual(self._tr("tool", unknown_tool), unknown_tool)

        unknown_kind = "raw_trace something_internal"
        self.assertEqual(self._tr("custom", unknown_kind), unknown_kind)

    def test_parse_live_lines_keeps_raw_and_translated_text(self) -> None:
        lines = [
            "18:46:08\tstart\tagy 開始（Gemini 4 Carbon (Medium)）",
            r"18:46:15	tool	read_file Path=C:\Users\蘇靖飛\Desktop\STAR NOTE\docs\TASKS.md",
            "18:46:20\tsay\t正在檢查下一個任務。",
        ]
        parsed = server.parse_live_lines(lines, modules=SAMPLE_MODULES, root=self.root)
        self.assertEqual(len(parsed), 3)
        self.assertEqual(parsed[0]["text"], "開始這一輪開發（模型：Gemini 4 Carbon (Medium)）")
        self.assertEqual(parsed[1]["text"], "正在看：專案文件 › TASKS.md")
        self.assertIn("read_file", parsed[1]["raw"])
        self.assertEqual(parsed[2]["text"], "正在檢查下一個任務。")


class SummaryAndAutopilotExplanationTests(unittest.TestCase):
    def test_summarize_main_line_doing_task_with_elapsed_and_recent_test(self) -> None:
        tasks_md = """## P1 核心清單
- [~] T1.3d 地圖點選（flutter_map + OSM 圖磚）
- [ ] T1.5 設備檔與設定精靈
"""
        log_lines = ["[2026-12-13 18:34:00] agy（dev，Gemini 4 Carbon (Medium)）開始…"]
        live = server.parse_live_lines(
            [
                "18:34:01\tstart\tagy 開始（Gemini 4 Carbon (Medium)）",
                "18:44:10\ttool\trun_command flutter test",
                r"18:45:50	tool	edit_file Path=C:\Users\蘇靖飛\Desktop\STAR NOTE\docs\DEVLOG.md",
            ],
            modules=SAMPLE_MODULES,
            root=Path(r"C:\Users\蘇靖飛\Desktop\STAR NOTE"),
        )
        res = server.summarize_line(
            name="main",
            running=True,
            phase="agy 開發中",
            tasks_md=tasks_md,
            log_lines=log_lines,
            live_events=live,
            now_dt=dt.datetime(2026, 12, 13, 18, 46, 10),
            since_dt=dt.datetime(2026, 12, 13, 18, 34, 0),
        )
        self.assertEqual(res["state"], "on")
        self.assertEqual(res["text"], "主線：agy 正在做 T1.3d 地圖點選（已 12 分鐘，剛跑完測試）")

    def test_summarize_main_line_fixing_open_review(self) -> None:
        tasks_md = "## P1\n- [ ] T1.3d 地圖點選\n"
        live = server.parse_live_lines(
            [
                r"18:46:23	tool	read_file Path=C:\Users\蘇靖飛\Desktop\STAR NOTE\docs\reviews\2026-12-13-f38731e.md",
                r"18:48:00	tool	edit_file Path=C:\Users\蘇靖飛\Desktop\STAR NOTE\lib\core\plan\night_schedule.dart",
            ],
            modules=SAMPLE_MODULES,
            root=Path(r"C:\Users\蘇靖飛\Desktop\STAR NOTE"),
        )
        res = server.summarize_line(
            name="main",
            running=True,
            phase="agy 開發中",
            tasks_md=tasks_md,
            log_lines=[],
            live_events=live,
            now_dt=dt.datetime(2026, 12, 13, 18, 51, 0),
            since_dt=dt.datetime(2026, 12, 13, 18, 46, 0),
        )
        self.assertEqual(
            res["text"],
            "主線：agy 正在修審查意見 2026-12-13-f38731e（已 5 分鐘，正在改 night_schedule.dart）",
        )

    def test_summarize_waiting_side_lane_and_canary_lane(self) -> None:
        tasks_md = """## 開發工具
- [~] TD.1〔支線:dashboard〕狀態網頁改白話（tool/dashboard/）
- [x] T1.10 整晚行程排序演算法 〔支線:data〕
"""
        wait_res = server.summarize_line(
            name="dashboard",
            running=True,
            phase="等待到 12-13 18:45（已達用量上限（開發））",
            tasks_md=tasks_md,
            log_lines=[],
            live_events=[],
            now_dt=dt.datetime(2026, 12, 13, 17, 10, 0),
        )
        self.assertEqual(wait_res["state"], "wait")
        self.assertEqual(wait_res["text"], "支線 dashboard：額度暫時用完，等 18:45 重置後自動繼續")

        done_res = server.summarize_line(
            name="data",
            running=False,
            phase="沒有在執行",
            tasks_md=tasks_md,
            log_lines=[],
            live_events=[],
        )
        self.assertEqual(done_res["text"], "支線 data：任務皆已完成，目前已停止")

        canary_res = server.summarize_line(
            name="canary",
            running=True,
            phase="等待到 12-13 17:56（canary 心跳間隔）",
            tasks_md=tasks_md,
            log_lines=["[2026-12-13 17:46:54] 心跳 #3（canary：不做事，只確認無人時仍在執行）"],
            live_events=[],
        )
        self.assertTrue(canary_res["is_canary"])
        self.assertEqual(canary_res["tag"], "測試用，不做事")
        self.assertIn("測試用，不做事", canary_res["text"])
        self.assertIn("第 3 次", canary_res["text"])

    def test_explain_autopilot_line_covers_common_statuses(self) -> None:
        quota = server.explain_autopilot_line("[2026-12-13 16:35:37] 等待到 12-13 18:45（已達用量上限（開發））")
        self.assertIn("額度暫時用完", quota["note"])
        self.assertIn("18:45", quota["note"])
        self.assertIn("不需要處理", quota["note"])
        self.assertFalse(quota["action_needed"])

        denied = server.explain_autopilot_line("[2026-12-13 15:53:12] agy 被拒絕：git stash show -p stash@{0}")
        self.assertIn("白名單", denied["note"])

        failed = server.explain_autopilot_line("[2026-12-13 15:53:12] 開發 執行失敗（第 2 次連續），詳見 dev.json")
        self.assertIn("連續失敗 2 次", failed["note"])
        self.assertIn("Claude", failed["note"])

        wd = server.explain_autopilot_line("[2026-12-13 17:03:23] 看門狗發現自動接力意外結束，重新啟動。")
        self.assertIn("看門狗已自動幫你重新啟動", wd["note"])
        self.assertFalse(wd["action_needed"])

        conflict = server.explain_autopilot_line(
            "[2026-12-13 18:00:00] 從 GitHub 合併時有衝突或工作區有未提交改動，已取消（需要人工處理）：error"
        )
        self.assertTrue(conflict["action_needed"])
        self.assertEqual(conflict["level"], "bad")

    def test_detect_phase_handles_nested_parentheses_in_wait_reason(self) -> None:
        phase, since, since_dt, model = server._detect_phase(
            [
                "[2026-12-13 16:30:00] agy（dev，Gemini 4 Neon (Medium)）開始…",
                "[2026-12-13 16:35:37] 等待到 12-13 18:45（已達用量上限（開發））",
            ]
        )
        self.assertEqual(phase, "等待到 12-13 18:45（已達用量上限（開發））")
        self.assertEqual(since, "16:35")
        self.assertIsNotNone(since_dt)
        self.assertEqual(model, "Gemini 4 Neon (Medium)")


class WatchdogStateTests(unittest.TestCase):
    SAMPLE_JSONL = "\n".join(
        [
            json.dumps(
                {
                    "time": "2026-12-12T10:00:00",
                    "lines": [{"name": "main", "running": False, "action": "restart", "note": "超過 24 小時的舊紀錄"}],
                    "web": True,
                    "web_action": "",
                    "next_check": "2026-12-12T15:00:00",
                },
                ensure_ascii=False,
            ),
            json.dumps(
                {
                    "time": "2026-12-13T17:03:41",
                    "lines": [
                        {
                            "name": "main",
                            "running": False,
                            "pid": None,
                            "idle_min": 21,
                            "action": "restart",
                            "note": "意外結束（紀錄最後一行：[2026-12-13 16:42:29] 等待到 12-13 18:45（已達用量上限（開發）））",
                        },
                        {
                            "name": "canary",
                            "running": False,
                            "pid": None,
                            "idle_min": 3,
                            "action": "restart",
                            "note": "意外結束（紀錄最後一行：[2026-12-13 17:00:07] 等待到 12-13 17:10（canary 心跳間隔））",
                        },
                    ],
                    "web": False,
                    "web_action": "restart",
                    "next_check": "2026-12-13T18:14:21",
                },
                ensure_ascii=False,
            ),
            json.dumps(
                {
                    "time": "2026-12-13T18:45:13",
                    "lines": [
                        {"name": "main", "running": True, "pid": 13144, "idle_min": 1, "action": "", "note": ""},
                        {"name": "canary", "running": True, "pid": 18768, "idle_min": 8, "action": "", "note": ""},
                        {"name": "dashboard", "running": True, "pid": 1540, "idle_min": 1, "action": "", "note": ""},
                    ],
                    "web": True,
                    "web_action": "",
                    "next_check": "2026-12-13T20:00:00",
                    "next_kind": "mid",
                },
                ensure_ascii=False,
            ),
        ]
    )

    def test_empty_watchdog_jsonl(self) -> None:
        wd = server.watchdog_state("", now=dt.datetime(2026, 12, 13, 19, 0, 0))
        self.assertFalse(wd["present"])
        self.assertFalse(wd["overdue"])

    def test_healthy_watchdog_counts_24h_restarts_and_tags_canary(self) -> None:
        wd = server.watchdog_state(
            self.SAMPLE_JSONL,
            now=dt.datetime(2026, 12, 13, 20, 15, 0),  # 剛好 +15 分鐘內不逾時
        )
        self.assertTrue(wd["present"])
        self.assertFalse(wd["overdue"])
        self.assertEqual(wd["status_label"], "正常運作")
        self.assertEqual(wd["last_check"], "12-13 18:45")
        self.assertEqual(wd["next_check"], "12-13 20:00")
        self.assertEqual(wd["next_kind_label"], "兩次重置中間點")

        # 24 小時內共 3 次重啟（main + canary + web），超過 24 小時的那筆不計入
        self.assertEqual(wd["restart_count_24h"], 3)
        reasons = " / ".join(r["reason"] for r in wd["restarts_24h"])
        self.assertIn("等待額度重置（18:45）", reasons)
        self.assertIn("測試線待機", reasons)
        self.assertIn("狀態網頁沒有回應", reasons)

        canary_line = next(x for x in wd["lines"] if x["name"] == "canary")
        self.assertTrue(canary_line["is_canary"])
        self.assertEqual(canary_line["tag"], "測試用，不做事")
        self.assertTrue(canary_line["running"])

    def test_overdue_after_15_minutes_past_next_check(self) -> None:
        wd = server.watchdog_state(
            self.SAMPLE_JSONL,
            now=dt.datetime(2026, 12, 13, 20, 16, 5),  # 超過 next_check 16 分鐘
        )
        self.assertTrue(wd["overdue"])
        self.assertEqual(wd["overdue_minutes"], 16)
        self.assertEqual(wd["status_label"], "看門狗沒有在跑")
        self.assertIn("看門狗沒有在跑", wd["alert"])

    def test_truncated_watchdog_wait_note_still_translates(self) -> None:
        note = "意外結束（紀錄最後一行：[2026-12-13 16:42:29] 等待到 12-13 18:45（已達用量上限（開發）"
        # 最後的 ）被 80 字截斷，只有外層補上的 ）
        plain = server._plain_watchdog_note(note + "）")
        self.assertIn("等待額度重置（18:45）", plain)


class HtmlStyleSanityTests(unittest.TestCase):
    def test_html_keeps_light_editorial_style_and_no_architecture_or_emoji(self) -> None:
        html = (HERE / "index.html").read_text(encoding="utf-8")
        self.assertIn("--bg: #f5f3ee", html)
        self.assertIn("--accent: #2e4a68", html)
        self.assertIn("自主運行檢查", html)
        self.assertIn("看門狗沒有在跑", html)
        self.assertNotIn("程式架構", html)
        self.assertNotIn("https://", html)  # 不連外部 CDN
        # 禁止常見 AI 味 emoji
        for banned in ("✨", "🚀", "🔥", "🎉", "✅", "❌", "⚠️", "🤖"):
            self.assertNotIn(banned, html)


if __name__ == "__main__":
    unittest.main()
