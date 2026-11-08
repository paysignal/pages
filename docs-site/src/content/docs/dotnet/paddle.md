---
title: Paddle setup
description: "What to set up in Paddle for PaySignal: the API key permissions each call needs, and the notification destination with the five events to subscribe to."
sidebar:
    label: Paddle setup
    order: 4
---

## API key permissions

A Paddle API key carries a permission per entity, and a key without the one a call needs is refused that call with a
403 `forbidden` even though the key is valid. The 403 names the permission the call needed. The keys are made in the
dashboard under Developer tools, Authentication, one for the sandbox and one for live.

| Call | Permission |
|---|---|
| `CreateCheckoutAsync` | `transaction.write` |
| `GetPurchaseAsync` | `transaction.read`, which `transaction.write` includes |
| The webhook, for an approved refund Paddle doesn't mark `full` | `transaction.read` and `adjustment.read` |
| `CreatePortalSessionAsync` | `customer_portal_session.write` |
| `CancelSubscriptionAsync` | `subscription.read` and `subscription.write` |
| The admin area's Setup page | `notification_setting.read` |
| The admin area's Reconciliation page | `notification_setting.read`, `notification.read` |
| The admin area's Send test event page | `notification_setting.read`, `notification_simulation.write`, `notification_simulation.read` |

## Notification destination

Paddle only calls the webhook for events a destination is explicitly subscribed to. An unsubscribed event is never
sent, not sent and refused, so nothing in this library or its log can catch the gap. The admin area's
[Setup and Reconciliation pages](/pages/docs/dotnet/admin-pages/) do.

Create one destination per environment (Developer tools, Notifications), pointed at `{prefix}/webhook/paddle`, where
`{prefix}` is what your app passed to `MapPaySignal` (`paysignal` if it took the default), and subscribe it to exactly:

| Event | Read as | Needed for |
|---|---|---|
| `transaction.completed` | `Purchased` or `Renewed` | Every checkout and every recurring charge |
| `subscription.updated` | `RenewalChanged` | A scheduled cancel or pause, its removal, and a pause or a failed payment. This is where switching renewal off shows up, potentially a year before `subscription.canceled` |
| `subscription.canceled` | `Ended` | The subscription terminating at the end of its term (or immediately, if cancelled that way) |
| `adjustment.created` | `ChargedBack`, `ChargebackReversed`, or `Refunded`, once the approved refunds on the transaction add up to what was paid | Chargebacks and their reversals, which arrive already approved; also a refund that a sandbox account completes instantly, with no separate approval step |
| `adjustment.updated` | `Refunded`, once the approved refunds on the transaction add up to what was paid | A refund becoming approved, when that is a separate step from its creation |

Subscribe to both `adjustment.created` and `adjustment.updated` even though a refund usually needs only one of them:
which one carries the approval depends on the account and, in test mode, is often immediate. PaySignal treats the two
identically and decides from the payload's own `status`, not from which event delivered it, so there is no cost to
having both checked.

The copy button next to the destination's secret key is `WebhookSecret`.
