# 02 - Log pipeline

The design goal: **one place, one timeline.** Every source that can tell the story of a contained agent ends up in the same searchable store.

![Four sources, one timeline](../docs/img/log-sources.png)

## Sources

| Source | What it tells you |
|---|---|
| The agent | What it decided and did |
| The model server | What it was asked, and when |
| The test target | What was attacked |
| The inline firewall | What tried to leave |

## Flow

1. **Forwarder** (lab host): rsyslog sends all local syslog to the collector over TCP, with a disk-backed queue so short outages do not lose events.
2. **Collector**: rsyslog writes one file per host and program under `/var/log/remote/<host>/<program>.log`. Plain files stay readable with ordinary tools even if everything downstream is down.
3. **Shipper**: Grafana Alloy tails those files, adds two labels (`host` and `logfile`) taken from the path, and pushes to Loki.
4. **Store and dashboard**: Loki indexes the labels, Grafana reads from Loki. Defaults are fine; they are not reproduced here.

Keeping the labels to two makes queries short and keeps the index small.

## Files

| File | Runs on | Purpose |
|---|---|---|
| `forwarder/10-forward.conf` | lab host | Forward all syslog to the collector |
| `forwarder/ctr-log@.service` | lab host | Stream a container's logs into syslog |
| `collector/10-remote.conf` | collector | Receive over TCP, one file per host and program |
| `shipper/config.alloy` | collector | Tail the files, label them, push to Loki |

Replace `COLLECTOR_ADDRESS` with your collector before use. Nothing in this folder contains real addresses.

## Check the syntax before you restart anything

```bash
sudo rsyslogd -N1          # validates the rsyslog config
alloy fmt shipper/config.alloy > /dev/null   # fails on syntax errors
```

## Prove the pipe end to end

On the lab host:

```bash
logger -t pipeline-test "hello $(date +%s)"
```

On the collector, a file named `pipeline-test.log` should appear under the lab host's folder in `/var/log/remote/`. In Grafana Explore, this should return the line:

```
{logfile="pipeline-test"}
```

If the line is on the collector but not in Grafana, the break is in the shipper or Loki. If it is not on the collector, the break is the forwarder or the network path between them.

## Gotchas

- **Block-everything egress also blocks time sync.** An inline firewall that drops all outbound traffic will drop NTP too. Clocks that drift apart break a cross-source timeline, so give the lab an internal time source.
- **File permissions.** The shipper must be able to read the collector's files. The collector config creates them as `0640`; add the shipper's account to the owning group.
- **Stale TCP connections.** `KeepAlive` is on in the forwarder so a connection that died during a firewall or network change is noticed, instead of silently queuing.
- **Container recreation.** The container log bridge is per container name. If a container is removed and recreated, restart its unit.

## Status

The config files in this folder are generic versions written from the setup in use, not copies of it. `rsyslogd -N1` and `alloy fmt` could not be run where this folder was assembled, so run both before deploying.
