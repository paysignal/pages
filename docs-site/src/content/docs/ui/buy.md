---
title: Buy button
description: "The paysignal-buy element is the button on a pricing page: it posts the item to your own endpoint and sends the buyer on to the checkout page."
sidebar:
    label: Buy
    order: 2
---

```html
<paysignal-buy item="pro" endpoint="/api/checkout" label="Go Pro"
               checkout-url="https://checkout.example.com/" product="myapp"></paysignal-buy>
```

`item` is your app's name for what is being bought: a product, a service or a subscription. PaySignal never interprets it.
On click the element POSTs `{ "item": "pro" }` (plus any fields in the `body` property) to `endpoint`, as
`application/json`, and expects `{ "transactionId": "…", "checkoutUrl": "…" }`, where `checkoutUrl` may be `null`. That
is what the backend's create-checkout returns, so the endpoint can answer with it as it is. The element then goes to
`checkout-url` with `?txn_id=` (and `&product=`), or, with no `checkout-url`, to the returned `checkoutUrl`. The page at
`checkout-url` is [the checkout element](/pages/docs/ui/checkout/).

The `item` attribute wins over an `item` in `body`, since it is what the button says it buys. Until `item` is set the
element renders nothing, so a framework that sets it after the first render gets its button and nothing else.

## Attributes

| Attribute | |
|---|---|
| `item` | What is being bought. Posted to `endpoint`, and it comes back to your backend in `Purchased.Item` |
| `endpoint` | Your app's checkout route |
| `label` | The button text. `Buy` by default |
| `checkout-url` | The page where the buyer pays. Left out with Stripe, whose hosted page is the returned `checkoutUrl` |
| `product` | Passed to the checkout page as `?product=` |
