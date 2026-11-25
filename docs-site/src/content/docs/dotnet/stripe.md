---
title: Stripe setup
description: "What to set up in Stripe for PaySignal: the key permissions each call needs, the webhook endpoint with its eight events and API version, and the portal."
sidebar:
    label: Stripe setup
    order: 5
---

## Key permissions

`SecretKey` is a secret key, or a restricted key (`rk_…`) with only what
PaySignal uses. A restricted key carries a permission per API resource:
**Read** for the calls that read it, **Write** for the ones that change it,
and Write includes Read. A call the key lacks the permission for is refused
with a 403, whose message names the permission to add. Keys are made in the
Dashboard under Developers, API keys, one for test mode and one for live.

| Call | Permission |
|---|---|
| `CreateCheckoutAsync` | Prices: Read, Checkout Sessions: Write |
| `GetPurchaseAsync` | Checkout Sessions: Read, Invoices: Read |
| `CreatePortalSessionAsync` | Customer portal: Write |
| `CancelSubscriptionAsync` | Subscriptions: Write |
| The webhook, for a purchase | Checkout Sessions: Read, Invoices: Read |
| The webhook, for a full refund | Refunds: Read, Checkout Sessions: Read, Invoices: Read |
| The webhook, for a chargeback or its reversal | Checkout Sessions: Read, Invoices: Read |
| The admin area's Setup page | Webhook Endpoints: Read |
| The admin area's Reconciliation page | Webhook Endpoints: Read, Events: Read |

The webhook reads from Stripe because an event leaves out what a signal
needs: a session's prices, a charge's refund, and which checkout or invoice
a refunded or disputed payment came from. See [how each Stripe event is
read](/pages/docs/signals/behaviour/#what-each-stripe-event-raises).

## Webhook endpoint

Stripe only calls the webhook for events an endpoint is subscribed to. An
unsubscribed event is never sent, not sent and refused, so nothing in this
library or its log can catch the gap. The admin area's [Setup and
Reconciliation pages](/pages/docs/dotnet/admin-pages/) do.

Create one endpoint per deployment (Developers, Webhooks), pointed at
`{prefix}/webhook/stripe`, where `{prefix}` is what your app passed to
`MapPaySignal` (`paysignal` if it took the default). Make it a snapshot
endpoint on API version `2026-11-18.endive`, the payloads PaySignal reads.
An endpoint's version is fixed when it is made, and one made without a
version sends the account's default, which changes when the account is
upgraded. Subscribe it to exactly:

| Event | Read as | Needed for |
|---|---|---|
| `checkout.session.completed` | `Purchased` | Every checkout paid at once, a trial and a 100% coupon included |
| `checkout.session.async_payment_succeeded` | `Purchased` | A checkout paid with a method that settles later, such as a US bank account |
| `invoice.paid` | `Renewed` | Every renewal of a subscription |
| `customer.subscription.updated` | `RenewalChanged` | A cancellation at the period's end, or a cancel date, set or withdrawn; a payment failing or collection paused. This is where switching renewal off shows up, potentially a year before `customer.subscription.deleted` |
| `customer.subscription.deleted` | `Ended` | The subscription ending at the end of its period, or at once if cancelled that way |
| `charge.refunded` | `Refunded`, once the refunds on the charge add up to all of it | Refunds |
| `charge.dispute.funds_withdrawn` | `ChargedBack` | A chargeback, when the money leaves |
| `charge.dispute.funds_reinstated` | `ChargebackReversed` | A dispute won, when the money comes back |

The endpoint's signing secret, `whsec_…`, is `WebhookSecret`. Stripe shows
it when the endpoint is made, and on its page in the Dashboard; through the
API, only when the endpoint is made. So the admin area can't check it: a
wrong one shows as `Mismatch` rejections in Deliveries.

One endpoint receives every event on the account, whichever app made the
payment. A session that another app or a Payment Link made raises nothing:
its metadata carries no signature this app made. Every other signal is
raised for every payment on the account, as Paddle's are, so a handler looks
up the ids it gets and leaves alone the ones it doesn't know.

## Customer portal

`CreatePortalSessionAsync` opens Stripe's customer portal, which needs its
configuration saved once per mode, in the Dashboard under Settings, Billing,
Customer portal. Turn on cancelling there, at the end of the billing period,
so a buyer's cancellation shows up as `RenewalChanged` and their
subscription ends with `Ended` when the period does.

## Testing

Stripe test mode can reach your own machine. The Stripe CLI forwards real,
signed test-mode events and prints the `whsec_…` they are signed with, for
`WebhookSecret`:

```sh
stripe listen --latest \
  --events checkout.session.completed,checkout.session.async_payment_succeeded,invoice.paid,customer.subscription.updated,customer.subscription.deleted,charge.refunded,charge.dispute.funds_withdrawn,charge.dispute.funds_reinstated \
  --forward-to http://localhost:5000/paysignal/webhook/stripe
```

It forwards events in the account's default API version, or with `--latest`
the newest; either must be `2026-11-18.endive`, the version PaySignal reads.
The admin area's Setup can't check it, since `stripe listen` makes no
endpoint. A test clock moves a subscription on to its renewal. A test card
makes a dispute, and the evidence text decides whether it is won or lost:
`winning_evidence` or `losing_evidence`.
