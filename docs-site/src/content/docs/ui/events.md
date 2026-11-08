---
title: Events, properties and styling
description: "The events the PaySignal checkout and manage elements fire, the body and fetcher properties, the CSS classes to style, and the https limit."
sidebar:
    label: Events and styling
    order: 4
---

## Properties

`<paysignal-checkout>` and `<paysignal-manage>` take two properties:

- `body`: extra fields to send to the endpoint.
- `fetcher`: a `fetch` replacement, such as AuthStack's `authenticatedFetch`. Requests use same-origin credentials, so
  an endpoint on another origin gets no cookies: give it a `fetcher` that sends what it needs.

A request gives up after 20 seconds, and fails like any other, so a hung endpoint never leaves the button disabled.

## Events

Both elements bubble these from themselves.

| Event | When | `detail` |
|---|---|---|
| `paysignal-navigate` (checkout) | before it navigates; cancel to handle navigation yourself | `{ url, replace }` |
| `paysignal-dismissed` (checkout, page mode) | the buyer closed the overlay without paying; cancel to stop it going back | none |
| `paysignal-error` | a step failed | `{ message, error }` |

Errors are shown in a paragraph with `role="alert"`. Neither the endpoint's reply nor a provider's error text is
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
`paysignal-checkout__button`, `paysignal-checkout__status`, `paysignal-checkout__error`, `paysignal-manage__button` and
`paysignal-manage__error`. The checkout page's "Reopen checkout" button is a `paysignal-checkout__button` too.

## Navigation is limited to https

Whatever the element is about to open (the returned `checkoutUrl`, `checkout-url`, `portalUrl`) must be `https:`, or
`http:` to localhost for development. Anything else is refused with an error event.
