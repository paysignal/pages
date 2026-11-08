---
title: How signals are raised
description: "When PaySignal raises Purchased, RenewalChanged and Refunded: the signed checkout, what WillRenew means and when a refund counts as given back."
sidebar:
    label: How signals are raised
    order: 2
---

## `Purchased` is raised only for a checkout your server signed

A buyer can open a Paddle checkout in the browser with the checkout page's client token, for any price and with any
custom data. So `CreateCheckoutAsync` stamps a `signature` into the transaction's `custom_data`: an HMAC, keyed with
`CheckoutSigningKey`, over the price, the subject, the plan and every app data key and value. `subject`, `plan` and
`signature` are reserved app data keys.

A completed transaction raises `Purchased` only when its origin is a checkout's (`web` or `api`) and the signature
verifies for a price it bought. The subject, plan and app data are then the ones your app sent, and `PriceIds` says
what was paid for. `GetPurchaseAsync` takes the same check.

Anything else raises nothing, and the log says why: a checkout opened in the browser, one changed after it was signed,
one made before checkouts were signed, and the transactions Paddle makes for an existing subscription (a card change, a
proration, a one-off charge), which carry that subscription's `custom_data`. Their origin
(`subscription_payment_method_change`, `subscription_update` or `subscription_charge`) is what keeps them out.

## What each Paddle event raises

| Paddle event | Signal |
|---|---|
| `transaction.completed` | `Purchased` (origin `web` or `api`, signed), or `Renewed` (origin `subscription_recurring`). Other origins raise nothing |
| `subscription.updated` | `RenewalChanged` |
| `subscription.canceled` | `Ended` |
| `adjustment.created` | `ChargedBack`, `ChargebackReversed` or `Refunded` |
| `adjustment.updated` | `Refunded` |

The adjustment reader decides from the payload's `status`, not the event name.

## `RenewalChanged` says whether a subscription will renew

It says so as the subscription stands now. `WillRenew` is true only while the subscription is `active` or `trialing`
with no cancel or pause scheduled. It is false once renewal is switched off, while the subscription is paused or past
due, and once it is cancelled: Paddle sends a `subscription.updated` with status `canceled` at the same instant as the
`subscription.canceled` that raises `Ended`, in either order.

Paused and past due raise no signal of their own, and the subscription hasn't ended: access ends with `Ended`. Paddle
can deliver a subscription's updates out of order, and redeliver an old one, so keep the `OccurredAt` of the last
`RenewalChanged` applied for the subscription, and skip one that is older.

## `Refunded` means the whole payment has been given back

It is raised once the approved refunds on a transaction, in one refund or several, add up to what the buyer paid: the
transaction's grand total, tax included. A refund Paddle marks `full` raises it at once.

Paddle's dashboard takes an amount for a refund and marks it `partial` even when the amount is the whole transaction,
and the webhook carries neither the transaction's total nor its other refunds. So for an approved refund not marked
`full`, the webhook reads the transaction from Paddle with its adjustments, which needs `transaction.read` and
`adjustment.read` (see [Paddle setup](/pages/docs/dotnet/paddle/)). Without `adjustment.read`, Paddle answers 403
"not authorized to read adjustment".

A refund that leaves part of the payment raises nothing, and its log line says so, naming the refund and the
transaction, never an amount. A read Paddle refuses, doesn't answer in time, or answers with no grand total fails the
delivery: the webhook answers 500, Paddle sends the event again, and the delivery log shows the attempt under its event.
A transaction Paddle doesn't find, as for the demo ids of an event its simulator sends, raises nothing, with that
reason.
