---
title: Introduction
description: "What PaySignal does for an app that takes payments: it verifies webhooks, sends your handlers neutral signals and leaves the records to your app."
sidebar:
    label: Introduction
---

PaySignal is a payment layer for apps. The payment provider calls your app's webhook. PaySignal verifies the call,
turns it into one of seven neutral [signals](/pages/docs/signals/overview/), and calls your handlers. It also makes
the four provider calls an app needs: creating a checkout, opening the customer portal, looking up a purchase and
cancelling a subscription.

PaySignal stores nothing by default. It keeps no subscription state and no record of what it has delivered: your app
records what it wants. The one opt-in exception is the delivery log behind the admin area.

Paddle is the provider PaySignal works with.

:::note
This page is a placeholder. The guides, from a first webhook to the admin area, come later.
:::
