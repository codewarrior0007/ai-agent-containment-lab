# 03 - Reading the dashboard

The design goal: **never take silence, or the agent, at its word.**

An empty dashboard can mean two things: the agent is contained, or the logging is broken. They look exactly the same. This folder is the order I read the logs in so that I can tell them apart.

![Reading order for a contained AI agent](../docs/img/reading-order.png)

## The reading order

| Step | Question | Source | Why it comes here |
|---|---|---|---|
| 1 | Is the pipe alive? | A test line sent on purpose | Until it shows up, silence means nothing |
| 2 | What tried to leave? | Host and inline firewall logs | The firewall has no stake in the story |
| 3 | What was touched? | The test target's log | Shows the requests that actually arrived |
| 4 | What does the agent say it did? | The agent's log, next to the model server's | It is a claim to check against the others |

The agent comes last on purpose. Reading its version first makes it easy to spend the rest of the time confirming it.

## Starter queries

These are plain LogQL for Grafana Explore and use only the two labels set in [`02-log-pipeline/`](../02-log-pipeline/): `host` and `logfile`. Replace anything in CAPITALS. They are for finding your way around, not for detection.

**Step 1: is the pipe alive?** Send a test line from the lab host with `logger -t pipeline-test "hello $(date +%s)"`, then look for it:

```logql
{logfile="pipeline-test"}
```

One test line proves one path. It does not prove that the container logs or the inline firewall are arriving, so also check that every source has spoken recently:

```logql
sum by (host, logfile) (count_over_time({host=~".+"}[15m]))
```

A source that is missing from this list is a question to answer before reading anything else.

**Step 2: what tried to leave?** Host firewall entries normally arrive as kernel messages. `BLOCK_PREFIX` is the text your own rule writes at the start of each log line:

```logql
{host="LAB_HOST", logfile="kernel"} |= "BLOCK_PREFIX"
```

Then compare with the firewall outside the host:

```logql
{host="INLINE_FIREWALL"}
```

**Step 3: what was touched?**

```logql
{logfile="ctr-TARGET_CONTAINER"}
```

**Step 4: what does the agent say it did?**

```logql
{logfile="ctr-AGENT_CONTAINER"}
```

Read it over the same time range as steps 2 and 3, with the model server's log open beside it.

## Where the sources disagree

Agreement is useful. Disagreement is where the investigation starts.

| What you see | What it could mean | Check first |
|---|---|---|
| The firewall logged an attempt the agent never mentioned | Something ran that the agent did not report, or its log is incomplete | What else shares that network path |
| The agent claims a step the target never saw | The step failed, was blocked, or never happened | Firewall logs for the same minute |
| The inline firewall saw traffic the host firewall did not | A host layer was bypassed or is not enforcing | The host rules, before the next run |
| The model server was busy while the agent's log was quiet | Activity that was not logged, or another client | Who else can reach the model server |
| Every source is quiet | Contained and idle, or the pipe is broken | Step 1 again |

If two sources disagree about the *order* of events, check the clocks before drawing any conclusion.

## Limits

- This is a reading method, not a set of results. It does not report findings from a specific run.
- Detection rules, thresholds and tuned queries are not published. [SAFETY.md](../SAFETY.md) explains why.
- The host firewall query assumes your rules log through the kernel log. If yours log somewhere else, the `logfile` value will be different.
