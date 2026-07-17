import { LightningElement, api } from 'lwc';

export default class Kor_sectionField extends LightningElement {
    @api fieldLabel;
    @api fieldValue;
    @api isRelationShip = false;

    get valueStyle() {
        return {
            'text-link': this.isRelationShip
        }
    }
}