const msgDuplicateMessage = "We found {0} potential duplicates of this Contact.";
const msgDuplicateMessage_kr = "We found {0} potential duplicates of this Contact.";

const msgMergeGuide1 = "To merge duplicates, choose up to {0} contacts. Then click Next and choose the fields to keep.";
const msgMergeGuide1_kr = "To merge duplicates, choose up to {0} contacts. Then click Next and choose the fields to keep.";

const msgMergeGuide2 = "You've chosen the maximum {0} contacts. To merge them, click Next and choose the fields to keep.";
const msgMergeGuide2_kr = "You've chosen the maximum {0} contacts. To merge them, click Next and choose the fields to keep.";

const lbViewDuplicates = "View Duplicates";
const lbViewDuplicates_kr = "View Duplicates";

const lbError = "Error";
const lbError_kr = "Error";

const lbSuccess = "Success";
const lbSuccess_kr = "Success";

const lbSelectAll = "Select All";
const lbSelectAll_kr = "Select All";

const lbPrincipalRecord = "Principal Record";
const lbPrincipalRecord_kr = "Principal Record";

const lbUseAsPrincipal = "Use as principal";
const lbUseAsPrincipal_kr = "Use as principal";

const lbPotentialDuplicate = "Potential Duplicate Records";
const lbPotentialDuplicate_kr = "Potential Duplicate Records";

const lbViewDuplicatesStep = "View Duplicates";
const lbViewDuplicatesStep_kr = "View Duplicates";

const lbCompareRecordsStep = "Compare Records";
const lbCompareRecordsStep_kr = "Compare Records";

const lbConfirmMergeStep = "Confirm Merging";
const lbConfirmMergeStep_kr = "Confirm Merging";

const msgCompareDetail = "When you merge, the principal record is updated with the values you choose, and relationships to other items are shifted to the principal record.";
const msgCompareDetail_kr = "When you merge, the principal record is updated with the values you choose, and relationships to other items are shifted to the principal record.";

const msgMergeDetail = "We're ready to merge these records.";
const msgMergeDetail_kr = "We're ready to merge these records.";

const msgCantUndoMerge = "You're about to merge these contacts. You can't undo merging.";
const msgCantUndoMerge_kr = "You're about to merge these contacts. You can't undo merging.";

const msgDuplicateMessageToast = "It looks as if duplicates exist for this Contact.";
const msgDuplicateMessageToast_kr = "It looks as if duplicates exist for this Contact.";

const labels_en = {
    msgDuplicateMessage: msgDuplicateMessage,
    msgMergeGuide1: msgMergeGuide1,
    msgMergeGuide2: msgMergeGuide2,
    lbViewDuplicates: lbViewDuplicates,
    lbError: lbError,
    lbSuccess: lbSuccess,
    lbSelectAll: lbSelectAll,
    lbPrincipalRecord: lbPrincipalRecord,
    lbUseAsPrincipal: lbUseAsPrincipal,
    lbPotentialDuplicate: lbPotentialDuplicate,
    lbViewDuplicatesStep: lbViewDuplicatesStep,
    lbCompareRecordsStep: lbCompareRecordsStep,
    lbConfirmMergeStep: lbConfirmMergeStep,
    msgCompareDetail: msgCompareDetail,
    msgMergeDetail: msgMergeDetail,
    msgCantUndoMerge: msgCantUndoMerge,
    msgDuplicateMessageToast: msgDuplicateMessageToast,
}

const labels_kr = {
    msgDuplicateMessage: msgDuplicateMessage_kr,
    msgMergeGuide1: msgMergeGuide1_kr,
    msgMergeGuide2: msgMergeGuide2_kr,
    lbViewDuplicates: lbViewDuplicates_kr,
    lbError: lbError_kr,
    lbSuccess: lbSuccess_kr,
    lbSelectAll: lbSelectAll_kr,
    lbPrincipalRecord: lbPrincipalRecord_kr,
    lbUseAsPrincipal: lbUseAsPrincipal_kr,
    lbPotentialDuplicate: lbPotentialDuplicate_kr,
    lbViewDuplicatesStep: lbViewDuplicatesStep_kr,
    lbCompareRecordsStep: lbCompareRecordsStep_kr,
    lbConfirmMergeStep: lbConfirmMergeStep_kr,
    msgCompareDetail: msgCompareDetail_kr,
    msgMergeDetail: msgMergeDetail_kr,
    msgCantUndoMerge: msgCantUndoMerge_kr,
    msgDuplicateMessageToast: msgDuplicateMessageToast_kr,
}

const Languages = Object.freeze({
    English: 'English',
    Korean: 'Korean',
});

const Language = Languages.Korean;
const labels = (Language === Languages.English)? labels_en : labels_kr;

export { labels };