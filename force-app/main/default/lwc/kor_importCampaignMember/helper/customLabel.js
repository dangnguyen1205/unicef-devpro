const lbImportCase = 'Import Case';
const lbImportCase_ko = '비후원자 리스트 업로드';

const msgFileMissing = 'Please upload your file';
const msgFileMissing_ko = '파일을 업로드 해주세요';

const msgNoData = 'There is no data to upload';
const msgNoData_ko = '파일을 업로드 해주세요';

const msgFileUploaded = 'File uploaded.';
const msgFileUploaded_ko = '파일이 업로드되었습니다.';

const msgConfirmImport = 'Would you like to create a list of non-sponsors?';
const msgConfirmImport_ko = '비후원자 리스트를 생성하시겠습니까?';

const msgImportSuccess = 'Import successfully';
const msgImportSuccess_ko = '파일을 업로드 해주세요';

const msgReviewErrorTryAgain = 'Please review these errors and try again';
const msgReviewErrorTryAgain_ko = '오류를 확인하시고 다시 시도해 주세요.';

const msgReviewErrorOnFields = 'Please check the format of the birthdate, phone number, and email, correct them, and upload the file again.';
const msgReviewErrorOnFields_ko = '년월일/전화번호/이메일 형식을 확인 후 수정하여 다시 업로드하세요.';

const lbDownloadTemplate = 'Download Template';
const lbDownloadTemplate_ko = '템플릿 다운로드';

const lbImport = 'Upload';
const lbImport_ko = '업로드';

const lbError = 'Error';
const lbError_ko = '오류';

const lbSuccess = 'Success';
const lbSuccess_ko = '성공';

const lbTotal = 'Total:';
const lbTotal_ko = '오류 건수:';

const commonLabels_en = {
    lbImportCase: lbImportCase,
    msgFileMissing: msgFileMissing,
    msgNoData: msgNoData,
    msgImportSuccess: msgImportSuccess,
    msgReviewErrorTryAgain: msgReviewErrorTryAgain,
    msgFileUploaded: msgFileUploaded,
    msgConfirmImport: msgConfirmImport,
    msgReviewErrorOnFields: msgReviewErrorOnFields,
    lbDownloadTemplate: lbDownloadTemplate,
    lbImport: lbImport,
    lbError: lbError,
    lbSuccess: lbSuccess,
    lbTotal: lbTotal,
}

const commonLabels_kr = {
    lbImportCase: lbImportCase_ko,
    msgFileMissing: msgFileMissing_ko,
    msgNoData: msgNoData_ko,
    msgImportSuccess: msgImportSuccess_ko,
    msgReviewErrorTryAgain: msgReviewErrorTryAgain_ko,
    msgFileUploaded: msgFileUploaded_ko,
    msgConfirmImport: msgConfirmImport_ko,
    msgReviewErrorOnFields: msgReviewErrorOnFields_ko,
    lbDownloadTemplate: lbDownloadTemplate_ko,
    lbImport: lbImport_ko,
    lbError: lbError_ko,
    lbSuccess: lbSuccess_ko,
    lbTotal: lbTotal_ko,
}

const Languages = Object.freeze({
    English: 'English',
    Korean: 'Korean',
});

const Language = Languages.Korean;
const customLabels = (Language === Languages.English)? commonLabels_en : commonLabels_kr;

export { customLabels };