# Oura Ring BLE Protocol (Unofficial)

Based on available information and user requirements, the Oura Ring 3 (Heritage) uses a custom GATT service mechanism.

## Characteristics & Handles
*   **Service:** Custom Service (UUID to be determined/scanned, but operations use Handles)
*   **Notification Handle:** `0x0012` (Ring -> App)
*   **Write Handle:** `0x0015` (App -> Ring)

## Commands
*   **Get Sensor Data:** `0x10`
*   **Sync Time:** `0x12`
*   **Set Key:** `0x24`
*   **Get Nonce / Auth:** `0x2F`

## Data Event Tags (Responses to 0x10)
The payload usually starts with a tag indicating the data type:
*   `0x44`: PPG / IBI / Heart Rate related
*   `0x46`: Motion / Accelerometer
*   `0x47`: Temperature

## Authentication Flow (If required)
1.  **Set Key (`0x24`):** specific key exchange.
2.  **Get Nonce (`0x2F`):** Ring provides a random nonce.
3.  **Auth (`0x2F`):** App encrypts nonce/challenge with AES-128 and sends back.

## Data Format
*   Little-endian binary payloads.
*   Timestamps are typically synced via command `0x12`.

## Implementation Strategy
Since we cannot perform live auth without a real ring and valid keys during this "scaffold" phase, we will:
1.  Implement the `BLEManager` to scan for Oura Rings.
2.  Implement the `MockMode` to simulate the *stream* of data as if the connection and auth were successful.
3.  Structure the real BLE code to send `0x10` to handle `0x0015` and listen on `0x0012`.
