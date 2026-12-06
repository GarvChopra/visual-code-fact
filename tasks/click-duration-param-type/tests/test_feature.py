import datetime
import pytest
import click
from click.testing import CliRunner


def test_duration_simple_and_compound():
    @click.command()
    @click.option("--timeout", type=click.DURATION)
    def cli(timeout):
        click.echo(f"{int(timeout.total_seconds()*1000)}")

    runner = CliRunner()
    assert runner.invoke(cli, ["--timeout", "500ms"]).output.strip() == "500"
    assert runner.invoke(cli, ["--timeout", "1h30m"]).output.strip() == "5400000"
    assert runner.invoke(cli, ["--timeout", "2d"]).output.strip() == "172800000"


def test_duration_as_seconds_and_bounds():
    @click.command()
    @click.option(
        "--wait",
        type=click.Duration(
            min=datetime.timedelta(seconds=5),
            max=datetime.timedelta(minutes=2),
            as_seconds=True,
        ),
    )
    def cli(wait):
        click.echo(f"{wait:.1f}")

    runner = CliRunner()
    ok = runner.invoke(cli, ["--wait", "45s"])
    assert ok.exit_code == 0
    assert ok.output.strip() == "45.0"

    too_small = runner.invoke(cli, ["--wait", "2s"])
    assert too_small.exit_code != 0

    too_large = runner.invoke(cli, ["--wait", "5m"])
    assert too_large.exit_code != 0


def test_duration_rejects_malformed_inputs():
    @click.command()
    @click.option("--d", type=click.DURATION)
    def cli(d):
        click.echo(str(d))

    runner = CliRunner()
    for bad in ["", "abc", "10weeks", "5m_extra"]:
        res = runner.invoke(cli, ["--d", bad])
        assert res.exit_code != 0