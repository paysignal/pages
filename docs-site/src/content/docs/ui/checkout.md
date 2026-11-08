---
title: Checkout element
description: "How the paysignal-checkout element works in button mode and as the hosted Paddle checkout page, with its attributes and Content-Security-Policy."
sidebar:
    label: Checkout
    order: 2
---

## Button mode

Button mode is on when `plan` is set:

```html
<paysignal-checkout plan="pro" endpoint="/api/checkout" label="Go Pro"
                    checkout-url="https://checkout.example.com/" product="myapp"></paysignal-checkout>
```

On click it POSTs `{ "plan": "pro" }` (plus any fields in the `body` property) to `endpoint`, as `application/json`, and
expects `{ "transactionId": "…", "checkoutUrl": "…" }`, where `checkoutUrl` may be `null`. That is what the backend's
create-checkout returns, so the endpoint can answer with it as it is. It then goes to `checkout-url` with `?txn_id=`
(and `&product=`), or, with no `checkout-url`, to the returned `checkoutUrl`.

## Page mode

Page mode is on when `client-token` is set and there is no `plan`. This is the checkout page, for Paddle:

```html
<paysignal-checkout client-token="live_…"
                    return-url="https://your.app/{product}/activate"></paysignal-checkout>
```

It reads `txn_id` (or Paddle's `_ptxn`) from the URL, loads Paddle.js from Paddle's CDN, initialises it with
`client-token` and opens the overlay. When the payment completes it goes to `return-url` with `?_ptxn=<transaction>`
appended. If the buyer closes the overlay without paying, the page says "Checkout closed." with a button that opens the
overlay again, and goes back when there is a page to go back to. A page opened in a new tab, or from a link in Paddle's
email, has none. `checkout-page/index.html` in the package is a starting point.

`return-url` is set when the page is deployed and never taken from the query string. It must start with `https://`, and
`{product}` in it is filled from `?product=` only when that is lowercase letters, digits and hyphens. When no URL can be
built the page says the payment is complete (`complete-message` sets the words) and stops.

The token's prefix says the environment: Paddle starts sandbox tokens with `test_` and live ones with `live_`.
`sandbox` is optional. When it is set and disagrees with the token, the page shows "Invalid checkout link." rather than
open a checkout Paddle.js would refuse, and so does a token with neither prefix, such as a placeholder left in at
deploy. The `paysignal-error` event says which.

With neither `plan` nor `client-token` the element renders nothing, so a framework that sets `plan` after the first
render gets its button and nothing else.

## Attributes

| Attribute | Mode | |
|---|---|---|
| `endpoint`, `plan`, `label`, `checkout-url`, `product` | button | `label` defaults to `Buy` |
| `client-token`, `sandbox`, `return-url`, `complete-message` | page | `sandbox`, optional, is `true` or `false` |

## The checkout page's Content-Security-Policy

What Paddle.js needs, besides the page's own script:

| Directive | Sandbox (`test_` token) | Live (`live_` token) |
|---|---|---|
| `script-src` | `https://cdn.paddle.com` | `https://cdn.paddle.com` |
| `style-src` | `https://sandbox-cdn.paddle.com 'unsafe-inline'` | `https://cdn.paddle.com 'unsafe-inline'` |
| `frame-src` | `https://sandbox-buy.paddle.com` | `https://buy.paddle.com` |

The sandbox column was checked with an overlay opened, closed and reopened under `default-src 'none'`. The live hosts are
the ones Paddle.js names for its live environment. The inline styles are the overlay's own, which Paddle.js adds to the
page. The page needs no `connect-src`. Paddle also asks for the page's host to be approved in its checkout settings
before a live overlay opens.
