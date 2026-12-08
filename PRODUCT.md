# RHIZON
<!-- impeccable:product-schema 1 -->
## Platform
android
## Stack
Flutter/Dart, Supabase Auth/Postgres/private Storage, FastAPI/OpenCV/PyTorch.
## Users
Researchers observing plant roots with RHIZON ESP32/ESP32-CAM devices.
## Product Purpose
Capture visible roots and sensor readings, retain measurement history, compare observations and interpret results with an AI assistant.
## Operating Context
Images arrive automatically from ESP32-CAM over Wi-Fi. Wi-Fi image transfer is primary; BLE is for compatible device setup. This is root research, not a watering reminder application.
## Capabilities and Constraints
No annotated RHIZON dataset currently exists (confirmed by user). Prepare training and explicitly labeled demo mode. Never invent measurements, model accuracy, hidden-root geometry or diagnostics. Electrodes do not supply 3D geometry. A 3D reconstruction needs multiple overlapping views and calibration. MVP uses a camera; PRO hardware concept adds electrical electrodes. An independent RHIZON Supabase project is requested; do not modify SuProof.
## Brand Commitments
RHIZON leaf identity; Russian and English. User supplied orbital sign-in and Liquid Glass Dashboard React references and requested their visual language in the Flutter app. Current direction: dark navy, mint brand, coral chart selections, Manrope typography, orbital auth background and glass workspace on the supplied abstract blue-wave image. Five Material navigation destinations: home, measurements, scan, AI Lab, profile. Exact logo source not supplied as a standalone asset; current leaf remains provisional.
## Evidence on Hand
User hardware photographs and generated device concepts in chat. No real root-image dataset or segmentation labels supplied. User confirmed ESP32 DevKit/WROOM for Bluetooth. Camera images are still being prepared. Groq, distinct from xAI Grok, is now the assistant provider; its credential is server-only. BLE START/STOP acknowledgement, temperature and raw/calibrated moisture are implemented against the provided DevKit firmware; hardware validation remains pending.
## Product Principles
Missing data stays missing. Demo is visibly labeled. Secrets live on the backend. Users control sharing measurement context with external AI.
