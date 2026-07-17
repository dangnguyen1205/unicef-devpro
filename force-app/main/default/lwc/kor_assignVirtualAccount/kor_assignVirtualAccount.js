/**
 * @description : assign fixed virtual bank accocunt for donor (Contact)
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Sep-03-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Sep-03-2025     thanhdang.nguyen@daeunextier.com    created
 */
import { LightningElement, wire, api } from 'lwc';
import { CloseActionScreenEvent } from "lightning/actions";
import { getRelatedListRecords } from 'lightning/uiRelatedListApi';
import { refreshApex } from '@salesforce/apex';

// helper
import { commonLabels } from "./helper/commonLabels.js";
import { getErrorMessage, dispatchToast } from "./helper/toast.js";
// dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this); // dismissible, pester, sticky

// apex
import assignVirtualAccount from "@salesforce/apex/KOR_AssignVirtualAccountCtrl.assignVirtualAccount";

// schema
import VIRTUAL_ACCOUNT_NUMBER       from "@salesforce/schema/KOR_Virtual_Account__c.KOR_Virtual_Account_Number__c";
import NAME                         from "@salesforce/schema/KOR_Virtual_Account__c.Name";
import BANK_CODE                    from "@salesforce/schema/KOR_Virtual_Account__c.KOR_Bank_Code__c";
import TYPE                         from "@salesforce/schema/KOR_Virtual_Account__c.KOR_Type__c";
import ORDER_NUMBER                 from "@salesforce/schema/KOR_Virtual_Account__c.KOR_Order_Number__c";
import TRANSACTION_NUMBER           from "@salesforce/schema/KOR_Virtual_Account__c.KOR_Transaction_Number__c";
import BANK_NAME                    from "@salesforce/schema/KOR_Virtual_Account__c.KOR_Bank_Name__r.Name";

// contansts
const ERROR = commonLabels.lbError;
const SUCCESS = commonLabels.lbSuccess;

const COLUMNS = [
    {
        label: 'Name',
        fieldName: NAME.fieldApiName,
        type: 'text'
    },
    {
        label: 'Virtual Account Number',
        fieldName: VIRTUAL_ACCOUNT_NUMBER.fieldApiName,
        type: 'text'
    },
    {
        label: 'Bank Code',
        fieldName: BANK_CODE.fieldApiName,
        type: 'text'
    },
    {
        label: 'Type',
        fieldName: TYPE.fieldApiName,
        type: 'text'
    },
    {
      label: 'Order Number',
      fieldName: ORDER_NUMBER.fieldApiName,
      type: 'text'
    },
    {
        label: 'Transaction Number',
        fieldName: TRANSACTION_NUMBER.fieldApiName,
        type: 'text'
    },
    {
        label: 'Bank Name',
        fieldName: BANK_NAME.fieldApiName,
        type: 'text'
    },
];

export default class Kor_assignVirtualAccount extends LightningElement {
   /* ******************************************************************************************************************************************************* */
   /* ********************************************************************* PROPERTIES ********************************************************************** */
   /* ******************************************************************************************************************************************************* */

   @api recordId;
   commonLabels = commonLabels;
   columns = COLUMNS;
   assignedVirtualAccounts = [];
   selectedRow = [];
   showSpinner = true;
   customStyle;
   bankCode;
   assignedBankCodes = new Set();

    get bankCodeOptions() {
        return [
                { label: '기업은행 (BK03)', value: 'BK03' },
                { label: '국민은행 (BK04)', value: 'BK04' },
                { label: 'NH농협 (BK11)', value: 'BK11' },
            ];
    }

    get disableAssignButton() {
        return !this.bankCode;
    }
    @wire(getRelatedListRecords, {
        parentRecordId: '$recordId',
        relatedListId: 'Virtual_Account__r',
        fields: [
            `${VIRTUAL_ACCOUNT_NUMBER.objectApiName}.${VIRTUAL_ACCOUNT_NUMBER.fieldApiName}`,
            `${NAME.objectApiName}.${NAME.fieldApiName}`,
            `${BANK_CODE.objectApiName}.${BANK_CODE.fieldApiName}`,
            `${TYPE.objectApiName}.${TYPE.fieldApiName}`,
            `${ORDER_NUMBER.objectApiName}.${ORDER_NUMBER.fieldApiName}`,
            `${TRANSACTION_NUMBER.objectApiName}.${TRANSACTION_NUMBER.fieldApiName}`,
            `${BANK_NAME.objectApiName}.${BANK_NAME.fieldApiName}`,
        ],
        sortBy: [`${BANK_CODE.objectApiName}.${BANK_CODE.fieldApiName}`]
    })
    wiredVirtualAccounts(result) {
        this.virtualAccountResult = result;
        const { data, error } = result;

        if (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
            this.showSpinner = false;
        } else if (data) {
            this.assignedVirtualAccounts = data.records.map(record => {
                const fields = record.fields;
                this.assignedBankCodes.add(fields[BANK_CODE.fieldApiName].value);
                return {
                    Id: record.id,
                    [VIRTUAL_ACCOUNT_NUMBER.fieldApiName]: fields[VIRTUAL_ACCOUNT_NUMBER.fieldApiName].value,
                    [NAME.fieldApiName]: fields[NAME.fieldApiName].value,
                    [BANK_CODE.fieldApiName]: fields[BANK_CODE.fieldApiName].value,
                    [TYPE.fieldApiName]: fields[TYPE.fieldApiName].displayValue,
                    [ORDER_NUMBER.fieldApiName]: fields[ORDER_NUMBER.fieldApiName].value,
                    [TRANSACTION_NUMBER.fieldApiName]: fields[TRANSACTION_NUMBER.fieldApiName].value,
                    [BANK_NAME.fieldApiName]: fields[BANK_NAME.fieldApiName.split('.')[0]].displayValue,
                };
            });
            this.showSpinner = false;
        }
    }

   /* ****************************************************************************************************************************************************** */
   /* ********************************************************************** METHOODS ********************************************************************** */
   /* ****************************************************************************************************************************************************** */


    /**
        * @description : connected callback
        * @author      : thanhdang.nguyen@daeunextier.com
        * @date        : Sep-04-2025
        * @modLogs:
        ver     date            author                              modification
        1.0     Sep-04-2025     thanhdang.nguyen@daeunextier.com    created
    */
    connectedCallback() {
        const modalContainer = '.modal-container{width: 80% !important; max-width: 80% !important;}';
        this.customStyle = document.createElement('style');
        this.customStyle.innerText = modalContainer;
        document.body.appendChild(this.customStyle);
    }

    disconnectedCallback() {
        document.body.removeChild(this.customStyle);
    }

    /**
        * @description : randomly pick and assign Virtual Account
        * @author      : thanhdang.nguyen@daeunextier.com
        * @date        : Sep-03-2025
        * @modLogs:
        ver     date            author                              modification
        1.0     Sep-03-2025     thanhdang.nguyen@daeunextier.com    created
    */
    async handleAssignVirtualAccount() {
        try {
            if (this.assignedBankCodes.has(this.bankCode)) {
                dispatchToast(ERROR, this.commonLabels.msgMax1AccountOnSameBank, null, 'error', 'dismissible', this);
                return;
            }

            this.showSpinner = true;
            const assignResult = await assignVirtualAccount({ contactId: this.recordId, bankCode: this.bankCode });

            if (assignResult) {
                dispatchToast(SUCCESS, this.commonLabels.msgAssignAccountSuccess, null, 'success', 'dismissible', this);
                refreshApex(this.virtualAccountResult);
            } else {
                dispatchToast(ERROR, this.commonLabels.msgNoAvailableAccount, null, 'error', 'dismissible', this);
            }
        } catch (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        } finally {
            this.showSpinner = false;
        }
    }

    /**
        * @description : when picklist bank code change
        * @author      : thanhdang.nguyen@daeunextier.com
        * @date        : Sep-03-2025
        * @modLogs:
        ver     date            author                              modification
        1.0     Sep-03-2025     thanhdang.nguyen@daeunextier.com    created
    */
    handleBankCodeChange(event) {
        this.bankCode = event.detail.value;
    }

    /**
        * @description : close lwc quick action screen
        * @author      : thanhdang.nguyen@daeunextier.com
        * @date        : Sep-03-2025
        * @modLogs:
        ver     date            author                              modification
        1.0     Sep-03-2025     thanhdang.nguyen@daeunextier.com    created
    */
    handleCancel() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}