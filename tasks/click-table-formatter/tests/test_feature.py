import pytest
import click


def test_format_table_basic_and_alignment():
    out = click.format_table(
        ["Name", "Count", "Tag"],
        [["alpha", 3, "ok"], ["beta", 120, "hi"]],
        align=["left", "right", "center"],
    )
    lines = out.splitlines()
    assert len(lines) == 4
    assert lines[1] == "-----  -----  ---"
    assert "  120" in lines[3]
    assert "   3" in lines[2]


def test_help_formatter_write_table_respects_indentation():
    fmt = click.HelpFormatter(width=80)
    with fmt.section("Summary"):
        fmt.write_table(["Key", "Val"], [["env", "prod"]])
    rendered = fmt.getvalue()
    assert "Summary:" in rendered
    assert "  Key  Val" in rendered
    assert "  ---  ---" in rendered
    assert "  env  prod" in rendered


def test_format_table_invalid_alignment_raises():
    with pytest.raises(ValueError):
        click.format_table(["A", "B"], [["1", "2"]], align=["left"])
    with pytest.raises(ValueError):
        click.format_table(["A"], [["1"]], align=["diagonal"])