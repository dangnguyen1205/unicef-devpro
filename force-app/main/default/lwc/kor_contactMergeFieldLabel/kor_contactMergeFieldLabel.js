/**
 * @description : show potential duplicate records of Contact
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Oct-02-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Oct-02-2025     thanhdang.nguyen@daeunextier.com    created
 */
import { LightningElement, api } from 'lwc';

export default class Kor_contactMergeFieldLabel extends LightningElement {
    @api fieldApiName;
    @api fieldLabels;

    get fieldLabel() {
        return this.fieldLabels[this.fieldApiName] || '';
    }
}