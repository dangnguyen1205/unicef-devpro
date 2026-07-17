import { LightningElement, api } from 'lwc';

// import templates
import camping from "./templates/camping.html";
import desert from "./templates/desert.html";
import fishing from "./templates/fishing.html";
import mountain from "./templates/mountain.html";
import empty from "./templates/empty.html";
import noContent from "./templates/noContent.html";

export default class Kor_illustrations extends LightningElement {
    @api illustrationName;
    @api illustrationSize;

    renderHtml = Object.freeze({
        'camping': camping,
        'desert': desert,
        'fishing': fishing,
        'mountain': mountain,
        'empty': empty,
        'noContent': noContent
    });

    get illustrationClass() {
        const illustrationClass = [
            'slds-illustration'
        ];

        switch (this.illustrationSize) {
            case 'small':
                illustrationClass.push('slds-illustration_small');
                break;
            case 'large':
                illustrationClass.push('slds-illustration_large');
                break;
        }

        return illustrationClass;
    }

    render() {
        switch (this.illustrationName) {
            case 'camping':
                return this.renderHtml['camping'];
            case 'desert':
                return this.renderHtml['desert'];
            case 'fishing':
                return this.renderHtml['fishing'];
            case 'mountain':
                return this.renderHtml['mountain'];
            case 'empty':
                return this.renderHtml['empty'];
            case 'noContent':
                return this.renderHtml['noContent'];
            default:
                return empty;
        }
    }
}