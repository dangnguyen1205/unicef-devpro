const lbCanCel_en = 'Cancel';
const lbCanCel_ko = 'Cancel';

const lbUpload_en = 'Upload';
const lbUpload_ko = 'Upload';

const lbError_en = 'Error';
const lbError_ko = 'Error';

const lbSuccess_en = 'Success';
const lbSuccess_ko = 'Success';

const lbNASFileUploadHeader_en = 'NAS File Upload';
const lbNASFileUploadHeader_ko = 'NAS File Upload';

const lbFileName_en = 'File Name:';
const lbFileName_ko = 'File Name:';

const lbFileSize_en = 'File Size:';
const lbFileSize_ko = 'File Size:';

const msgFileUploadSuccess_en = 'File Uploaded!';
const msgFileUploadSuccess_ko = 'File Uploaded!';

const msgSuccessCreateFile_en = 'File has been created on NAS';
const msgSuccessCreateFile_ko = 'File has been created on NAS';

const msgFileSizeExceeded_en = 'The file size exceeds the maximum size limit (300KB)';
const msgFileSizeExceeded_ko = '파일 크기가 최대 허용 용량(300KB)을 초과했습니다.';

const msgFileTypeNotValid_en = 'The file formats that can be registered are "jpg, jpeg, pdf, mp3, wav, wma"';
const msgFileTypeNotValid_ko = '등록가능한 파일 규격은 "jpg, jpeg, pdf, mp3, wav, wma"';

const msgUploadHelpText_en = '등록가능한 파일 규격은 "jpg, jpeg, pdf, mp3, wav, wma" 입니다. 등록가능한 파일 크기는 최대 300KB입니다.';
const msgUploadHelpText_ko = '등록가능한 파일 규격은 "jpg, jpeg, pdf, mp3, wav, wma" 입니다. 등록가능한 파일 크기는 최대 300KB입니다.';

const msgVerifyAccount_en = '계좌 검증을 진행한 후, 증빙파일을 업로드해주세요.';
const msgVerifyAccount_ko = '계좌 검증을 진행한 후, 증빙파일을 업로드해주세요.';

const commonLabels_en = {
    lbCancel: lbCanCel_en,
    lbUpload: lbUpload_en,
    lbError: lbError_en,
    lbSuccess: lbSuccess_en,
    lbNASFileUploadHeader: lbNASFileUploadHeader_en,
    lbFileName: lbFileName_en,
    lbFileSize: lbFileSize_en,
    msgFileUploadSuccess: msgFileUploadSuccess_en,
    msgSuccessCreateFile: msgSuccessCreateFile_en,
    msgFileSizeExceeded: msgFileSizeExceeded_en,
    msgFileTypeNotValid: msgFileTypeNotValid_en,
    msgUploadHelpText: msgUploadHelpText_en,
    msgVerifyAccount: msgVerifyAccount_en,
}

const commonLabels_ko = {
    lbCancel: lbCanCel_ko,
    lbUpload: lbUpload_ko,
    lbError: lbError_ko,
    lbSuccess: lbSuccess_ko,
    lbNASFileUploadHeader: lbNASFileUploadHeader_ko,
    lbFileName: lbFileName_ko,
    lbFileSize: lbFileSize_ko,
    msgFileUploadSuccess: msgFileUploadSuccess_ko,
    msgSuccessCreateFile: msgSuccessCreateFile_ko,
    msgFileSizeExceeded: msgFileSizeExceeded_ko,
    msgFileTypeNotValid: msgFileTypeNotValid_ko,
    msgUploadHelpText: msgUploadHelpText_ko,
    msgVerifyAccount: msgVerifyAccount_ko,

}

const Languages = Object.freeze({
    English: 'English',
    Korean: 'Korean',
});

const Language = Languages.English;
const commonLabels = (Language === Languages.English)? commonLabels_en : commonLabels_ko;

export { commonLabels };