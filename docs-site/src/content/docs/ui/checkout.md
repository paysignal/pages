---
title: Checkout page
description: "The paysignal-checkout element is the hosted Paddle checkout page: its attributes, the return URL and the Content-Security-Policy the page needs."
sidebar:
    label: Checkout page
    order: 3
---

The checkout page is where the buyer pays, after [the buy button](/docs/ui/buy/). It is a static page of yours with
one `<paysignal-checkout>`, for Paddle:

```html
<paysignal-checkout client-token="live_…"
                    return-url="https://your.app/{product}/activate"></paysignal-checkout>
```

With Stripe there is no page of yours: Stripe hosts the checkout, and the
buy button goes there, to the `checkoutUrl` your checkout route returned,
when it has no `checkout-url`.

It reads `txn_id` (or Paddle's `_ptxn`) from the URL, loads Paddle.js from Paddle's CDN, initialises it with
`client-token` and opens the overlay. When the payment completes it goes to `return-url` with `?_ptxn=<transaction>`
appended. If the buyer closes the overlay without paying, the page says "Checkout closed." with a button that opens the
overlay again, and goes back when there is a page to go back to. A page opened in a new tab, or from a link in Paddle's
email, has none. [`checkout-page/index.html`](https://github.com/paysignal/paysignal-ui/blob/main/checkout-page/index.html)
in the paysignal-ui repo is a starting point.

`return-url` is set when the page is deployed and never taken from the query string. It must start with `https://`, and
`{product}` in it is filled from `?product=` only when that is lowercase letters, digits and hyphens. When no URL can be
built the page says the payment is complete (`complete-message` sets the words) and stops.

The token's prefix says the environment: Paddle starts sandbox tokens with `test_` and live ones with `live_`.
`sandbox` is optional. When it is set and disagrees with the token, the page shows "Invalid checkout link." rather than
open a checkout Paddle.js would refuse, and so does a token with neither prefix, such as a placeholder left in at
deploy. The `paysignal-error` event says which.

Until `client-token` is set the element renders nothing, so a framework that sets it after the first render gets the page
and nothing else.

## Attributes

| Attribute | |
|---|---|
| `client-token` | Paddle's client-side token for the environment |
| `return-url` | Your page the buyer lands on after paying |
| `sandbox` | Optional, `true` or `false`: whether the page expects a sandbox token |
| `complete-message` | What the page says when the payment completed and there is nowhere to send the buyer. `Payment complete.` by default |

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
