import json
import pathlib

from click_task_factory import VERIFIED_BASE_COMMIT
from click_task_factory.catalog import BLUEPRINTS
from click_task_factory.validator import validate_all


def test_five_distinct_harbor_tasks_present_and_valid():
    tasks_root = pathlib.Path(__file__).resolve().parents[1] / "tasks"
    summaries = validate_all(tasks_root, run_docker=False)
    assert len(summaries) == 5
    seen_ids = {item["task_id"] for item in summaries}
    assert seen_ids == {bp.task_id for bp in BLUEPRINTS}
    for item in summaries:
        assert item["base_commit"] == VERIFIED_BASE_COMMIT
        assert len(item["base_commit"]) == 40
        assert item["fail_to_pass_count"] >= 2
        assert item["pass_to_pass_count"] >= 3