'use strict';

// Keep your existing admin.initializeApp() and other exports.
// Replace only the current Union payout export block with this block.

const unionSystem = require('./wallet_withdraw_union_bulk_patch');

exports.createWithdrawRequest = unionSystem.createWithdrawRequest;
exports.savePayoutMethod = unionSystem.savePayoutMethod;
exports.deletePayoutMethod = unionSystem.deletePayoutMethod;
exports.setDefaultPayoutMethod = unionSystem.setDefaultPayoutMethod;

exports.adminApproveWithdraw = unionSystem.adminApproveBulkWithdraw;
exports.adminRejectWithdraw = unionSystem.adminRejectBulkWithdraw;
exports.adminGenerateUnionBulkFile = unionSystem.adminGenerateUnionBulkFile;
exports.adminImportUnionBankReply = unionSystem.adminImportUnionBankReply;
exports.adminGetBeneficiarySummary = unionSystem.adminGetBeneficiarySummary;
exports.adminMigrateLegacyPayoutMethods =
    unionSystem.adminMigrateLegacyPayoutMethods;
