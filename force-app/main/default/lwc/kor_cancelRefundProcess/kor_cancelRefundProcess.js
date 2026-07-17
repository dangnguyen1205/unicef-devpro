/**
 * @description : cancel/refund process on KOR_Billing_Deposit_Master__c object
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Jul-22-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Jul-22-2025     thanhdang.nguyen@daeunextier.com    created
 */
import { LightningElement, api, track, wire }               from 'lwc';
import LightningConfirm                                     from 'lightning/confirm';
import { NavigationMixin }                                  from 'lightning/navigation';
import { IsConsoleNavigation, EnclosingTabId, openSubtab}   from "lightning/platformWorkspaceApi";
import { getRecord, getFieldValue, getFieldDisplayValue }   from 'lightning/uiRecordApi';
import { getRelatedListRecords }                            from 'lightning/uiRelatedListApi';
import userId                                               from '@salesforce/user/Id';

// apex
import handleCancelRefundProcess from "@salesforce/apex/KOR_CancelRefundProcessCtrl.handleCancelRefundProcess";

// helper
import { getErrorMessage, dispatchToast } from './toast';
// dispatchToast('title', getErrorMessage(error), null, 'error', 'dismissible', this); // dismissible, pester, sticky

// schema KOR_Billing_Deposit_Master__c
import BDM_FIELD_PAYMENT_METHOD                     from "@salesforce/schema/KOR_Billing_Deposit_Master__c.Payment_Method__c";
import BDM_FIELD_APPROVAL_NUMBER                    from "@salesforce/schema/KOR_Billing_Deposit_Master__c.KOR_Approval_Number__c";
import BDM_FIELD_PAYMENT_REFERENCE                  from "@salesforce/schema/KOR_Billing_Deposit_Master__c.KOR_Payment_Reference__c";
import BDM_FIELD_CANCEL_REFUND_AMOUNT               from "@salesforce/schema/KOR_Billing_Deposit_Master__c.KOR_CancelRefund_Amount__c";
import BDM_FIELD_STATUS                             from "@salesforce/schema/KOR_Billing_Deposit_Master__c.KOR_Status__c";
import BDM_FIELD_REQUEST_REASON                     from "@salesforce/schema/KOR_Billing_Deposit_Master__c.KOR_CancelRefund_Request_Reason__c";
import BDM_FIELD_IS_CANCELREFUND_STATEMENT_RECIEVE  from "@salesforce/schema/KOR_Billing_Deposit_Master__c.KOR_Is_CancelRefund_Statement__c";
import BDM_FIELD_CANCELREFUND_TYPE                  from "@salesforce/schema/KOR_Billing_Deposit_Master__c.KOR_CancelRefund_Type__c";

// schema npe01__OppPayment__c
import PM_FIELD_IS_VALID_CANCELREFUND_PROCESS       from "@salesforce/schema/npe01__OppPayment__c.KOR_fm_is_Valid_for_CancelRefund_Process__c";
import PM_FIELD_OPPORTUNITY                         from "@salesforce/schema/npe01__OppPayment__c.npe01__Opportunity__c";

// schema User
import USER_FIELD_NAME                              from "@salesforce/schema/User.Name";

// schema User
import OPPORTUNITY_FIELD_NAME                       from "@salesforce/schema/Opportunity.Name";

const BILLING_DEPOSIT_MASTER_FIELDS = [
	BDM_FIELD_PAYMENT_METHOD,
    BDM_FIELD_APPROVAL_NUMBER,
    BDM_FIELD_PAYMENT_REFERENCE,
    BDM_FIELD_CANCEL_REFUND_AMOUNT,
    BDM_FIELD_STATUS,
    BDM_FIELD_REQUEST_REASON,
    BDM_FIELD_IS_CANCELREFUND_STATEMENT_RECIEVE,
    BDM_FIELD_CANCELREFUND_TYPE,
];

const PM_FIELD_IS_VALID_CANCELREFUND_PROCESS_STRING = `${PM_FIELD_IS_VALID_CANCELREFUND_PROCESS.objectApiName}.${PM_FIELD_IS_VALID_CANCELREFUND_PROCESS.fieldApiName}`;
const PM_FIELD_OPPORTUNITY_STRING                   = `${PM_FIELD_OPPORTUNITY.objectApiName}.${PM_FIELD_OPPORTUNITY.fieldApiName}`;

const ERROR_MESSAGE_MISSING_REASON = "취소/환불 사유를 입력해주세요. (환불사유서는 요청 이후 생성된 데이터에서 업로드)";
const BILLING_STATUS_VALID_MESSAGE = "상태가 취소/환불 요청 상태가 아닙니다.";
const PAYMENT_STATUS_VALID_MESSAGE = "이미 취소/환불 신청이 완료된 Gift 가 포함되어 있습니다. ";

const BILLING_STATUS_TO_DISABLE_BUTTON = [
    'Request Refund',
    'Failed Refund',
    'Request FinanceTeam',
];

const ERROR_TITLE       = 'Error';
const SUCCESS_TITLE     = 'Success';

export default class Kor_cancelRefundProcess extends NavigationMixin(LightningElement) {

    /* ******************************************************************************************************************************************************* */
    /* ********************************************************************* PROPERTIES ********************************************************************** */
    /* ******************************************************************************************************************************************************* */

    @api recordId;
    @api focusedTabId;
    @api parentTabId;
    missingReasonMessage = ERROR_MESSAGE_MISSING_REASON;
    isPaymentStatusValidForProcess = undefined;
    isBillingStatusValid = undefined;
    donationId;
    donationName = undefined;
    userId = userId;
    userName = '';
    showSpinner = true;
    showValidationMessage = false;
    customStyle;
    totalPaymentCount;

    @track
    recordValue = {
        Payment_Method__c: '',
        KOR_Approval_Number__c: '',
        KOR_Payment_Reference__c: '',
        KOR_CancelRefund_Amount__c: '',
        KOR_Status__c: '',
        KOR_CancelRefund_Request_Reason__c: '',
        KOR_Is_CancelRefund_Statement__c: '',
        KOR_StatusAPI: undefined,
        KOR_CancelRefund_Type__c: '',
    };

    @wire(IsConsoleNavigation)
    isConsoleNavigation;

    @wire(EnclosingTabId)
    realParentTabId;

    /* ******************************************************************************************************************************************************* */
    /* *********************************************************************** GETTERS *********************************************************************** */
    /* ******************************************************************************************************************************************************* */

    get currentDate() {
        return new Date();
    }

    get isValidatedForProcess() {
        return this.isBillingStatusValid && this.isPaymentStatusValidForProcess;
    }

    get isDisableProcessButton() {
        return !this.isValidatedForProcess;
    }

    get showDonationLink() {
        return this.isBillingStatusValid;
    }

    get validationErrorMessage() {
        const billingStatusValidMessage = this.isBillingStatusValid ? '' : BILLING_STATUS_VALID_MESSAGE;
        const paymentStatusValidMessage = this.isPaymentStatusValidForProcess ? '' : PAYMENT_STATUS_VALID_MESSAGE;

        // prioritize error message of billing status first
        return billingStatusValidMessage || paymentStatusValidMessage;
    }

    // get detail record's field values
    @wire(getRecord, { recordId: '$recordId', fields: BILLING_DEPOSIT_MASTER_FIELDS })
    wiredRecord({ error, data }) {
        if (data) {
            BILLING_DEPOSIT_MASTER_FIELDS.forEach((field) => {
                let fieldValue = getFieldValue(data, field);
                let fieldDisplayValue = getFieldDisplayValue(data, field);

                // prioritize display value over raw value
                this.recordValue[field.fieldApiName] = fieldDisplayValue || fieldValue;
            });

            // prioritize raw value over display value
            this.recordValue.KOR_StatusAPI                      = getFieldValue(data, BDM_FIELD_STATUS);
            this.recordValue.KOR_CancelRefund_Type__c           = getFieldValue(data, BDM_FIELD_CANCELREFUND_TYPE);
            this.recordValue.KOR_Is_CancelRefund_Statement__c   = getFieldValue(data, BDM_FIELD_IS_CANCELREFUND_STATEMENT_RECIEVE);

            this.isBillingStatusValid = BILLING_STATUS_TO_DISABLE_BUTTON.includes(this.recordValue.KOR_StatusAPI);
            this.showValidationErrorMessage();
        } else if (error) {
            this.showSpinner = false;
            dispatchToast(ERROR_TITLE, getErrorMessage(error), null, 'error', 'dismissible', this);
        }
    }

    // get Payments__r related list of context record
    @wire(getRelatedListRecords, {parentRecordId: '$recordId', relatedListId: 'Payments__r', fields: [PM_FIELD_IS_VALID_CANCELREFUND_PROCESS_STRING, PM_FIELD_OPPORTUNITY_STRING]})
    getRelatedPayments({ error, data }) {
        if (data) {
            const relatedPayments = data.records;
            this.totalPaymentCount = relatedPayments.length;
            this.isPaymentStatusValidForProcess = relatedPayments.every(
                payment => payment.fields.KOR_fm_is_Valid_for_CancelRefund_Process__c.value === true
            );

            const invalidRecord = relatedPayments.find(
                payment => payment.fields.KOR_fm_is_Valid_for_CancelRefund_Process__c.value === false
            );

            this.donationId = invalidRecord?.fields[PM_FIELD_OPPORTUNITY.fieldApiName].value || relatedPayments[0]?.fields[PM_FIELD_OPPORTUNITY.fieldApiName].value;
            this.showValidationErrorMessage();
        } else if (error) {
            this.showSpinner = false;
            dispatchToast(ERROR_TITLE, getErrorMessage(error), null, 'error', 'dismissible', this);
        }
    }

    // get current user
    @wire(getRecord, { recordId: '$userId', fields: [USER_FIELD_NAME] })
    getUserRecord({ error, data }) {
        if (data) {
            this.userName = data.fields.Name.value;
        } else if (error) {
            this.showSpinner = false;
            dispatchToast(ERROR_TITLE, getErrorMessage(error), null, 'error', 'dismissible', this);
        }
    }

    // get related opportunity
    @wire(getRecord, { recordId: '$donationId', fields: [OPPORTUNITY_FIELD_NAME] })
    getDonationRecord({ error, data }) {
        if (data) {
            this.donationName = data.fields.Name.value;
            this.showValidationErrorMessage();
        } else if (error) {
            dispatchToast(ERROR_TITLE, getErrorMessage(error), null, 'error', 'dismissible', this);
        }
    }

    /* ****************************************************************************************************************************************************** */
    /* ********************************************************************** METHOODS ********************************************************************** */
    /* ****************************************************************************************************************************************************** */

    /**
     * @description : connected callback
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Jul-24-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Jul-24-2025     thanhdang.nguyen@daeunextier.com    created
    */
    connectedCallback() {
        const modalContainer = '.modal-container{width: 50% !important; max-width: none !important;}';
        this.customStyle = document.createElement('style');
        this.customStyle.innerText = modalContainer;
        document.body.appendChild(this.customStyle);
    }

    /**
     * @description : disconnected callback
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Jul-24-2025
    */
    disconnectedCallback() {
        document.body.removeChild(this.customStyle);
    }

    /**
     * @description : handle processButton clicked
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Jul-22-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Jul-22-2025     thanhdang.nguyen@daeunextier.com    created
    */
    async handleProcessButton(event) {
        try {
            const reasonInput = this.refs.cancelReasonInput;        // get input-reason element
            const isReasonFilled = reasonInput.checkValidity();     // check input-reason validity

            // if not valid, stop
            if (!isReasonFilled) {
                reasonInput.reportValidity();
                return;

            // if no document is uploaded to the context record, user need to confirm to keep processing
            } else if (!this.recordValue.KOR_Is_CancelRefund_Statement__c) {
                const isConfirm = await LightningConfirm.open({
                    message: '사유서가 등록되지 않았습니다. 진짜 취소/환불 처리를 진행하시겠습니까?',
                    variant: 'headerless',
                });

                if (!isConfirm) {
                    return;
                }
            }

            const params = {
                billingId: this.recordId,
                reasonInputValue: reasonInput.value,
                cancelRefundType: this.recordValue.KOR_CancelRefund_Type__c
            };

            // handle Cancel/Refund Process
            this.disableClose = true;
            this.showSpinner = true;
            const processResult = await handleCancelRefundProcess(params);
            this.disableClose = false;

            // examinate result and show toast notification
            const toastTitle = processResult.isSuccess ? SUCCESS_TITLE : ERROR_TITLE;
            const toastVariant = processResult.isSuccess ? 'success' : 'error';
            const toastMode = processResult.isSuccess ? 'dismissible' : 'sticky';
            dispatchToast(toastTitle, processResult.resultMessage, null, toastVariant, toastMode, this);
            this.closeQuickActionOnAura(true);

        } catch (error) {
            dispatchToast(ERROR_TITLE, getErrorMessage(error), null, 'error', 'dismissible', this);
        } finally {
            this.showSpinner = false;
        }
    }

    /**
     * @description : show validation error message on init
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Jul-23-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Jul-23-2025     thanhdang.nguyen@daeunextier.com    created
    */
    showValidationErrorMessage() {
        // wait until all related wire services finished
        if (this.isPaymentStatusValidForProcess === undefined || this.recordValue.KOR_StatusAPI === undefined || this.donationName === undefined) {
            return;
        }
        this.showSpinner = false;

        if (!this.isValidatedForProcess) {
            this.showValidationMessage = true;
        }
    }

    /**
     * @description : handle close quick action button
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Jul-23-2025
    */
    handleCloseQuickAction() {
        this.closeQuickActionOnAura(false);
    }

    /**
     * @description : notify aura wrapper for closing quick action
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Jul-25-2025
    */
    closeQuickActionOnAura(isRefreshView) {
        const customEvent = new CustomEvent('closequickaction', {
														detail: { isRefreshView: isRefreshView },
												});
        this.dispatchEvent(customEvent);
    }

    /**
     * @description : open donation record
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Jul-25-2025
    */
    navigateToDonation() {
        this.navigateToRecord(this.donationId, this.donationName);
    }

    /**
     * @description : open record in subtab in console app
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Jul-24-2025
    */
    navigateToRecord(targetId, subtabLabel) {
        try {
            const parentTabId = this.parentTabId || this.focusedTabId;

            // in console app
            if (this.isConsoleNavigation) {
                openSubtab(parentTabId, {
                    recordId: targetId,
                    label: subtabLabel,
                    focus: true,
                }).catch(error => {
                    dispatchToast(ERROR_TITLE, error, null, 'error', 'dismissible', this);
                });

            // in standard app
            } else {
                this[NavigationMixin.Navigate]({
                    type: 'standard__recordPage',
                    attributes: {
                        recordId: targetId,
                        actionName: 'view'
                    }
                });
            }
        } catch (error) {
            dispatchToast(ERROR_TITLE, getErrorMessage(error), null, 'error', 'dismissible', this);
        }
    }
}