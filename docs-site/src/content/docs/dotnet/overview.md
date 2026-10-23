---
title: .NET SDK
description: "The PaySignal SDK for ASP.NET Core: register a provider and your handlers, map the webhook route and make the provider calls."
sidebar:
    label: Overview
---

The SDK is a NuGet package, `PaySignal`, for ASP.NET Core. You register the provider and your handlers, and map one
route for the webhook:

```csharp
builder.Services
    .AddPaySignal(builder.Configuration)
    .AddPaddle()
    .AddHandler<Purchased, GrantAccess>()
    .AddHandler<Ended, RevokeAccess>();

app.MapPaySignal();
```

The provider calls go through `IPaySignal`: `CreateCheckoutAsync`, `CreatePortalSessionAsync`, `GetPurchaseAsync` and
`CancelSubscriptionAsync`. They are services, not routes, so your app decides who may call them.

An opt-in admin area, with a log of every delivery, is mapped by the same call once you add it.

No PaySignal package is published yet.

:::note
This page is a placeholder. Setup, configuration and the admin area come later.
:::
