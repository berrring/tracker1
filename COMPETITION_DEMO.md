# Salvus competition demo

Use the [Salvus web app](https://tracker1-six.vercel.app/) or install the competition APK from a local release build. See [release and deployment steps](DEPLOYMENT.md).

Use a fresh browser profile or Android installation to show onboarding and role selection. Keep a second profile or installation for Child mode. Use the on-screen fictional pairing code throughout the demo.

1. Choose **Parent**, select **Try demo mode**, then open **Map**. Show the fictional position and expand the tracker panel to show connection, location freshness, battery, accuracy and exact update time.
2. In **Places**, add a fictional place, choose its center, change its size and save. Reopen it to show the saved zone. If tiles are unavailable, the picker remains usable on the illustrated map. Use **Try again** to reload the map provider.
3. Open **Settings → Developer Tools → Tracker preview**. Switch through online, offline, stale location, low battery and unavailable GPS. Run the SOS simulation, acknowledge it when connected, and show the alert and timestamp in **Activity**.
4. Open **Settings** and try pairing with **Tracker only**, or use **Try demo mode** on the Child installation and enter the displayed sample code. Review the permissions and connection state, then use Disconnect on the Child installation.
5. Reload the web app while online or restart the Android app to show persisted demo state. Use **Settings → Developer Tools → Reset Demo** to restore the fictional readings, zones and history.

On Android, the installed demo can launch without a connection. On web, open the app while online before demonstrating network loss. The demo state is stored locally and the map has an illustrated fallback. External Directions requires the selected provider to be available. Keep hosted account testing separate and use dedicated fictional inboxes.
