import { LightningElement, api } from 'lwc';
import { registerRefreshHandler, unregisterRefreshHandler } from 'lightning/refresh';
import { NavigationMixin } from 'lightning/navigation';
import hasViewEncryptedData from '@salesforce/userPermission/ViewEncryptedData';

// apex
import getDuplicateContacts from "@salesforce/apex/KOR_ContactPotentialDuplicatesCtrl.getDuplicateContacts";

// helpers
import { labels } from "./helper/labels.js";
import { format } from "./helper/string.js";
import { getErrorMessage, dispatchToast } from "./helper/toast.js";
// dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this); // dismissible, pester, sticky
export { getErrorMessage, dispatchToast } from './helper/toast.js';

// modal
import contactMergeModal from 'c/kor_contactMergeModal'

export default class Kor_contactPotentialDuplicates extends NavigationMixin(LightningElement) {

    /* ******************************************************************************************************************************************************* */
    /* ********************************************************************* PROPERTIES ********************************************************************** */
    /* ******************************************************************************************************************************************************* */
    @api iconName = 'standard:merge';
    @api recordId;
    @api maxRowSelect = 2;
    @api showDuplicatesInToast = false;
    labels = labels;
    hasViewEncryptedData = hasViewEncryptedData;
    dupicateContacts = [];
    refreshHandlerId;
    showSpinner = false;
    encryptedFieldMap;

    get numOfDuplicates() {
        return (this.dupicateContacts.length || 1) - 1;
    }

    get duplicateMessage() {
        return format(this.labels.msgDuplicateMessage, this.numOfDuplicates || 'no');
    }

    /* ****************************************************************************************************************************************************** */
    /* ********************************************************************** METHOODS ********************************************************************** */
    /* ****************************************************************************************************************************************************** */

    async connectedCallback() {
        try {
            this.refreshHandlerId = registerRefreshHandler(this, this.handleRefresh);
            this.getDuplicateContacts();
        } catch (error) {
            dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
        }
    }

    disconnectedCallback() {
        unregisterRefreshHandler(this.refreshHandlerId);
    }

    async getDuplicateContacts() {
        try {
            this.showSpinner            = true;
            const result                = await getDuplicateContacts({ primaryContactId: this.recordId });
            const dupicateContacts      = result.duplicateContacts;
            this.encryptedFieldMap      = result.encryptedFieldMap;

            // shift the principal contact to the first position
            const index = dupicateContacts.findIndex(contact => contact.Id === this.recordId);

            if (index !== -1) {
                const [principalContact] = dupicateContacts.splice(index, 1);
                dupicateContacts.unshift(principalContact);
            }

            this.dupicateContacts = dupicateContacts;

            if (this.numOfDuplicates > 0 && this.showDuplicatesInToast) {
                dispatchToast(this.labels.msgDuplicateMessageToast, null, null, 'info', 'sticky', this);
            }
        } catch (error) {
            dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
        } finally {
            this.showSpinner = false;
        }
    }

    handleRefresh() {
        return new Promise((resolve) => {
            this.getDuplicateContacts();
            resolve(true);
        });
    }

    async handleViewDuplicates() {
        try {
            const principalContactId = await contactMergeModal.open({
                size: 'large',
                labels: this.labels,
                dupicateContacts: this.dupicateContacts,
                selectedIds: [this.dupicateContacts[0].Id],
                maxRowSelect: this.maxRowSelect,
                encryptedFieldMap: this.encryptedFieldMap,
            });

            if (principalContactId) {
                this.navigateToRecord(principalContactId, 'Contact');
            }
        } catch (error) {
            dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
        }
    }

    navigateToRecord(recordId, objectApiName) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                objectApiName: objectApiName,
                actionName: 'view'
            }
        });
    }
}