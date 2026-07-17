/**
 * @description : add campaign members to campaign
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Sep-08-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Sep-08-2025     thanhdang.nguyen@daeunextier.com    created
 */
import { LightningElement, api } from 'lwc';
import { loadScript } from 'lightning/platformResourceLoader';
import LightningConfirm from 'lightning/confirm';

// apex
import importCases from "@salesforce/apex/KOR_ImportCampaignMemberCtrl.importCases";

// helper
import { customLabels } from "./helper/customLabel.js";
import { getErrorMessage, dispatchToast } from './helper/toast.js';
// dispatchToast('title', getErrorMessage(error), null, 'error', 'dismissible', this); // dismissible, pester, sticky

// static resource
import CASE_TEMPLATE from "@salesforce/resourceUrl/KOR_CaseTemplate";
import SHEET_JS from '@salesforce/resourceUrl/SheetJS';

// constants
const COLUMNS = [
    'Lastname',
    'Birthdate',
    'MobilePhone',
    'Email',
    'Description',
];

const DATA_COLUMNS = [
    {
        label: 'Name',
        fieldName: 'Lastname',
        type: 'text',
    },
    {
        label: 'Date of Birth',
        fieldName: 'Birthdate',
        type: 'text',
    },
    {
        label: 'Mobile Phone',
        fieldName: 'MobilePhone',
        type: 'text',
    },
    {
        label: 'Email',
        fieldName: 'Email',
        type: 'text',
    },
    {
        label: 'Note',
        fieldName: 'Description',
        type: 'text'
    },
];

const ERROR = customLabels.lbError;
const SUCCESS = customLabels.lbSuccess;

export default class Kor_importCampaignMember extends LightningElement {

    /* ******************************************************************************************************************************************************* */
    /* ********************************************************************* PROPERTIES ********************************************************************** */
    /* ******************************************************************************************************************************************************* */

    @api recordId;
    customLabels = customLabels;
    customStyle;
    templateFile;
    showSpinner = false;
    caseRows = [];
    dataColumns = DATA_COLUMNS;
    customStyle;
    failContacts = [];
    errors = {};

    get disableUploadButton() {
        return !this.templateFile;
    }

    get fileName() {
        return this.templateFile?.name;
    }

    /* ****************************************************************************************************************************************************** */
    /* ********************************************************************** METHOODS ********************************************************************** */
    /* ****************************************************************************************************************************************************** */

    /**
     * @description : notify aura wrapper for closing quick action
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Sep-08-2025
    */
    closeQuickActionOnAura(isRefreshView) {
        const customEvent = new CustomEvent('closequickaction', {
														detail: { isRefreshView: isRefreshView },
												});
        this.dispatchEvent(customEvent);
    }

    /**
     * @description : connected callback
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Sep-08-2025
    */
    async connectedCallback() {
        try {
            await this.loadStaticResources();
            this.overideModalStye();
        } catch (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        }
    }

    /**
     * @description : disconnected callback
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Sep-12-2025
    */
    disconnectedCallback() {
        document.body.removeChild(this.customStyle);
    }

    /**
     * @description : generate datatable errors
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Sep-15-2025
    */
    doSetAssignErrors(newError) {
        if (!newError || newError == undefined || newError == null || newError == []) return;

        var errors = this.errors;
        if (!errors || !errors.rows) {
            errors = {
                rows : {}
            };
        }
        this.errors = {
            rows : Object.assign(errors.rows, newError)
        };
    }

    /**
     * @description : format phone number
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Sep-12-2025
    */
    formatPhoneNumber(phoneNumber) {
        return phoneNumber?.replace(/^(\d{3})(\d{4})(\d{4})$/, '$1-$2-$3');
    }

    /**
     * @description : handle close quick action button
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Sep-08-2025
    */
    handleCloseQuickAction() {
        this.closeQuickActionOnAura(false);
    }

    /**
     * @description : handle case template download button
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Sep-08-2025
    */
    handleDownloadTemplate() {
        try {
            const link = document.createElement('a');
            link.href = CASE_TEMPLATE;
            link.download = 'Upload TM List_Template.xlsx';
            document.body.appendChild(link);
            link.click();
            document.body.removeChild(link);
        } catch (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        }
    }

    /**
     * @description : handle upload case records
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Sep-08-2025
    */
    async handleUploadCase() {
        try {
            if (this.caseRows.length === 0) {
                dispatchToast('Info', this.customLabels.msgNoData, null, 'info', 'dismissible', this);
                return;
            }

            const isConfirm = await LightningConfirm.open({
                message: this.customLabels.msgConfirmImport,
                variant: 'headerless',
                theme: 'shade',
            });

            if (!isConfirm) {
                return;
            }
            this.showSpinner = true;
            const importResult = await importCases({ campaignId: this.recordId, jsonData: JSON.stringify(this.caseRows) });

            // import success
            if (importResult.isSuccess) {
                dispatchToast(SUCCESS, this.customLabels.msgImportSuccess, null, 'success', 'dismissible', this);
                this.closeQuickActionOnAura(true);

            // import fail
            } else {
                const errorsWrapper = importResult.errorsWrapper;
                dispatchToast(ERROR, this.customLabels.msgReviewErrorTryAgain, null, 'error', 'dismissible', this);
                this.failContacts = this.caseRows.filter((row) => errorsWrapper.hasOwnProperty(row.Id));
                this.doSetAssignErrors(errorsWrapper);
            }
        } catch (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        } finally {
            this.showSpinner = false;
        }
    }

    /**
     * @description : handle file upload finishes
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Sep-08-2025
    */
    async handleUploadFinished(event) {
        try {
            this.showSpinner = true;
            this.templateFile = event.detail.files[0];
            await this.readExcelFile();
        } catch (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        } finally {
            this.showSpinner = false;
        }
    }

    /**
     * @description : load static resources
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Sep-08-2025
    */
    async loadStaticResources() {
        await Promise.all([
            loadScript(this, SHEET_JS),
        ]);
    }

     /**
     * @description : overide default styles
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Sep-12-2025
    */
    overideModalStye() {
        const modalContainer = '.modal-container{width: 60% !important; max-width: none !important;}';
        this.customStyle = document.createElement('style');
        this.customStyle.innerText = modalContainer;
        document.body.appendChild(this.customStyle);
    }

    /**
     * @description : read excel file
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Sep-08-2025
    */
    async readExcelFile(event) {
        this.showSpinner = true;
        var fileReader = new FileReader();

        fileReader.onload = async event => {
            let data = event.target.result;
            let workbook = XLSX.read(data, {type: "binary", cellDates: true, cellNF: false, cellText: false});

            // get the first sheet in the given Excel file.
            let firstSheet = workbook.SheetNames[0];
            // get the data from the first sheet in the Excel file.
            let firstSheetData  = workbook.Sheets[firstSheet];

            // set the entire range of the first sheet
            let range = XLSX.utils.decode_range(firstSheetData['!ref']);

            // start row index
            range.s.r = 0;
            // start col index
            range.s.c = 0;

            let new_range = XLSX.utils.encode_range(range);

            try {
                // convert data in Excel sheet to JSON.
                var caseRows = XLSX.utils.sheet_to_json(firstSheetData, {header : COLUMNS, range : new_range, dateNF : "YYYY-MM-DD", raw : false});

                // remove the first row (header)
                caseRows.shift();
                caseRows = caseRows.map((row) => {
                    const formattedPhoneNumber = this.formatPhoneNumber(row.MobilePhone);
                    return {
                        ...row,
                        MobilePhone: formattedPhoneNumber,
                        Id: `${formattedPhoneNumber + row.Email}`
                    };
                });
                this.caseRows = caseRows;
                dispatchToast(SUCCESS, this.customLabels.msgFileUploaded, null, 'info', 'dismissible', this);
            } catch (error) {
                dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
            }
        }

       fileReader.readAsArrayBuffer(this.templateFile);
    }
}