import { LightningElement, wire, api, track } from 'lwc'

import { getObjectInfo } from "lightning/uiObjectInfoApi";
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { getRecord, getFieldValue, notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';

/* Apex Method */ 
import apexDoPausePledge from '@salesforce/apex/KOR_RD_PausePledgeController.doPausePledge';   // 후원자 정보 업데이트

import RECURRING_DONATION__OBJECT from "@salesforce/schema/npe03__Recurring_Donation__c";
import RD_PAUSE_START_DATE_FIELD  from '@salesforce/schema/npe03__Recurring_Donation__c.KOR_Pause_Start_Date__c';
import RD_PAUSE_END_DATE_FIELD    from '@salesforce/schema/npe03__Recurring_Donation__c.KOR_Pause_End_Date__c';
import RD_PAUSE_REASON_FIELD      from '@salesforce/schema/npe03__Recurring_Donation__c.KOR_Pause_Reason__c';
import RD_IS_PAUSE_FIELD          from '@salesforce/schema/npe03__Recurring_Donation__c.KOR_Is_Pause__c';
import RD__DAY_OF_MONTH           from '@salesforce/schema/npe03__Recurring_Donation__c.npsp__Day_of_Month__c';

// Custom Label
import stgBtnSave from '@salesforce/label/npsp.stgBtnSave';
import commonCancel from '@salesforce/label/npsp.commonCancel';
import KOR_UTIL_AllFieldRequire from '@salesforce/label/c.KOR_UTIL_AllFieldRequire';
import KOR_UTIL_StartDateCannotToday from '@salesforce/label/c.KOR_UTIL_StartDateCannotToday';
import KOR_UTIL_EndDateMustBeAfterStartDate from '@salesforce/label/c.KOR_UTIL_EndDateMustBeAfterStartDate';
import KOR_UTIL_EndDateCannotExceed1Year from '@salesforce/label/c.KOR_UTIL_EndDateCannotExceed1Year';
import KOR_UTIL_ErrorMessage from '@salesforce/label/c.KOR_UTIL_ErrorMessage';
import KOR_UTIL_UpdatedSuccessfully from '@salesforce/label/c.KOR_UTIL_UpdatedSuccessfully';
import Change_Pledge_Flow_Pause_Pledge from '@salesforce/label/sescore.Change_Pledge_Flow_Pause_Pledge';


	
// Contact Record Field 정보
export default class KOR_PausePledge extends LightningElement {
    @api recordId;
    isShowSpinner = false;

    @track pauseStartDate;
    @track pauseEndDate;
    @track pauseReason;
    @track isPause;
    
    // Field Label
    fieldLabel = {};
    headerText = Change_Pledge_Flow_Pause_Pledge;

    today;
    dayOfMonthRD; // 납부일자(day)

    @wire(getObjectInfo, { objectApiName: RECURRING_DONATION__OBJECT })
    objectInfo({error, data}) {
        if(data) {
            this.fieldLabel = {
                  PauseStartDate  : data.fields.KOR_Pause_Start_Date__c.label
                , PauseEndDate : data.fields.KOR_Pause_End_Date__c.label
                , PauseReason : data.fields.KOR_Pause_Reason__c.label
                , IsPause : data.fields.KOR_Is_Pause__c.label
            };
        }
    }

    // Get Pledge Record Date
    @wire(getRecord, {
        recordId: '$recordId',
        fields: [RD_PAUSE_START_DATE_FIELD, RD_PAUSE_END_DATE_FIELD, RD_PAUSE_REASON_FIELD, RD__DAY_OF_MONTH, RD_IS_PAUSE_FIELD]
    })
    setGetRecordCallback({error, data}) {
        if(data) {
            this.today          = new Date().toISOString().slice(0, 10);
            this.pauseStartDate = getFieldValue(data, RD_PAUSE_START_DATE_FIELD);
            this.pauseEndDate   = getFieldValue(data, RD_PAUSE_END_DATE_FIELD);
            this.pauseReason    = getFieldValue(data, RD_PAUSE_REASON_FIELD);
            this.isPause        = getFieldValue(data, RD_IS_PAUSE_FIELD);
            this.dayOfMonthRD   = getFieldValue(data, RD__DAY_OF_MONTH);
            this.isShowSpinner  = false;

            if(!this.pauseStartDate) {
                this.pauseStartDate = this.today;
            }
        }
    }


    handleOnchangePause (event) {
        const newValue = event.target.checked;
        this.isPause = newValue;
    }

    
    handleChangeStartDate (event) {
        const newValue = event.target.value;
        this.refs.pauseStartDate.value = newValue;
    }
    
    handleChangeEndDate (event) {
        let newValue = event.target.value;
        this.refs.pauseEndDate.value = newValue;
    }

    handleSave (event) {
        this.isShowSpinner = true;
        try {
            this.isPause = this.refs.isPause.checked;

            if(this.isPause){
                this.pauseStartDate = this.refs.pauseStartDate.value;
                this.pauseEndDate   = this.refs.pauseEndDate.value;
                this.pauseReason    = this.refs.pauseReason.value;

                if(!this.pauseStartDate || !this.pauseEndDate || !this.pauseReason) {
                    this.showToast('ERROR', KOR_UTIL_AllFieldRequire, 'error');
                    this.isShowSpinner = false;
                    return false;
                }
                
                let startDate = Date.parse(this.pauseStartDate);
                let endDate   = Date.parse(this.pauseEndDate);

                if(startDate < Date.parse(this.today)) {
                    this.showToast('ERROR', KOR_UTIL_StartDateCannotToday, 'error');
                    this.isShowSpinner = false;
                    return false;
                }
                else if (startDate > endDate) {
                    this.showToast('ERROR', KOR_UTIL_EndDateMustBeAfterStartDate, 'error');
                    this.isShowSpinner = false;
                    return false;
                }
                else if(this.monthDiff(startDate, endDate) >= 12){
                    this.showToast('ERROR', KOR_UTIL_EndDateCannotExceed1Year, 'error');
                    this.isShowSpinner = false;
                    return false;
                }
            }
            
            this.doPausePledge();
        } 
        catch(e) {
            console.log('handleSave error : ', e.message);
        }
    }
    
    doPausePledge () {
        try {
            const param = {
                  'recordId'       : this.recordId
                , 'pauseStartDate' : this.pauseStartDate
                , 'pauseEndDate'   : this.pauseEndDate
                , 'pauseReason'    : this.pauseReason
                , 'isPause'        : this.isPause
            };

            apexDoPausePledge(param)
            .then(result => {
                this.showToast('SUCCESS', KOR_UTIL_UpdatedSuccessfully, 'success');
                this.closeAction();
            })
            .catch(error => {
                this.showToast('ERROR', KOR_UTIL_ErrorMessage, 'error');
                console.error(error);
            })
            .finally(() => {
                this.isShowSpinner = false;
            })
        }
        catch(e) {
            console.log('doPausePledge error : ', e.message);
        }
    }

    async handleClose (event) {
        await this.closeAction();
    } 

    async closeAction() {
        try {
            notifyRecordUpdateAvailable([{'recordId': this.recordId}])
            this.dispatchEvent(new CloseActionScreenEvent());
        }
        catch(e) {
            console.log('closeAction error : ', e.message);
        }
    }

    get isShowPauseDetail () {
        return this.isPause;
    }

    monthDiff(startDate, endDate) {
        startDate = new Date(startDate);
        endDate = new Date(endDate);

        let result = Math.max(0, (endDate.getFullYear() - startDate.getFullYear()) * 12 - startDate.getMonth() + endDate.getMonth());
        return result;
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
    
    get fieldLabel () {
        return this.objectInfo;
    }
    
    get btnLabelMap () {
        return {Save : stgBtnSave, Cancel : commonCancel};
    }
}