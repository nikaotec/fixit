"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.onPendingOrderReminder = void 0;
const scheduler_1 = require("firebase-functions/v2/scheduler");
const admin = require("firebase-admin");
exports.onPendingOrderReminder = (0, scheduler_1.onSchedule)({
    schedule: "every 60 minutes",
    timeZone: "America/Sao_Paulo",
}, async (context) => {
    const db = admin.firestore();
    const now = admin.firestore.Timestamp.now();
    try {
        const companiesSnap = await db.collection("companies").get();
        for (const companyDoc of companiesSnap.docs) {
            const companyId = companyDoc.id;
            const pendingOrdersSnap = await db
                .collection("companies")
                .doc(companyId)
                .collection("serviceOrders")
                .where("status", "in", ["ABERTA", "ATRIBUIDA"])
                .get();
            for (const orderDoc of pendingOrdersSnap.docs) {
                const orderData = orderDoc.data();
                const dataPrevista = orderData.dataPrevista;
                if (!dataPrevista)
                    continue;
                const scheduledDate = dataPrevista.toDate();
                const nowDate = now.toDate();
                const hoursUntilDue = (scheduledDate.getTime() - nowDate.getTime()) / (1000 * 60 * 60);
                if (hoursUntilDue > 0 && hoursUntilDue <= 2) {
                    const techId = orderData.responsavelId;
                    if (techId) {
                        const userDoc = await db.collection("users").doc(techId).get();
                        const fcmToken = userDoc.data()?.fcmToken;
                        if (fcmToken) {
                            const title = "Lembrete: OS Pendente";
                            const body = `A OS ${orderDoc.id.substring(0, 6).toUpperCase()} vence em ${hoursUntilDue.toFixed(0)} horas`;
                            await admin.messaging().send({
                                notification: { title, body },
                                token: fcmToken,
                                data: {
                                    click_action: "FLUTTER_NOTIFICATION_CLICK",
                                    orderId: orderDoc.id,
                                    companyId: companyId,
                                    type: "REMINDER",
                                },
                            });
                            await db.collection("notifications").add({
                                userId: techId,
                                title,
                                body,
                                read: false,
                                createdAt: admin.firestore.FieldValue.serverTimestamp(),
                                type: "ORDER_REMINDER",
                                relatedId: orderDoc.id,
                            });
                        }
                    }
                }
                if (hoursUntilDue < 0 && hoursUntilDue > -24) {
                    const techId = orderData.responsavelId;
                    if (techId) {
                        const userDoc = await db.collection("users").doc(techId).get();
                        const fcmToken = userDoc.data()?.fcmToken;
                        if (fcmToken) {
                            const title = "ATENÇÃO: OS Atrasada";
                            const body = `A OS ${orderDoc.id.substring(0, 6).toUpperCase()} está atrasada`;
                            await admin.messaging().send({
                                notification: { title, body },
                                token: fcmToken,
                                data: {
                                    click_action: "FLUTTER_NOTIFICATION_CLICK",
                                    orderId: orderDoc.id,
                                    companyId: companyId,
                                    type: "ORDER_LATE",
                                },
                            });
                        }
                    }
                }
            }
        }
        console.log("Pending order reminders processed successfully");
    }
    catch (error) {
        console.error("Error processing pending order reminders:", error);
    }
});
//# sourceMappingURL=onPendingOrderReminder.js.map