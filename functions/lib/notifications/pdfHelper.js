"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.generateAndUploadExecutionPdf = generateAndUploadExecutionPdf;
const admin = require("firebase-admin");
const PDFDocument = require("pdfkit");
/**
 * Generates a PDF summary for a completed execution and uploads it to Firebase Storage.
 * Returns the public URL of the uploaded PDF.
 */
async function generateAndUploadExecutionPdf(companyId, orderId, execId, executionData) {
    return new Promise((resolve, reject) => {
        try {
            const doc = new PDFDocument({ margin: 50 });
            const buffers = [];
            doc.on("data", buffers.push.bind(buffers));
            doc.on("end", async () => {
                const pdfData = Buffer.concat(buffers);
                // Upload to Firebase Storage
                const bucket = admin.storage().bucket();
                const filePath = `companies/${companyId}/executions/${execId}/summary.pdf`;
                const file = bucket.file(filePath);
                await file.save(pdfData, {
                    metadata: {
                        contentType: "application/pdf"
                    }
                });
                // In firebase-admin, to get a long-lived download URL quickly we can use getSignedUrl
                // But for a public URL if the bucket is public, we can just construct it.
                // Let's make it public for simplicity or use getSignedUrl with a long expiry.
                const [url] = await file.getSignedUrl({
                    action: "read",
                    expires: "03-01-2500" // far future
                });
                resolve(url);
            });
            // --- PDF Content Generation ---
            doc.fontSize(20).text("Relatório de Conclusão de OS", { align: "center" });
            doc.moveDown();
            doc.fontSize(12).text(`Empresa UUID: ${companyId}`);
            doc.text(`Ordem de Serviço: ${orderId}`);
            doc.text(`Execução ID: ${execId}`);
            doc.text(`Técnico: ${executionData.technicianName || "N/A"}`);
            doc.text(`Data de Conclusão: ${new Date().toLocaleDateString("pt-BR")}`);
            doc.moveDown();
            doc.fontSize(14).text("Resumo do Checklist", { underline: true });
            doc.moveDown(0.5);
            const checklistItems = executionData.checklistItems || [];
            if (checklistItems.length === 0) {
                doc.fontSize(10).text("Nenhum item de checklist.");
            }
            else {
                checklistItems.forEach((item, index) => {
                    const status = item.done ? "[ X ]" : "[   ]";
                    doc.fontSize(10).text(`${status} ${item.descricao || "Item " + (index + 1)}`);
                    if (item.observation) {
                        doc.fillColor("grey").text(`      Obs: ${item.observation}`);
                    }
                });
            }
            doc.moveDown();
            if (executionData.problemDescription) {
                doc.fontSize(14).fillColor("black").text("Descrição do Problema", { underline: true });
                doc.fontSize(10).text(executionData.problemDescription);
                doc.moveDown();
            }
            if (executionData.signatureUrl) {
                doc.fontSize(14).fillColor("black").text("Assinatura Registrada", { underline: true });
                doc.fontSize(10).fillColor("blue").text(executionData.signatureUrl, { link: executionData.signatureUrl });
            }
            doc.end();
        }
        catch (error) {
            reject(error);
        }
    });
}
//# sourceMappingURL=pdfHelper.js.map