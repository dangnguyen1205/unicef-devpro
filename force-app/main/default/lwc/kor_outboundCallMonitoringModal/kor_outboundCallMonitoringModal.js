import { LightningElement, api } from 'lwc';

export default class Kor_outboundCallMonitoringModal extends LightningElement {
    @api messageTitle = '';
    @api messageBody = '';
    @api messageVariant = 'info';
    @api labels = {};

    get promptMessageClass() {
        switch (this.messageVariant) {
            case 'info':
                return 'slds-modal__header slds-theme_alert-texture';
            case 'warning':
                return 'slds-modal__header slds-theme_warning slds-theme_alert-texture';
            case 'error':
                return 'slds-modal__header slds-theme_error slds-theme_alert-texture';
            case 'offline':
                return 'slds-modal__header slds-theme_offline slds-theme_alert-texture';
            case 'success':
                return 'slds-modal__header slds-theme_success slds-theme_alert-texture';
            default:
                return 'slds-modal__header slds-theme_info slds-theme_alert-texture';
        }
    }

    handleCancel(event) {
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    handleConfirm(event) {
        this.dispatchEvent(new CustomEvent('confirm'));
    }
}