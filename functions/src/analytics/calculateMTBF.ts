import { onDocumentUpdated } from "firebase-functions/v2/firestore";
import * as admin from "firebase-admin";

export const calculateMTBF = onDocumentUpdated(
    "companies/{companyId}/serviceOrders/{orderId}",
    async (event) => {
        const newData = event.data?.after.data();
        const previousData = event.data?.before.data();

        if (!newData || !previousData) return;

        // Trigger only if status changed to FINALIZADA and it's a CORRETIVA or MANUTENCAO with breaks
        if (newData.status === "FINALIZADA" && previousData.status !== "FINALIZADA") {
            const orderType = newData.tipo || newData.orderType;
            // Assuming breakdown only happens on CORRETIVA
            if (orderType !== "CORRETIVA") {
                return;
            }

            const db = admin.firestore();
            const companyId = event.params.companyId;
            const equipamentoId = newData.equipamentoId;

            if (!equipamentoId) return;

            const equipRef = db.collection("companies").doc(companyId).collection("equipment").doc(equipamentoId);

            await db.runTransaction(async (transaction) => {
                const equipDoc = await transaction.get(equipRef);
                if (!equipDoc.exists) return;

                const equipData = equipDoc.data() || {};
                const currentBreakdowns = equipData.breakdownCount || 0;
                const newBreakdowns = currentBreakdowns + 1;

                // Simple Health Score: reduces by 20 points per breakdown
                let healthScore = equipData.healthScore ?? 100;
                healthScore = Math.max(0, healthScore - 20);

                const updateData: any = {
                    breakdownCount: newBreakdowns,
                    healthScore: healthScore,
                    lastBreakdownDate: admin.firestore.FieldValue.serverTimestamp(),
                };

                transaction.update(equipRef, updateData);

                // If Health Score <= 60, send an alert
                if (healthScore <= 60) {
                    const alertTitle = "Alerta de Saúde do Ativo";
                    const alertBody = `O equipamento ${equipData.nome} está com Health Score baixo (${healthScore} / 100). Sugerida a substituição ou revisão.`;

                    // Create a notification for managers
                    const usersSnap = await db.collection("users")
                        .where("companyId", "==", companyId)
                        .where("role", "==", "ADMIN")
                        .limit(5)
                        .get();

                    usersSnap.docs.forEach((doc) => {
                        const notifRef = db.collection("notifications").doc();
                        transaction.set(notifRef, {
                            userId: doc.id,
                            title: alertTitle,
                            body: alertBody,
                            read: false,
                            createdAt: admin.firestore.FieldValue.serverTimestamp(),
                            type: "HEALTH_SCORE_ALERT",
                            relatedId: equipamentoId,
                        });

                        // Push notification via FCM
                        const fcmToken = doc.data().fcmToken;
                        if (fcmToken) {
                            admin.messaging().send({
                                notification: { title: alertTitle, body: alertBody },
                                token: fcmToken,
                            }).catch(e => console.error("Error sending FCM:", e));
                        }
                    });
                }
            });
        }
    }
);
