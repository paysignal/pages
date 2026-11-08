---
title: UI components
description: The PaySignal web components for buying, the checkout page and the customer portal, which call your app's own endpoints and take your page's styles.
sidebar:
    label: Overview
    order: 1
---

`@paysignal/ui` is a set of web components for the buttons a payment flow needs. They call your app's own endpoints,
never the provider's API. The buy and portal buttons ship no CSS, so they take the look of your page.

| Element | Does |
|---|---|
| `<paysignal-buy>` | The buy button on a pricing page: starts a checkout |
| `<paysignal-checkout>` | The hosted checkout page, where the buyer pays |
| `<paysignal-portal>` | Opens the provider's customer portal |
| `<paysignal-admin>` | Links to the admin area |

Install it with `npm install @paysignal/ui`. The ESM build in `dist/esm` takes Lit as a peer dependency, so add `lit` too.
For a plain page, copy the bundled build, `node_modules/@paysignal/ui/dist/browser/paysignal-ui.js`, to where the page
is served from. It includes Lit.

```html
<script defer src="paysignal-ui.js"></script>

<paysignal-buy item="pro" endpoint="/api/checkout" label="Go Pro"
               checkout-url="https://checkout.example.com/" product="myapp"></paysignal-buy>

<paysignal-portal endpoint="/api/billing/portal" label="Manage billing"></paysignal-portal>
```

## Your endpoints

The buy and portal elements call routes of your own app, which check who is asking and call the backend. With
[PaySignal for ASP.NET Core](/pages/docs/dotnet/routes/) each is a few lines around `IPaySignal`.

The checkout endpoint answers `{ "transactionId": "…", "checkoutUrl": "…" }`, where `checkoutUrl` may be `null`. The
portal endpoint answers `{ "portalUrl": "…" }`. That is what the backend returns, so a route can answer with it as it is,
and any backend that answers these shapes works with the elements.

An endpoint should refuse a request that isn't `application/json` with 415. The elements always send that type, and a
form posted from another site with the buyer's cookies can't.

## Pages

- [Buy button](/pages/docs/ui/buy/): `<paysignal-buy>`, the button on a pricing page.
- [Checkout page](/pages/docs/ui/checkout/): `<paysignal-checkout>`, the hosted page and its Content-Security-Policy.
- [Customer portal and admin link](/pages/docs/ui/portal/): `<paysignal-portal>` and `<paysignal-admin>`.
- [Events, properties and styling](/pages/docs/ui/events/): the events the elements fire, `body`, `fetcher` and the classes to style.
