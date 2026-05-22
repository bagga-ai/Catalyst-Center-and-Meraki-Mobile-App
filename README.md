# Catalyst Center and Meraki Mobile App

This folder is a shareable Xcode-only copy of the app.

## What is included

- `CatalystCenterApp/`
- `CatalystCenterAppTests/`
- `CatalystCenterAppUITests/`
- `CatalystCenterAppCLUS.xcodeproj/`

## Before you run it

This app requires your own backend gateway and your own API key.

Replace the placeholder values in the Xcode scheme with values for your environment:

- `CATALYST_API_BASE_URL=https://your-gateway.example.com:3040`
- `CATALYST_API_KEY=replace-with-your-own-api-key`

Open the project in Xcode, then go to:

`Product` -> `Scheme` -> `Edit Scheme` -> `Run` -> `Environment Variables`

You should create or connect your own gateway that exposes the endpoints expected by the app, including:

- `GET /api/v1/health`
- `GET /api/v1/platforms`
- `POST /api/v1/query`

## Notes

- The placeholder host and key in this shared copy are not real.
- The app will not load data until you point it to your own reachable gateway and provide your own valid API key.
- If your gateway uses a self-signed certificate, review the development-only SSL trust handling in `CatalystCenterApp/ContentView.swift` before using it.

## Run

1. Open `CatalystCenterAppCLUS.xcodeproj` in Xcode.
2. Choose the `CatalystCenterAppCLUS` scheme.
3. Set your own gateway URL and API key in the scheme environment variables.
4. Run on an iPhone simulator or device.

