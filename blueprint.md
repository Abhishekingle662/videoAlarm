# Video Alarm Clock - Flutter App Blueprint

## 1. Overview

This document outlines the plan for creating a "Video Alarm Clock" Flutter application for Android. The app will allow users to select a video, set an alarm time, and have the video play in a full-screen, intrusive manner when the alarm triggers, even if the app is closed or the device is locked.

## 2. Core Features & Style

- **Video Selection:** Users can pick a video from their device gallery.
- **Local Storage:** The selected video path and alarm time will be saved locally using `shared_preferences`.
- **Time Selection:** A 24-hour time picker for setting the alarm.
- **Alarm Trigger:** A full-screen intent notification will be used to wake the device and display the alarm screen.
- **UI Theme:** A dark mode theme with a black background, gray containers, and white text.
- **Main Screen:** Displays a digital clock, a video selection card, a time picker, and an "Enable Alarm" toggle.
- **Alarm Screen:** A full-screen, looping video player with a "Stop Alarm" button.

## 3. Technical Implementation Plan

### Step 1: Project Setup & Dependencies

- Add the following dependencies to `pubspec.yaml`:
  - `flutter_local_notifications`
  - `video_player`
  - `chewie`
  - `shared_preferences`
  - `image_picker`
  - `wakelock_plus`
  - `intl`
  - `permission_handler`

### Step 2: Android Configuration

- **`AndroidManifest.xml`:**
  - Add permissions: `SCHEDULE_EXACT_ALARM`, `USE_FULL_SCREEN_INTENT`, `WAKE_LOCK`, `POST_NOTIFICATIONS`, `READ_MEDIA_VIDEO`.
  - Configure the main activity to handle the full-screen intent.

### Step 3: Notification Service

- **`lib/notification_service.dart`:**
  - Create a `NotificationService` class to encapsulate all `flutter_local_notifications` logic.
  - Initialize the plugin and configure Android notification channels.
  - Implement a method to schedule a full-screen, exact alarm notification.
  - Implement a method to cancel the scheduled notification.

### Step 4: Alarm Screen

- **`lib/alarm_screen.dart`:**
  - Create a stateful widget for the alarm screen.
  - Use `video_player` and `chewie` to display the video passed via routing.
  - Enable `wakelock_plus` to keep the screen on.
  - Implement the "Stop Alarm" button to stop the video and navigate back to the main screen.

### Step 5: Main Application Logic

- **`lib/main.dart`:**
  - Initialize the `NotificationService`.
  - Build the main UI with the dark theme.
  - Implement the digital clock using `intl`.
  - Implement video selection using `image_picker` and save the path with `shared_preferences`.
  - Implement the time picker and save the time with `shared_preferences`.
  - Implement the "Enable Alarm" toggle to schedule or cancel the alarm using the `NotificationService`.
  - Set up routing to navigate to the `AlarmScreen` when the app is opened from the notification.

### Step 6: Finalization

- Run `flutter pub get` to install dependencies.
- Run `dart format .` to ensure code quality.
- Thoroughly test the alarm trigger in various states (app open, closed, device locked).
