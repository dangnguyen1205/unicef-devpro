import { LightningElement, api, wire } from 'lwc';
import validateAndProcess from '@salesforce/apex/KOR_BusinessNumberValidationController.validateAndProcess';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import { CloseActionScreenEvent } from 'lightning/actions';
import { getRecord } from 'lightning/uiRecordApi';

export default class KorUpdateBusinessNum extends LightningElement {
    @api recordId;

    businessNumber = '';
    existingBusinessNumber = '';

    @wire(getRecord, { recordId: '$recordId', fields: 'Contact.KOR_Business_Number__c' })
    wiredContact({ error, data }) {
        if (data) {
          this.existingBusinessNumber = data.fields.KOR_Business_Number__c.value || '';
        } else if (error) {
          console.error('Error fetching record: ', error);
        }
    }

    // 입력값 변경 처리 및 유효성 검사
    handleChange(event) {
        this.businessNumber = event.detail.value?.trim();
        const input = event.target;

        const cleanNumber = this.businessNumber.replace(/[^0-9]/g, '');
        const existingCleanNumber = this.existingBusinessNumber?.replace(/[^0-9]/g, '');

        const isEmpty = !cleanNumber;
        const isSame = cleanNumber === existingCleanNumber;
        const isInvalidLength = !(cleanNumber.length === 10 || cleanNumber.length === 13);

        if (isEmpty) {
            input.setCustomValidity('');
        } else if (isSame) {
            input.setCustomValidity('입력한 사업자등록번호가 기존과 동일합니다.');
        } else if (isInvalidLength) {
            input.setCustomValidity('사업자등록번호는 숫자 기준으로 10자리 또는 13자리여야 합니다.');
        } else {
            input.setCustomValidity('');
        }

        input.reportValidity();
    }

    // 취소 버튼
    handleCancel() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    // 저장 버튼
    handleSave() {
        const cleanNumber = this.businessNumber?.replace(/[^0-9]/g, '') || '';
        const existingCleanNumber = this.existingBusinessNumber?.replace(/[^0-9]/g, '') || '';

        if (!cleanNumber || cleanNumber === existingCleanNumber) {
            this.showToast('오류', '기존과 동일한 사업자등록번호이거나 값이 비어 있습니다.', 'error');
            return;
        }

        validateAndProcess({
            contactId: this.recordId,
            businessNumber: cleanNumber
        })
            .then(() => {
                this.showToast('처리 요청됨', '유효성 검증 요청 완료. 새로고침하여 결과를 확인해주세요.', 'success');
                this.dispatchEvent(new CloseActionScreenEvent());
            })
            .catch(error => {
                this.showToast('오류 발생', error.body?.message || '처리 중 오류가 발생했습니다.', 'error');
            });
    }

    // 토스트 메시지
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}