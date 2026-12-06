import pytest
import click
from click.testing import CliRunner


def test_aliased_group_invokes_aliases_and_formats_help():
    grp = click.AliasedGroup(name="tool")

    @click.command("checkout")
    @click.argument("branch")
    def checkout_cmd(branch):
        click.echo(f"switched:{branch}")

    grp.add_command(checkout_cmd, aliases=["co", "sw"])
    runner = CliRunner()

    r1 = runner.invoke(grp, ["co", "main"])
    assert r1.exit_code == 0
    assert r1.output.strip() == "switched:main"

    help_res = runner.invoke(grp, ["--help"])
    assert "checkout (co, sw)" in help_res.output


def test_aliased_group_conflict_detection():
    grp = click.AliasedGroup()

    @click.command("build")
    def build_cmd():
        pass

    @click.command("bundle")
    def bundle_cmd():
        pass

    grp.add_command(build_cmd, aliases=["b"])
    with pytest.raises(ValueError):
        grp.add_command(bundle_cmd, aliases=["b"])


def test_aliased_group_prefix_matching_and_ambiguity():
    grp = click.AliasedGroup(allow_prefix=True)

    @click.command("status")
    def status_cmd():
        click.echo("ok-status")

    @click.command("start")
    def start_cmd():
        click.echo("ok-start")

    grp.add_command(status_cmd)
    grp.add_command(start_cmd)
    runner = CliRunner()

    ok = runner.invoke(grp, ["stat"])
    assert ok.exit_code == 0
    assert ok.output.strip() == "ok-status"

    ambig = runner.invoke(grp, ["st"])
    assert ambig.exit_code != 0
    assert "Too many matches" in ambig.output