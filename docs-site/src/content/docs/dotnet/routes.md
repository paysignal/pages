---
title: Checkout and portal routes
description: "Start a checkout, read a purchase and open the customer portal with IPaySignal, and the two routes the PaySignal web components post to."
sidebar:
    label: Checkout and portal routes
    order: 2
---

The provider calls go through `IPaySignal`: `CreateCheckoutAsync`, `CreatePortalSessionAsync`, `GetPurchaseAsync` and
`CancelSubscriptionAsync`. They are services, not routes. Who may buy, and whether a transaction belongs to the
caller, are your checks, made before you call.

## Start a checkout

```csharp
// The subject is your own opaque id for the buyer, never an email address: the provider keeps it.
var session = await paySignal.CreateCheckoutAsync(
    new CheckoutRequest(priceId, userId, "pro"), cancellationToken: ct);
```

`CheckoutSession` serialises to `{ "transactionId": …, "checkoutUrl": … }`, the shape `<paysignal-checkout>` reads,
whatever naming policy your JSON options set, so your checkout route can answer with it as it is:

```csharp
// CheckoutBody is your own record for what the element posts: record CheckoutBody(string Plan).
app.MapPost("/api/checkout", async (CheckoutBody body, ClaimsPrincipal user, IPaySignal paySignal, CancellationToken ct) =>
{
    // The price comes from your own catalogue, never from the request: the browser controls the body.
    var priceId = Catalogue.PriceFor(body.Plan);
    var session = await paySignal.CreateCheckoutAsync(new CheckoutRequest(priceId, UserId(user), body.Plan), cancellationToken: ct);
    return Results.Ok(session);
}).RequireAuthorization();
```

The route takes only JSON. A minimal API route with a body parameter, as above, answers 415 to anything else, which
keeps a form posted from another site with the buyer's cookies from starting a checkout: the component always sends
`application/json`, and a form can't.

`CreateCheckoutAsync` signs the checkout with `CheckoutSigningKey`, and throws `PaySignalException` without it. See
[Configuration](/pages/docs/dotnet/configuration/) and [how `Purchased` is raised](/pages/docs/signals/behaviour/).

`CheckoutRequest.ReturnUrl` isn't sent to Paddle, which drops it: the checkout page sends the buyer back to the
`return-url` it was deployed with.

## Read the purchase on the return page

The page the buyer lands on can arrive before the webhook, so it reads the transaction with `GetPurchaseAsync`.
`IsCompleted` is true once Paddle has taken payment and, for a recurring price, made the subscription: the lookup's
`Purchase` then names the subscription and the term end, as the webhook's `Purchased` will. That is while the
transaction is still `paid`. Paddle moves it on to `completed`, and sends `transaction.completed`, about a second
after it is paid, and the buyer can be on that page within that second. The lookup applies the same signature check as
the webhook.

## Open the customer portal

```csharp
// The customer id is the one the app kept from Purchased's Refs; the subscription is the one on screen.
var portalUrl = await paySignal.CreatePortalSessionAsync(
    new PortalRequest(customerId, [subscriptionId]), cancellationToken: ct);
```

`CreatePortalSessionAsync` returns where to send the buyer to manage their billing. For a request that names one
subscription, it is that subscription's page in Paddle's customer portal, so a buyer with several lands on the one the
app showed them, with its cancel and payment method links there. For none or several, or when Paddle's reply has no
page for the subscription, it is the portal's overview of everything the buyer has. The URL is signed in for the buyer
and short-lived, so send them to it at once rather than keeping it. `<paysignal-manage>` reads it as
`{ "portalUrl": … }`.

The portal's route reads no body, so ASP.NET Core doesn't check its content type. Check it yourself, so it takes only
JSON as the checkout route does:

```csharp
app.MapPost("/api/billing/portal", async (HttpRequest request, ClaimsPrincipal user, IPaySignal paySignal, CancellationToken ct) =>
{
    if (!request.HasJsonContentType())
        return Results.StatusCode(StatusCodes.Status415UnsupportedMediaType);

    var (customerId, subscriptionId) = await Billing.ForUserAsync(UserId(user), ct);
    var portalUrl = await paySignal.CreatePortalSessionAsync(new PortalRequest(customerId, [subscriptionId]), cancellationToken: ct);
    return Results.Ok(new { portalUrl });
}).RequireAuthorization();
```

## Errors

A call the provider refuses throws `PaySignalException`. Its message names the host called (`sandbox-api.paddle.com` or
`api.paddle.com`), Paddle's status and its reply, cut at 2 KB. On a 403 it names the permission the call needed. On a
401 or 403 it also says when the key and the host are for different environments (a `pdl_sdbx_` key against the live
API, or a live key against the sandbox), which Paddle reports as the same refusal as a key without the permission. It
never repeats the key. A call Paddle doesn't answer within 10 seconds throws `HttpClient`'s `TaskCanceledException`.

The calls your app makes to the provider are not logged: your app decides where the exception goes.
