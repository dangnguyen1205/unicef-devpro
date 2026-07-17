const lbAssignVAHeader = 'Assign Virtual Account';
const lbAssignVAHeader_ko = '가상계좌 부여';

const lbAssignedVA = 'Assigned VA(s)';
const lbAssignedVA_ko = '할당된 가상 계좌';

const lbSelectBankCode = 'Select Bank Code';
const lbSelectBankCode_ko = '은행 코드 선택';

const msgNoAvailableAccount = 'No available Virtual Account of the selected bank';
const msgNoAvailableAccount_ko = '선택한 은행의 사용 가능한 가상 계좌가 없습니다.';

const lbCancel = 'Cancel';
const lbCancel_ko = '취소';

const lbAssign = 'Assign';
const lbAssign_ko = '할당';

const lbError = 'Error';
const lbError_ko = '오류';

const lbSuccess = 'Success';
const lbSuccess_ko = '성공';

const msgMax1AccountOnSameBank = 'A supporter cannot be issued more than one virtual account from the same bank.';
const msgMax1AccountOnSameBank_ko = '서포터는 동일한 은행에서 두 개 이상의 가상 계좌를 발급받을 수 없습니다.';

const msgAssignAccountSuccess = 'Successfully assign virtual account';
const msgAssignAccountSuccess_ko = '가상 계좌 할당 완료';

const commonLabels_en = {
    lbAssignVAHeader: lbAssignVAHeader,
    lbAssignedVA: lbAssignedVA,
    lbCancel: lbCancel,
    lbSelectBankCode: lbSelectBankCode,
    lbAssign: lbAssign,
    lbError: lbError,
    lbSuccess: lbSuccess,
    msgMax1AccountOnSameBank: msgMax1AccountOnSameBank,
    msgAssignAccountSuccess: msgAssignAccountSuccess,
    msgNoAvailableAccount: msgNoAvailableAccount,
}

const commonLabels_kr = {
    lbAssignVAHeader: lbAssignVAHeader_ko,
    lbAssignedVA: lbAssignedVA_ko,
    lbCancel: lbCancel_ko,
    lbSelectBankCode: lbSelectBankCode_ko,
    lbAssign: lbAssign_ko,
    lbError: lbError_ko,
    lbSuccess: lbSuccess_ko,
    msgMax1AccountOnSameBank: msgMax1AccountOnSameBank_ko,
    msgAssignAccountSuccess: msgAssignAccountSuccess_ko,
    msgNoAvailableAccount: msgNoAvailableAccount_ko,
}

const Languages = Object.freeze({
    English: 'English',
    Korean: 'Korean',
});

const Language = Languages.Korean;
const commonLabels = (Language === Languages.English)? commonLabels_en : commonLabels_kr;

export { commonLabels };