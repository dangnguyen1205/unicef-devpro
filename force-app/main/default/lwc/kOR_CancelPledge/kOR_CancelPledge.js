/**
 * Created by daeu.04 on 2025-05-07.
 */
import { LightningElement, wire, api, track } from 'lwc'

import { getObjectInfo } from "lightning/uiObjectInfoApi";
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import { CurrentPageReference } from 'lightning/navigation';
import { CloseActionScreenEvent } from 'lightning/actions';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import RECURRING_DONATION__OBJECT from "@salesforce/schema/npe03__Recurring_Donation__c";
import CANCEL_REASON_FIELD  from '@salesforce/schema/npe03__Recurring_Donation__c.npsp__ClosedReason__c';
import CANCEL_ISSUE_FIELD   from '@salesforce/schema/npe03__Recurring_Donation__c.KOR_Cancel_Issue__c';
import CANCEL_CHANNEL_FIELD from '@salesforce/schema/npe03__Recurring_Donation__c.KOR_Cancel_Channel__c';

/* Apex Method */ 
import apexDoCancelPledge from '@salesforce/apex/KOR_RD_CancelPledgeController.doCancelPledge';   // 후원자 정보 업데이트
import apexGetRecurringDonations from '@salesforce/apex/KOR_RD_CancelPledgeController.getRecurringDonations';   // 유효 정기약정 조회
import apexGetSObjectInfo from '@salesforce/apex/KOR_RD_CancelPledgeController.getSObjectInfo';   // 유효 정기약정 조회

/* Custom Label */
import stgBtnSave from '@salesforce/label/npsp.stgBtnSave';
import commonCancel from '@salesforce/label/npsp.commonCancel';
import stgLabelNone from '@salesforce/label/npsp.stgLabelNone';
import KOR_RD_CancelPledge from '@salesforce/label/c.KOR_RD_CancelPledge';
import KOR_RD_CancelAllPledge from '@salesforce/label/c.KOR_RD_CancelAllPledge';
import KOR_UTIL_ErrorMessage from '@salesforce/label/c.KOR_UTIL_ErrorMessage';
import KOR_UTIL_AllFieldRequire from '@salesforce/label/c.KOR_UTIL_AllFieldRequire';
import KOR_MSG_NonCancelablePledge from '@salesforce/label/c.KOR_MSG_NonCancelablePledge';
import KOR_MSG_NoCancelablePledgeContact from '@salesforce/label/c.KOR_MSG_NoCancelablePledgeContact';
import KOR_MSG_NoCancelablePledgeMandate from '@salesforce/label/c.KOR_MSG_NoCancelablePledgeMandate';
import KOR_MSG_CancelTargetPledgeCount from '@salesforce/label/c.KOR_MSG_CancelTargetPledgeCount';
import KOR_PledgeCancelCompleted from '@salesforce/label/c.KOR_PledgeCancelCompleted';

		
export default class KOR_CancelPledge extends LightningElement {

    @api recordId;
    objectApiName;
    objectLabel;

    isShowSpinner  = true;
    isRendered     = false;
    cancelChannels = []; // 중단 채널
    cancelReasons  = []; // 중단 사유
    cancelIssues   = []; // 중단 이슈
    @track endDate = new Date().toISOString().slice(0, 10);

    relatedRDCount = 0;
    pageReference;

    fieldLabel = {};

    @wire(getObjectInfo, { objectApiName: RECURRING_DONATION__OBJECT })
    objectInfo({error, data}) {
        if(data) {
            this.fieldLabel = {
                  ClosedReason  : data.fields.npsp__ClosedReason__c.label
                , CancelIssue   : data.fields.KOR_Cancel_Issue__c.label
                , CancelChannel : data.fields.KOR_Cancel_Channel__c.label
                , EndDate : data.fields.npsp__EndDate__c.label
            };
            console.log('fieldLabel : ', this.fieldLabel);
        }
    }

    // 현재 Record Page SObject 조회
    @wire(CurrentPageReference)
    pageRef(data){
        if(data.attributes.apiName) {
            this.recordId = data.state.recordId;
            apexGetSObjectInfo({'recordId':this.recordId})
            .then(result => {
                this.objectApiName = result.objectApiName;
                this.objectLabel   = result.objectLabel;
            })
        }
    }
    
    // TODO 변경 필요
    @wire(getPicklistValues, {recordTypeId : '012000000000000AAA', fieldApiName : CANCEL_CHANNEL_FIELD})
    cancelChannelPicklistResults({ error, data }) {
        if(data) {
            this.cancelChannels = data.values;
        }
    };

    @wire(getPicklistValues, {recordTypeId : '012000000000000AAA', fieldApiName : CANCEL_REASON_FIELD})
    cancelReasonPicklistResults({ error, data }) {
        if(data) {
            this.cancelReasons = data.values;
        }
    }

    @wire(getPicklistValues, {recordTypeId : '012000000000000AAA', fieldApiName : CANCEL_ISSUE_FIELD})
    cancelIssuePicklistResults({ error, data }) {
        if(data) {
            this.cancelIssues = [{'label' : stgLabelNone, 'value' : null}, ...data.values];
        }
    };

    connectedCallback() {
        this.retrieveRecurringDonations();
    }

    handleSave(event) {
        try {
            // validation 
            // 1. required - 전체 항목 모두 필수
            // 2. end date - 중단 처리 당일보다 이후일 수 없다.
            const paramMap = {
                  'cancelChannel' : this.refs.cancelChannel.value
                , 'cancelReason'  : this.refs.cancelReason.value
                , 'cancelIssue'   : this.refs.cancelIssue.value
                , 'endDate'       : this.refs.endDate.value
                , 'origin'        : this.objectApiName
            };

            console.log('paramMap cancelIssue : ', paramMap.cancelIssue);

            if(!paramMap.cancelChannel == null || !paramMap.cancelReason || !paramMap.endDate) {
                this.showToast('Error', KOR_UTIL_AllFieldRequire, 'error');
                return;
            }

            let listTargetIds = [this.recordId];
            this.cancelPledge({listTargetIds, paramMap});
        }
        catch (e) {
            console.log('handleSave error : ', e.message);
        }
    }

    handleClose (event) {
        this.closeAction();
    }

    cancelPledge (param) {
        this.isShowSpinner = true;

        apexDoCancelPledge(param)
        .then(result => {
            console.log('apexDoCancelPledge then');
            this.showToast('Success', KOR_PledgeCancelCompleted, 'success');
            this.closeAction();
        })
        .catch(error => {
            console.log('apexDoCancelPledge catch');
            console.error(error);
            this.showToast('Error', KOR_UTIL_ErrorMessage, 'error');
        })
        .finally(() => {
            this.isShowSpinner = false;
        })
    }

    retrieveRecurringDonations () {
        try { 

            let param = {'listTargetIds' : [this.recordId]};

            apexGetRecurringDonations(param)
            .then(result => {
                
                if(result.length == 0) {
                    this.showToast('Error', this.nonCancelableErrorMsg, 'error');
                    this.closeAction();
                }
                this.relatedRDCount = result.length;
            })
            .catch(error => {
                console.log('apexDoCancelPledge catch');
                console.error(error);
                this.showToast('Error', KOR_UTIL_ErrorMessage, 'error');
            })
            .finally(() => {
                this.isShowSpinner = false;
            })
        } catch (e) {
            console.log('retrieveRecurringDonations error : ', e.message);
        }
    }
    //	현재 후원자에게 중단 가능한 정기후원이 없습니다.
    // There is no cancelable pledge for the current contact.
    async closeAction() {
        try {
            notifyRecordUpdateAvailable([{recordId: this.recordId}]);
            this.dispatchEvent(new CloseActionScreenEvent());
        }
        catch (e) {
            console.log('closeAction error : ', e.message);
        }
    }
    
    refreshView() {
        this.dispatchEvent(new RefreshEvent());
    }

    // Toast 이벤트 발생시킨다
    showToast (sTitle, sMessage, sVariant) {
        const evt = new ShowToastEvent({
              title   : sTitle
            , variant : sVariant
            , message : sMessage
        });
        this.dispatchEvent(evt);
    }
    get isValid() {
        return this.relatedRDCount > 0;
    }

    get sObjectLabel () {
        return this.objectLabel;
    }

    get headerTitle () {
        return this.isContactRecord ? KOR_RD_CancelAllPledge : KOR_RD_CancelPledge;
    }

    get guideMessage () {
        // format : Currently, there are a total of {rdCount} pledges for cancellation by the {sObjectLabel}.
        if(this.relatedRDCount > 0 && !this.isPledgeRecord) {
            let resultMsg = KOR_MSG_CancelTargetPledgeCount;
            return resultMsg.replace('{rdCount}', this.relatedRDCount).replace('{sObjectLabel}', this.objectLabel);
        }
        else {
            return '';
        }
    }

    get btnLabelMap () {
        return {Save : stgBtnSave, Cancel : commonCancel};
    }

    get isPledgeRecord () {
        return this.objectApiName == 'npe03__Recurring_Donation__c';
    }

    get isMandateRecord () {
        return this.objectApiName == 'sescore__Mandate__c';
    }
    
    get isContactRecord () {
        return this.objectApiName == 'Contact';
    }

    get nonCancelableErrorMsg () {
        if(this.isPledgeRecord) {
            return KOR_MSG_NonCancelablePledge;
        }
        else if(this.isMandateRecord) {
            return KOR_MSG_NoCancelablePledgeMandate;
        } 
        else if (this.isContactRecord) {
            return KOR_MSG_NoCancelablePledgeContact;
        }
    }
}