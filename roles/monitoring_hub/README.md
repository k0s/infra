# monitoring_hub

The monitoring hub, on hosts in the `monitoring_hub` group (one host).

- **Prometheus** (Ubuntu's `prometheus`) on `127.0.0.1:9090`, scraping every 30 s,
  keeping 60 days in `/var/lib/prometheus/metrics2`. The TSDB is not backed up.
  Configured by a systemd drop-in written before install; the package's
  `/etc/default/prometheus` and `/etc/prometheus/prometheus.yml` are untouched.
  The hub's config lives in `/etc/prometheus/k0s/`.

## Targets

File service discovery: Ansible renders `/etc/prometheus/k0s/targets/*.yml` from
the inventory, and Prometheus re-reads them on change.

- `node`: the hub itself over loopback, plus every host whose
  `node_exporter_address` is beyond loopback (see `roles/node_exporter`).
  Hosts left on loopback are not scraped.
- `asp`: asp on the hub, over loopback, when the hub is in `asp_hosts`.

`monitoring_name` on a host's inventory line sets the `host` and `instance`
labels (default: the inventory name). To add a host: set its
`node_exporter_address`, run `--tags node_exporter` on it, then
`--tags monitoring_hub` on the hub.

`--tags prometheus` applies the Prometheus part alone.

## Check

```sh
systemctl status prometheus
promtool check config /etc/prometheus/k0s/prometheus.yml
curl -s localhost:9090/api/v1/targets | python3 -c 'import json,sys; [print(t["labels"]["job"], t["labels"]["host"], t["health"]) for t in json.load(sys.stdin)["data"]["activeTargets"]]'
```
