import click
from click.testing import CliRunner


def test_mutually_exclusive_cli_options_fail_together():
    @click.command()
    @click.option("--json", "as_json", is_flag=True, mutually_exclusive=["as_yaml"])
    @click.option("--yaml", "as_yaml", is_flag=True, mutually_exclusive=["as_json"])
    def cli(as_json, as_yaml):
        click.echo(f"json={as_json},yaml={as_yaml}")

    runner = CliRunner()
    r_ok = runner.invoke(cli, ["--json"])
    assert r_ok.exit_code == 0
    assert r_ok.output.strip() == "json=True,yaml=False"

    r_conflict = runner.invoke(cli, ["--json", "--yaml"])
    assert r_conflict.exit_code != 0
    assert "cannot be used together" in r_conflict.output


def test_mutually_exclusive_ignores_defaults():
    @click.command()
    @click.option("--port", type=int, default=8080, mutually_exclusive=["unix_socket"])
    @click.option("--unix-socket", default=None, mutually_exclusive=["port"])
    def cli(port, unix_socket):
        click.echo(f"{port}|{unix_socket}")

    runner = CliRunner()
    res = runner.invoke(cli, ["--unix-socket", "/tmp/app.sock"])
    assert res.exit_code == 0
    assert res.output.strip() == "8080|/tmp/app.sock"


def test_mutually_exclusive_detects_envvar_conflict():
    @click.command()
    @click.option("--token", envvar="APP_TOKEN", mutually_exclusive=["key_file"])
    @click.option("--key-file", mutually_exclusive=["token"])
    def cli(token, key_file):
        click.echo("ok")

    runner = CliRunner()
    res = runner.invoke(cli, ["--key-file", "id.pem"], env={"APP_TOKEN": "secret"})
    assert res.exit_code != 0