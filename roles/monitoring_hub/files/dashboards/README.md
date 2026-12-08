# Dashboards

Every `*.json` here is copied to the hub and loaded into Grafana's `k0s` folder.
A dashboard removed from here is removed from the hub on the next run.

To change one of ours: edit it in Grafana, export it (Share → Export → Save to
file, not "for sharing externally"), set `"id": null`, and commit it here. Keep the
dashboard's `uid`, refer to the datasource by uid `k0s-prometheus`, and put no
host names in the JSON: hosts come from the `host` label.

## Vendored

| file | source | license |
|---|---|---|
| `node-exporter-full.json` | [rfmoz/grafana-dashboards](https://github.com/rfmoz/grafana-dashboards) `prometheus/node-exporter-full.json` at `974cb9ef80d97ca45e084de717bb42b9307b347f` (grafana.com dashboard 1860), unmodified | Apache-2.0, [`node-exporter-full.LICENSE`](node-exporter-full.LICENSE) |

Its datasource is a dashboard variable that defaults to the default Prometheus
datasource, and hosts are picked by `job`, then `nodename`, from
`node_uname_info`. To update: fetch the file at a newer upstream commit, read the
diff, and commit it with the new commit hash here. Don't edit it in place; a
change of ours would be lost on the next update.
