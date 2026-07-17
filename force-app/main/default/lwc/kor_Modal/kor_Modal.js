import { LightningElement, track, api } from 'lwc';

export default class Kor_Modal extends LightningElement {
    @track isOpen = false;
    @track title;
    @track message;
    @track confirmLabel;
    @track cancelLabel;

    @api show({ title, message, confirmLabel = 'Confirm', cancelLabel = 'Cancel' }) {
        this.title = title;
        this.message = message;
        this.confirmLabel = confirmLabel;
        this.cancelLabel = cancelLabel;
        this.isOpen = true;
    }

    handleConfirm() {
        this.isOpen = false;
        this.dispatchEvent(new CustomEvent('confirm'));
    }

    handleCancel() {
        this.isOpen = false;
        this.dispatchEvent(new CustomEvent('cancel'));
    }
}