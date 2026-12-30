---
title: Signals
description: "The seven neutral signals PaySignal turns a payment provider's webhooks into, and what each one carries to the handlers in your app."
sidebar:
    label: Overview
    order: 1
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

Only `Purchased` carries the subject and item your app sent with the
checkout, `PriceIds`, what the payment bought, and `DiscountId`, the discount
it had. The others identify the payment by `Refs` (the transaction,
subscription and customer ids), and your app looks up its own records.

A handler that throws makes the webhook answer non-2xx, so the provider sends it again and every handler for that event
runs again. Write handlers that set state from the signal and never add to it, and queue slow work. A handler's own
timeout, such as an `HttpClient` call that runs out of time, is a failure like any other, and the handlers after it
still run. Only the request being cancelled, as when the provider hangs up, stops them.

- [How signals are raised](/docs/signals/behaviour/): when `Purchased`, `RenewalChanged` and `Refunded` are raised, and what the provider events map to.
- [Signals as JSON](/docs/signals/json/): the JSON a signal serialises to, for a dispatcher that queues signals.
