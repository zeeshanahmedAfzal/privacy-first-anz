# Privacy First — Anonymous Vehicle Alert System

A production-ready Flutter Web + Firebase application designed to let people contact vehicle owners anonymously via a QR code scan. When scanned, users can choose from 4 pre-configured alerts (Wrong Parking, Window Open, Lights Left On, Emergency Assist) and submit a secure notification. The owner's phone number and email are never exposed to the scanner.

---

## 🛠️ Notification Architecture (100% Free)

To keep operating costs at zero, the notification pipeline uses a hybrid architecture combining **Firebase Firestore** and **GitHub Actions** (providing up to 2,000 free runner minutes per month):

```
[ Scanner Scanner Page ]
         │
         ▼ (Submit Alert)
1. Write Alert Document to Firestore (/alerts/{alertId})
2. Dispatch payload via GitHub REST API (repository_dispatch)
         │
         ▼
[ GitHub Actions Workflow (.github/workflows/notify.yml) ]
         │
         ▼ (Runs Node.js notify.js runner script)
1. Reads Firestore secure service credentials (GitHub Secret)
2. Fetches alert info and target owner's private contact details securely
3. Sends FCM Push Notification (Firebase Admin SDK) to all logged-in devices
4. Sends email alerts (Nodemailer) via Gmail SMTP
5. Sends mobile SMS alerts (Fast2SMS) if API credentials are set
6. Saves detailed status receipt to Firestore (/notification_logs/{logId})
7. Marks alert document status as 'notified' or 'failed'
```

---

## 🔑 Environment Variables & GitHub Secrets

To make the workflow run, navigate to your GitHub Repository **Settings → Secrets and variables → Actions** and add the following repository secrets:

| Secret Name | Description / Format | Required |
|:---|:---|:---:|
| `FIREBASE_SERVICE_ACCOUNT_JSON` | The full Firebase Service Account credentials JSON string. | **Yes** |
| `GMAIL_USER` | The sender Gmail address (e.g. `your-app@gmail.com`). | **Yes** |
| `GMAIL_APP_PASSWORD` | A 16-character Gmail App Password (generated via Google Account → Security → 2-Step Verification → App Passwords). | **Yes** |
| `FAST2SMS_API_KEY` | *(Optional)* The API Key from [Fast2SMS](https://www.fast2sms.com) for sending Indian mobile carrier SMS alerts. | No |

### How to get Firebase Service Account JSON
1. Open the [Firebase Console](https://console.firebase.google.com/).
2. Select your project `privacy--first`.
3. Go to **⚙️ Project settings → Service accounts** tab.
4. Click **Generate new private key** and download the JSON file. Copy-paste its exact content into the GitHub secret.

---

## 📂 Code Layout (Notification Module)

The implementation strictly follows the requested structure, remaining completely independent of UI logic:

- **`lib/features/notifications/data/models/alert_model.dart`**  
  Handles serialization of the `/alerts` collection documents.
- **`lib/features/notifications/data/models/notification_log_model.dart`**  
  Handles serialization of the `/notification_logs` delivery receipt logs.
- **`lib/features/vehicle/data/services/fcm_token_service.dart`**  
  Handles runtime user permissions, token fetch, token rotation/refresh, and multi-device support.
- **`lib/features/notifications/data/repositories/notification_repository_impl.dart`**  
  The logic wrapper that saves alert documents to Firestore and dispatches the trigger to GitHub Actions.
- **`.github/workflows/notify.yml`**  
  The GitHub Actions workflow runner configuration.
- **`.github/scripts/notify.js`**  
  Secure Node.js processing script that manages FCM fan-out, template building, SMTP delivery, and logging.

---

## 🚀 Setup & Launch

1. **Commit and Push Code to GitHub**
   ```bash
   git init
   git add .
   git commit -m "feat: complete production-ready anonymous notification pipeline"
   git remote add origin https://github.com/YOUR_USERNAME/privacy_park.git
   git push -u origin main
   ```

2. **Configure your GitHub PAT (Personal Access Token)**
   Update the parameters in [`notification_repository_impl.dart`](file:///c:/Users/user/Desktop/personal/privacy_park/lib/features/notifications/data/repositories/notification_repository_impl.dart):
   ```dart
   const String _kGithubOwner = 'YOUR_GITHUB_USERNAME';
   const String _kGithubRepo  = 'privacy_park';
   const String _kGithubToken = 'github_pat_YOUR_FINE_GRAINED_TOKEN_HERE';
   ```
   *Note: Ensure your fine-grained PAT has **Actions: Read and write** scope for this repository.*

3. **Rebuild & Deploy Web App**
   ```bash
   flutter build web --release
   npx firebase-tools deploy --only hosting,firestore:rules
   ```

4. **Verify Notification Status**
   When an alert is sent, you can monitor the real-time execution logs under your GitHub repository's **Actions** tab. Firestore `/notification_logs` will also populate with status receipts for push and email channels.
