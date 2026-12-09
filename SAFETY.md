# Safety and scope

## Scope

- The lab runs on an isolated host with no route to production systems.
- The only target is a deliberately vulnerable application, run locally for this purpose.
- Nothing in this repo is aimed at, or tested against, a live system that belongs to someone else.

## What this repo is not

- It is not an offensive toolkit. It contains no exploits, payloads or attack automation.
- It is not a copy-paste firewall ruleset. Containment rules depend on the environment, and a ruleset that is not verified in place gives false confidence. The repo publishes the design and the verification instead.
- It is not a complete detection library. Rules and thresholds stay private, because published thresholds tell an attacker exactly how much noise is safe.

## Responsible use

Run autonomous agents only on systems you own or have written permission to test, and only behind controls you have verified from the inside. If a containment check fails, stop the run and fix the check or the control before starting again.

## Reporting a problem

If you find sensitive information in this repo (a host name, an address, a credential), please open a GitHub issue that describes where it is without repeating it.
