# LED Control App

A Flutter application for controlling home LED devices, with expanded customization.

## How it works

The app controls Magic Home / Zengge Wi-Fi lights (the lamps the Surplife app manages) directly over the local network. No cloud account, server or SDK is involved.

- **Discovery:** the app broadcasts `HF-A11ASSISTHREAD` on UDP port 48899, and lamps reply with `ip,mac,model`.
- **Control:** the app opens a TCP connection to the lamp on port 5577 and sends short binary commands for power, color and built-in effects. The protocol is in `lib/magic_home.dart`.

The phone must be on the same Wi-Fi network as the lamp. Set the lamp up on Wi-Fi with the Surplife app first.
