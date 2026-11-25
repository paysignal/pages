---
title: ASP.NET Core
description: "PaySignal for ASP.NET Core: register a provider and your handlers, map the webhook route and make the provider calls from your app."
sidebar:
    label: Overview
    order: 1
---

PaySignal for ASP.NET Core is two NuGet packages, on net8.0 and later. `PaySignal` is everything but the delivery log's
DynamoDB store. `PaySignal.DynamoDb` adds `UseDynamoDb`, which keeps the delivery log in a DynamoDB table, and is a
package of its own so an app that keeps no log takes no AWS dependency.

```bash
dotnet add package PaySignal
dotnet add package PaySignal.DynamoDb   # only to keep the delivery log in DynamoDB
```

PaySignal stores nothing by default. The app records what it wants, and the library logs ids and codes only. The one
opt-in exception is the delivery log behind the [admin area](/pages/docs/dotnet/admin/).

You register the provider and a handler for each signal you care about, and map one route for the webhook:

```csharp
builder.Services
    .AddPaySignal(builder.Configuration)
    .AddPaddle()                    // or .AddStripe()
    .AddHandler<Purchased, GrantAccess>()
    .AddHandler<Ended, RevokeAccess>();

app.MapPaySignal();   // POST /paysignal/webhook/{provider}
```

Pass a prefix, `MapPaySignal("billing")`, to change the route. A handler implements `IPaymentHandler<TSignal>`:

```csharp
public sealed class GrantAccess : IPaymentHandler<Purchased>
{
    public Task HandleAsync(Purchased signal, CancellationToken cancellationToken)
    {
        // signal.Subject, signal.Item and signal.AppData are the values your server sent with the checkout.
        // signal.PriceIds are the prices it paid for; signal.Refs the provider's transaction,
        // subscription and customer ids.
        return Task.CompletedTask;
    }
}
```

The webhook route reads no body over `PaySignal:MaxWebhookBodyBytes`. Reading stops one byte past the limit, or never
starts when `Content-Length` says so, and the route answers 413 before anything is verified or logged. An app that
mounts the receiver on a route of its own calls `WebhookRequestReader.ReadAsync(request, maxBodyBytes)`, which
returns null for such a body, and then `IWebhookReceiver.ReceiveAsync`.

## Namespaces

| Namespace | What it is |
|---|---|
| `PaySignal` | The signals, the handler and provider interfaces, the dispatcher, `IPaySignal`, `IWebhookDelivery` |
| `PaySignal.AspNetCore` | `MapPaySignal`, the webhook route, `WebhookRequestReader` for apps that mount the receiver themselves, and `AddAdmin` |
| `PaySignal.Log` | The delivery log's entry and the two interfaces a store implements |
| `PaySignal.Setup` | What a provider's setup check reports, and the interface it implements |
| `PaySignal.Reconciliation` | What a provider's reconciliation check reports, and the interface it implements |
| `PaySignal.TestEvents` | The interface a provider implements to send a test event |
| `PaySignal.Paddle` | `PaddleProvider`, the only code that names Paddle |
| `PaySignal.Stripe` | `StripeProvider`, the only code that names Stripe |

## Where to go next

- [Checkout and portal routes](/pages/docs/dotnet/routes/): the provider calls, and the two routes the web components post to.
- [Configuration](/pages/docs/dotnet/configuration/): the settings, the checkout signing key and what is checked at startup.
- [Paddle setup](/pages/docs/dotnet/paddle/): API key permissions and the notification destination.
- [Stripe setup](/pages/docs/dotnet/stripe/): key permissions, the webhook
  endpoint and the customer portal.
- [Admin area](/pages/docs/dotnet/admin/) and [its pages](/pages/docs/dotnet/admin-pages/): the delivery log, setup check, reconciliation and test events.
- [Logging](/pages/docs/dotnet/logging/): the lines each delivery leaves.
- [Signals](/pages/docs/signals/overview/): what your handlers receive, and when each is raised.
