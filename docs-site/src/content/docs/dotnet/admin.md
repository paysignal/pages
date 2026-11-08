---
title: Admin area
description: "Turn on PaySignal's admin page for your staff: control who can open it, keep the delivery log in DynamoDB and link deliveries to your own records."
sidebar:
    label: Admin area
    order: 5
---

An opt-in page for your app's staff at `{prefix}/admin`, mapped by the same `MapPaySignal` call: Pulse (counts),
Deliveries (the log), Reconciliation (the provider's account against the log), Setup (the provider's webhook settings,
live), and Send test event (a live simulated delivery). Each is described on [the admin pages](/pages/docs/dotnet/admin-pages/).
The page is embedded in the package: your app writes no UI, and opens it in a new tab from a link in its own admin,
such as [`<paysignal-admin-open>`](/pages/docs/ui/manage/).

```csharp
builder.Services
    .AddPaySignal(builder.Configuration)
    .AddPaddle()
    .AddAdmin(admin => admin
        .AllowAccess(context => ValueTask.FromResult(IsStaff(context.User)))
        .TokenFrom("/authstack/refresh")              // only for an app that keeps its token in memory
        .UseDynamoDb("webhook-log")                   // using PaySignal.DynamoDb
        .LinkTo("license", "/admin/licenses/{id}"));

app.MapPaySignal();   // also maps /paysignal/admin
```

## Access

- **`AllowAccess`** is the only access decision, run on every call the page makes to its API. It sees
  `HttpContext.User` as your app's own authentication set it; PaySignal keeps no session, cookie or key of its own.
  Nothing is mapped without it. Never "any signed-in user": the log spans every customer.
- **The page shell is served without `AllowAccess`**, to anyone who opens `{prefix}/admin`: it is code with no data,
  and it must load before it can ask your app who is signed in. It does show the PaySignal version, with the commit it
  was built from, and the `TokenFrom` URL. Everything the page shows past that comes from the API.
- **`AccessChecks.DevelopmentOnly`** is a ready-made `AllowAccess` for an app with no sign-in of its own, such as a
  local demo: a request from a loopback address, with no forwarded header (`Forwarded`, `X-Forwarded-For`,
  `X-Forwarded-Host`, `X-Forwarded-Proto`, `X-Real-IP`), to an app running in the Development environment. Loopback
  alone is not enough: a proxy on the same host (nginx, a sidecar) connects from loopback for every request from the
  internet, and nginx's default `proxy_pass` adds no forwarded header. Never deploy an app in Development with it.
- **`TokenFrom(url)`** is for an app that holds its access token in browser memory rather than a cookie. The page, a new
  tab with nothing in memory, POSTs to that same-origin URL, keeps the token from the answer (`accessToken` by default)
  and sends it as a bearer token. A cookie-based app leaves it out.
- **`UseDynamoDb(table)`** turns on the delivery log. Without a store the page still opens and says the log is off.

A call that changes something, which today is sending a test event, must be JSON (anything else is a 415) and carry an
`X-PaySignal-Admin` header (without it, a 400). The page sends both. A page on another origin cannot send that header
without the browser asking the app first, so a forged cross-site post never carries it, unless your app's own CORS
policy lets other origins send credentialed requests with any header.

### Path base

The page follows your app's path base: under `UsePathBase("/myapp")` it is at `/myapp/paysignal/admin`, and its "Go to
the app" link goes to `/myapp/`. The paths you give it are used as they are, so they include the path base:
`TokenFrom("/myapp/authstack/refresh")`, `LinkTo("license", "/myapp/admin/licenses/{id}")`. So does a launcher on your
app's own pages, such as `@paysignal/ui`'s `<paysignal-admin-open>`, which can't see the path base: set its `href` to
`/myapp/paysignal/admin`.

## The delivery log

One entry per delivery *attempt*, written after the handlers run: a failed attempt and its retry are two entries, and
nothing is updated in place. An entry holds the provider, when it arrived, the outcome (`accepted`, `ignored`,
`rejected`, `unknown-provider` or `handler-failed`), the event's id, type and time, the signal it raised, the payment's
ids, each handler's outcome, and your app's records the handlers linked. Ids and codes only, as in the
[log lines](/pages/docs/dotnet/logging/): never the body, a signature, an email or an amount. A handler's failure is
kept as its exception's type, never its message. A rejected delivery keeps no event id, since its body is unverified and
is not read.

A delivery that fails outside the handlers is kept as `handler-failed` too: when reading the event throws or fails, as
when a read from the provider it needs is refused, your app's own dispatcher throws, or the request is cancelled while
the event is read or its handlers run. Its detail names the exception's type, never its message, and the entry keeps
what was read before it: the event, the signal, the payment's ids and any links. The exception then goes on to the
host, which answers 500, and the provider redelivers.

A failed log write is logged as an error and never changes the webhook's answer: the provider must not redeliver an
event because the log failed. The write is made before the answer, not after it, since a host that freezes once the
response is sent, such as AWS Lambda, would lose it. So it gets 2 seconds, well inside the time the provider waits for
the answer, and is given up after that.

A body over `MaxWebhookBodyBytes` leaves no entry: it is refused before it is verified.

**Unauthenticated requests write entries too**: a rejected or misaddressed delivery is exactly what the log is for.
Anyone who can reach the webhook URL can therefore add entries. The time to live bounds the table, and a flood is for
your app's rate limiting or WAF.

### The DynamoDB table

The table is your app's to create, in its own infrastructure: a running service should not hold
`dynamodb:CreateTable`. One table, no secondary indexes:

| | |
|---|---|
| Partition key | `pk`, string |
| Sort key | `sk`, string |
| Time to live | `expiresAt` |
| Billing | on demand suits it |

```ts
new dynamodb.Table(this, 'PaySignalLog', {
    tableName: 'myapp-paysignal-log',
    partitionKey: { name: 'pk', type: dynamodb.AttributeType.STRING },
    sortKey: { name: 'sk', type: dynamodb.AttributeType.STRING },
    billingMode: dynamodb.BillingMode.PAY_PER_REQUEST,
    timeToLiveAttribute: 'expiresAt',
});
```

The service needs `dynamodb:BatchWriteItem` and `dynamodb:Query` on it (CDK's `grantReadWriteData` covers both). The
store uses your app's registered `IAmazonDynamoDB`, so its region, credentials and endpoint apply, or the SDK's default
client when there is none.

Each entry is written whole under every key a filter reads it by: every delivery by month of arrival, each provider's by
month, and by event, transaction, subscription, customer, link type and linked record. So every page of the log is one
query. An event, transaction, subscription or customer id is the provider's own, so its key names the provider too, and
so does a filter on it: on the page, an id from a row filters under that row's provider, and one typed in under the
provider the app calls by default. A link names your app's own record, so its keys name no provider. A purchase carrying
an event, transaction, subscription and customer id and one link is eight small items.

Entries expire after 90 days (`dynamo => dynamo.Retention = …` to change it). `dynamo => dynamo.CreateTableIfMissing =
true` creates the table on first use, for local development only. An item the store cannot read an entry from, such as
one written by a newer version before a rollback, is skipped with a warning that names its keys, rather than failing
every page whose window holds it.

### Other stores

`UseInMemoryLog()` keeps the log in the process instead, for tests and trying the page out; it is lost on restart. Your
app can supply its own store with `UseLog(services => new MyLog(…))`, implementing `IWebhookLog` (write) and
`IWebhookLogReader` (read). Its reader answers every `DeliveryFilterKind`: Reconciliation reads one provider's
deliveries (`DeliveryFilter.ByProvider`), and an id filter names its provider. A store that keeps entries in a list can
answer with `DeliveryFilter.Matches`.

## Linking deliveries to your records

A handler can name the record it touched, so the log can list every delivery for that record:

```csharp
public sealed class GrantAccess(IWebhookDelivery delivery, Licenses licenses) : IPaymentHandler<Purchased>
{
    public async Task HandleAsync(Purchased signal, CancellationToken cancellationToken)
    {
        var license = await licenses.GrantAsync(signal, cancellationToken);
        delivery.Link("license", license.Number);
    }
}
```

The type is a short lowercase token and the id is your app's own; PaySignal interprets neither. The page filters by
either (every licence-linked delivery, or this licence's), and `LinkTo(type, "/path/{id}")` gives a type a page in your
app to open. At most 10 links a delivery; more are left out with a warning rather than failing the handler. Without a
log, linking does nothing.

The links are made while the handlers run, so they reach the log only with the default dispatcher, which runs the
handlers inside the webhook request. An app whose own `ISignalDispatcher` queues the signal logs the delivery with no
handler outcomes and no links.

## Not in the spec

The admin page's JSON API is not in the [OpenAPI description](/pages/docs/api/overview/). It is a contract between
`paysignal-dotnet` and `paysignal-ui`, which builds the page, changed in both together.
