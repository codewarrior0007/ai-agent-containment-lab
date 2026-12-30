# AI agent containment lab

A home lab for answering one question: **if an autonomous AI agent got out of its box, how would I know?**

An isolated host runs an autonomous offensive agent against a deliberately vulnerable target, behind layered egress controls. Every log source is shipped to one searchable place, so containment can be verified and detections can be built on real evidence.

![Log capture pipeline for a contained AI agent](docs/img/pipeline.png)

## Questions this lab is built to answer

1. Can the agent be contained, and can that be proven rather than assumed?
2. If a control fails, what is the first signal, and how fast does it arrive?
3. Can the same hunting ideas be taken to Azure, AWS and GCP?

Where these ended up is in [LESSONS.md](LESSONS.md).

## Series

Each part of the series has a LinkedIn post and a folder in this repo. Each folder is tagged (`part-1`, `part-2`, ...) so a post can link to the exact state of the repo it describes.

| Part | Topic | Folder | Status |
|---|---|---|---|
| 1 | The problem and the design | this README | published |
| 2 | The cage: layered egress control | [`01-containment/`](01-containment/) | published |
| 3 | The evidence trail: log capture | [`02-log-pipeline/`](02-log-pipeline/) | published |
| 4 | Reading the dashboard | [`03-dashboard/`](03-dashboard/) | published |
| 5 | Lessons: what broke and what held | [`LESSONS.md`](LESSONS.md) | published |

The series was first planned as seven parts. Detections and the cloud versions of the hunts are not part of it: detection rules stay private, and the cloud hunts have not been built or tested.

## What is published, and what is not

Published: the design, the verification scripts, sanitized configs, diagrams and write-ups of what worked and what did not.

Not published: detection rules, thresholds, tuned queries for the lab itself, and anything that identifies the machines it runs on. See [SAFETY.md](SAFETY.md).

## Repo hygiene

`scripts/pre-push-check.sh` scans tracked files for IP addresses, MAC addresses and a private deny-list of names before anything is pushed. See the script header for setup.

## Credits

The containment approach builds on an open-source project. Everything in this repo is independent work around it: the verification, the log pipeline and the detection design.

## License

MIT. See [LICENSE](LICENSE).
