import { LightningElement, wire } from 'lwc';
import { subscribe, MessageContext } from 'lightning/messageService';
import softphoneChannel from '@salesforce/messageChannel/softphoneUpdateChannel__c';

export default class SoftphoneSubscriber extends LightningElement {
    receivedMessage = '';
    subscription = null;

    @wire(MessageContext)
    messageContext;

    // LMS 구독 시점은 messageContext가 준비된 후로 제한
    renderedCallback() {
        if (!this.subscription && this.messageContext) {
            this.subscription = subscribe(
                this.messageContext,
                softphoneChannel,
                (message) => {
                    this.receivedMessage = message ? message.message : 'No message';
                    
                    // Aura로 이벤트 전달
                    const event = new CustomEvent('messageupdate', {
                        detail: { message: this.receivedMessage }
                    });
                    this.dispatchEvent(event);
                }
            );
        }
    }
}