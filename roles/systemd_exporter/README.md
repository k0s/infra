# systemd_exporter

Prometheus's systemd exporter (Ubuntu's `prometheus-systemd-exporter`) on every
host, reporting only the units the roles in `highstate.yml` install.

- **System units:** `prometheus-systemd-exporter.service`, our own system unit
  (the package ships only the binary), as the system user `prometheus-systemd-exporter`, on
  port 9558.
- **User units:** on hosts with user services (`asp_hosts`,
  `navidrome_mcp_hosts`, `samplemark_hosts`), a user unit of the same name on
  port 9559. No root.

Listens like node_exporter: on `systemd_exporter_address`, which defaults to
`node_exporter_address` (loopback unless the inventory opens the host).

## The declared list

`systemd_exporter_units` in `defaults/main.yml` lists the units by inventory
group and scope. Each host's exporter includes only its own; the monitoring hub
(`roles/monitoring_hub`) renders the same list into `k0s_declared_unit` series
and compares it with what is running (`k0s_declared_unit_up`: 1 active, 0
otherwise). A role that adds a unit adds it here.

## Check

```sh
systemctl status prometheus-systemd-exporter
curl -s localhost:9558/metrics | grep '^systemd_unit_state.*state="active"'
systemctl --user status prometheus-systemd-exporter      # hosts with user services
curl -s localhost:9559/metrics | grep '^systemd_unit_state.*state="active"'
```
