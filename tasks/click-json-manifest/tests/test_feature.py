import json
import click


def test_export_manifest_nested_group_and_json_serializable():
    @click.group(name="deploy", help="Deployment toolkit.")
    @click.option("--verbose", "-v", is_flag=True, help="Enable verbose output.")
    def cli(verbose):
        pass

    @cli.command("run")
    @click.argument("service")
    @click.option("--replicas", type=int, default=2, required=False, help="Pod count.")
    @click.option("--secret", hidden=True, default="x")
    def run_cmd(service, replicas, secret):
        pass

    manifest = click.export_manifest(cli)
    encoded = json.dumps(manifest)
    decoded = json.loads(encoded)

    assert decoded["name"] == "deploy"
    assert decoded["is_group"] is True
    assert "run" in decoded["commands"]
    run_spec = decoded["commands"]["run"]
    param_names = [p["name"] for p in run_spec["params"]]
    assert param_names == ["service", "replicas"]


def test_export_manifest_include_hidden_and_callable_defaults():
    @click.command(name="job", deprecated=True)
    @click.option("--dyn", default=lambda: "computed")
    @click.option("--internal", hidden=True, is_flag=True)
    def job_cmd(dyn, internal):
        pass

    m_default = click.export_manifest(job_cmd, include_hidden=False)
    assert len(m_default["params"]) == 1
    assert m_default["params"][0]["default"] is None
    assert m_default["deprecated"] is True

    m_all = click.export_manifest(job_cmd, include_hidden=True)
    assert [p["name"] for p in m_all["params"]] == ["dyn", "internal"]