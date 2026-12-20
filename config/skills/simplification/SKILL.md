---
name: simplification
description: Review the diff for simplification opportunities
disable-model-invocation: true
user-invocable: true
---

# Simplification

Now do a pass through the diff and look for any simplification opportunities
(result in net less code).

We want to avoid overdefensive validations that are already asserted ahead of
time or result in acceptable errors downstream.

We want to avoid overly generalised functions or small one-time-use helpers.

We want to avoid tests that are redundant or not valuable enough. There may be
none. If so, just say so.
