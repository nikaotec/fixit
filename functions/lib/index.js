"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.calculateMTBF = exports.onPendingOrderReminder = exports.onExecutionFinalized = exports.onUserNotificationCreated = exports.onOrderAssigned = void 0;
const admin = require("firebase-admin");
admin.initializeApp();
var onOrderAssigned_1 = require("./notifications/onOrderAssigned");
Object.defineProperty(exports, "onOrderAssigned", { enumerable: true, get: function () { return onOrderAssigned_1.onOrderAssigned; } });
var onUserNotificationCreated_1 = require("./notifications/onUserNotificationCreated");
Object.defineProperty(exports, "onUserNotificationCreated", { enumerable: true, get: function () { return onUserNotificationCreated_1.onUserNotificationCreated; } });
var onExecutionFinalized_1 = require("./notifications/onExecutionFinalized");
Object.defineProperty(exports, "onExecutionFinalized", { enumerable: true, get: function () { return onExecutionFinalized_1.onExecutionFinalized; } });
var onPendingOrderReminder_1 = require("./notifications/onPendingOrderReminder");
Object.defineProperty(exports, "onPendingOrderReminder", { enumerable: true, get: function () { return onPendingOrderReminder_1.onPendingOrderReminder; } });
var calculateMTBF_1 = require("./analytics/calculateMTBF");
Object.defineProperty(exports, "calculateMTBF", { enumerable: true, get: function () { return calculateMTBF_1.calculateMTBF; } });
//# sourceMappingURL=index.js.map