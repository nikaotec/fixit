"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.onExecutionFinalized = void 0;
const firestore_1 = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");
const pdfHelper_1 = require("./pdfHelper");
exports.onExecutionFinalized = (0, firestore_1.onDocumentUpdated)("companies/{companyId}/serviceOrders/{orderId}/executions/{execId}", async (event) => {
    const newData = event.data?.after.data();
    const previousData = event.data?.before.data();
    if (!newData || !previousData)
        return;
    // Trigger only if status changed to COMPLETED
    if (newData.status === "COMPLETED" && previousData.status !== "COMPLETED") {
        const db = admin.firestore();
        const companyId = event.params.companyId;
        // 1. Find Company Manager (assuming ownerId or searching users by companyId + role)
        const usersSnap = await db.collection("users")
            .where("companyId", "==", companyId)
            .where("role", "==", "ADMIN")
            .limit(5)
            .get();
        if (usersSnap.empty) {
            console.log(`No managers found for company ${companyId}`);
            return;
        }
        const techName = newData.technicianName || "Um técnico";
        const title = "OS Finalizada";
        const body = `A OS ${event.params.orderId.substring(0, 6).toUpperCase()} foi concluída por ${techName}`;
        // 2. Notify all found managers
        const notifications = usersSnap.docs.map(async (doc) => {
            const managerData = doc.data();
            const fcmToken = managerData.fcmToken;
            if (fcmToken) {
                const message = {
                    notification: { title, body },
                    token: fcmToken,
                    data: {
                        click_action: "FLUTTER_NOTIFICATION_CLICK",
                        orderId: event.params.orderId,
                        executionId: event.params.execId,
                    },
                };
                try {
                    await admin.messaging().send(message);
                }
                catch (e) {
                    console.error(`Error sending to manager ${doc.id}:`, e);
                }
            }
            // --- PDF Generation logic ---
            let pdfUrl = "";
            try {
                pdfUrl = await (0, pdfHelper_1.generateAndUploadExecutionPdf)(companyId, event.params.orderId, event.params.execId, newData);
                // Salvar a URL do PDF no documento da execução
                await db.doc(`companies/${companyId}/serviceOrders/${event.params.orderId}/executions/${event.params.execId}`).update({
                    reportPdfUrl: pdfUrl
                });
            }
            catch (err) {
                console.error("Failed to generate PDF summary:", err);
            }
            // Save to notification collection
            return db.collection("notifications").add({
                userId: doc.id,
                title,
                body,
                pdfUrl,
                read: false,
                createdAt: admin.firestore.FieldValue.serverTimestamp(),
                type: "EXECUTION_COMPLETED",
                relatedId: event.params.orderId,
            });
        });
        await Promise.all(notifications);
    }
});
//# sourceMappingURL=onExecutionFinalized.js.map