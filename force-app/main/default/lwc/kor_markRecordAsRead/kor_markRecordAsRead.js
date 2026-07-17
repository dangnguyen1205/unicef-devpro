/**
 * @description : mark record as read when viewing record
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Aug-07-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Aug-07-2025     thanhdang.nguyen@daeunextier.com    created
 */
import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue, updateRecord } from "lightning/uiRecordApi";
import USER_ID from '@salesforce/user/Id';
import KOR_MarkRecordReadChannel from '@salesforce/messageChannel/KOR_MarkRecordReadChannel__c';
import { publish, MessageContext } from 'lightning/messageService';

// helper
import { getErrorMessage, dispatchToast } from './helper/toast.js';
// dispatchToast('title', getErrorMessage(error), null, 'error', 'dismissible', this); // dismissible, pester, sticky

// schema KOR_CTI_Announcement__c
import VIEW_BY_FIELD from "@salesforce/schema/KOR_CTI_Announcement__c.KOR_Viewed_By__c";

// schema User
import USER_NAME from "@salesforce/schema/User.Username";

// constants
const ERROR = 'Error when marking record as read!';

export default class Kor_markRecordAsRead extends LightningElement {

    /* ******************************************************************************************************************************************************* */
    /* ********************************************************************* PROPERTIES ********************************************************************** */
    /* ******************************************************************************************************************************************************* */

    @api recordId;
    userId = USER_ID;
    viewedBy = undefined;
    userName = undefined;
    userNames = [];

    @wire(MessageContext)
    messageContext;

    // get current announcement record data
    @wire(getRecord, {recordId: "$recordId", fields: [VIEW_BY_FIELD] })
    getAnnouncement({ data, error }) {
        if (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        } else if (data) {
            this.viewedBy = getFieldValue(data, VIEW_BY_FIELD);

            if (this.userName) {
                this.markRecordAsRead();
            }
        }
    }

    // get current user
    @wire(getRecord, {recordId: "$userId", fields: [USER_NAME] })
    getUser({ data, error }) {
        if (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        } else if (data) {
            this.userName = getFieldValue(data, USER_NAME);

            if (this.viewedBy !== undefined) {
                this.markRecordAsRead();
            }
        }
    }

    /* ****************************************************************************************************************************************************** */
    /* ********************************************************************** METHOODS ********************************************************************** */
    /* ****************************************************************************************************************************************************** */

    async markRecordAsRead() {
        try {
            this.userNames = this.viewedBy?.split(";") || [];

            if (!this.userNames.includes(this.userName)) {
                this.userNames.push(this.userName);
                await this.updateRecord();
                publish(this.messageContext, KOR_MarkRecordReadChannel, {});
            }

        } catch (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        }
    }

    async updateRecord() {
        const fields = { Id: this.recordId };
        fields[VIEW_BY_FIELD.fieldApiName] = this.userNames.join(';');
        await updateRecord({ fields });
    }
}