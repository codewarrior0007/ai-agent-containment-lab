# Lessons: what broke and what held

This is the last part of the series. It started with one question: **if an autonomous AI agent got out of its box, how would I know?**

The short answer: configured is not the same as working, and only a test from the inside tells them apart.

## What broke

None of these were clever attacks. They were ordinary gaps between "configured" and "working".

| # | What happened | Why it matters | What to do about it |
|---|---|---|---|
| 1 | One control never enforced. It was installed and running, but its block on non-web ports did nothing on that machine's kernel | Testing web requests alone would have made the lab look contained | Test every kind of traffic a control claims to stop, on the machine it runs on |
| 2 | The firewall rules disappeared after a reboot, and nothing announced it | The lab can come back up looking normal with layers missing | Load rules at boot, and still run the check after every restart |
| 3 | Rules tied to the container went stale each time it was recreated | A rule that matches an old address protects nothing | Re-apply container rules as part of creating the container |
| 4 | My own check reported a leak that wasn't one | A bare connection test succeeded because the proxy accepts the connection before it applies policy | Make real requests and read the answer. See [`egress-check.sh`](01-containment/egress-check.sh) |
| 5 | Blocking all outbound traffic also blocked time sync | Clocks that drift can quietly break a timeline built from several sources | Give the lab an internal time source |

## What held

- **Layers that fail in different ways.** When one layer did not enforce, others that did not depend on it were still in place. The layers are described in [`01-containment/`](01-containment/).
- **Logging every block.** A block that leaves no record cannot be compared with anything. The log path is in [`02-log-pipeline/`](02-log-pipeline/), and the order to read it in is in [`03-dashboard/`](03-dashboard/).
- **One check that has to pass before any task starts.** If it fails, the run does not begin.

## Where the three questions ended up

1. **Can the agent be contained, and can that be proven?** For the destinations tested, on this setup, yes. The proof lasts only until something changes, so the check has to be repeated.
2. **If a control fails, what is the first signal, and how fast does it arrive?** Partly answered. The signal to look for is disagreement between sources. No timing is published here.
3. **Can the same hunting ideas be taken to Azure, AWS and GCP?** Still open. The cloud versions have not been built or tested, so they are not published.

## What I would do differently

Write the containment check before the containment rules. The check defines what "contained" means, and each rule then has something to pass.

## A checklist to reuse

Before a run:

- [ ] The containment check passes from inside the agent's environment, including its positive control
- [ ] Non-web traffic has been tested as well as web requests
- [ ] The rules were re-applied after the last reboot or container rebuild
- [ ] Clocks agree across every log source
- [ ] A test line reaches the dashboard, and every source has logged recently

After a run:

- [ ] Firewall and target logs were read before the agent's own log
- [ ] Every disagreement between sources is explained or written down
- [ ] The containment check still passes

## Limits

This was one small lab with one small model. It does not prove that a stronger agent would stay contained.
