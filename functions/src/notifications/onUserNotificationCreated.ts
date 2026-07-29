import { onDocumentCreated } from "firebase-functions/v2/firestore";
import * as admin from "firebase-admin";

export const onUserNotificationCreated = onDocumentCreated(
    "users/{userId}/notifications/{notificationId}",
    async (event) => {
        const data = event.data?.data();
        if (!data) return;

        const userId = event.params.userId;
        const title = data.title || "Nova Notificação";
        const body = data.body || "";

        const db = admin.firestore();
        const userDoc = await db.collection("users").doc(userId).get();
        const fcmToken = userDoc.data()?.fcmToken;

        if (!fcmToken) {
            console.log(`No FCM token for user ${userId}`);
            return;
        }

        const message = {
            notification: { title, body },
            token: fcmToken,
            data: {
                click_action: "FLUTTER_NOTIFICATION_CLICK",
                orderId: data.orderId || "",
                type: data.type || "",
            },
            android: {
                priority: "high" as const,
                notification: {
                    sound: "default",
                    channelId: "high_importance_channel",
                    priority: "high" as const,
                },
            },
            apns: {
                payload: {
                    aps: {
                        sound: "default",
                        badge: 1,
                    },
                },
            },
        };

        try {
            await admin.messaging().send(message);
            console.log(`FCM Push Notification sent successfully to user ${userId}`);
        } catch (error) {
            console.error("Error sending FCM notification:", error);
        }
    }
);
