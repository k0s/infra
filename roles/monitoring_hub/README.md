# monitoring_hub

The monitoring hub, on hosts in the `monitoring_hub` group (one host).

- **Prometheus** (Ubuntu's `prometheus`) on `127.0.0.1:9090`, scraping every 30 s,
  keeping 60 days in `/var/lib/prometheus/metrics2`. The TSDB is not backed up.
  Configured by a systemd drop-in written before install; the package's
  `/etc/default/prometheus` and `/etc/prometheus/prometheus.yml` are untouched.
  The hub's config lives in `/etc/prometheus/k0s/`.
- **Grafana** (Grafana's apt repo, key pinned by checksum) on `127.0.0.1:3000`.
  Anonymous visitors may view; the admin password is generated once into
  `/etc/grafana/admin-password`. Settings by environment in a systemd drop-in;
  `/etc/grafana/grafana.ini` is untouched. Usage reporting and update checks off.

## Grafana provisioning

From files, never the UI or the API:

- Datasource `Prometheus`, uid `k0s-prometheus`, the hub's Prometheus; not
  editable in the UI.
- Dashboards: every `files/dashboards/*.json` is copied to
  `/var/lib/grafana/dashboards/k0s/` and loaded into the `k0s` folder, read-only
  in the UI. A dashboard removed from the role is removed from the hub. How to
  change one: [`files/dashboards/README.md`](files/dashboards/README.md).

When Grafana extends or rotates its apt key (it expires 2027-08-22), the key
task fails on the checksum: check the new key's fingerprint against Grafana's
announcement, then update `monitoring_hub_grafana_apt_key_sha256`.

## Targets

File service discovery: Ansible renders `/etc/prometheus/k0s/targets/*.yml` from
the inventory, and Prometheus re-reads them on change.

- `node`: the hub itself over loopback, plus every host whose
  `node_exporter_address` is beyond loopback (see `roles/node_exporter`).
  Hosts left on loopback are not scraped.
- `asp`: asp on the hub, over loopback, when the hub is in `asp_hosts`.
- `k0sngin`: k0sNgin's metrics listener on the hub, over loopback, when the hub
  is in `web_hosts` (`roles/k0sngin_service`).
- `systemd`: the same hosts' systemd exporters (`roles/systemd_exporter`),
  label `scope` `system` or `user`; user exporters where a host has user services.

`monitoring_name` on a host's inventory line sets the `host` and `instance`
labels (default: the inventory name). To add a host: set its
`node_exporter_address`, run `--tags node_exporter,systemd_exporter` on it, then
`--tags monitoring_hub` on the hub.

## Declared units

`rules/declared.yml` is rendered from the inventory and
`systemd_exporter_units`: a `k0s_declared_unit{host,name,scope}` series per unit
each scraped host should run. `files/rules/k0s_units.yml` records
`k0s_declared_unit_up`: 1 if active, 0 otherwise or not reported. Its test runs in
CI: `promtool test rules roles/monitoring_hub/files/tests/*.yml`. The System story
dashboard shows it.

`--tags prometheus` or `--tags grafana` applies one part alone.

## Check

```sh
systemctl status prometheus
promtool check config /etc/prometheus/k0s/prometheus.yml
curl -s localhost:9090/api/v1/targets | python3 -c 'import json,sys; [print(t["labels"]["job"], t["labels"]["host"], t["health"]) for t in json.load(sys.stdin)["data"]["activeTargets"]]'
systemctl status grafana-server
curl -s localhost:3000/api/health                     # "database": "ok"
curl -s localhost:3000/api/datasources/uid/k0s-prometheus/health   # needs admin
```
