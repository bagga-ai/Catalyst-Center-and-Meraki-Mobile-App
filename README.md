# Catalyst Center and Meraki Mobile App

This repository contains the Xcode iPhone app only.

## Included

- `CatalystCenterApp/`
- `CatalystCenterAppTests/`
- `CatalystCenterAppUITests/`
- `CatalystCenterAppCLUS.xcodeproj/`

## What the app does

The app is a SwiftUI mobile dashboard for Cisco Catalyst Center and Meraki environments.
It connects to a gateway API, discovers available platforms, requests operational data, and presents that data in mobile-friendly screens.

## Before you run it

You must provide your own gateway and your own API key.

Set these values in Xcode under:

`Product` -> `Scheme` -> `Edit Scheme` -> `Run` -> `Environment Variables`

Required variables:

- `CATALYST_API_BASE_URL=https://your-gateway.example.com:3040`
- `CATALYST_API_KEY=replace-with-your-own-api-key`

## Expected gateway behavior

Your gateway should expose endpoints used by the app, including:

- `GET /api/v1/health`
- `GET /api/v1/platforms`
- `POST /api/v1/query`

## Notes

- The host and API key values in this repo are placeholders only.
- The app will not load live data until you point it to a real reachable gateway and provide a valid API key.
- If your gateway uses a self-signed certificate, review the development trust logic in `CatalystCenterApp/ContentView.swift` before use.

## Run

1. Open `CatalystCenterAppCLUS.xcodeproj` in Xcode.
2. Choose the `CatalystCenterAppCLUS` scheme.
3. Set your gateway URL and API key in the scheme environment variables.
4. Run on an iPhone simulator or device.

