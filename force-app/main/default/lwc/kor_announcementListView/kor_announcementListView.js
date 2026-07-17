/**
 * @description : custom listview for object KOR_CTI_Announcement__c
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Aug-07-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Aug-07-2025     thanhdang.nguyen@daeunextier.com    created
 */
import { LightningElement, wire, track } from 'lwc';
import { subscribe, unsubscribe, APPLICATION_SCOPE, MessageContext } from 'lightning/messageService';
import userLanguage from '@salesforce/i18n/lang'
import KOR_MarkRecordReadChannel from '@salesforce/messageChannel/KOR_MarkRecordReadChannel__c';
import LightningConfirm from 'lightning/confirm';
import createModal from 'c/kor_announcementCreateModal';
import { NavigationMixin } from 'lightning/navigation';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getRecord } from 'lightning/uiRecordApi';
import USER_ID from '@salesforce/user/Id';

// helper
import customLabels from './helper/customLabels.js';
import { getErrorMessage, dispatchToast } from './helper/toast.js';
// dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this); // dismissible, pester, sticky

// apex methods
import initData from "@salesforce/apex/KOR_AnnouncementListViewCtrl.initData";
import queryRecords from "@salesforce/apex/KOR_AnnouncementListViewCtrl.queryRecords";
import deleteAnnouncementsById from "@salesforce/apex/KOR_AnnouncementListViewCtrl.deleteAnnouncementsById";

// schema
import CTI_ANNOUNCEMENT_OBJECT from '@salesforce/schema/KOR_CTI_Announcement__c';
import IMPORTANCE_FIELD from '@salesforce/schema/KOR_CTI_Announcement__c.KOR_Importance__c';

// schema User
import USER_PROFILE_ID_FIELD from '@salesforce/schema/User.ProfileId';

// schema Profile
// import PROFILE_NAME_FIELD from '@salesforce/schema/Profile.Name';

// constants
const SUCCESS = customLabels.kor_ann_lbSuccess;
const ERROR = customLabels.kor_ann_lbError;
const ICON_NAME = 'iconName';
const ICON_SUCCESS = 'utility:success';

const ANNOUNCEMENT_COLUMNS = [
    {
        label: customLabels.kor_ann_lbViewed,
        fieldName: "",
        initialWidth: 100,
        cellAttributes: {
            iconName: { fieldName: ICON_NAME },
            size: "xx-small",
            alignment: "center",
        },
    },
    {
        label: "KOR_Importance__c",
        fieldName: "KOR_Importance__c",
        type: "badge",
        initialWidth: 100,
        sortable: true,
        cellAttributes: {
            alignment: "center",
        },
    },
    {
        label: "Name",
        fieldName: "recordDetailURL",
        type: "url",
        typeAttributes: {
            label: {
                fieldName: "Name",
            },
            tooltip: {
                fieldName: "Name",
            },
            target: "_self",
        },
        sortable: true,
    },
    {
        label: "CreatedById",
        fieldName: "CreatedByName",
        type: "text",
        sortable: true,
    },
    {
        label: "CreatedDate",
        fieldName: "CreatedDate",
        type: "date",
        typeAttributes: {
            day: "2-digit",
            hour: "2-digit",
            minute: "2-digit",
            month: "2-digit",
            timeZone: "Asia/Seoul",
            year: "numeric",
        },
        sortable: true,
    },
    // {
    //     label: "LastModifiedById",
    //     fieldName: "LastModifiedByName",
    //     type: "text",
    //     sortable: true,
    // },
    // {
    //     label: "LastModifiedDate",
    //     fieldName: "LastModifiedDate",
    //     type: "date",
    //     typeAttributes: {
    //         day: "2-digit",
    //         hour: "2-digit",
    //         minute: "2-digit",
    //         month: "2-digit",
    //         timeZone: "Asia/Seoul",
    //         year: "numeric",
    //     },
    //     sortable: true,
    // },

];

// const SYSTEM_ADMIN_PROFILE_NAMES = [
//     'System Administrator',
//     '시스템 관리자'
// ];

export default class Kor_announcementListView extends NavigationMixin(LightningElement)  {

    /* ******************************************************************************************************************************************************* */
    /* ********************************************************************* PROPERTIES ********************************************************************** */
    /* ******************************************************************************************************************************************************* */

    showSpinner = false;
    objectLabel;
    objectLabelPlural;
    @track columns = ANNOUNCEMENT_COLUMNS;
    announcementData = [];
    importanceLabel = 'Importance';
    customLabels = customLabels;

    now = Date.now();
    username;
    domain;
    subscription = null;
    importantState = 'none';
    announcementName;
    isRendered = false;
    rowLimit = 20;
    rowOffSet = 0;
    filterCondition = '';
    orderBy = 'CreatedDate DESC';
    enableInfiniteLoading = true;
    recordTypeOptions;
    isCreateable = false;
    isDeletable = false;
    cursorString;
    hasMoreRecords = false;

    userId = USER_ID;
    profileId;
    userProfileName;

    sortedBy = 'CreatedDate';
    sortedDirection = 'DESC';

    get listviewInfo() {
        return userLanguage === 'ko' ?
                `${this.customLabels.kor_ann_lbItem} ${this.announcementData.length}${this.hasMoreRecords ? '+' : ''}`
                :
                `${this.announcementData.length}${this.hasMoreRecords ? '+' : ''} items`

    }

    get sortByLabel() {
        return this.columns.find(col => col.fieldName === this.sortedBy)?.label;
    }

    get importanceOptions() {
        return [
            { label: '--None--', value: 'none' },
            { label: customLabels.kor_ann_lbTrue, value: 'true' },
            { label: customLabels.kor_ann_lbFalse, value: 'false' },
        ];
    }

    get messageBody() {
        if (this.announcementName?.length == 1) {
            return 'Your search term must have 2 or more characters.';
        }
        return `There's nothing in your list yet. Try adding a new record.`;
    }

    get isKoreanLanguage() {
        return userLanguage === 'ko';
    }

    // get isSystemAdmin() {
    //     return this.userProfileName && SYSTEM_ADMIN_PROFILE_NAMES.includes(this.userProfileName);
    // }

    @wire(MessageContext)
    messageContext;

    // get object infor of KOR_CTI_Announcement__c
    @wire(getObjectInfo, { objectApiName: CTI_ANNOUNCEMENT_OBJECT })
    getAnnouncementInfo({ error, data }) {
        if (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        } else if (data) {
            this.isCreateable = data.createable;
            this.isDeletable = data.deletable;

            const translatedColumns = this.columns.map((col) => {
                return {
                    ...col,
                    label: data.fields[col.label]?.label || col.label,
                };
            });
            this.columns = translatedColumns;
            this.importanceLabel = data.fields[IMPORTANCE_FIELD.fieldApiName]?.label || this.importanceLabel;
        }
    };

    // get current user
    @wire(getRecord, {
        recordId: '$userId',
        fields: [USER_PROFILE_ID_FIELD]
    })
    wiredGetUser({ error, data }) {
        if (data) {
            this.profileId = data.fields.ProfileId.value;
        } else if (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        }
    }

    // get user's profile
    // @wire(getRecord, {
    //     recordId: '$profileId',
    //     fields: [PROFILE_NAME_FIELD]
    // })
    // wiredGetProfile({ error, data }) {
    //     if (data) {
    //         this.userProfileName = data.fields.Name.value;
    //     } else if (error) {
    //         dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
    //     }
    // }

    /* ****************************************************************************************************************************************************** */
    /* ********************************************************************** METHOODS ********************************************************************** */
    /* ****************************************************************************************************************************************************** */

    /**
     * @description : connected Callback
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Aug-07-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Aug-07-2025     thanhdang.nguyen@daeunextier.com    created
    */
    async connectedCallback() {
        try {
            this.showSpinner = true;
            const settingData = await initData({
                limitSize:      this.rowLimit,
                offset:         this.rowOffSet,
                orderBy:        this.orderBy,
            });

            this.domain             = settingData.domain;
            this.username           = settingData.username;
            this.objectLabelPlural  = settingData.announcementObjectLabelPlural;
            this.objectLabel        = settingData.announcementObjectLabel;
            this.hasMoreRecords     = settingData.announcements.hasMoreRecords;
            this.announcementData   = this.refineRecords(settingData.announcements.records);
            this.recordTypeOptions  = settingData.recordTypeInfos?.map((recordType, index) => {
                                        return {
                                            label: recordType.Name,
                                            value: recordType.Id,
                                            description: recordType.Description,
                                        };
                                    }) || [];

            this.subscribeToMessageChannel();
        } catch (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        } finally {
            this.showSpinner = false;
        }
    }

    /**
     * disconnected callback
     */
    disconnectedCallback() {
        this.unsubscribeToMessageChannel();
    }

    /**
     * @description : sort data
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Aug-07-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Aug-07-2025     thanhdang.nguyen@daeunextier.com    created
    */
    async doSort(event) {
        try {
            this.showSpinner = true;
            this.sortedBy = event.detail.fieldName;
            this.sortedDirection = event.detail.sortDirection;

            var sortedBy;
            const sortedDirection = this.sortedDirection;

            switch (this.sortedBy) {
                case 'recordDetailURL':
                    sortedBy = 'Name';
                    break;
                case 'LastModifiedByName':
                    sortedBy = 'LastModifiedBy.Name';
                    break;
                case 'CreatedByName':
                    sortedBy = 'CreatedBy.Name';
                    break;
                default:
                    sortedBy = this.sortedBy;
                    break;
            }

            this.orderBy =  `${sortedBy} ${sortedDirection}`;

            const result = await queryRecords({
                limitSize: this.rowOffSet + this.rowLimit,
                offset : 0,
                filterCondition: this.filterCondition,
                orderBy: this.orderBy,
                cursorString: null,    // reset apex Database cursor
            });

            this.cursorString = result.cursorString;
            this.hasMoreRecords = result.hasMoreRecords;
            this.announcementData = this.refineRecords(result.records);
            this.now = Date.now();
        } catch (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        } finally {
            this.showSpinner = false;
        }
    }

    /**
     * @description : filter records by KOR_Importance__c and Name
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Aug-07-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Aug-07-2025     thanhdang.nguyen@daeunextier.com    created
    */
    async filterAnnouncements() {
        try {
            this.showSpinner = true;

            if (this.announcementName?.length == 1) {
                this.announcementData = [];
                return;
            }

            // no filter at all
            if (!this.announcementName && this.importantState === 'none') {
                this.filterCondition = '';
            // both title and importance filter
            } else if (this.announcementName && this.importantState !== 'none') {
                const important = this.importantState === 'true' ? true : false;
                this.filterCondition = `KOR_Importance__c = ${important} AND Name LIKE '%${this.announcementName}%'`;
            // only title
            } else if (this.announcementName) {
                this.filterCondition = `Name LIKE '%${this.announcementName}%'`;
            // importance only
            } else if (this.importantState !== 'none' ) {
                const important = this.importantState === 'true' ? true : false;
                this.filterCondition = `KOR_Importance__c = ${important}`;
            }

            const result = await queryRecords({
                limitSize: this.rowOffSet + this.rowLimit,
                offset : 0,
                filterCondition: this.filterCondition,
                orderBy: this.orderBy,
                cursorString: null,     // reset apex Database cursor
            });

            this.cursorString = result.cursorString;
            this.hasMoreRecords = result.hasMoreRecords;
            this.announcementData = this.refineRecords(result.records);
            this.enableInfiniteLoading = this.announcementData.length > 0;

        } catch (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        } finally {
            this.showSpinner = false;
        }
    }

    /**
     * @description : handle bulk delete records
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Aug-11-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Aug-11-2025     thanhdang.nguyen@daeunextier.com    created
    */
    async handleDelete() {
        try {
            const selectedRows = this.refs.announcementTable.getSelectedRows();

            if (selectedRows.length) {
                // confirm deletion
                const isConfirm = await LightningConfirm.open({
                    message: this.customLabels.kor_ann_txtDelConfirm,
                    label: userLanguage === 'ko' ? `${this.objectLabel} ${this.customLabels.kor_ann_lbDelete}` : `Delete ${this.objectLabel}`,
                    variant: 'header',
                    theme: 'shade',
                });

                if (!isConfirm) {
                    return;
                }

                this.showSpinner = true;
                const selectedRowIds = selectedRows.map((row) => row.Id);
                await deleteAnnouncementsById({ recordIdList:  selectedRowIds });
                await this.handleRefreshListview();

                dispatchToast(SUCCESS, this.customLabels.kor_ann_txtDeleteSuccess, null, 'success', 'dismissible', this);
            }
        } catch (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        } finally {
            this.showSpinner = false;
        }
    }

    /**
     * @description : handle when important filter button clicked
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Aug-07-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Aug-07-2025     thanhdang.nguyen@daeunextier.com    created
    */
    handleImportanceChange(event) {
        this.importantState = event.detail.value;
        this.filterAnnouncements();
    }

    /**
     * @description : handle new KOR_CTI_Announcement__c
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Aug-13-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Aug-13-2025     thanhdang.nguyen@daeunextier.com    created
    */
    // async handleNew(event) {
    //     try {
    //         const newRecordId = await createModal.open({
    //             size: "small",
    //             objectLabel: this.objectLabel,
    //             recordTypeOptions: this.recordTypeOptions,
    //             customLabels: this.customLabels,
    //         });

    //         if (newRecordId) {
    //             this.handleRefreshListview();
    //             dispatchToast(SUCCESS, this.customLabels.kor_ann_txtCreateSuccess, null, 'success', 'dismissible', this);
    //             this[NavigationMixin.Navigate]({
    //                 type: 'standard__recordPage',
    //                 attributes: {
    //                     recordId: newRecordId,
    //                     objectApiName: CTI_ANNOUNCEMENT_OBJECT.objectApiName,
    //                     actionName: 'view'
    //                 }
    //             });
    //         }
    //     } catch (error) {
    //         dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
    //     }
    // }
    handleNew() {
        // try {
        //     this[NavigationMixin.Navigate]({
        //         type: 'standard__objectPage',
        //         attributes: {
        //             objectApiName: CTI_ANNOUNCEMENT_OBJECT.objectApiName,
        //             actionName: 'new'
        //         },
        //         state: {
        //             useRecordTypeCheck: 1
        //         }
        //     });
        // } catch (error) {
        //     dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        // }
        this[NavigationMixin.GenerateUrl]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: CTI_ANNOUNCEMENT_OBJECT.objectApiName,
                actionName: 'new'
            },
            state: {
                useRecordTypeCheck: 1
            }
        }).then(url => {
            window.open(url, '_blank', 'width=900,height=700');
        });
    }

    /**
     * @description : refresh listview
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Aug-08-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Aug-08-2025     thanhdang.nguyen@daeunextier.com    created
    */
    async handleRefreshListview() {
        try {
            this.showSpinner = true;
            this.now = Date.now();      // reset relative date time

            // get new data from server
            const result = await queryRecords({
                limitSize: this.rowOffSet + this.rowLimit,
                offset : 0,
                filterCondition: this.filterCondition,
                orderBy: this.orderBy,
                cursorString: null, // reset Apex Database cursor
            });

            this.cursorString = result.cursorString;
            this.hasMoreRecords = result.hasMoreRecords;
            this.announcementData = this.refineRecords(result.records);

        } catch (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        } finally {
            this.showSpinner = false;
        }
    }

    /**
     * @description : handle when input search commit
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Aug-07-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Aug-07-2025     thanhdang.nguyen@daeunextier.com    created
    */
    handleSearchInputCommit(event) {
        this.announcementName = event.target.value.trim();
        this.filterAnnouncements();
    }

    /**
     * @description : handle datatable load more
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Aug-08-2025
     * @modLogs:
        ver     date            author                              modification
        1.0     Aug-08-2025     thanhdang.nguyen@daeunextier.com    created
    */
    async loadMoreData(event) {
        try {
            this.showSpinner = true;
            const { target } = event;
            target.isLoading = true;

            const result = await queryRecords({
                limitSize:          this.rowLimit,
                offset:             this.rowOffSet + this.rowLimit,
                filterCondition:    this.filterCondition,
                orderBy:            this.orderBy,
                cursorString:       this.cursorString,
            });

            this.cursorString = result.cursorString;
            this.hasMoreRecords = result.hasMoreRecords;
            const newRecords = result.records;

            if (newRecords.length > 0) {
                const refinedNewRcords = this.refineRecords(newRecords);
                const updatedRecords = [...this.announcementData, ...refinedNewRcords];
                this.announcementData = updatedRecords;
                this.rowOffSet = this.rowOffSet + this.rowLimit;
                this.enableInfiniteLoading = true;
            } else {
                this.enableInfiniteLoading = false;
            }

            target.isLoading = false;
        } catch (error) {
            dispatchToast(ERROR, getErrorMessage(error), null, 'error', 'dismissible', this);
        } finally {
            this.showSpinner = false;
        }
    }

    /**
     * refine records for datatable
     */
    refineRecords(records) {
        return records.map(row => ({
            ...row,
            LastModifiedByName: row.LastModifiedBy?.Name,
            CreatedByName: row.CreatedBy?.Name,
            recordDetailURL: this.domain + row.Id,
            [ICON_NAME]: row.KOR_Viewed_By__c?.split(';').includes(this.username) ? ICON_SUCCESS : undefined,
        }));
    }

    /**
     * rendered callback
     */
    renderedCallback() {
        if (this.isRendered) {
            return;
        }
        const headerEl = this.template.querySelector(`[data-class="page-header"]`);
        const headerHeight = headerEl.offsetHeight;
        document.body.style.setProperty('--header-height', `${headerHeight + 64}px`);
        this.isRendered = true;
    }

    /**
     * encapsulate logic for Lightning message service subscribe and unsubsubscribe
     */
    subscribeToMessageChannel() {
        if (!this.subscription) {
            this.subscription = subscribe(
                this.messageContext,
                KOR_MarkRecordReadChannel,
                () => this.handleRefreshListview(),
                { scope: APPLICATION_SCOPE }
            );
        }
    }

    /**
     * unsubsubscribe message channel
     */
    unsubscribeToMessageChannel() {
        unsubscribe(this.subscription);
        this.subscription = null;
    }
}