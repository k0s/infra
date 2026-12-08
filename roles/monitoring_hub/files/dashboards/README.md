# Dashboards

Every `*.json` here is copied to the hub and loaded into Grafana's `k0s` folder.
A dashboard removed from here is removed from the hub on the next run.

To change one: edit it in Grafana, export it (Share → Export → Save to file, not
"for sharing externally"), set `"id": null`, and commit it here. Keep the
dashboard's `uid`, refer to the datasource by uid `k0s-prometheus`, and put no
host names in the JSON: hosts come from the `host` label.
