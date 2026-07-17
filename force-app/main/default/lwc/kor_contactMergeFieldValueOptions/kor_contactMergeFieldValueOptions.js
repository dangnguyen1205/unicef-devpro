/**
 * @description : show potential duplicate records of Contact
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Oct-02-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Oct-02-2025     thanhdang.nguyen@daeunextier.com    created
 */
import { LightningElement, api } from 'lwc';

const EMPTY = '[empty]';

export default class Kor_contactMergeFieldValueOptions extends LightningElement {
    @api record = {};
    @api fieldApiName;
    @api selectedRowsDisplay = [];
    @api priorityFields = {};
    @api differentFieldValueMap = {};

    // is merge records have different field values
    get isDifferent() {
        return this.differentFieldValueMap[this.fieldApiName];
    }

    get fieldValue() {
        return this.record[this.fieldApiName];
    }

    get fieldValueDisplay() {
        return (typeof this.fieldValue) === 'boolean' ? this.fieldValue
                :
                this.fieldValue || EMPTY;
    }

    get fieldValueClass() {
        return [
            'slds-form-element__label',
            this.fieldValueDisplay === EMPTY && 'empty-value',
        ];
    }

    get fieldType() {
        return typeof this.fieldValue;
    }

    get isBoolean() {
        return this.fieldType === 'boolean';
    }

    @api
    markSelected() {
        if (this.isDifferent) {
            this.refs.radioOption.checked = true;
            this.notifyFieldValueSelected();
        }
    }

    @api
    markSelectedOnly() {
        if (this.isDifferent) {
            this.refs.radioOption.checked = true;
        }
    }

    notifyFieldValueSelected() {
        this.dispatchEvent(new CustomEvent('fieldvalueselected', {
            detail: {
                [this.fieldApiName]: this.record.Id,
            }
        }));
    }

    renderedCallback() {
        if (this.priorityFields[this.fieldApiName] && this.priorityFields[this.fieldApiName] === this.record.Id) {
            this.markSelected();
        }
    }
}