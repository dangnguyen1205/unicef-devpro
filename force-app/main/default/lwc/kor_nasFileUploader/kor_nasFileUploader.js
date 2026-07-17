/**
 * @description : quick action for NAS file uploading, on sescore__Mandate__c
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Aug-26-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Jul-21-2025     thanhdang.nguyen@daeunextier.com    created
 */
import { LightningElement, api, wire } from 'lwc';
import { updateRecord, } from 'lightning/uiRecordApi';
import { getRecordNotifyChange } from 'lightning/uiRecordApi';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

// helpers
import { commonLabels } from "./helper/label.js";
import { getErrorMessage, dispatchToast } from "./helper/toast.js";
// dispatchToast('title', getErrorMessage(error), null, 'error', 'dismissible', this); // dismissible, pester, sticky

// apex methods
import createFileOnNAS from "@salesforce/apex/Kor_NasFileUploaderCtrl.createFileOnNAS";

// schema
import MANDATE_OBJECT                       from "@salesforce/schema/sescore__Mandate__c";
import TEMP_PLEDGE_OBJECT                   from "@salesforce/schema/KOR_Temp_Pledge__c";
import MANDATE_EVIDENCE_PATH_FIELD          from "@salesforce/schema/sescore__Mandate__c.KOR_Evidence_Path__c";
import TEMP_PLEDGE_EVIDENCE_PATH_FIELD      from "@salesforce/schema/KOR_Temp_Pledge__c.KOR_Evidence_Path__c";
import MANDATE_VALIDATION_STATUS_FIELD      from "@salesforce/schema/sescore__Mandate__c.KOR_Validation_Status__c";
import TEMP_PLEDGE_VALIDATION_STATUS_FIELD  from "@salesforce/schema/KOR_Temp_Pledge__c.KOR_Validation_Status__c";

// constants
const ERROR = commonLabels.lbError;
const SUCCESS = commonLabels.lbSuccess;
const STATUS_SUCCESS = 'Success';

const ACCEPTED_FILE_TYPES = [
    '.jpg',
    '.jpeg',
    '.pdf',
    '.mp3',
    '.wav',
    '.wma',
];

export default class Kor_nasFileUploader extends LightningElement {
    /* ******************************************************************************************************************************************************* */
    /* ********************************************************************* PROPERTIES ********************************************************************** */
    /* ******************************************************************************************************************************************************* */

    @api objectApiName;
    @api recordId;
    commonLabels = commonLabels;
    file;
    fileDataBase64;
    showSpinner = false;
    maxFileSizeKB = 300;
    validationStatus;

    get fileName() {
        return this.file?.name;
    }

    get fileExtension() {
        const fileExtension = this.file?.name.split('.').pop()?.toLowerCase();
        return fileExtension && `.${fileExtension}`
    }

    get isValidFileType() {
        return !this.file || ACCEPTED_FILE_TYPES.includes(this.fileExtension);
    }

    get isNotValidFileType() {
        return !this.isValidFileType
    }

    get fileSizeInKB() {
        return this.file?.size ? (this.file.size / 1024).toFixed(2) + ' KB' : undefined;
    }

    get isFileSizeExceeded() {
        return this.file?.size ? (this.file.size / 1024).toFixed(2) > this.maxFileSizeKB : false;
    }

    get disableUploadButton() {
        return this.file === undefined || this.isFileSizeExceeded || !this.isValidFileType || this.isValidationStatusNotSuccess;
    }

    get allowedFiletypes() {
        return ACCEPTED_FILE_TYPES.join(', ');
    }

    get validationStatusField() {
        var field;
        switch (this.objectApiName) {
            case MANDATE_OBJECT.objectApiName:
                field = MANDATE_VALIDATION_STATUS_FIELD
                break;
            case TEMP_PLEDGE_OBJECT.objectApiName:
                field = TEMP_PLEDGE_VALIDATION_STATUS_FIELD
                break;
        }

        return field;
    }

    get isValidationStatusNotSuccess() {
        return this.validationStatus !== STATUS_SUCCESS;
    }

    @wire(getRecord, { recordId: '$recordId', fields: '$validationStatusField' })
    getCurrentRecord({ data, error }) {
        if (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        } else if (data) {
            this.validationStatus = getFieldValue(data, this.validationStatusField);
        }
    };

    /* ****************************************************************************************************************************************************** */
    /* ********************************************************************** METHOODS ********************************************************************** */
    /* ****************************************************************************************************************************************************** */

    async updateEvidencePath(evidencePath) {
        try {
            // create the recordInput object
            const fields = {};
            fields['Id'] = this.recordId;

            switch (this.objectApiName) {
                case MANDATE_OBJECT.objectApiName:
                    fields[MANDATE_EVIDENCE_PATH_FIELD.fieldApiName] = evidencePath;
                    break;

                case TEMP_PLEDGE_OBJECT.objectApiName:
                    fields[TEMP_PLEDGE_EVIDENCE_PATH_FIELD.fieldApiName] = evidencePath;
                    break;
            }

            const recordInput = { fields };

            await updateRecord(recordInput);
        } catch (error) {
            dispatchToast(ERROR, 'Updating Mandate: ' + getErrorMessage(error), null, 'error', 'dismissible', this);
        }
    }

    async handleUploadFileOnNAS() {
        try {
            this.showSpinner = true;
            const processResult = await createFileOnNAS({ fileName: this.fileName, fileContentBase64: this.fileDataBase64 });

            if (processResult.isSuccess) {
                const evidencePath = processResult.filePath + '/' + processResult.fileName;
                dispatchToast(SUCCESS, this.commonLabels.msgSuccessCreateFile, null, 'success', 'dismissible', this);
                await this.updateEvidencePath(evidencePath);                 // update evidence path
                this.file = undefined;
                getRecordNotifyChange([{recordId: this.recordId}]);     // refresh field values
            } else {
                dispatchToast(ERROR, processResult.message, null, 'error', 'dismissible', this);
            }

        } catch (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        } finally {
            this.showSpinner = false;
        }
    }

    handleFileChange(event) {
        try {
            this.showSpinner = true;
            this.file = event.detail.files[0];
            if (this.file) {
                const reader = new FileReader();

                // read file sucessful
                reader.onload = () => {
                    this.fileDataBase64 = reader.result.split(',')[1];
                    // dispatchToast(this.commonLabels.msgFileUploadSuccess, null, null, 'info', 'dismissible', this);
                    // console.log(this.fileDataBase64);
                };
                // reader.readAsText(this.file);
                reader.readAsDataURL(this.file);

                // read file error
                reader.onerror = (error) => {
                    dispatchToast(ERROR, `Error while reading the file: ${error.message}`, null, 'error', 'dismissible', this);
                };
            }
        } catch (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        } finally {
            this.showSpinner = false;
        }
    }
}