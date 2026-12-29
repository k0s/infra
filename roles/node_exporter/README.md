# node_exporter

Prometheus's host metrics exporter, on every host.

- Ubuntu's `prometheus-node-exporter` package, without its recommended collectors.
- Listens on `127.0.0.1:9100` by default. Set `node_exporter_address=0.0.0.0` per
  host in the untracked inventory for a host the monitoring hub scrapes over the LAN.
- Configured by a systemd drop-in (`prometheus-node-exporter.service.d/k0s.conf`),
  written before the package is installed, so it never listens more widely than set.
  The package's `/etc/default` file is not edited.
- Also serves the `*.prom` files in `node_exporter_textfile_dirs`: the package's own
  directory, and on `backup_hosts` the results of `roles/restic`'s jobs.
- No authentication: host details are readable by anyone who can reach the port.

## Check

    systemctl status prometheus-node-exporter
    curl -s http://localhost:9100/metrics | grep -c '^node_'
