---
title: Signals as JSON
description: "The JSON each PaySignal signal serialises to, whatever naming policy your app sets, for a dispatcher that queues signals for a worker."
sidebar:
    label: Signals as JSON
    order: 3
---

Serialised as a `PaymentSignal`, a signal is the `Signal` of the OpenAPI description: a `signal` property naming its
kind, written first, then its fields under the spec's names. These are `provider`, `refs`, `eventId`, `occurredAt`, and
`subject`, `item`, `appData`, `priceIds`, `termEndsAt`, `periodEndsAt` or `willRenew` for the signals that have them.
The names are the same whatever naming policy your JSON options set.

```json
{ "signal": "Renewed", "provider": "paddle", "periodEndsAt": "2027-11-05T22:58:46.721Z",
  "refs": { "transactionId": "txn_…", "subscriptionId": "sub_…", "customerId": "ctm_…", "adjustmentId": null },
  "eventId": "evt_…", "occurredAt": "2026-11-05T22:59:06.531333Z" }
```

`appData`'s keys are written as you sent them, whatever dictionary key policy your options set, with the reflection
serialiser or a source-generated `JsonSerializerContext`.

So a dispatcher of your own that queues signals can write them with `JsonSerializer.Serialize<PaymentSignal>(signal)`
and read each back as the right record with `JsonSerializer.Deserialize<PaymentSignal>(json)`, and a worker in another
language reads the same JSON.

- Reading one back needs `signal` first, where it is written, unless your options set
  `AllowOutOfOrderMetadataProperties` (.NET 9 and later): JSON from another writer may put it elsewhere.
- Serialised as its own type, `Purchased` say, a signal has no `signal` property, so it can't be read back as a
  `PaymentSignal`.
- A source-generated `JsonSerializerContext` creates the keys' converter, `VerbatimKeysJsonConverter`, which is public
  for that reason.
