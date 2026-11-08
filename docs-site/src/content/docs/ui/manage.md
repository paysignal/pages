---
title: Customer portal and admin link
description: "The paysignal-manage element opens the provider's customer portal from your own endpoint, and paysignal-admin-open links to the admin area."
sidebar:
    label: Portal and admin link
    order: 3
---

## `<paysignal-manage>`

```html
<paysignal-manage endpoint="/api/billing/portal" label="Manage billing"></paysignal-manage>
```

On click it POSTs `body` (or `{}`) to `endpoint`, expects `{ "portalUrl": "…" }`, and opens that in a new tab. Renewal,
cancellation, payment method, invoices and receipts are all the provider's portal.

The tab is opened during the click, before the request, because a tab opened after an `await` is often blocked as a
pop-up. It is pointed at the portal when your endpoint answers, and closed if it fails or doesn't answer within 20
seconds. It takes the same properties as the checkout button: `body` and `fetcher`.

## `<paysignal-admin-open>`

```html
<paysignal-admin-open href="/paysignal/admin" label="PaySignal Admin"></paysignal-admin-open>
```

A link to the [admin area](/pages/docs/dotnet/admin/) of PaySignal for ASP.NET Core, opened in a new tab, for your app's own admin
pages. Unlike the other two it styles itself, from the text colour around it, and calls nothing. `href` defaults to
`/paysignal/admin`; set it when your app maps PaySignal under another prefix or runs under a path base, which the
element can't see.
