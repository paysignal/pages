---
title: Logging
description: "The ILogger lines PaySignal writes for every webhook delivery, with their levels and causes, so a run can be read from the log alone."
sidebar:
    label: Logging
    order: 8
---

PaySignal logs through `ILogger`, and every webhook delivery leaves at least one line, so a run can be read from the log
alone. It logs ids and codes: never the body, a signature, an email or an amount.

| Level | Line | When |
|---|---|---|
| Information | `paddle webhook accepted, no signal raised: transaction.completed evt_… : why` | The event verified but raises nothing: not an event PaySignal maps, missing what its signal needs, a transaction that is not a signed checkout of the app's (its origin, which it names, is not `web` or `api`; its `custom_data` carries no `signature`, or one that does not verify; or `CheckoutSigningKey` is not set), or an approved refund that gives back part of its transaction, or whose transaction Paddle doesn't find. With Stripe: a session not in `payment` or `subscription` mode, one completed `unpaid` (its `checkout.session.async_payment_succeeded` raises it), metadata with no `signature` or one that does not verify, a refund of part of a charge, a refunded or disputed payment that no session or invoice made, or an `invoice.paid` that is not a renewal. The line names the event and says which, with the refund's and the transaction's ids and never an amount. |
| Information | `paddle Purchased evt_… txn=… sub=…: MyHandler applied.` | A handler ran without throwing. One line per handler. |
| Information | `paddle Purchased evt_… txn=… sub=…: no handler is registered for it.` | A signal was raised and the app registered nothing for it. |
| Error | `paddle Purchased evt_… txn=… sub=…: MyHandler failed.`, with the exception | A handler threw, a timeout of its own included. The handlers after it still run. The webhook answers 500 and Paddle redelivers. |
| Error | `paddle webhook evt_… failed: HttpRequestException was thrown while the delivery was read or dispatched, so the provider will deliver it again.`, with the exception | Reading the event or an app's own dispatcher threw, or a read the event needed failed, as when Paddle refuses the read of a refunded transaction (`PaySignalException`, whose message names the permission on a 403). The delivery is logged as `handler-failed`, and the exception goes on to the host, which answers 500. With no event read yet, there is no `evt_…`. |
| Warning | `paddle webhook evt_… failed: The request was cancelled before the delivery finished, so the provider will deliver it again.`, with the exception | The request was cancelled while the event was read, as during a refund's read of its transaction, or while the handlers ran, as when the provider hangs up. No handler runs after it. The delivery is logged as `handler-failed`. |
| Warning | `Rejected paddle webhook (Mismatch): …` | Verification failed. The reason is `SecretNotConfigured`, `NoSignature`, `Malformed`, `Stale` or `Mismatch`. |
| Warning | `Webhook addressed to paypal, which is not a registered provider.` | The route named a provider that is not registered. |
| Warning | `Refused a paddle webhook larger than MaxWebhookBodyBytes (262144 bytes), not read in full or verified.` | The body was over the limit. The route answers 413, and the delivery log has no entry for it. |
| Error | `Could not write the paddle delivery of evt_… to the delivery log. The webhook's answer is unchanged.`, with the exception | The delivery log's store failed. Only with the admin area's log on. |
| Error | `Gave up writing the paddle delivery of evt_… to the delivery log after 2 seconds. The webhook's answer is unchanged.`, with the exception | The delivery log's store took longer than 2 seconds. Only with the admin area's log on. |
| Warning | `A handler linked more than 10 records to one delivery; license L-… is left out of the delivery log.` | A handler called `IWebhookDelivery.Link` past the cap. |
| Warning | `Skipped a delivery log item in myapp-paysignal-log that holds no entry this version can read (all#2026-11, 2026-11-06T…#…).` | The DynamoDB store read an item it cannot read an entry from, such as one a newer version wrote before a rollback. The admin page leaves it out and shows the rest. |

`evt_…` is the provider's event id, the one in Paddle's notification log or
among Stripe's events in its Dashboard, so a line here matches a delivery
there. With Stripe, `txn=` is the Checkout Session (`cs_…`) or the invoice
(`in_…`).

A provider that verifies an event but has nothing to raise returns `WebhookOutcome.Ignored(reason)`, and the reason is
what the first line prints. One whose read fails once it knows the event, such as a call to its own API, returns
`WebhookOutcome.Failed(exception)` named with `WithEvent`: the delivery is logged as failed under that event, and the
exception goes on to the host. An exception the provider throws instead is logged with no event.

The calls your app makes to the provider are not logged: a refusal throws `PaySignalException`, and your app decides
where that goes. See [Checkout and portal routes](/pages/docs/dotnet/routes/#errors).
