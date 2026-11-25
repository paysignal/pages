---
title: Configuration
description: "The PaySignal settings for ASP.NET Core: the Paddle and Stripe keys and secrets, the optional limits, the checkout signing key and what is checked at startup."
sidebar:
    label: Configuration
    order: 3
---

`AddPaySignal(builder.Configuration)` reads the `PaySignal` section:

```json
{
  "PaySignal": {
    "Provider": "paddle",
    "Paddle": {
      "ApiUrl": "https://api.paddle.com",
      "ApiKey": "…",
      "WebhookSecret": "…",
      "CheckoutSigningKey": "…"
    }
  }
}
```

`Provider` is needed only once more than one is registered. `ApiUrl` is `https://sandbox-api.paddle.com` for the
sandbox. `AddPaddle(section)` reads the settings from another section, for an app that already keeps them elsewhere.

With Stripe, `AddStripe()` reads `PaySignal:Stripe`, or the section given to
`AddStripe(section)`:

```json
{
  "PaySignal": {
    "Stripe": {
      "SecretKey": "sk_live_…",
      "WebhookSecret": "whsec_…",
      "CheckoutSigningKey": "…"
    }
  }
}
```

`SecretKey` is a secret key, or a restricted key with the permissions
[Stripe setup](/pages/docs/dotnet/stripe/) lists. A `sk_test_` or `rk_test_`
key is for test mode: Stripe has one API host for both modes, and the key
picks.

Three settings are left out above, since their defaults suit most apps:

| Setting | Default | |
|---|---|---|
| `PaySignal:MaxWebhookBodyBytes` | `262144` (256 KB) | The largest webhook body the route reads. A larger one is answered 413 and never verified. The route is anonymous, and a provider's event is a few KB. |
| `PaySignal:Paddle:WebhookToleranceSeconds` | `5` | How far a webhook's signed timestamp may sit from now, either way. It is what stops a captured delivery being replayed. |
| `PaySignal:Stripe:WebhookToleranceSeconds` | `300` | The same for Stripe, whose own libraries allow five minutes. |

## Checked at startup

The app refuses to start, with an `OptionsValidationException` naming the
setting, when `MaxWebhookBodyBytes` or `WebhookToleranceSeconds` is not
above 0, or `ApiUrl` is neither blank (the live API) nor an absolute http or
https address. Each would otherwise fail only once used: nearly every
webhook rejected as stale, or the first call to Paddle throwing. Stripe's
`WebhookToleranceSeconds` is checked the same way.

## Calls to Paddle

Calls ask for version 1 of Paddle's API (`Paddle-Version: 1`), the version of the webhook payloads too, so the
account's default version can't change what PaySignal reads. A call gives up after 10 seconds, since your checkout
endpoint, and the buyer at the button, wait on it.

## Calls to Stripe

Calls ask for version `2026-11-18.endive` of Stripe's API
(`Stripe-Version`), the version the webhook endpoint must send its payloads
in too (see [Stripe setup](/pages/docs/dotnet/stripe/)), so the account's
default version can't change what PaySignal reads. A call gives up after 10
seconds, as Paddle's do.

## The checkout signing key

`CheckoutSigningKey` is a secret of the app's own, kept on the server and the same on every instance: a long random
value, such as the output of `openssl rand -base64 32`. Without it `CreateCheckoutAsync` refuses to run, and no
purchase raises `Purchased`.

It is not derived from `ApiKey` or `SecretKey`: the provider redelivers a
webhook for days, and a key rotated meanwhile would drop a paid purchase.
Changing it drops the purchase of any checkout opened before and paid after,
so change it when no checkout is open.

## The webhook secret

`WebhookSecret` is the secret key of the Paddle notification destination, the one behind its copy button. See
[Paddle setup](/pages/docs/dotnet/paddle/).

With Stripe, it is the webhook endpoint's signing secret, `whsec_…`, which
Stripe shows when the endpoint is made. See [Stripe
setup](/pages/docs/dotnet/stripe/).
