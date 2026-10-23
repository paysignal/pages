---
title: Signals
description: "The seven neutral signals PaySignal turns a payment provider's webhooks into, and what each one carries to the handlers in your app."
sidebar:
    label: Overview
---

A webhook arrives in the provider's own shape. PaySignal turns it into one of seven signals, and your handlers only
ever see these:

| Signal | Means |
|---|---|
| `Purchased` | A payment from a checkout completed |
| `Renewed` | A subscription renewal payment completed |
| `RenewalChanged` | A subscription's renewal changed |
| `Ended` | A subscription was cancelled |
| `Refunded` | A payment was refunded |
| `ChargedBack` | A payment was charged back |
| `ChargebackReversed` | A chargeback was reversed |

Only `Purchased` carries the subject and plan your app sent with the checkout. The others identify the payment by its
provider references, and your app looks up its own records.

A handler that throws makes the webhook fail, so the provider sends it again and every handler for that event runs
again. Write handlers that set state from the signal and never add to it.

:::note
This page is a placeholder. The reference for each signal comes later.
:::
