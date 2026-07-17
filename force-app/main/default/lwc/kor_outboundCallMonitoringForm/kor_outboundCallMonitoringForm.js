/**
 * @description : Outbound Call Center Monitoring Evaluation Form
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Oct-28-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Oct-28-2025     thanhdang.nguyen@daeunextier.com    created
 */
import { LightningElement, api, wire, track } from 'lwc';
import { CloseActionScreenEvent } from "lightning/actions";
import { getObjectInfos } from 'lightning/uiObjectInfoApi';

// helper
import { labels } from "./helper/labels.js";
import { getErrorMessage, dispatchToast } from "./helper/toast.js";
// dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this); // dismissible, pester, sticky

// apex
import initData from "@salesforce/apex/KOR_OutboundCallMonitoringFormCtrl.initData";
import saveEvaluation from "@salesforce/apex/KOR_OutboundCallMonitoringFormCtrl.saveEvaluation";

// schema
import EVALUATION_FORM_OBJECT                       from "@salesforce/schema/KOR_Evaluation_Form__c";
import NO_FIELD                                     from "@salesforce/schema/KOR_Evaluation_Form__c.KOR_Evaluation_No__c";
import EVALUATION_ITEMS_FIELD                       from "@salesforce/schema/KOR_Evaluation_Form__c.KOR_Evaluation_Items__c";
import EVALUATION_DETAILS_FIELD                     from "@salesforce/schema/KOR_Evaluation_Form__c.KOR_Evaluation_Details__c";

import EVALUATION_FORM_ITEM_OBJECT                  from "@salesforce/schema/KOR_Evaluation_Form_Items__c";
import POINTS_ALLOCATION_OBJECT                     from "@salesforce/schema/KOR_Evaluation_Form_Items__c.KOR_Points_Allocation__c";
import FORM_ITEM_EVALUATION_ITEMS_FIELD             from "@salesforce/schema/KOR_Evaluation_Form_Items__c.KOR_Evaluation_Items__c";

import EVALUATION_POINT_OBJECT                      from "@salesforce/schema/KOR_Evaluation_Points__c";
import COMMENT_FIELD                                from "@salesforce/schema/KOR_Evaluation_Points__c.KOR_Comment__c";
import POINTS_FIELD                                 from "@salesforce/schema/KOR_Evaluation_Points__c.KOR_Points__c";

import CASE_OBJECT                                  from "@salesforce/schema/Case";
import EVALUATOR_FIELD                              from "@salesforce/schema/Case.KOR_Evaluator__c";
import OWNERID_FIELD                                from "@salesforce/schema/Case.OwnerId";
import EVALUATION_DATE_FIELD                        from "@salesforce/schema/Case.KOR_Evaluation_Date__c";
import CASE_COMMENT_FIELD                           from "@salesforce/schema/Case.KOR_Evaluation_Comments__c";
import CASE_IMPROVEMENT_FIELD                       from "@salesforce/schema/Case.KOR_Evaluation_Improvement__c";
import CAMPAIGN_FIELD                               from "@salesforce/schema/Case.sescore__Campaign__c";
import CONTACT_PHONE_FIELD                          from "@salesforce/schema/Case.ContactPhone";
import TOTAL_SCORE_FIELD                            from "@salesforce/schema/Case.KOR_ru_Evaluation_Total_Score__c";

// const
const OBJECTS = [
    EVALUATION_POINT_OBJECT,
    EVALUATION_FORM_ITEM_OBJECT,
    EVALUATION_FORM_OBJECT,
    CASE_OBJECT,
];

const TABLE_HEADER_COLUMNS = [
    { field: NO_FIELD, size: 'width: 5%;'},
    { field: EVALUATION_ITEMS_FIELD, size: 'width: 10%;'},
    { field: EVALUATION_DETAILS_FIELD, size: 'width: 10%;'},
    { field: FORM_ITEM_EVALUATION_ITEMS_FIELD, size: 'width: 40%;'},
    { field: POINTS_ALLOCATION_OBJECT, size: 'width: 7%;'},
    { field: POINTS_FIELD, size: 'width: 8%;'},
    { field: COMMENT_FIELD, size: 'width: 30%;'},
];

const TABLE_HEADER_COLUMNS_WITH_ROWSPAN = [
    NO_FIELD,
    EVALUATION_ITEMS_FIELD,
    EVALUATION_DETAILS_FIELD,
    POINTS_FIELD,
    COMMENT_FIELD,
];

const CASE_FIELDS = [
    EVALUATOR_FIELD,
    OWNERID_FIELD,
    EVALUATION_DATE_FIELD,
    CASE_COMMENT_FIELD,
    CASE_IMPROVEMENT_FIELD,
    CAMPAIGN_FIELD,
    CONTACT_PHONE_FIELD,
    TOTAL_SCORE_FIELD,
];

export default class Kor_outboundCallMonitoringForm extends LightningElement {

    /* ******************************************************************************************************************************************************* */
    /* ********************************************************************* PROPERTIES ********************************************************************** */
    /* ******************************************************************************************************************************************************* */

    @track datatableList = [];

    _recordId;
    labels = labels;
    tableHeaderColumns = [];
    activeSections = [];
    customStyle;
    isLoading = true;
    @track caseFieldData = {};
    caseToUpsert = {};
    showConfirmModal = false;

    /* ******************************************************************************************************************************************************* */
    /* *********************************************************************** GETTERS *********************************************************************** */
    /* ******************************************************************************************************************************************************* */

    @api
    get recordId() {
        return this._recordId;
    }

    set recordId(value) {
        this._recordId = value;
        this.getInitData();
    }

    // get KOR_Evaluation_Form__c info
    @wire(getObjectInfos, { objectApiNames: OBJECTS })
    getEvaluationFormInfo({ error, data }) {
        if (error) {
            dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
        } else if (data) {
            const objectsInfo = Object.fromEntries(
                data.results.map(({ result }) => [result.apiName, result.fields])
            );

            const caseObjectInfo = objectsInfo[CASE_OBJECT.objectApiName];

            this.tableHeaderColumns = TABLE_HEADER_COLUMNS.map((field, index) => {
                return {
                    label: objectsInfo[field.field.objectApiName][field.field.fieldApiName]?.label || field.field.fieldApiName,
                    id: `${index}-${field.field.fieldApiName}`,
                    name: field.field.fieldApiName,
                    hasRowSpan: TABLE_HEADER_COLUMNS_WITH_ROWSPAN.includes(field.field),
                    notHasRowSpan: !TABLE_HEADER_COLUMNS_WITH_ROWSPAN.includes(field.field),
                    size: field.size
                }
            });

            CASE_FIELDS.map((field) => {
                const label = caseObjectInfo[field.fieldApiName]?.label || field.fieldApiName;
                this.caseFieldData[field.fieldApiName] = Object.assign(this.caseFieldData[field.fieldApiName] || {}, {label});
            });
        }
    };

    /* ****************************************************************************************************************************************************** */
    /* ********************************************************************** METHOODS ********************************************************************** */
    /* ****************************************************************************************************************************************************** */

    /**
     * @description : connected callback
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-28-2025
     * @modLogs:
     ver     date            author                              modification
     1.0     Oct-28-2025     thanhdang.nguyen@daeunextier.com    created
    */
    connectedCallback() {
        const modalContainer = '.modal-container{width: 90% !important; max-width: none !important;}';
        this.customStyle = document.createElement('style');
        this.customStyle.innerText = modalContainer;
        document.body.appendChild(this.customStyle);
    }

    /**
     * @description : disconnected callback
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-28-2025
     * @modLogs:
     ver     date            author                              modification
     1.0     Oct-28-2025     thanhdang.nguyen@daeunextier.com    created
    */
    disconnectedCallback() {
        document.body.removeChild(this.customStyle);
    }

    async getInitData() {
        try {
            this.isLoading = true;
            const data = await initData({ recordId: this.recordId });
            const currentCase = data.cs;

            // get case field values
            this.caseFieldData[EVALUATOR_FIELD.fieldApiName]            = Object.assign(this.caseFieldData[EVALUATOR_FIELD.fieldApiName] || {}, { value: currentCase.KOR_Evaluator__r?.Name });
            this.caseFieldData[OWNERID_FIELD.fieldApiName]              = Object.assign(this.caseFieldData[OWNERID_FIELD.fieldApiName] || {}, { value: currentCase.Owner?.Name });
            this.caseFieldData[EVALUATION_DATE_FIELD.fieldApiName]      = Object.assign(this.caseFieldData[EVALUATION_DATE_FIELD.fieldApiName] || {}, { value: currentCase.KOR_Evaluation_Date__c });
            this.caseFieldData[CAMPAIGN_FIELD.fieldApiName]             = Object.assign(this.caseFieldData[CAMPAIGN_FIELD.fieldApiName] || {}, { value: currentCase.sescore__Campaign__r?.Name });
            this.caseFieldData[CAMPAIGN_FIELD.fieldApiName]             = Object.assign(this.caseFieldData[CAMPAIGN_FIELD.fieldApiName] || {}, { url: '/' + currentCase.sescore__Campaign__r?.Id });
            this.caseFieldData[CONTACT_PHONE_FIELD.fieldApiName]        = Object.assign(this.caseFieldData[CONTACT_PHONE_FIELD.fieldApiName] || {}, { value: currentCase.ContactPhone });
            this.caseFieldData[TOTAL_SCORE_FIELD.fieldApiName]          = Object.assign(this.caseFieldData[TOTAL_SCORE_FIELD.fieldApiName] || {}, { value: currentCase.KOR_ru_Evaluation_Total_Score__c });

            this.caseFieldData[CASE_COMMENT_FIELD.fieldApiName]         = Object.assign(this.caseFieldData[CASE_COMMENT_FIELD.fieldApiName] || {}, { value: currentCase.KOR_Evaluation_Comments__c });
            this.caseFieldData[CASE_IMPROVEMENT_FIELD.fieldApiName]     = Object.assign(this.caseFieldData[CASE_IMPROVEMENT_FIELD.fieldApiName] || {}, { value: currentCase.KOR_Evaluation_Improvement__c });

            // refine table data
            const datatableMap = new Map();
            var datatableMapPointMap = {};

            data.evaluationFormMetadata.forEach((row) => {
                const mainCategory = row.KOR_Main_Category__c;
                var point, comment, selectedFormItemId;

                const formItems = row.Evaluation_Form_Items__r?.map((item, index) => {
                    point               = item.Evaluation_Points__r?.[0]?.KOR_Points__c || point || 0;
                    comment             = item.Evaluation_Points__r?.[0]?.KOR_Comment__c || comment || '';
                    selectedFormItemId  = typeof item.Evaluation_Points__r?.[0]?.KOR_Points__c === 'number' ? item.Id : selectedFormItemId;
                    const evaluationPointId = item.Evaluation_Points__r?.[0]?.Id || undefined;

                    return {
                        ...item,
                        rowSpan: index === 0 ? row.Evaluation_Form_Items__r.length : 0,
                        isFirstRow: index === 0,
                        evaluationPointId: evaluationPointId,
                    };
                });

                if (formItems?.length) {
                    formItems[0].point = point;
                    formItems[0].comment = comment;
                    formItems[0].selectedFormItemId = selectedFormItemId;
                    formItems[0].disableComment = selectedFormItemId ? false : true;
                }

                // calculate data map
                if (datatableMap.has(mainCategory) && Array.isArray(formItems)) {
                    datatableMap.get(mainCategory).push(...formItems);
                } else if (!datatableMap.has(mainCategory)) {
                    datatableMap.set(mainCategory, formItems || []);
                }

                // calculate category point
                var totalPointSoFar = datatableMapPointMap[mainCategory] ? datatableMapPointMap[mainCategory] + point : point
                datatableMapPointMap = Object.assign(datatableMapPointMap, { [mainCategory]: totalPointSoFar });

            });

            let datatableList = [];
            datatableMap.forEach((items, category) => {
                datatableList.push({ category: category, totalPoint: datatableMapPointMap[category], items: items });
            });

            this.datatableList = datatableList;
            this.activeSections = [...this.datatableList.map(item => item.category), 'overall-evaluation'];
            this.isLoading = false;
        } catch (error) {
            dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
        } finally {
            this.isLoading = false;
        }
    }

    /**
     * @description : close lwc quick action modal
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-28-2025
     * @modLogs:
     ver     date            author                              modification
     1.0     Oct-28-2025     thanhdang.nguyen@daeunextier.com    created
    */
    handleCancel() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    handleCaseFieldChange(event) {
        try {
            const fieldName = event.target.name;
            const fieldValue = event.detail.value.trim();

            this.caseToUpsert = Object.assign(this.caseToUpsert, { [fieldName]: fieldValue });
        } catch (error) {
            dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
        }
    }

    /**
     * @description : handle comment change
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-29-2025
     * @modLogs:
     ver     date            author                              modification
     1.0     Oct-29-2025     thanhdang.nguyen@daeunextier.com    created
    */
    handleCommentChange(event) {
        try {
            const newComment = event.currentTarget.value.trim();
            const category = event.currentTarget.dataset.category;
            const evaluationFormId = event.currentTarget.dataset.evaluationFormId;

            // update comment
            const table = this.datatableList.find(table => table.category === category);
            var evaluationFormItem = table.items.find(item => item.KOR_Evaluation_Form__c === evaluationFormId && item.isFirstRow);
            evaluationFormItem.comment = newComment;
        } catch (error) {
            dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
        }
    }

    /**
     * @description : handle point change
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-29-2025
     * @modLogs:
     ver     date            author                              modification
     1.0     Oct-29-2025     thanhdang.nguyen@daeunextier.com    created
    */
    handlePointClick(event) {
        try {
            const newPoint = parseInt(event.currentTarget.dataset.point);
            const category = event.currentTarget.dataset.category;
            const evaluationFormId = event.currentTarget.dataset.evaluationFormId;
            const evaluationFormItemId = event.currentTarget.dataset.evaluationFormItemId;

            // update point
            const table = this.datatableList.find(table => table.category === category);
            var evaluationFormItem = table.items.find(item => item.KOR_Evaluation_Form__c === evaluationFormId && item.isFirstRow);
            evaluationFormItem.point = newPoint;
            // update selectedFormItemId
            evaluationFormItem.selectedFormItemId = evaluationFormItemId;
            evaluationFormItem.disableComment = false;

            // highlight point changing
            const pointInput = this.template.querySelector(`[data-point-input-id="${evaluationFormId}"]`);
            pointInput.style.color = '#CA8501';

            // update sub total
            var subTotal = table.items
                .filter(item => item.isFirstRow)
                .reduce((total, item) => {
                    total += parseInt(item.point);
                    return total;
                }, 0);

            table.totalPoint = subTotal;

        } catch (error) {
            dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
        }
    }

    /**
     * @description : verify all form item have given point
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Nov-14-2025
     * @modLogs:
     ver     date            author                              modification
     1.0     Nov-14-2025     thanhdang.nguyen@daeunextier.com    created
    */
    verifyCompletelyEvaluating() {
        try {
            const allItems = this.datatableList.flatMap(cat => cat.items || []);
            const allFirstItems = allItems.filter(item => item.isFirstRow);
            const itemNotEvaluted = allFirstItems.find(item => (!item.selectedFormItemId));

            if (itemNotEvaluted) {
                // show confirm modal
                this.showConfirmModal = true;
            } else {
                this.handleSave();
            }

        } catch (error) {
            dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
        }
    }

    /**
     * @description : save evaluation form
     * @author      : thanhdang.nguyen@daeunextier.com
     * @date        : Oct-28-2025
     * @modLogs:
     ver     date            author                              modification
     1.0     Oct-28-2025     thanhdang.nguyen@daeunextier.com    created
    */
    async handleSave() {
        try {
            this.isLoading = true;
            this.disableClose = true;
            const allItems = this.datatableList.flatMap(cat => cat.items || []);
            const allFirstItems = allItems.filter(item => item.isFirstRow);

            const evaluationFormPointMap = new Map(
                allFirstItems.map(item => [item.KOR_Evaluation_Form__c, { point: item.point, comment: item.comment, selectedFormItemId: item.selectedFormItemId }] )
            );

            const evaluationPoints = allItems.map(item => {
                const isSelected = evaluationFormPointMap.get(item.KOR_Evaluation_Form__c).selectedFormItemId === item.Id;

                return {
                    Id: item.evaluationPointId,
                    KOR_Case__c:                    this.recordId,
                    KOR_Evaluation_Form_Items__c:   item.Id,

                    KOR_Comment__c:                 isSelected ? evaluationFormPointMap.get(item.KOR_Evaluation_Form__c).comment : '',
                    KOR_Points__c:                  isSelected ? evaluationFormPointMap.get(item.KOR_Evaluation_Form__c).point : null,
                };
            });

            this.caseToUpsert = Object.assign(this.caseToUpsert, { Id: this.recordId });

            await saveEvaluation({ evaluationPoints: evaluationPoints, caseToUpsert: this.caseToUpsert });
            this.disableClose = false;
            dispatchToast(this.labels.lbSuccess, null, null, 'success', 'dismissible', this);
            this.handleCancel(); // close quick action
        } catch (error) {
            dispatchToast(this.labels.lbError, getErrorMessage(error), null, 'error', 'dismissible', this);
        } finally {
            this.isLoading = false;
        }
    }

    handleNotConfirm() {
        this.showConfirmModal = false;
    }

    handleConfirm() {
        this.showConfirmModal = false;
        this.handleSave();
    }
}