# OmniCam - Real-Time RTSP Server & Live Camera App

OmniCam is a powerful, real-time Flutter application that turns your Android device into a high-performance **RTSP Server**. With an incredibly premium, dynamic, and glassmorphism-inspired UI, OmniCam allows you to broadcast your camera securely over your local network and watch past live streams directly within the app without saving visible video files to your gallery.

## 📱 Download for Android
Scan the QR code below from your Android device to download and install the app directly!

<div align="center">
  <img src="https://api.qrserver.com/v1/create-qr-code/?size=200x200&data=https://github.com/asifjahan1/OmniCam/releases/latest/download/app-release.apk" alt="Download OmniCam APK" />
</div>

## ✨ Key Features

- **Local RTSP Broadcasting:** Stream your device's camera across your local network in real-time.
- **Hidden Native Recording:** Simultaneously record your live streams into a private app sandbox. Zero clutter in your phone's gallery!
- **100% Real-Time Playback:** Watch your "Recent Lives" history instantly using the integrated `flutter_vlc_player`.
- **Premium UI/UX:** Built with a stunning dark mode aesthetic, vibrant gradients, custom hero cards, and smooth micro-animations.
- **Hardware Accelerated:** Uses `RootEncoder` at the native Android (Kotlin) level for highly optimized H.264/H.265 encoding.
- **Advanced Controls:** Adjust resolution, bitrate, FPS, and toggle between front and rear cameras seamlessly.

## 🛠 Technology Stack

- **Framework:** Flutter & Dart (GetX for State Management & Routing)
- **Native Android:** Kotlin, Camera2 API
- **Encoding/Streaming:** [RootEncoder](https://github.com/pedroSG94/RootEncoder) (Hardware-accelerated RTSP server)
- **Video Player:** `flutter_vlc_player`
- **Local Storage:** `flutter_secure_storage` & `get_storage`

## 🚀 Getting Started

### Prerequisites
- Flutter SDK (latest stable)
- Android Studio / Android SDK
- An Android device (API 24+) for hardware encoding support.

### Installation
1. Clone the repository:
   ```bash
   git clone https://github.com/asifjahan1/OmniCam.git
   ```
2. Navigate to the project directory:
   ```bash
   cd OmniCam
   ```
3. Get the Flutter dependencies:
   ```bash
   flutter pub get
   ```
4. Run the app on your connected Android device:
   ```bash
   flutter run
   ```

## 📱 How to Use
1. Open the app and complete the Quick Setup Wizard to configure your RTSP port and credentials.
2. Tap the **Record** button on the Camera screen to start broadcasting.
3. Use VLC or any RTSP player on another device to connect to the stream URL displayed on the screen (e.g., `rtsp://192.168.x.x:8080/live`).
4. Stop the stream and swipe up on the Dashboard to view your **Live History**. Tap any history card to play it back locally!

## 🔐 Privacy
OmniCam respects your privacy. Live streams are broadcast locally and are **not** uploaded to any cloud server. Recorded videos are stored entirely within the app's private sandbox and cannot be accessed by other apps or your photo gallery.

---
*Designed & Developed with ❤️ for a premium streaming experience.*
