---
title: Events, properties and styling
description: "The events the PaySignal buy, checkout and portal elements fire, the body and fetcher properties, the CSS classes to style, and the https limit."
sidebar:
    label: Events and styling
    order: 5
---

## Properties

`<paysignal-buy>` and `<paysignal-portal>` take two properties:

- `body`: extra fields to send to the endpoint.
- `fetcher`: a `fetch` replacement, such as AuthStack's `authenticatedFetch`. Requests use same-origin credentials, so
  an endpoint on another origin gets no cookies: give it a `fetcher` that sends what it needs.

A request gives up after 20 seconds, and fails like any other, so a hung endpoint never leaves the button disabled.

## Events

The elements bubble these from themselves.

| Event | When | `detail` |
|---|---|---|
| `paysignal-navigate` (buy, checkout) | before it navigates; cancel to handle navigation yourself | `{ url, replace }` |
| `paysignal-dismissed` (checkout) | the buyer closed the overlay without paying; cancel to stop it going back | none |
| `paysignal-error` | a step failed | `{ message, error }` |

The buy and portal buttons show an error in a paragraph with `role="alert"`; the checkout page shows it in its status paragraph, `role="status"`. Neither the endpoint's reply nor a provider's error text is
rendered.

`error` is a `PaySignalUiError`. When your endpoint answered with an error, its `status` is that answer's HTTP status.
The element shows the same message for every failure, so to send a buyer whose session has ended to sign in, listen for
the event and look for a 401:

```js
el.addEventListener('paysignal-error', (event) =>
{
    if (event.detail.error.status === 401) location.assign('/sign-in');
});
```

A request that never reached the endpoint, or got no answer within 20 seconds, has no `status`.

## Styling

The elements render into light DOM and ship no CSS. Style these classes from your own stylesheet:
`paysignal-buy__button`, `paysignal-buy__error`, `paysignal-portal__button`, `paysignal-portal__error`,
`paysignal-checkout__status` and `paysignal-checkout__button` on the checkout page, where the button is "Reopen checkout".

## Navigation is limited to https

Whatever the element is about to open (the returned `checkoutUrl`, `checkout-url`, `portalUrl`) must be `https:`, or
`http:` to localhost for development. Anything else is refused with an error event.
