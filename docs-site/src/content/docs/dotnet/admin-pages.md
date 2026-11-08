---
title: Admin area pages
description: "What PaySignal's admin pages check and show: Setup, Reconciliation, Pulse and Send test event, and which Paddle permission each one needs."
sidebar:
    label: Admin pages
    order: 6
---

Setup, Reconciliation, Pulse and Send test event are the pages of the [admin area](/pages/docs/dotnet/admin/), beside
Deliveries, which is the delivery log itself. A provider takes part in each by implementing an interface that
`AddPaddle` registers Paddle's for. The [Paddle setup](/pages/docs/dotnet/paddle/) page lists the permissions they need.

## Setup

Checks this app's settings against the provider account, live, each time it is opened or told to check again. It reads
only (for Paddle, one `GET /notification-settings`, which needs `notification_setting.read`) and stores nothing. For
Paddle:

- the API key is set, and it and `ApiUrl` are for the same environment;
- `WebhookSecret` is set;
- `CheckoutSigningKey` is set, without which no checkout can start and no purchase is raised;
- a URL destination points at this app's webhook path, `{prefix}/webhook/paddle`: its path ends in it, on a segment
  boundary. Only the path is compared: behind a CDN or gateway the app may not see the host Paddle calls, and a gateway
  that strips a prefix, such as an API Gateway stage (`/prod/paysignal/webhook/paddle`), still matches. When none does,
  it lists where the account's destinations do point, which is how a mistyped path shows;
- for each destination that does: it is active, it receives real events (`traffic_source` is `platform` or `all`, not
  `simulation` only), it is subscribed to all five events PaySignal maps (the missing ones listed), it sends version 1
  payloads, and whether it signs with this app's `WebhookSecret`. Events it is subscribed to that PaySignal does not map
  are listed as information: they arrive and are logged as ignored.

The destination that signs with this app's secret is the one its deliveries come from, and is listed first. One account
often has a destination per environment (local, pre), each with its own secret, so another secret is expected on the
others; it is a problem only when no destination has this app's. Secrets are compared in constant time and never
returned or shown. A refused or failed call is reported on the page, with the permission it needed.

The interface is `IProviderSetupCheck` in `PaySignal.Setup`.

## Reconciliation

The incident this admin area exists for, caught automatically: the provider's own account against this app's delivery
log, over the last 7 days, live. It needs a log; without one the page says so. For Paddle it reads `GET /events` (which
events happened, `notification.read`) and `GET /notifications` (what Paddle says it sent this app's destination, the one
matching this app's `WebhookSecret`, the same match Setup uses). Four things are flagged:

- an event that happened but no notification for it was ever sent to this app's destination. Usually the destination is
  not subscribed to that event type;
- a notification the provider marked delivered with no matching entry in the log. It went somewhere else, or never
  reached this app;
- a delivery that arrived and was rejected, straight from the log (a bad secret or a stale timestamp, most often);
- a delivery that arrived and raised a signal, but a handler failed, also straight from the log; and one that failed
  outside the handlers, with the entry's detail.

An event or a notification within the last five minutes is not flagged yet: that is ordinary delivery lag, not a
mismatch.

It compares only what it read, and says when that was not everything. The log is read for Paddle's own deliveries,
under their own key, so another provider's deliveries, or junk posted to a provider name that does not exist, take none
of its pages. When Paddle's deliveries in the window fill more than one read, it compares only what Paddle delivered
after the oldest entry it read. Paddle's events and notifications are read newest first, 2,000 of each at most. When the
notifications are cut there, events are checked for having been sent only back to the oldest notification read; when the
events are, only the newest 2,000 are checked. Each cut is a warning, and the page then shows the report as incomplete
rather than all clear.

When more than one destination signs with this app's secret, or none does, reconciliation cannot tell which one is this
app's and says to fix Setup first. The interface is `IProviderReconciliationCheck` in `PaySignal.Reconciliation`.

## Pulse

Counts, not money: the provider's own dashboard already covers revenue, and Pulse is for what that dashboard cannot
show, the gap Reconciliation catches. It reads the log only: deliveries per day for the last two weeks, by UTC day (by
outcome and by signal), the time since the last delivery of any kind, and how long delivery takes after the provider
says an event happened.

That lag is a median and a 95th percentile over each event's first attempt in the window, so a retry after a handler
failed, or a replay from the provider's dashboard, hours later, does not read as hours of lag (a replay of an event
older than the window still does). A rejected or unknown-provider entry carries no time to compare. A log large enough
to fill the page in one pass shows a note that the counts are a lower bound rather than reading it in full. Deliveries
and Reconciliation show times in the reader's own zone, and name it.

## Send test event

Fires a real, provider-generated event at this app's own destination and waits briefly for the provider's own verdict on
the delivery: the manual end-to-end check, automated. For Paddle it creates a notification simulation
(`POST /simulations`, `notification_simulation.write`), runs it (`POST /simulations/{id}/runs`, same permission), and
polls its result (`GET /simulations/{id}/runs/{id}/events`, `notification_simulation.read`) for up to 10 seconds.

The simulated payload is the provider's own demo data, not this app's, so it usually arrives and is logged as `ignored`
rather than raising a signal: this proves delivery and verification work, not the business logic behind a real
purchase. When the log is on and the event carries an id, the page offers to open it straight on Deliveries.

Paddle out of reach before the event is sent says so, as a result rather than an error. Out of reach once it was sent,
while its result is polled, the page says it was sent and to check Deliveries rather than send another, since a retry
sends a second one. The interface is `IProviderTestEventSender` in `PaySignal.TestEvents`.
