---
title: UI components
description: The PaySignal web components for checkout and the customer portal, which call your app's own endpoints and take the styles of your page.
sidebar:
    label: Overview
    order: 1
---

`@paysignal/ui` is a set of web components for the buttons a payment flow needs. They call your app's own endpoints,
never the provider's API. The checkout and portal buttons ship no CSS, so they take the look of your page.

| Element | Does |
|---|---|
| `<paysignal-checkout>` | Starts a checkout, or is the hosted checkout page |
| `<paysignal-manage>` | Opens the provider's customer portal |
| `<paysignal-admin-open>` | Links to the admin area |

Install it with `npm install @paysignal/ui`. The ESM build in `dist/esm` takes Lit as a peer dependency, so add `lit` too.
For a plain page, copy the bundled build, `node_modules/@paysignal/ui/dist/browser/paysignal-ui.js`, to where the page
is served from. It includes Lit.

```html
<script defer src="paysignal-ui.js"></script>

<paysignal-checkout plan="pro" endpoint="/api/checkout" label="Go Pro"
                    checkout-url="https://checkout.example.com/" product="myapp"></paysignal-checkout>

<paysignal-manage endpoint="/api/billing/portal" label="Manage billing"></paysignal-manage>
```

## Your endpoints

The checkout and manage elements call routes of your own app, which check who is asking and call the backend. With
[PaySignal for ASP.NET Core](/pages/docs/dotnet/routes/) each is a few lines around `IPaySignal`.

The checkout endpoint answers `{ "transactionId": "…", "checkoutUrl": "…" }`, where `checkoutUrl` may be `null`. The
portal endpoint answers `{ "portalUrl": "…" }`. That is what the backend returns, so a route can answer with it as it is,
and any backend that answers these shapes works with the elements.

An endpoint should refuse a request that isn't `application/json` with 415. The elements always send that type, and a
form posted from another site with the buyer's cookies can't.

## Pages

- [Checkout](/pages/docs/ui/checkout/): button mode, the hosted checkout page and its Content-Security-Policy.
- [Customer portal and admin link](/pages/docs/ui/manage/): `<paysignal-manage>` and `<paysignal-admin-open>`.
- [Events, properties and styling](/pages/docs/ui/events/): the events the elements fire, `body`, `fetcher` and the classes to style.
