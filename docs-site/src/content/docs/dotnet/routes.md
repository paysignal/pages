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

`CheckoutSession` serialises to `{ "transactionId": …, "checkoutUrl": … }`, the shape `<paysignal-buy>` reads,
whatever naming policy your JSON options set, so your checkout route can answer with it as it is:

```csharp
// CheckoutBody is your own record for what the element posts: record CheckoutBody(string Item).
app.MapPost("/api/checkout", async (CheckoutBody body, ClaimsPrincipal user, IPaySignal paySignal, CancellationToken ct) =>
{
    // The price comes from your own catalogue, never from the request: the browser controls the body.
    var priceId = Catalogue.PriceFor(body.Item);
    var session = await paySignal.CreateCheckoutAsync(new CheckoutRequest(priceId, UserId(user), body.Item), cancellationToken: ct);
    return Results.Ok(session);
}).RequireAuthorization();
```

The route takes only JSON. A minimal API route with a body parameter, as above, answers 415 to anything else, which
keeps a form posted from another site with the buyer's cookies from starting a checkout: the component always sends
`application/json`, and a form can't.

`CreateCheckoutAsync` signs the checkout with `CheckoutSigningKey`, and throws `PaySignalException` without it. See
[Configuration](/docs/dotnet/configuration/) and [how `Purchased` is raised](/docs/signals/behaviour/).

`CheckoutRequest.ReturnUrl` isn't sent to Paddle, which drops it: the checkout page sends the buyer back to the
`return-url` it was deployed with.

Stripe needs it: its hosted page sends the buyer there once they have paid,
with `_ptxn` set to the session's id, so the return page reads the same
parameter for either provider. Without it, `CreateCheckoutAsync` throws
`PaySignalException` before calling Stripe. `CancelUrl`, when set, is where
the page sends a buyer who backs out. The session's mode follows from the
price: a recurring price makes a subscription, any other a one-time payment,
for which Stripe always makes a customer, so the portal can open for that
buyer too. The `CheckoutSession` returned holds the session's id and
`checkoutUrl`, Stripe's hosted page, which `<paysignal-buy>` follows when it
has no `checkout-url`.

### Apply a discount

`CheckoutRequest.DiscountId` applies one of the provider's discounts to the
checkout: a Paddle discount (`dsc_…`), sent as the transaction's
`discount_id`, or a Stripe coupon, sent as the session's coupon.
`Purchased.DiscountId` names the discount the payment had, the one you
passed or one the buyer entered on Paddle's checkout, or is null when it had
none. An app that sells the same price again at the same terms, such as a
renewal at the price first paid, keeps the price and discount ids from
`Purchased` and passes both to that checkout:

```csharp
// The ids this license was bought with, kept from Purchased.PriceIds and Purchased.DiscountId.
var session = await paySignal.CreateCheckoutAsync(
    new CheckoutRequest(license.PriceId, userId, "pro", DiscountId: license.DiscountId), cancellationToken: ct);
```

The discount isn't signed: it only lowers what the buyer pays, and
`Purchased.DiscountId` says which one the payment had. Like the price, it
comes from your own records, never from the request. The provider refuses an
archived price, and a discount that is archived (Paddle), deleted (Stripe),
expired or used up, and `CreateCheckoutAsync` then throws
`PaySignalException`. So keep a price you sell again this way unarchived, and
keep its discount: don't archive or delete it, and leave it no end date or
limit it can reach (Paddle's `expires_at` and `usage_limit`, Stripe's
`redeem_by` and `max_redemptions`). On a recurring price, the discount has
to apply to every billing period too (Paddle's `recur` with no
`maximum_recurring_intervals`, a Stripe coupon with `duration` `forever`):
one that applied to the first period only would apply again to the new
checkout's first period.

## Read the purchase on the return page

The page the buyer lands on can arrive before the webhook, so it reads the transaction with `GetPurchaseAsync`.
`IsCompleted` is true once Paddle has taken payment and, for a recurring price, made the subscription: the lookup's
`Purchase` then names the subscription and the term end, as the webhook's `Purchased` will. That is while the
transaction is still `paid`. Paddle moves it on to `completed`, and sends `transaction.completed`, about a second
after it is paid, and the buyer can be on that page within that second. The lookup applies the same signature check as
the webhook.

With Stripe the transaction is the Checkout Session, whose id is the `_ptxn`
the return page gets. `IsCompleted` is true once the session is `complete`
and `paid`, or `no_payment_required`. A trial and a 100% coupon complete as
`paid` with nothing charged. A payment method that settles later, such as a
US bank account, leaves the session `unpaid` until Stripe reports it paid,
which can be days later; the webhook's `Purchased` waits for it too.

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
and short-lived, so send them to it at once rather than keeping it. `<paysignal-portal>` reads it as
`{ "portalUrl": … }`.

Stripe's portal opens on the customer as a whole, so the subscription ids
aren't used, and it needs a portal configuration saved in the Dashboard,
under Settings, Billing, Customer portal. `PortalRequest.ReturnUrl`, when
set, is the link back to your app from the portal.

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

From Stripe, the message names the call, whether the key is for test mode or
live, Stripe's status and its reply, cut at 2 KB and with any key it quotes
cut short. On a 401 it says the key isn't valid, or has been rolled or
expired; on a 403, the permission a restricted key lacks for the call.

The calls your app makes to the provider are not logged: your app decides where the exception goes.
