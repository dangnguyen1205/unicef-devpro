/**
 * @description : modal for creating KOR_CTI_Announcement__c
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Aug_13-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Aug_13-2025     thanhdang.nguyen@daeunextier.com    created
 */
import { api } from 'lwc';
import LightningModal from 'lightning/modal';

// helper
import { getErrorMessage, dispatchToast } from './helper/toast.js';
// dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this); // dismissible, pester, sticky

// schema
import CTI_ANNOUNCEMENT_OBJECT from '@salesforce/schema/KOR_CTI_Announcement__c';
import NAME_FIELD from '@salesforce/schema/KOR_CTI_Announcement__c.Name';
import IMPORTANT_FIELD from '@salesforce/schema/KOR_CTI_Announcement__c.KOR_Importance__c';
import CONTENT_FIELD from '@salesforce/schema/KOR_CTI_Announcement__c.KOR_Contents__c';

// constants
const ERROR = 'Error';
const SUCCESS = 'Success';

export default class Kor_announcementCreateModal extends LightningModal {

    /* ******************************************************************************************************************************************************* */
    /* ********************************************************************* PROPERTIES ********************************************************************** */
    /* ******************************************************************************************************************************************************* */

    @api customLabels;
    @api objectLabel;
    @api recordTypeOptions;
    selectedRecordTypeId;
    selectedRecordTypeLabel;
    showInputScreen = false;
    isDisabledNexButton = true;

    fields = {
        NAME_FIELD,
        IMPORTANT_FIELD,
        CONTENT_FIELD,
    }

    get objectApiName() {
        return CTI_ANNOUNCEMENT_OBJECT.objectApiName;
    }

    get headerLabel() {
        return `${this.customLabels.kor_ann_lbCreate} ${this.objectLabel}${this.selectedRecordTypeLabel && `: ${this.selectedRecordTypeLabel}` || ''}`;
    }

    get showNextButton() {
        return !this.showInputScreen;
    }

    /* ****************************************************************************************************************************************************** */
    /* ********************************************************************** METHOODS ********************************************************************** */
    /* ****************************************************************************************************************************************************** */

    handleCancel() {
        this.close();
    }

    handleError(event) {
        dispatchToast(ERROR, event.detail.message, null, 'error', 'dismissible', this);
    }

    handleNext() {
        this.selectedRecordTypeId = this.template.querySelector('input[name="default"]:checked').value;
        this.selectedRecordTypeLabel = this.recordTypeOptions.find(recTypeOption => recTypeOption.value === this.selectedRecordTypeId).label;
        this.showInputScreen = true;
    }

    handleRecordTypeChange() {
        this.isDisabledNexButton = false;
    }

    handleSuccess(event) {
        this.close(event.detail.id);
    }
}