import { LightningElement, api, track } from 'lwc';
import getEvaluationData from '@salesforce/apex/KOR_InboundEvaluationController.doInit';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import saveEvaluations from '@salesforce/apex/KOR_InboundEvaluationController.saveEvaluations';
import getCaseInfo from '@salesforce/apex/KOR_InboundEvaluationController.getCaseInfo';
import modal from "@salesforce/resourceUrl/OverrideCss";
import { loadStyle } from "lightning/platformResourceLoader";
import { labels } from "./helper/labels.js";


export default class KorInboundEvaluationAction extends LightningElement {
    @api recordId;
    @track showTypeSelection = true;
    @track showEvaluationTable = false;
    @track selectedType;
    @track evaluationData = [];
    @track totalScore = 0; // 👈 holds total of checked rows
    @track isLoading = false;
    @track caseOwnerName = '';
    @track caseContactName = '';
    @track caseCreatedDate = '';
    @track comment = '';
    labels = labels;
    @track modalHeader = this.labels.lbHeader;
    

    get pathTypePicklist() {
        return [
            { label: this.labels.lbStandard, value: 'Inbound-Standard Table' },
            { label: this.labels.lbGlobal, value: 'Inbound-Global UNICEF' }
        ];
    }

    get isNextDisabled() {
        return !this.selectedType;
    }

    connectedCallback() {
        loadStyle(this, modal);
    }
    
    selectPathTypeHandler(event) {
        this.selectedType = event.target.dataset.id;
        this.pathTypePicklist.forEach(element => {
            var divblock = this.template.querySelector(`[data-id="${element.value}"]`);
            if (divblock) {
                if (event.target.dataset.id == element.value) {
                    divblock.classList.add('is-active');
                } else {
                    divblock.classList.remove('is-active');
                }
            }
        });
    }

    async handleNext() {

        if (this.selectedType == 'Inbound-Global UNICEF') {
            this.modalHeader = '미스터리 쇼퍼 평가표'
        } else {
            this.modalHeader = 'UCI - QA 평가표'
        }

        this.isLoading = true;
        try {
            const data = await getEvaluationData({
                evaType: this.selectedType,
                recordId: this.recordId
            });
            this.evaluationData = data;
            this.recalculateTotal(); // calculate initial sum (for pre-checked)

            const caseInfo = await getCaseInfo({ 
                recordId: this.recordId,
                evaType: this.selectedType
            });
            this.caseOwnerName = caseInfo.ownerName;
            this.caseContactName = caseInfo.contactName;
            this.caseCreatedDate = caseInfo.createdDate;
            this.comment = caseInfo.comment;

            this.showTypeSelection = false;
            this.showEvaluationTable = true;
        } catch (error) {
            console.error('Error loading evaluation data', error);
        } finally {
            this.isLoading = false;
        }
    }

    handleChangeComment(event) {
        this.comment = event.target.value;
    }

    handleCheckboxChange(event) {
        const checked = event.target.checked;
        const itemId = event.target.dataset.id; // current sub item
        const parentItemId = event.target.dataset.parentid; // 👈 add this in your markup
        console.log(parentItemId);
        // Loop through and enforce only one checked per subList
        this.evaluationData = this.evaluationData.map(parent => {
            if (parent.preList) {
                parent.preList = parent.preList.map(pre => {
                    pre.itemList = pre.itemList.map(item => {
                        // Only process the item that owns this subList
                        if (item.id === parentItemId) {
                            item.subList = item.subList.map(sub => ({
                                ...sub,
                                isChecked: sub.itemId === itemId ? checked : false
                            }));
                        }
                        return item;
                    });
                    return pre;
                });
            }
            return parent;
        });
    
        this.recalculateTotal();
    }
    


    recalculateTotal() {
        let total = 0;
        this.evaluationData.forEach(parent => {
            if (parent.preList) {
                parent.preList.forEach(pre => {
                    pre.itemList.forEach(item => {
                        item.subList.forEach(sub => {
                            if (sub.isChecked && sub.pointAllocation) {
                                total += parseFloat(sub.pointAllocation);
                            }
                        });
                    });
                });
            } else if (parent.itemList) {
                // fallback if structure is without preList
                parent.itemList.forEach(item => {
                    item.subList.forEach(sub => {
                        if (sub.isChecked && sub.pointAllocation) {
                            total += parseFloat(sub.pointAllocation);
                        }
                    });
                });
            }
        });
        this.totalScore = total;
    }

    handleBack() {
        this.showEvaluationTable = false;
        this.showTypeSelection = true;
        this.modalHeader = this.labels.lbHeader;
    }

    async handleSave() {
        let needConfirm = false;

        this.evaluationData.forEach(parent => {
            if (parent.preList) {
                parent.preList.forEach(pre => {
                    pre.itemList.forEach(item => {
                        let isChecked = false;

                        item.subList.forEach(sub => {
                            if (sub.isChecked) {
                                isChecked = true;
                            }
                        });

                        if (!isChecked) {
                            console.log('Parent: ' + parent.no + ', Pre: ' + pre.details + ', Item: ' + item.details)
                            needConfirm = true;
                        }
                    });
                });
            }
        });

        if (needConfirm) {
            // show confirm dialog
            const modal = this.template.querySelector('c-kor_-modal');
            modal.show({
                title: this.labels.lbConfirm,
                message: this.labels.lbConfirmMessage,
                confirmLabel: this.labels.lbConfirm,
                cancelLabel: this.labels.lbCancel
            });
        } else {
            this.handleConfirmSave();
        }
    }

    async handleConfirmSave() {
        this.isLoading = true;
        try {
            const payload = [];

            this.evaluationData.forEach(parent => {
                if (parent.preList) {
                    parent.preList.forEach(pre => {
                        pre.itemList.forEach(item => {
                            item.subList.forEach(sub => {
                                payload.push({
                                    pointId: sub.pointId,
                                    itemId: sub.itemId,
                                    formId: sub.formId,
                                    pointAllocation: sub.pointAllocation,
                                    isChecked: sub.isChecked
                                });
                            });
                        });
                    });
                }
            });

            await saveEvaluations({
                recordId: this.recordId,
                subItems: payload,
                evaType: this.selectedType,
                comment: this.comment,
                totalScore : this.totalScore
            });

            // ✅ Show success toast
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: `Saved successfully. Total Score: ${this.totalScore}`,
                    variant: 'success',
                    mode: 'dismissable'
                })
            );

            this.closeModal();
        } catch (error) {
            console.error('Error saving evaluation:', error);

            // ❌ Show error toast
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error saving evaluation',
                    message: error.body?.message || error.message,
                    variant: 'error',
                    mode: 'sticky'
                })
            );
        } finally {
            this.isLoading = false;
        }
    }

    handleCancelSave() {
        // Optional: do nothing or show toast
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Cancelled',
                message: 'Save operation cancelled.',
                variant: 'info'
            })
        );
    }



    closeModal() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}