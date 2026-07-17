const lbError = 'Error';
const lbError_ko = '에러';

const lbSuccess = 'Success';
const lbSuccess_ko = '성공';

const lbSearch = 'Search';
const lbSearch_ko = '검색';

const lbDeposit = 'Deposit';
const lbDeposit_ko = '입금';

const msgNoRecordFound = 'No records were found. Please check your input and try again.';
const msgNoRecordFound_ko = '검색 결과가 없습니다. 입력한 내용을 확인하고 다시 시도해주세요.';

const msgSearchStringLengthValidation = 'Value must be at least 2 characters long.';
const msgSearchStringLengthValidation_ko = '2자 이상 입력해 주세요.';

const msgConfirmDeposit = 'Are you sure you want to proceed with the deposit?';
const msgConfirmDeposit_ko = '입금하시겠습니까? 진행하시겠어요?';

const msgNotVerifiedForDeposit = 'Unable to deposit.';
const msgNotVerifiedForDeposit_ko = '입금할 수 없습니다.';

const msgDepositSuccessful = 'Deposit was successful.';
const msgDepositSuccessful_ko = '입금이 성공적으로 완료되었습니다.';

// const msgMoreThanOneGift = 'Multiple records were found matching the input criteria.';
// const msgMoreThanOneGift_ko = '	입력한 조건과 일치하는 여러 개의 레코드가 발견되었습니다.';

const commonLabels_en = {
    lbError: lbError,
    lbSuccess: lbSuccess,
    lbSearch: lbSearch,
    lbDeposit: lbDeposit,
    msgNoRecordFound: msgNoRecordFound,
    msgSearchStringLengthValidation: msgSearchStringLengthValidation,
    msgConfirmDeposit: msgConfirmDeposit,
    msgNotVerifiedForDeposit: msgNotVerifiedForDeposit,
    msgDepositSuccessful: msgDepositSuccessful,
    // msgMoreThanOneGift: msgMoreThanOneGift,
 }

const commonLabels_kr = {
    lbError: lbError_ko,
    lbSuccess: lbSuccess_ko,
    lbSearch: lbSearch_ko,
    lbDeposit: lbDeposit_ko,
    msgNoRecordFound: msgNoRecordFound_ko,
    msgSearchStringLengthValidation: msgSearchStringLengthValidation_ko,
    msgConfirmDeposit: msgConfirmDeposit_ko,
    msgNotVerifiedForDeposit: msgNotVerifiedForDeposit_ko,
    msgDepositSuccessful: msgDepositSuccessful_ko,
    // msgMoreThanOneGift: msgMoreThanOneGift_ko,
}

const Languages = Object.freeze({
    English: 'English',
    Korean: 'Korean',
});

const Language = Languages.English;
const labels = (Language === Languages.English)? commonLabels_en : commonLabels_kr;

export { labels };