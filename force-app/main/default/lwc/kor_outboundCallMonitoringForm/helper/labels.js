import lang from "@salesforce/i18n/lang"

const lbHeader = 'UNICEF Outbound Call Quality Assessment';
const lbHeader_kr = '유니세프 아웃바운드  통화품질 평가표';

const lbCancel = 'Cancel';
const lbCancel_kr = '취소';

const lbSave = 'Save';
const lbSave_kr = '저장';

const lbConfirm = 'Confirm';
const lbConfirm_kr = '확인';

const lbError = 'Error';
const lbError_kr = '오류';

const lbSuccess = 'Success';
const lbSuccess_kr = '성공';

const lbTotal = 'Total';
const lbTotal_kr = '합계';

const lbOverallEvaluation = 'Overall evaluation';
const lbOverallEvaluation_kr = '전반적인 평가';

const lbConfirmMessage = `There's something missing from your evaluation. Would you like to save it?`;
const lbConfirmMessage_kr = '평가 항목 중 놓친 부분이 있습니다. 그대로 저장하시겠습니까?';

const labels_en = {
    lbHeader: lbHeader,
    lbCancel: lbCancel,
    lbSave: lbSave,
    lbConfirm: lbConfirm,
    lbError: lbError,
    lbSuccess: lbSuccess,
    lbTotal: lbTotal,
    lbOverallEvaluation: lbOverallEvaluation,
    lbConfirmMessage: lbConfirmMessage,
}

const labels_kr = {
    lbHeader: lbHeader_kr,
    lbCancel: lbCancel_kr,
    lbSave: lbSave_kr,
    lbConfirm: lbConfirm_kr,
    lbError: lbError_kr,
    lbSuccess: lbSuccess_kr,
    lbTotal: lbTotal_kr,
    lbOverallEvaluation: lbOverallEvaluation_kr,
    lbConfirmMessage: lbConfirmMessage_kr,
}

const LANGUAGE_MAP = Object.freeze({
    'en-US':    labels_en,
    'ko':       labels_kr,
});

const USER_LANGUAGE = lang;
const labels = LANGUAGE_MAP[USER_LANGUAGE] || labels_en; // fallback to English

export { labels };