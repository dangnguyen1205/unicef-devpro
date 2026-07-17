import lang from "@salesforce/i18n/lang"

const lbHeader = 'Inbound Evaluation';
const lbHeader_kr = '인바운드 평가표';

const lbStandard = 'Inbound-Standard Table';
const lbStandard_kr = '기준표';

const lbGlobal = 'Inbound-Global UNICEF';
const lbGlobal_kr = '유니세프 글로벌';

const lbCancel = 'Cancel';
const lbCancel_kr = '취소';

const lbConfirm = 'Confirm';
const lbConfirm_kr = '확인';

const lbSave = 'Save';
const lbSave_kr = '저장';

const lbBack = 'Back';
const lbBack_kr = '닫기';

const lbNext = 'Next';
const lbNext_kr = '다음';

const lbError = 'Error';
const lbError_kr = '오류';

const lbSuccess = 'Success';
const lbSuccess_kr = '성공';

const lbTotal = 'Total';
const lbTotal_kr = '합계';

const lbConfirmMessage = `There's something missing from your evaluation. Would you like to save it?`;
const lbConfirmMessage_kr = '평가 항목을 놓친 부분이 있습니다. 저장하시겠습니까?';

const lbOverallEvaluation = 'Overall evaluation';
const lbOverallEvaluation_kr = '전반적인 평가';

const labels_en = {
    lbHeader: lbHeader,
    lbStandard: lbStandard,
    lbGlobal: lbGlobal,
    lbNext: lbNext,
    lbBack: lbBack,
    lbCancel: lbCancel,
    lbConfirm: lbConfirm,
    lbSave: lbSave,
    lbError: lbError,
    lbSuccess: lbSuccess,
    lbTotal: lbTotal,
    lbOverallEvaluation: lbOverallEvaluation,
    lbConfirmMessage: lbConfirmMessage,
}

const labels_kr = {
    lbHeader: lbHeader_kr,
    lbCancel: lbCancel_kr,
    lbConfirm: lbConfirm_kr,
    lbSave: lbSave_kr,
    lbError: lbError_kr,
    lbSuccess: lbSuccess_kr,
    lbTotal: lbTotal_kr,
    lbOverallEvaluation: lbOverallEvaluation_kr,
    lbStandard: lbStandard_kr,
    lbGlobal: lbGlobal_kr,
    lbNext: lbNext_kr,
    lbBack: lbBack_kr,
    lbConfirmMessage: lbConfirmMessage_kr,
    
}

const Languages = Object.freeze({
    English: 'en-US',
    Korean: 'ko',
});

const Language = Languages.Korean;
const labels = (lang === Languages.English)? labels_en : labels_kr;

export { labels };