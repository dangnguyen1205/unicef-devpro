import { LightningElement, wire } from 'lwc';
import { publish, MessageContext } from 'lightning/messageService';
import softphoneChannel from '@salesforce/messageChannel/softphoneUpdateChannel__c';

export default class SoftphonePublisher extends LightningElement {
    @wire(MessageContext)
    messageContext;

    publishMessage(messageText) {
        console.log('publishMessage > ');
        publish(this.messageContext, softphoneChannel, { message: messageText });
    }
}